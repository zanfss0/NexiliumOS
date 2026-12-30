#!/usr/bin/env bash
# Quick checks that don't build the ISO. Requires shellcheck and python3-yaml.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

shellcheck -x scripts/*.sh config/rootfs/usr/local/bin/* config/rootfs/usr/local/lib/nexiliumos/*

python3 - << 'PY'
import pathlib, sys, yaml

cala = pathlib.Path("config/calamares")
errors = []
docs = {}
for f in [*cala.rglob("*.conf"), *cala.rglob("*.desc")]:
    try:
        docs[f] = yaml.safe_load(f.read_text())
    except yaml.YAMLError as e:
        errors.append(f"{f}: invalid YAML: {e}")

# Without these files Calamares opens, but the installation fails or comes out wrong.
NEED = {"unpackfs", "packages", "users", "partition", "mount", "fstab", "bootloader",
        "grubcfg", "displaymanager", "removeuser", "welcome", "machineid"}
for mode in ("offline", "online"):
    f = cala / f"settings-{mode}.conf"
    s = docs.get(f) or {}
    inst = {f"{i['module']}@{i['id']}": i["config"] for i in s.get("instances", [])}
    steps = [m for phase in s.get("sequence", []) for ms in phase.values() for m in ms]
    for m in steps:
        conf = inst.get(m) or f"{m}.conf"
        if (m in inst or m in NEED) and not (cala / "modules" / conf).is_file():
            errors.append(f"{f}: missing modules/{conf} (module {m})")
        if "@" in m and m not in inst:
            errors.append(f"{f}: instance {m} not declared")
    ex = next((p["exec"] for p in s.get("sequence", []) if "exec" in p), [])
    for step in ("removeuser", "shellprocess@livecleanup"):
        if step not in ex or ex.index(step) > ex.index("users"):
            errors.append(f"{f}: {step} must run before users")

# Every option offered needs a matching command in contextualprocess.
for chooser, name in (("desktop", "desktop"), ("desktop-offline", "desktop"), ("kernel", "kernel")):
    offered = docs[cala / f"modules/packagechooser-{chooser}.conf"]["items"]
    handled = docs[cala / f"modules/contextualprocess-{name}.conf"][f"packagechooser_{name}"]
    for item in offered:
        if item["id"] not in handled:
            errors.append(f"packagechooser-{chooser}: '{item['id']}' not handled in contextualprocess-{name}.conf")

print("\n".join(errors) or "Calamares configs: OK")
sys.exit(bool(errors))
PY
