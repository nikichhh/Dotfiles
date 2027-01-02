# MangoWM Dotfiles

My personal CachyOS desktop configuration featuring MangoWM and Dux Modular Shell (DMS).

This setup focuses on productivity, dynamic Material Design theming, keyboard-driven navigation and a clean, modern desktop experience while maintaining a balance between aesthetics and functionality.

## Screenshots

### Desktop

![Desktop](screenshots/desktop.png)

### Window Management

![Window Management](screenshots/windows.png)

### Login Screen

![SilentSDDM](screenshots/login.png)

## Desktop Stack

| Component | Application |
|---|---|
| Distribution | CachyOS |
| Compositor | MangoWM |
| Desktop Shell | Dux Modular Shell (DMS) |
| Terminal | Kitty |
| Shell | Fish |
| Browser | Firefox |
| File Manager | Thunar |
| Code Editor | VSCodium |
| Display Manager | SDDM |
| Login Theme | SilentSDDM |
| Cursor Theme | Bibata Modern Ice |
| Clipboard Manager | Cliphist |
| Screen Recorder | GPU Screen Recorder |
| Screenshot Tool | DMS / Grim / Slurp |
| Hardware Management | Omen Space |
| Alternative Compositor | Hyprland + Caelestia |

## Features

- Dynamic wallpaper-based Material Design colour schemes.
- Customised DMS bar, launcher, control centre and desktop widgets.
- Dwindle layout with cursor-based smart splitting.
- Multiple switchable window layouts.
- 30 workspaces divided into three logical groups.
- Dedicated scratchpads for Spotify, Discord and Todoist.
- General-purpose special workspace.
- Hardware-accelerated screen recording with optional desktop audio.
- Full-screen and region screenshots.
- Clipboard history and emoji picker.
- Automatic English keyboard layout when locking the screen.
- Dynamic Kitty colour scheme and background transparency.
- Bibata Modern Ice cursor theme.
- Desktop system monitoring, weather, media controls and audio visualisation.
- Automatically generated keyboard shortcut cheatsheet.
- Custom SilentSDDM wallpaper and user avatar.
- Functional coexistence with Hyprland and Caelestia.

## Repository Structure

```text
Dotfiles/
├── mango/
│   ├── config.conf
│   ├── keybinds.conf
│   ├── dms/
│   └── scripts/
│       ├── record.sh
│       ├── screenshot.sh
│       └── workspace.py
├── dms/
│   ├── settings.json
│   ├── plugin_settings.json
│   ├── plugins.lock.json
│   └── manual-plugins.txt
├── kitty/
│   └── kitty.conf
├── sddm/
│   ├── 99-silent.conf
│   └── default.conf
├── packages/
│   ├── native.txt
│   ├── aur.txt
│   └── flatpak.txt
├── screenshots/
├── dms-lock-english
├── install.sh
├── .gitignore
└── README.md
```

## Installation

This configuration is intended primarily for CachyOS and other Arch-based Linux distributions.

Review the configuration files and dependencies before installing them on your system.

### 1. Clone the Repository

```bash
git clone https://github.com/nikichhh/Dotfiles.git
cd Dotfiles
```

### 2. Install Dependencies

The `packages/` directory contains inventories of the packages installed on my system.

| File | Description |
|---|---|
| `native.txt` | Explicitly installed native repository packages |
| `aur.txt` | Explicitly installed foreign packages, including AUR packages |
| `flatpak.txt` | Installed Flatpak applications |

These files are provided as a reference. They include personal applications and development tools that are not necessarily required by the desktop configuration.

Install the relevant dependencies using Pacman and your preferred AUR helper.

The emoji picker also requires the Caelestia CLI and its relevant dependencies.

### 3. Install the Configuration

```bash
chmod +x install.sh
./install.sh
```

The installation script:

- Backs up existing user configurations.
- Installs MangoWM configuration files and custom scripts.
- Restores DMS settings and plugin metadata.
- Installs the Keybinding Cheat Sheet plugin.
- Installs the Kitty configuration.
- Installs the lock screen keyboard layout helper.

Existing configurations are backed up under:

```text
~/Backups/dotfiles-YYYY-MM-DD_HH-MM-SS/
```

The installer does not automatically install system packages or modify system-wide SDDM settings.

### 4. Configure DMS

Restore the registry-managed plugins through the DMS plugin manager using the repository information provided in `dms/plugins.lock.json`.

Select your preferred wallpaper and enable dynamic wallpaper-based colours.

Enable Kitty theme generation in DMS to generate the theme files required by the Kitty configuration:

```text
~/.config/kitty/dank-theme.conf
~/.config/kitty/dank-tabs.conf
```

Select `Bibata-Modern-Ice` as the cursor theme with a cursor size of `24`.

### 5. Configure SilentSDDM

Install the SilentSDDM theme:

```bash
yay -S sddm-silent-theme
```

Install the provided SDDM configuration:

```bash
sudo mkdir -p /etc/sddm.conf.d
sudo cp sddm/99-silent.conf /etc/sddm.conf.d/
```

Review the provided `sddm/default.conf` before applying it to the installed theme.

The customised preset references a personal wallpaper that is not included in this repository. Supply your own wallpaper and update the corresponding background settings before applying the preset.

Preview the theme before logging out or rebooting:

```bash
cd /usr/share/sddm/themes/silent
./test.sh --debug
```

The personal wallpaper and profile picture are not distributed with these dotfiles.

## Keybindings

`Super` refers to the Windows key.

The complete keyboard configuration can be found in [`mango/keybinds.conf`](mango/keybinds.conf).

### Applications

| Shortcut | Action |
|---|---|
| `Super + T` | Open Kitty |
| `Super + W` | Open Firefox |
| `Super + E` | Open Thunar |
| `Super + C` | Open VSCodium |
| `Super` | Application launcher |
| `Super + V` | Clipboard history |
| `Super + .` | Emoji picker |
| `Ctrl + Alt + V` | Audio settings |
| `Ctrl + Shift + Esc` | Process manager |

### Window Management

| Shortcut | Action |
|---|---|
| `Super + Q` | Close focused window |
| `Super + F` | Toggle fullscreen |
| `Super + Alt + F` | Toggle maximised window |
| `Super + Alt + Space` | Toggle floating |
| `Super + P` | Toggle global window |
| `Super + Arrow Keys` | Change window focus |
| `Super + Shift + Arrow Keys` | Move window |
| `Super + Alt + Arrow Keys` | Resize window |
| `Super + Left Mouse Button` | Drag window |
| `Super + Right Mouse Button` | Resize window |
| `Super + Tab` | Cycle window layouts |
| `Alt + Tab` | Cycle windows |
| `Alt + Shift + Tab` | Cycle windows backwards |

### Workspaces

| Shortcut | Action |
|---|---|
| `Super + 1–9, 0` | Switch workspace within current group |
| `Super + Alt + 1–9, 0` | Move window within current group |
| `Ctrl + Super + 1–3` | Switch workspace group |
| `Ctrl + Super + Alt + 1–3` | Move window to another group |
| `Ctrl + Super + Scroll` | Cycle workspace groups |
| `Super + Scroll` | Cycle workspaces |
| `Super + Page Up / Down` | Navigate workspaces |
| `Super + S` | Toggle special workspace |
| `Super + Alt + S` | Move window to special workspace |

The 30 workspaces are organised into three logical groups:

| Group | Workspaces | Shortcut |
|---|---|---|
| Group 1 | 1–10 | `Ctrl + Super + 1` |
| Group 2 | 11–20 | `Ctrl + Super + 2` |
| Group 3 | 21–30 | `Ctrl + Super + 3` |

Switching groups preserves the relative workspace position within the group.

The workspace grouping functionality is implemented through a custom Python script using MangoWM's IPC interface.

### Scratchpads

| Shortcut | Application |
|---|---|
| `Super + M` | Spotify |
| `Super + D` | Discord |
| `Super + R` | Todoist |

### Screenshots and Recording

| Shortcut | Action |
|---|---|
| `Print` | Full-screen screenshot |
| `Super + Shift + S` | Region screenshot |
| `Super + Shift + Alt + S` | Quick region screenshot |
| `Ctrl + Alt + R` | Screen recording without audio |
| `Super + Alt + R` | Screen recording with desktop audio |

Press the recording shortcut again to stop and save the current recording.

Recordings are saved in the `Recordings/` subdirectory of
the user's configured XDG Videos directory.

The default fallback location is `~/Videos/Recordings/`.

The active monitor is detected automatically.

See the [screen recording documentation](docs/recording.md)
for dependencies, recording modes and troubleshooting.

### Media Controls

| Shortcut | Action |
|---|---|
| `Ctrl + Super + Space` | Play / Pause |
| `Ctrl + Super + =` | Next track |
| `Ctrl + Super + -` | Previous track |
| `Ctrl + Super + Backspace` | Stop playback |
| `Super + Shift + M` | Toggle mute |

Dedicated hardware media, volume and brightness keys are also supported.

### System Controls

| Shortcut | Action |
|---|---|
| `Super + L` | Lock screen |
| `Super + Shift + L` | Suspend then hibernate |
| `Super + N` | Notifications |
| `Ctrl + Alt + C` | Clear notifications |
| `Super + K` | Control centre |
| `Ctrl + Alt + Delete` | Power menu |
| `Super + Shift + C` | Colour picker |
| `Super + Shift + R` | Reload MangoWM configuration |

## Window Layouts

The default layout is Dwindle with smart splitting enabled.

Available layouts include:

- Dwindle
- Tile
- Grid
- Center Tile
- Scroller
- Monocle

Use `Super + Tab` to cycle between layouts.

Smart splitting allows new windows to be placed according to the cursor's position within the focused window.

## Desktop Widgets

The desktop features a combination of built-in DMS widgets and external plugins.

### Built-in Widgets

- Desktop clock
- System monitor
- CPU and GPU information
- Memory usage
- Network activity
- Disk activity

### External Plugins

| Plugin | Repository |
|---|---|
| Cava Visualizer | [ernestowgg/cava-visualizer](https://github.com/ernestowgg/cava-visualizer) |
| Desktop Weather | [duxlabs-dev/dux-plugins](https://github.com/duxlabs-dev/dux-plugins) |
| Media Player | [bernardopg/mediaPlayer](https://github.com/bernardopg/mediaPlayer) |
| Keybinding Cheat Sheet | [stvnwrgs/dms-keybindings-cheat-sheet](https://github.com/stvnwrgs/dms-keybindings-cheat-sheet) |

Plugin versions and repository information are recorded in the `dms/` directory.

## Custom Scripts

### Workspace Groups

`mango/scripts/workspace.py`

Extends workspace navigation by organising 30 MangoWM workspaces into three logical groups.

### Screen Recording

`mango/scripts/record.sh`

Provides GPU-accelerated screen recording with optional desktop audio, automatic filenames and desktop notifications.

### Screenshot Helper

`mango/scripts/screenshot.sh`

Provides additional screenshot functionality using Wayland-compatible capture utilities.

### Lock Screen Keyboard Layout

`dms-lock-english`

Automatically switches the keyboard layout to English before locking the screen, preventing accidental password entry using another keyboard layout.

## Compatibility and Testing

This setup has been tested on CachyOS running on an HP Omen laptop with Intel and NVIDIA graphics.

The following functionality has been verified:

- MangoWM and DMS
- Hyprland and Caelestia session switching
- SilentSDDM login and logout
- Suspend and resume
- Hibernation and resume
- Laptop lid behaviour
- Wi-Fi and Bluetooth
- Audio playback
- Wayland screen sharing
- GPU-accelerated screen recording
- Workspace groups
- Application scratchpads
- Dynamic terminal colours
- Graphical authentication prompts
- Flatpak applications

MangoWM and Hyprland use separate desktop shell configurations and compositor-specific portal backends.

Hardware-specific settings, monitor names, keyboard layouts and package availability may require adjustments on other systems.

The desktop configuration has been tested in daily use. The installation script has not yet been tested on a clean installation.

## Installation Profiles

The project includes a reusable profile system for managing
desktop preferences.

Profile integration with the main installer is currently
in development.

See the [profile documentation](docs/profiles.md) for
usage, customization and testing instructions.

## Credits

Thanks to the developers and contributors behind the projects that make this setup possible:

- [CachyOS](https://cachyos.org/)
- [MangoWM](https://github.com/mangowm/mango)
- [Dux Modular Shell](https://github.com/duxlabs-dev/dux-shell)
- [Hyprland](https://github.com/hyprwm/Hyprland)
- [Caelestia](https://github.com/caelestia-dots/caelestia)
- [Kitty](https://github.com/kovidgoyal/kitty)
- [SilentSDDM](https://github.com/uiriansan/SilentSDDM)
- [Bibata Cursor](https://github.com/ful1e5/Bibata_Cursor)
- [GPU Screen Recorder](https://git.dec05eba.com/gpu-screen-recorder/)
- [Cliphist](https://github.com/sentriz/cliphist)

All credit for the respective applications, themes and plugins belongs to their original developers.