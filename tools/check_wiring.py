#!/usr/bin/env python3
"""Static wiring check:
- every require(...) resolves to a real module in the Rojo tree
- every remote action the client sends exists in the server router
- every service with Start() is started from Main
- the milestone stubs stay unwired
Exit 1 on any problem."""
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "src")

# Instance paths come from the Rojo project, not from the disk layout: the same
# directory can be mapped somewhere else (Controllers live in ReplicatedStorage).
with open(os.path.join(ROOT, "default.project.json"), "r", encoding="utf-8") as handle:
    PROJECT = json.load(handle)
DISK_MAPPINGS = []


def collect_mappings(node, prefix):
    for name, child in node.items():
        if name.startswith("$") or not isinstance(child, dict):
            continue
        instance = (prefix + "/" + name) if prefix else name
        if "$path" in child:
            disk = os.path.normpath(os.path.join(ROOT, child["$path"]))
            DISK_MAPPINGS.append((disk, instance))
            if os.path.isdir(disk):
                continue
        collect_mappings(child, instance)


collect_mappings(PROJECT["tree"], "")


def instance_of(full):
    normalized = os.path.normpath(full)
    best = None
    for disk, instance in DISK_MAPPINGS:
        if normalized == disk:
            return instance
        if normalized.startswith(disk + os.sep):
            if best is None or len(disk) > len(best[0]):
                best = (disk, instance)
    if not best:
        return None
    rest = os.path.relpath(normalized, best[0]).replace(os.sep, "/")
    rest = re.sub(r"\.(client\.lua|server\.lua|lua)$", "", rest)
    return best[1] + "/" + rest


MODULES = {}
FOLDERS = set()
for base, _, files in os.walk(SRC):
    for name in files:
        if not name.endswith(".lua"):
            continue
        full = os.path.join(base, name)
        instance = instance_of(full)
        if not instance:
            continue
        MODULES[instance] = full
        parts = instance.split("/")
        for index in range(1, len(parts)):
            FOLDERS.add("/".join(parts[:index]))
for disk, instance in DISK_MAPPINGS:
    if os.path.isdir(disk):
        FOLDERS.add(instance)
        parts = instance.split("/")
        for index in range(1, len(parts)):
            FOLDERS.add("/".join(parts[:index]))

MODULE_PATHS = set(MODULES.keys()) | FOLDERS | {"ReplicatedStorage", "ServerScriptService", "StarterPlayer", "Workspace", "StarterGui"}
failures = []


def walk(base, expression):
    """Resolve a dotted expression from a base instance path."""
    current = base
    for token in expression.split("."):
        token = token.strip()
        if not token:
            continue
        if token == "Parent":
            if "/" not in current:
                raise ValueError("walked above the tree")
            current = current.rsplit("/", 1)[0]
        else:
            current = current + "/" + token
    return current


def base_of(module_path, expression):
    if expression == "script":
        return module_path
    if expression.startswith("script."):
        return walk(module_path, expression[len("script."):])
    if expression == "ReplicatedStorage":
        return "ReplicatedStorage"
    if expression.startswith("ReplicatedStorage."):
        return walk("ReplicatedStorage", expression[len("ReplicatedStorage."):])
    raise ValueError("unknown require root %s" % expression.split(".")[0])


def alias_table(module_path, source):
    """local X = script.Parent.Parent  /  local Y = script.Parent.Services"""
    aliases = {}
    for name, expression in re.findall(r"local (\w+) = (script[\w\.]*|ReplicatedStorage[\w\.]*)", source):
        try:
            aliases[name] = base_of(module_path, expression)
        except ValueError:
            pass
    # Second pass so aliases may chain.
    for name, expression in re.findall(r"local (\w+) = (\w+[\w\.]*)", source):
        head = expression.split(".")[0]
        if head in aliases and name not in aliases:
            try:
                aliases[name] = walk(aliases[head], ".".join(expression.split(".")[1:]))
            except ValueError:
                pass
    return aliases


def resolve(module_path, expression, aliases):
    tokens = expression.split(".")
    head = tokens[0].strip()
    if head == "script":
        base = base_of(module_path, expression)
        return base
    if head == "ReplicatedStorage":
        base = "ReplicatedStorage"
    elif head in aliases:
        base = aliases[head]
    elif head == "game":
        return None
    else:
        raise ValueError("unknown require root %s" % head)
    return walk(base, ".".join(tokens[1:]))


def check_requires():
    pattern = re.compile(r"require\(([^()]+)\)")
    for path, full in sorted(MODULES.items()):
        source = open(full, "r", encoding="utf-8").read()
        aliases = alias_table(path, source)
        for raw in pattern.findall(source):
            expression = raw.strip()
            if expression.startswith("game:GetService") or expression in ("script", "module"):
                continue
            try:
                target = resolve(path, expression, aliases)
            except ValueError as error:
                failures.append("%s: %s" % (path, error))
                continue
            if target is None:
                continue
            if target not in MODULE_PATHS:
                failures.append("%s: require target missing: %s -> %s" % (path, expression, target))
    print("requires checked across %d modules" % len(MODULES))


def check_actions():
    main_path = "ServerScriptService/Main"
    if main_path not in MODULES:
        failures.append("no server entry point in the Rojo tree")
        return
    main_source = open(MODULES[main_path], "r", encoding="utf-8").read()
    actions = set(re.findall(r"^\t([A-Za-z]+) = function\(player", main_source, re.M))
    if not actions:
        failures.append("no actions found in Main")
    client_source = "\n".join(
        open(full, "r", encoding="utf-8").read()
        for path, full in sorted(MODULES.items())
        if path.startswith("StarterPlayer") or path.startswith("ReplicatedStorage/Client")
    )
    client_calls = set(re.findall(r'request\("([A-Za-z]+)"', client_source))
    missing = client_calls - actions
    if missing:
        failures.append("client actions with no server handler: %s" % ", ".join(sorted(missing)))
    unknown = actions - client_calls
    print("remote actions: %d handlers, %d used by client, %d unknown" % (len(actions), len(client_calls), len(missing)))
    # Allow handlers that only the server triggers internally (none expected) but
    # report them for review.
    if unknown:
        print("note: handlers with no direct client call: %s" % ", ".join(sorted(unknown)))
    for action in sorted(actions):
        if action in ("Sync", "Settings"):
            continue
        block = re.search(r"\n\t%s = function\(player, payload\)(.*?)\n\tend," % action, main_source, re.S)
        if not block:
            failures.append("action %s has no body" % action)
        elif "Handle(" not in block.group(1):
            failures.append("action %s does not call a service handler" % action)


def check_services_started():
    main_source = open(MODULES["ServerScriptService/Main"], "r", encoding="utf-8").read()
    aliases = {}
    for name, module in re.findall(r"local (\w+) = require\((?:Services|World)\.(\w+)\)", main_source):
        aliases[module] = name
    for name in sorted(os.listdir(os.path.join(SRC, "ServerScriptService", "Services"))):
        if not name.endswith(".lua"):
            continue
        module = name[:-4]
        source = open(os.path.join(SRC, "ServerScriptService", "Services", name), "r", encoding="utf-8").read()
        if "function %s.Start()" % module not in source:
            continue
        alias = aliases.get(module)
        if not alias or ("%s.Start()" % alias) not in main_source:
            failures.append("service %s has Start() but Main never calls it" % module)
    world_source = None
    for name in ("OutpostBuilder",):
        source = open(os.path.join(SRC, "ServerScriptService", "World", name + ".lua"), "r", encoding="utf-8").read()
        if "function %s.Start()" % name in source and "%s.Start()" % name not in main_source:
            failures.append("world module %s has Start() but Main never calls it" % name)
    print("service Start() calls verified")


def check_stubs():
    stubs = ["PrestigeService", "EventService", "LeaderboardService", "PurchaseService"]
    main_source = open(MODULES["ServerScriptService/Main"], "r", encoding="utf-8").read()
    client_source = "\n".join(
        open(full, "r", encoding="utf-8").read()
        for path, full in sorted(MODULES.items())
        if path.startswith("StarterPlayer") or path.startswith("ReplicatedStorage/Client")
    )
    for stub in stubs:
        if re.search(r"return %s\." % stub, main_source):
            failures.append("stub %s is wired to a remote action" % stub)
        if re.search(r'openPanel\("%s"' % stub, client_source):
            failures.append("stub %s is wired to a UI panel" % stub)
    print("stub services checked: %s" % ", ".join(stubs))


def main():
    check_requires()
    check_actions()
    check_services_started()
    check_stubs()
    if failures:
        for failure in failures:
            print("FAIL: " + failure)
        return 1
    print("WIRING OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
