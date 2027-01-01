"""Install the Omarchy user configuration and keep reversible snapshots."""
import argparse
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import time
import tomllib

ROOT = Path(__file__).resolve().parent
CONFIG = Path.home() / ".config"
OM = CONFIG / "omarchy"
HYPR = CONFIG / "hypr/hyprland.lua"
HOST = Path(os.environ.get("OMARCHY_PATH") or "/usr/share/omarchy")
DATA = ROOT / "config"
STATE = Path.home() / ".local/state/QS-Dotfiles"


def read_json(path):
    return json.loads(path.read_text())


def encoded(obj):
    return json.dumps(obj, ensure_ascii=False, indent=2) + "\n"


def require(condition, message):
    if not condition:
        raise ValueError(message)


def merge_style(existing, style):
    """Preserve other sections, comments and keys in Omarchy's flat TOML."""
    current = tomllib.loads(existing)
    wanted = tomllib.loads(style)
    result = existing.splitlines()
    for section, values in wanted.items():
        if section not in current:
            result.extend(["", f"[{section}]"])
        header = re.compile(r"^\s*\[" + re.escape(section) + r"\]\s*(#.*)?$")
        start = next((i + 1 for i, line in enumerate(result) if header.match(line)), None)
        require(start is not None, f"Unsupported TOML header [{section}]")
        end = next((i for i in range(start, len(result))
                    if result[i].lstrip().startswith("[")), len(result))
        for name, value in values.items():
            key = re.compile(r"^\s*" + re.escape(name) + r"\s*=")
            line = f"{name} = {json.dumps(value)}"
            for i in range(start, end):
                if key.match(result[i]):
                    if current.get(section, {}).get(name) != value:
                        result[i] = line
                    break
            else:
                result.insert(end, line)
                end += 1
    merged = "\n".join(result).strip() + "\n"
    expected = dict(current)
    for section, values in wanted.items():
        expected[section] = {**current.get(section, {}), **values}
    require(tomllib.loads(merged) == expected, "Could not preserve the existing shell.toml")
    return merged


def layout(pins, core):
    path = OM / "shell.json"
    settings = read_json(path if path.exists() else HOST / "config/omarchy/shell.json")
    require(settings.get("version", 1) == 1, "Unsupported Omarchy shell.json version")
    bar = read_json(DATA / "bar.json")
    skip = set(pins) if core else set()
    if not shutil.which("remmina"):
        skip.add("yashio.remmina")
    for side, entries in bar["layout"].items():
        bar["layout"][side] = [e for e in entries if e["id"] not in skip]
    settings["bar"] = {**settings.get("bar", {}), **bar}
    plugins = settings.setdefault("plugins", [])
    if not any((p if isinstance(p, str) else p["id"]) == "yashio.sumi" for p in plugins):
        plugins.append({"id": "yashio.sumi"})
    disabled = settings.setdefault("disabledPlugins", [])
    active = {e["id"] for group in bar["layout"].values() for e in group}
    active.add("yashio.sumi")
    disabled[:] = [p for p in disabled if p not in active]
    for key, plugin in [("disabledPlugins", "omarchy.menu"), ("cloneSourceRestores", "yashio.menu")]:
        if plugin not in settings.setdefault(key, []):
            settings[key].append(plugin)
    return encoded(settings)


def git(folder, *args):
    return subprocess.check_output(["git", "-C", folder, *args], text=True,
                                   env={**os.environ, "GIT_TERMINAL_PROMPT": "0"}).strip()


def prepare_plugin(name, pin, staging):
    require(re.fullmatch(r"https://github.com/[\w.-]+/[\w.-]+\.git", pin["url"])
            and re.fullmatch(r"[0-9a-f]{40}", pin["revision"]), f"Invalid pin for {name}")
    dest = staging / name
    dest.mkdir()
    print(f"Fetching {name} @ {pin['revision'][:10]}", flush=True)
    git(dest, "init", "-q")
    git(dest, "remote", "add", "origin", pin["url"])
    git(dest, "fetch", "--quiet", "--depth=1", "origin", pin["revision"])
    git(dest, "checkout", "--quiet", "--detach", "FETCH_HEAD")
    require(git(dest, "rev-parse", "HEAD") == pin["revision"], f"Wrong revision for {name}")
    require(read_json(dest / "manifest.json")["id"] == name, f"Wrong plugin ID for {name}")
    shutil.copytree(ROOT / "overlays" / name, dest, dirs_exist_ok=True)
    return dest


def check_target(path):
    require(path.is_relative_to(CONFIG) and ".." not in path.parts and path != CONFIG,
            f"Unsafe target {path}")
    for part in [path, *path.parents]:
        if part == CONFIG:
            break
        require(not part.is_symlink(), f"Symlink detected at {part}. Install in a regular config tree.")


def plan(args, staging):
    for file in ["shell/shell.qml", "shell/Ui/BarWidget.qml", "shell/Ui/KeyboardPanel.qml",
                 "shell/services/AppLibrary.qml", "shell/plugins/bar/widgets/Tray.qml"]:
        require((HOST / file).is_file(), f"Omarchy 4 Quickshell component missing: {HOST / file}")
    for tool in ("qs", "omarchy-menu", "omarchy-shell", "git"):
        require(shutil.which(tool), f"Missing {tool}. Run this from an Omarchy 4 session.")
    pins = read_json(ROOT / "plugins.lock.json")
    changes = {}
    for folder in (DATA / "bar/modules/navbar", *sorted((DATA / "plugins").iterdir())):
        changes[OM / folder.relative_to(DATA)] = folder
    if not args.core:
        for name, pin in pins.items():
            target = OM / "plugins" / name
            check_target(target)
            if target.exists():
                require((target / ".git").is_dir() and git(target, "rev-parse", "HEAD") == pin["revision"],
                        f"Different version of {name} installed. Use --core or move it aside first.")
                overlay = ROOT / "overlays" / name
                for source in overlay.rglob("*"):
                    if source.is_file():
                        changes[target / source.relative_to(overlay)] = source
            else:
                changes[target] = None if args.dry_run else prepare_plugin(name, pin, staging)
    style = OM / "shell.toml"
    changes[style] = merge_style(style.read_text() if style.exists() else "", (DATA / "shell.toml").read_text())
    if not args.no_blur:
        require(HYPR.is_file(), "No Hyprland Lua config. Use --no-blur to leave compositor settings alone.")
        original = HYPR.read_text()
        marker = "-- QS-Dotfiles layer rules"
        if marker not in original:
            changes[HYPR] = original.rstrip() + "\n\n" + marker + "\n" + (DATA / "blur.lua").read_text()
    changes[OM / "shell.json"] = layout(pins, args.core)
    for target, source in changes.items():
        check_target(target)
        if target.exists() and source is not None:
            directory = isinstance(source, Path) and source.is_dir()
            require(target.is_dir() == directory, f"Unexpected target type: {target}")
    return changes


def copy_entry(src, dst):
    if src.is_dir():
        shutil.copytree(src, dst, symlinks=True)
    else:
        shutil.copy2(src, dst)


def replace(target, source):
    """Stage beside the target and retain the old directory until the swap succeeds."""
    target.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=target.parent, prefix=".qs-") as tmp:
        new = Path(tmp) / "new"
        old = Path(tmp) / "old"
        if isinstance(source, str):
            new.write_text(source)
            if target.exists():
                shutil.copymode(target, new)
        elif source is not None:
            copy_entry(source, new)
        if target.exists() and (target.is_dir() or source is None):
            target.rename(old)
        try:
            if source is not None:
                new.replace(target)
        except BaseException:
            if old.exists():
                old.rename(target)
            raise


def snapshot(paths):
    STATE.mkdir(parents=True, exist_ok=True)
    folder = Path(tempfile.mkdtemp(prefix=time.strftime("%Y%m%d-%H%M%S-"), dir=STATE))
    records = []
    for i, target in enumerate(paths):
        check_target(target)
        exists = target.exists()
        if exists:
            copy_entry(target, folder / str(i))
        records.append([str(target.relative_to(CONFIG)), exists])
    (folder / "paths.json").write_text(encoded(records))
    shutil.copy2(__file__, folder / "restore.py")
    return folder


def restore(folder, safety_copy=True):
    records = read_json(folder / "paths.json")
    targets = {}
    for i, (name, existed) in enumerate(records):
        path = CONFIG / name
        check_target(path)
        if existed:
            require((folder / str(i)).exists(), f"Incomplete backup: {folder}")
        targets[path] = folder / str(i) if existed else None
    if safety_copy:
        print("Pre-restore backup:", snapshot(targets))
    for path, source in targets.items():
        replace(path, source)
    print("Restored", folder)


def main():
    os.umask(0o077)
    require(os.geteuid() != 0, "Run as your desktop user, without sudo.")
    if Path(__file__).name == "restore.py":
        restore(ROOT)
    else:
        parser = argparse.ArgumentParser(description=__doc__)
        parser.add_argument("--dry-run", action="store_true", help="Check compatibility and list paths without downloading or applying")
        parser.add_argument("--core", action="store_true", help="Skip all third-party extensions and network downloads")
        parser.add_argument("--no-blur", action="store_true", help="Skip Hyprland configuration")
        args = parser.parse_args()
        with tempfile.TemporaryDirectory(prefix="qs-dotfiles-") as tmp:
            changes = plan(args, Path(tmp))
            for path in changes:
                print("Replace" if path.exists() else "Add", path)
            if args.dry_run:
                return
            backup = snapshot(changes)
            print(f'Rollback: python3 -I "{backup}/restore.py"', flush=True)
            try:
                for target, source in changes.items():
                    replace(target, source)
                if HYPR in changes and shutil.which("Hyprland"):
                    subprocess.run(["Hyprland", "--verify-config"], check=True)
            except BaseException:
                restore(backup, safety_copy=False)
                raise
    print("Done. Omarchy watches these files. If necessary, run omarchy restart shell.")


if __name__ == "__main__":
    try:
        main()
    except (ValueError, OSError, subprocess.CalledProcessError) as error:
        sys.exit(f"QS-Dotfiles: {error}")
