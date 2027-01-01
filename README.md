# QS-Dotfiles

A slim, frosted Quickshell bar and a borderless app launcher for **Omarchy 4 on Hyprland**. The clock stays centered when the tray expands. The launcher dims the desktop, while Wi-Fi, sound, calendar and notification panels blur only their own surfaces.

## Install

Run these commands from your normal desktop account. Use **no sudo**.

```bash
git clone https://github.com/Just-Utkarsh/QS-Dotfiles.git
cd QS-Dotfiles
./install.sh
```

For a ZIP download, extract it, open a terminal in the extracted folder and run `bash install.sh`. Omarchy watches the configuration. If the new layout does not appear, run `omarchy restart shell` from an unlocked session.

| Command | What it does |
| --- | --- |
| `./install.sh --dry-run` | Checks the host and lists the paths it would add or replace. No downloads or configuration changes. |
| `./install.sh` | Installs the complete layout and fetches seven pinned GitHub plugins. |
| `./install.sh --core` | Installs the bar, launcher, clock, weather, Wi-Fi and audio panels offline. Skips the third-party plugins. |
| `./install.sh --no-blur` | Leaves Hyprland configuration alone. Can be combined with either install mode. |

### Compatibility

Built against Omarchy 4.0.6, Hyprland 0.56.2 with Lua configuration, and Quickshell 0.3.2. You need Git, Python 3.11+, and the Quickshell-based Omarchy shell. The modules import Omarchy's `qs.Ui` and `qs.Commons` and use Omarchy's commands. They won't run as a standalone `qs -p` configuration or on an older Waybar installation. The installer checks for the host components before writing.

The bar follows Omarchy's configured font and scale. Use a font setup with Nerd Font icons and CJK fallback for 一 二 三 四 五, or set `kanji = false` in the glass settings.

## Controls

- **Search** opens apps. Right-click it for the root menu. The existing Omarchy shortcuts stay intact.
- **Hover the chevron** to reach tray apps, Easy Capture, OmaThock, Dropdeck, Webcam and Updates. The drawer stays open during a recording. Remmina appears if installed.
- **Click the clock** for the calendar. The network and audio icons open their respective panels.
- **Hover media** to reveal playback details when a player is active. Install `cava` for the spectrum.

## What changes

The installer replaces the bar layout, activates the custom menu and palette, and merges theme keys into `~/.config/omarchy/shell.toml`. It installs the navbar directory and the included `yashio.*` plugin directories under `~/.config/omarchy`. It appends [three layer rules](config/blur.lua) to `~/.config/hypr/hyprland.lua` once. Compositor blur must be enabled for frost to show.

Your existing font, wallpaper, keybindings, lock screen and idle configuration stay in place. The repository contains no personal weather location, network profiles, notification history or saved credentials. The weather widget can contact external weather services using your configured or IP-based location.

### Customize

Edit the existing sections of `~/.config/omarchy/shell.toml`. Changes reload automatically.

```toml
[glass]
motion = true
kanji = true
spectrum = "hover"
title-width = 112
launcher-dim = 0.45
launcher-glow = 0.34
launcher-muted = 0.45

[popups]
background = "#000000"
background-alpha = 0.55
```

The bar and popups share `background-alpha`. Leave the separate `glass.opacity` at zero to keep the outer corners transparent.

## Backup and rollback

Each installation prints its own rollback command. Backups are stored locally in `~/.local/state/QS-Dotfiles/`. To restore, use the command printed by the installer, substituting the actual backup directory here.

```bash
python3 -I "$HOME/.local/state/QS-Dotfiles/<backup-directory>/restore.py"
```

Restoring takes another snapshot first. It replaces the saved paths, including any later edits there. Failed writes or a failed Hyprland config check trigger automatic rollback. To update, run `git pull --ff-only` and rerun the installer. This reapplies the distributed layout and style keys.

## Plugins and dependencies

The full installer checks out the revisions in [plugins.lock.json](plugins.lock.json) and adds the themed QML from [overlays](overlays). Review these plugins before enabling them because they run as your desktop user. If a plugin is already installed at a different revision, the installer stops before changing the desktop. Use `--core` to skip these integrations.

| Upstream | Integration |
| --- | --- |
| [Media](https://github.com/joseluiss2003/joseluis.media) | MPRIS playback and optional Cava spectrum |
| [Easy Capture](https://github.com/chyld/omarchy-easy-capture) | Screenshot and recording tools including grim, slurp and gpu-screen-recorder |
| [OmaThock](https://github.com/TerrifiedBug/omathock) | Optional keyboard sounds. The Hyprland key-event hook is disabled by default. |
| [Dropdeck](https://github.com/Bert0424/omarchy-dropdeck) | PipeWire soundboard |
| [Webcam](https://github.com/kristoferlund/omarchy-webcam) | Camera controls |
| [Notification Center](https://github.com/Loafer19/omarchy-yet-another-notification-center) | Notification history and controls |
| [Speaker Calibrator](https://github.com/thefreshoffice/omarchy-speaker-calibrator) | PipeWire calibration. Measurement needs NumPy and SciPy. |

The script does not install system packages. Each overlay includes the upstream license. The shell modules adapt [Omarchy](https://github.com/basecamp/omarchy) under its [MIT license](LICENSE.omarchy).

## Test

Run `./test-install.sh` on an Omarchy host to check a dry run, core installation, repeat installation, settings preservation, rollback and simulated failure recovery in a temporary home.
