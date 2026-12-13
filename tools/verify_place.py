#!/usr/bin/env python3
"""Checks the built place file the way the owner asked:
- every script has a non-empty Source
- the required services and folders exist
- every require in the built tree resolves to a real ModuleScript
- the client and server entry points load a complete require graph
- the file is over 100 KB
Exit code 1 on any failure."""
import os
import re
import sys
import xml.etree.ElementTree as ET

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PLACE = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 else os.path.join(ROOT, "RelicRush.rbxlx")

REQUIRED_SERVICES = {
    "Workspace",
    "Lighting",
    "ReplicatedStorage",
    "ServerScriptService",
    "StarterPlayer",
    "StarterGui",
}
REQUIRED_PATHS = [
    "ReplicatedStorage/Shared",
    "ReplicatedStorage/Config",
    "ReplicatedStorage/DataDefinitions",
    "ReplicatedStorage/UIAssets",
    "ReplicatedStorage/Client",
    "ReplicatedStorage/Client/Controllers",
    "ReplicatedStorage/Client/Controllers/App",
    "ReplicatedStorage/Remotes",
    "ReplicatedStorage/Remotes/Request",
    "ReplicatedStorage/Remotes/Push",
    "ServerScriptService/Main",
    "ServerScriptService/Services",
    "ServerScriptService/World",
    "StarterPlayer/StarterPlayerScripts/ClientMain",
    "Workspace/Terrain",
    "Workspace/Terrain/Clouds",
    "Workspace/Regions",
    "Workspace/DiscoverySites",
    "Workspace/OutpostTemplates",
    "Workspace/NPCs",
    "Workspace/EventLocations",
    "StarterGui/MainHUD",
    "StarterGui/MapUI",
    "StarterGui/ScannerUI",
    "StarterGui/ExtractionUI",
    "StarterGui/CatalogueUI",
    "StarterGui/EquipmentUI",
    "StarterGui/ResearchUI",
    "StarterGui/OutpostUI",
    "StarterGui/ContractUI",
    "StarterGui/ProfileUI",
    "StarterGui/SettingsUI",
]

ENTRY_POINTS = [
    "StarterPlayer/StarterPlayerScripts/ClientMain",
    "ServerScriptService/Main",
]

REQUIRE = re.compile(r"require\(\s*([^()]+?)\s*\)")
ASSIGN = re.compile(r"local\s+([A-Za-z_][A-Za-z0-9_]*)\s*=\s*([^\n]+)")
SIMPLE_CHAIN = re.compile(r"^[A-Za-z_][A-Za-z0-9_\.]*$")
GET_SERVICE = re.compile(r'^game:GetService\("([A-Za-z0-9_]+)"\)(?:\.([A-Za-z0-9_\.]+))?$')


def property_value(item, key):
    for child in item.findall("./Properties/*"):
        if child.get("name") == key:
            return child.text
    return None


def source_text(item):
    return property_value(item, "Source")


def build_tree(root):
    tree = {}

    def walk(item, prefix):
        name = property_value(item, "Name") or "?"
        path = (prefix + "/" + name) if prefix else name
        tree[path] = {"class": item.get("class"), "source": source_text(item) or ""}
        for child in item.findall("./Item"):
            walk(child, path)

    for item in root.findall("./Item"):
        walk(item, "")
    return tree


def segments_of(expr):
    expr = expr.strip()
    match = GET_SERVICE.match(expr)
    if match:
        segments = [match.group(1)]
        if match.group(2):
            segments.extend(match.group(2).split("."))
        return segments
    if not SIMPLE_CHAIN.match(expr):
        return None
    return expr.split(".")


def resolve(segments, script_path, aliases, top_level):
    """Resolve a chain that starts at script, an alias or a service."""
    if not segments:
        return None
    first = segments[0]
    if first == "script":
        full = script_path.split("/")
        rest = segments[1:]
    elif first in aliases:
        if aliases[first] is None:
            return None
        full = aliases[first].split("/")
        rest = segments[1:]
    elif first in top_level:
        full = [first]
        rest = segments[1:]
    else:
        return None
    for segment in rest:
        if segment == "Parent":
            if not full:
                return None
            full = full[:-1]
        else:
            full = full + [segment]
    return "/".join(full)


def build_aliases(path, source, tree, top_level):
    aliases = {}
    for _ in range(4):
        changed = False
        for match in ASSIGN.finditer(source):
            name, expr = match.group(1), match.group(2).strip()
            if name in aliases:
                continue
            segments = segments_of(expr)
            if not segments:
                continue
            target = resolve(segments, path, aliases, top_level)
            if target and target in tree:
                aliases[name] = target
                changed = True
        if not changed:
            break
    return aliases


def graph_requires(path, tree, failures, top_level):
    source = tree[path]["source"]
    aliases = build_aliases(path, source, tree, top_level)
    targets = []
    for match in REQUIRE.finditer(source):
        expr = match.group(1).strip()
        segments = segments_of(expr)
        if not segments:
            failures.append("%s has a dynamic require: %s" % (path, expr))
            continue
        target = resolve(segments, path, aliases, top_level)
        if not target or target not in tree:
            failures.append("%s requires a missing instance: %s" % (path, expr))
            continue
        if tree[target]["class"] != "ModuleScript":
            failures.append("%s requires %s, which is a %s not a ModuleScript" % (path, target, tree[target]["class"]))
            continue
        targets.append(target)
    return targets


def walk_require_graph(tree, failures):
    top_level = {path.split("/")[0] for path in tree}
    checked = set()
    requires = 0
    queue = [entry for entry in ENTRY_POINTS if entry in tree]
    for entry in ENTRY_POINTS:
        if entry not in tree:
            failures.append("missing entry point: " + entry)
    while queue:
        path = queue.pop()
        if path in checked:
            continue
        checked.add(path)
        if tree[path]["class"] not in ("ModuleScript", "Script", "LocalScript"):
            continue
        targets = graph_requires(path, tree, failures, top_level)
        requires += len(targets)
        for target in targets:
            if target not in checked:
                queue.append(target)

    # Also check modules that no entry reaches, so a dead file cannot carry a
    # broken require into the place unnoticed.
    for path, info in tree.items():
        if path in checked:
            continue
        if info["class"] in ("ModuleScript", "Script", "LocalScript"):
            checked.add(path)
            requires += len(graph_requires(path, tree, failures, top_level))
    return checked, requires


def main():
    failures = []
    if not os.path.exists(PLACE):
        print("FAIL: place file missing")
        return 1
    size = os.path.getsize(PLACE)
    print("place: %s (%d bytes, %.1f KB)" % (PLACE, size, size / 1024))
    if size <= 100 * 1024:
        failures.append("place file is 100 KB or smaller")
    try:
        root = ET.parse(PLACE).getroot()
    except Exception as error:  # noqa: BLE001
        print("FAIL: place is not valid XML: %s" % error)
        return 1
    if root.tag != "roblox":
        failures.append("root element is not <roblox>")

    services = {}
    for item in root.findall("./Item"):
        name = property_value(item, "Name")
        services[name] = item
    missing = REQUIRED_SERVICES - set(services)
    if missing:
        failures.append("missing services: %s" % ", ".join(sorted(missing)))
    else:
        print("services: %s" % ", ".join(sorted(REQUIRED_SERVICES)))

    tree = build_tree(root)
    scripts = []
    empties = []
    for path, info in tree.items():
        if info["class"] in ("Script", "LocalScript", "ModuleScript"):
            if len(info["source"].strip()) == 0:
                empties.append(path)
            scripts.append(path)
    print("scripts: %d (Script/LocalScript/ModuleScript)" % len(scripts))
    if empties:
        failures.append("scripts with empty Source: %s" % ", ".join(sorted(empties)))

    # Presence and safety: this game has no free-text player input. Reject a
    # TextBox in the place, or a script that creates one at runtime.
    for path, info in tree.items():
        if info["class"] == "TextBox":
            failures.append("free-text TextBox in place: " + path)
        if re.search(r'Instance\.new\(["\']TextBox["\']\)', info["source"]):
            failures.append("script creates a free-text TextBox: " + path)

    for required in REQUIRED_PATHS:
        if required not in tree:
            failures.append("missing instance path: " + required)
    print("instance paths checked: %d" % len(REQUIRED_PATHS))

    # The client must not depend on a folder under StarterPlayerScripts.
    client_main = tree.get("StarterPlayer/StarterPlayerScripts/ClientMain", {}).get("source", "")
    if "ReplicatedStorage.Client.Controllers" not in client_main:
        failures.append("ClientMain does not load ReplicatedStorage.Client.Controllers")
    if "script.Parent.Controllers" in client_main:
        failures.append("ClientMain still requires a folder under StarterPlayerScripts")

    # Client screens: every ScreenGui the client builds must exist in StarterGui
    # for its layout, and the module that creates it must be in the place.
    gui_names = [path.split("/")[-1] for path in REQUIRED_PATHS if path.startswith("StarterGui/")]
    client_sources = {
        path: info["source"]
        for path, info in tree.items()
        if path.startswith("StarterPlayer/") or path.startswith("ReplicatedStorage/Client/")
    }
    created = set()
    for source in client_sources.values():
        created.update(re.findall(r'ensureGui\("([A-Za-z0-9_]+)"', source))
    # Panels.init loops its renderer table and calls ensureGui(name) for each
    # entry, so a renderer key also proves the ScreenGui gets created.
    panels_source = tree.get("ReplicatedStorage/Client/Controllers/Panels", {}).get("source", "")
    for name in gui_names:
        if "StarterGui/" + name not in tree:
            failures.append("missing ScreenGui in StarterGui: " + name)
        listed = re.search(r"\b%s\s*=\s*\{" % re.escape(name), panels_source) is not None
        if name not in created and not listed:
            failures.append("no client module creates PlayerGui.%s" % name)

    hud_path = "ReplicatedStorage/Client/Controllers/HUD"
    hud_source = tree.get(hud_path, {}).get("source", "")
    if not hud_source:
        failures.append("HUD module is missing from the built place: " + hud_path)
    elif 'ensureGui("MainHUD"' not in hud_source:
        failures.append("HUD module does not create MainHUD")

    # A bare WaitForChild for a ScreenGui can hang forever. Require a timeout.
    for path, source in client_sources.items():
        for name in re.findall(r'WaitForChild\("([^"]+)"\)', source):
            if name in gui_names:
                failures.append("%s waits for %s with no timeout" % (path, name))

    # Clouds must sit under Terrain, or Roblox ignores them.
    clouds = [(path, info) for path, info in tree.items() if info["class"] == "Clouds"]
    for path, _ in clouds:
        if not path.startswith("Workspace/Terrain/"):
            failures.append("Clouds instance is not under Workspace.Terrain: " + path)

    # First-session polish and mobile feel. These are static, but they cover the
    # rules that matter: a scrollable panel body on a 392x844 screen, six big
    # bottom tabs, 56 px close control, the loading cover, one-line tutorial
    # steps with an arrow target, a sub-2 second camera intro and built-in
    # sounds only.
    uibuild_source = tree.get("ReplicatedStorage/UIAssets/UIBuild", {}).get("source", "")
    if "AutomaticCanvasSize = Enum.AutomaticSize.Y" not in uibuild_source or "Name = \"Body\"" not in uibuild_source:
        failures.append("the panel body is not a self-sizing scrolling frame")
    if "UISizeConstraint" not in uibuild_source or "MaxSize = Vector2.new(1040, 700)" not in uibuild_source:
        failures.append("the panel card has no size cap for a 392x844 screen")
    if "size = UDim2.fromOffset(96, 56)" not in uibuild_source:
        failures.append("the panel close control is not a 56 px tap target")

    renderers = re.findall(r"local function (render\w+)\(state\)", panels_source)
    if len(renderers) != 8:
        failures.append("expected eight panel renderers, found %d" % len(renderers))
    for renderer in renderers:
        block = re.search(r"local function %s\(state\)(.*?)\nend" % renderer, panels_source, re.S)
        if not block or "panel.modal.body" not in block.group(1):
            failures.append("%s does not render into the scrolling panel body" % renderer)

    nav_block = re.search(r"local NAV = \{(.*?)\n\}", hud_source, re.S)
    nav_items = len(re.findall(r'\{ id = ', nav_block.group(1))) if nav_block else 0
    if nav_items != 6:
        failures.append("bottom navigation must hold six tabs for 56 px targets, found %d" % nav_items)
    if "Size = UDim2.new(1, -16, 0, 64)" not in hud_source:
        failures.append("bottom navigation is not 64 px tall")

    loading_source = tree.get("ReplicatedStorage/Client/Controllers/Loading", {}).get("source", "")
    if "RELIC RUSH" not in loading_source:
        failures.append("the loading screen is missing the game name")
    if "TweenService:Create(gui" in loading_source or "local cover = gui" in loading_source:
        failures.append("the loading screen tweens the ScreenGui, which has no BackgroundTransparency")
    if "coverFrame" not in loading_source or "pcall(function()" not in loading_source:
        failures.append("the loading fade does not target its own Frame inside a pcall")

    # Live log guards: a clamp range computed from the viewport, a tutorial
    # update that cannot repeat at frame rate, and a HUD helper declared before
    # the loop that calls it.
    guide_source = tree.get("ReplicatedStorage/Client/Controllers/TutorialGuide", {}).get("source", "")
    if "local lo = math.min(" not in guide_source or "local hi = math.max(" not in guide_source:
        failures.append("TutorialGuide.place does not build a safe clamp range with math.min/math.max")
    if "math.clamp(point.X, lo, hi)" not in guide_source:
        failures.append("TutorialGuide.place clamps the arrow against raw screen edges")
    if "pcall(update)" not in guide_source:
        failures.append("TutorialGuide.update is not guarded, so one bad frame can repeat every frame")
    if "math.max(0, math.min(180, viewport.X - 12))" not in guide_source:
        failures.append("TutorialGuide.place does not clamp the arrow width to the viewport")

    if "local renderStatus" not in hud_source or hud_source.find("local renderStatus") > hud_source.find("function HUD.init"):
        failures.append("HUD.renderStatus is used before it is declared")
    if "pcall(renderStatus)" not in hud_source:
        failures.append("the HUD status loop is not guarded")

    # Region art pass: every region builds through RegionArt, every region has
    # a mood, and the client applies it and restores the outpost mood.
    regions_source = tree.get("ReplicatedStorage/Config/Regions", {}).get("source", "")
    if regions_source.count("mood =") < 6:
        failures.append("not every region has a mood table")
    if "fogColor" not in regions_source or "density" not in regions_source:
        failures.append("region moods do not set fog and atmosphere density")
    region_builder_source = tree.get("ServerScriptService/World/RegionBuilder", {}).get("source", "")
    if "RegionArt.Build" not in region_builder_source:
        failures.append("RegionBuilder does not build the region art pass")
    region_art_source = tree.get("ServerScriptService/World/RegionArt", {}).get("source", "")
    for theme_id in ("desert", "frostline", "overgrown", "voltic", "astral"):
        if theme_id + " = {" not in region_art_source:
            failures.append("RegionArt has no theme for " + theme_id)
    if "ArtFloating" not in region_art_source:
        failures.append("RegionArt does not flag its deliberate floaters")
    if "LabelDistance" not in tree.get("ServerScriptService/World/BuildKit", {}).get("source", ""):
        failures.append("world labels do not carry a short range")
    atmosphere_source = tree.get("ReplicatedStorage/Client/Controllers/Atmosphere", {}).get("source", "")
    if "Atmosphere.init" not in atmosphere_source or "FogEnd" not in atmosphere_source:
        failures.append("the client does not apply the region atmosphere")
    app_source = tree.get("ReplicatedStorage/Client/Controllers/App", {}).get("source", "")
    if "Atmosphere.init(App)" not in app_source:
        failures.append("App does not start the atmosphere controller")

    # Juice pass: feedback and motion only, one shared tick, fixed pools.
    effects_source = tree.get("ReplicatedStorage/Client/Controllers/Effects", {}).get("source", "")
    if "[RelicRush Effects] boot" not in effects_source:
        failures.append("the effects controller has no boot line with its pool sizes")
    if "Juice.limits" not in effects_source:
        failures.append("the effect pools do not read their caps from Juice")
    if "Motion.every(\"effects\"" not in effects_source:
        failures.append("the effects do not run on the shared Motion tick")
    motion_source = tree.get("ReplicatedStorage/Client/Controllers/Motion", {}).get("source", "")
    if "Heartbeat:Connect" not in motion_source or "Instance.new" in motion_source:
        failures.append("Motion must own the only tick and build nothing in it")
    if "Juice.limits.coin" not in hud_source:
        failures.append("the coin pop is not capped by the Juice budget")
    if "Effects.init(App)" not in app_source:
        failures.append("App does not start the effects controller")

    camera_source = tree.get("ReplicatedStorage/Client/Controllers/CameraIntro", {}).get("source", "")
    duration_match = re.search(r"local DURATION = ([\d.]+)", camera_source)
    if not duration_match or float(duration_match.group(1)) >= 2:
        failures.append("the first-join camera shot is not under two seconds")
    if "reducedMotion" not in camera_source:
        failures.append("the camera intro ignores reduced motion")

    tutorial_source = tree.get("ReplicatedStorage/Config/Tutorial", {}).get("source", "")
    step_lines = re.findall(r'line = "([^"]*)"', tutorial_source)
    if len(step_lines) < 5:
        failures.append("tutorial steps are missing their one-line text")
    for line in step_lines:
        if len(line) > 44:
            failures.append("tutorial line is too long for one line: " + line)

    for path, info in tree.items():
        if info["class"] not in ("Script", "LocalScript", "ModuleScript"):
            continue
        if "rbxassetid://" in info["source"]:
            failures.append("uploaded asset id in %s; use the built-in library" % path)
    audio_source = tree.get("ReplicatedStorage/Shared/Audio", {}).get("source", "")
    if audio_source.count("rbxasset://sounds/") < 6:
        failures.append("the sound catalogue does not use the Roblox built-in library")

    checked, requires = walk_require_graph(tree, failures)
    print("require graph: %d modules, %d resolved requires" % (len(checked), requires))

    if failures:
        for failure in failures:
            print("FAIL: " + failure)
        return 1
    print("PLACE OK: %d scripts, %.1f KB, require graph complete" % (len(scripts), size / 1024))
    return 0


if __name__ == "__main__":
    sys.exit(main())
