#!/usr/bin/env python3
"""Checks the built place file the way the owner asked:
- every script has a non-empty Source
- the required services and folders exist
- the file is over 100 KB
Exit code 1 on any failure."""
import os
import sys
import xml.etree.ElementTree as ET

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PLACE = os.path.join(ROOT, "RelicRush.rbxlx")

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
    "ReplicatedStorage/Remotes",
    "ReplicatedStorage/Remotes/Request",
    "ReplicatedStorage/Remotes/Push",
    "ServerScriptService/Main",
    "ServerScriptService/Services",
    "ServerScriptService/World",
    "StarterPlayer/StarterPlayerScripts/ClientMain",
    "StarterPlayer/StarterPlayerScripts/Controllers",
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


def source_text(item):
    for child in item.findall("./Properties/*"):
        if child.get("name") == "Source":
            return child.text or ""
    return None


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
        for child in item.findall("./Properties/*"):
            if child.get("name") == "Name":
                services[child.text] = item
    missing = REQUIRED_SERVICES - set(services)
    if missing:
        failures.append("missing services: %s" % ", ".join(sorted(missing)))
    else:
        print("services: %s" % ", ".join(sorted(REQUIRED_SERVICES)))

    scripts = []
    empties = []
    for item in root.iter("Item"):
        if item.get("class") in ("Script", "LocalScript", "ModuleScript"):
            name = "?"
            for child in item.findall("./Properties/*"):
                if child.get("name") == "Name":
                    name = child.text
            text = source_text(item)
            if text is None or len(text.strip()) == 0:
                empties.append(name)
            scripts.append((name, len(text or "")))
    print("scripts: %d (Script/LocalScript/ModuleScript)" % len(scripts))
    if empties:
        failures.append("scripts with empty Source: %s" % ", ".join(empties))

    # Build the instance path map and confirm the required folders.
    def walk(item, prefix):
        name = None
        for child in item.findall("./Properties/*"):
            if child.get("name") == "Name":
                name = child.text
        path = (prefix + "/" + name) if prefix else name
        paths.add(path)
        for child in item.findall("./Item"):
            walk(child, path)

    paths = set()
    for item in root.findall("./Item"):
        walk(item, "")
    for required in REQUIRED_PATHS:
        if required not in paths:
            failures.append("missing instance path: " + required)
    print("instance paths checked: %d" % len(REQUIRED_PATHS))

    if failures:
        for failure in failures:
            print("FAIL: " + failure)
        return 1
    print("PLACE OK: %d scripts, %.1f KB, all services and folders present" % (len(scripts), size / 1024))
    return 0


if __name__ == "__main__":
    sys.exit(main())
