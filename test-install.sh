#!/usr/bin/env bash
# Run on an Omarchy host. No network or running compositor required.
set -euo pipefail
cd -- "$(dirname -- "$0")"
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
export HOME="$scratch/home" XDG_CONFIG_HOME="$scratch/home/.config"
unset HYPRLAND_INSTANCE_SIGNATURE WAYLAND_DISPLAY DISPLAY
cfg="$XDG_CONFIG_HOME/omarchy"
mkdir -p "$cfg" "$XDG_CONFIG_HOME/hypr"
printf '%s\n' '-- existing config' > "$XDG_CONFIG_HOME/hypr/hyprland.lua"
printf '%s\n' '{"version":1,"idle":{"lock":987},"plugins":[{"id":"example.lock"}],"disabledPlugins":["omarchy.lock"]}' > "$cfg/shell.json"
printf '%s\n' '[font]' 'base-size = 16' '[glass]' 'unrelated = true' > "$cfg/shell.toml"
cp -r "$XDG_CONFIG_HOME" "$scratch/original"
./install.sh --dry-run
diff -r "$scratch/original" "$XDG_CONFIG_HOME"
./install.sh --core
backup=("$HOME"/.local/state/QS-Dotfiles/*/restore.py)
python3 -I - <<'PY'
from pathlib import Path
import json, tomllib
cfg = Path.home()/".config/omarchy"
d = json.loads((cfg/"shell.json").read_text())
t = tomllib.loads((cfg/"shell.toml").read_text())
assert d["idle"]["lock"] == 987 and "omarchy.lock" in d["disabledPlugins"]
assert {"id":"example.lock"} in d["plugins"] and {"id":"yashio.sumi"} in d["plugins"]
assert t["font"]["base-size"] == 16 and t["glass"]["unrelated"]
for group in d["bar"]["layout"].values():
    for item in group:
        if "source" in item:
            assert Path(item["source"]).expanduser().is_file()
        elif not item["id"].startswith("omarchy."):
            assert (cfg/"plugins"/item["id"]/"manifest.json").exists()
for manifest in (cfg/"plugins").glob("*/manifest.json"):
    for file in json.loads(manifest.read_text())["entryPoints"].values():
        assert (manifest.parent/file).is_file()
PY
cp -r "$XDG_CONFIG_HOME" "$scratch/installed"
./install.sh --core
diff -r "$scratch/installed" "$XDG_CONFIG_HOME"
python3 -I "${backup[0]}"
for file in omarchy/shell.json omarchy/shell.toml hypr/hyprland.lua; do
    cmp "$scratch/original/$file" "$XDG_CONFIG_HOME/$file"
done
test ! -e "$cfg/plugins/yashio.menu"
test ! -e "$cfg/bar/modules/navbar"
# Simulate a rejected compositor configuration and check automatic rollback.
mkdir "$scratch/bin"
printf '%s\n' '#!/bin/sh' 'exit 3' > "$scratch/bin/Hyprland"
chmod +x "$scratch/bin/Hyprland"
if PATH="$scratch/bin:$PATH" ./install.sh --core; then exit 1; fi
cmp "$scratch/original/omarchy/shell.json" "$cfg/shell.json"
cmp "$scratch/original/hypr/hyprland.lua" "$XDG_CONFIG_HOME/hypr/hyprland.lua"
test ! -e "$cfg/plugins/yashio.menu"
echo "Installer checks passed"
