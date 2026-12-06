
#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
BACKUP="$HOME/Backups/dotfiles-$(date +'%Y-%m-%d_%H-%M-%S')"

# =====================================
# Backup existing configurations
# =====================================

mkdir -p "$BACKUP"

for dir in mango dms kitty; do
    if [[ -d "$CONFIG/$dir" ]]; then
        cp -a "$CONFIG/$dir" "$BACKUP/$dir"
    fi
done

if [[ -f "$HOME/.local/bin/dms-lock-english" ]]; then
    cp -a "$HOME/.local/bin/dms-lock-english" "$BACKUP/"
fi

echo "Existing configurations backed up to:"
echo "$BACKUP"

# =====================================
# MangoWM
# =====================================

mkdir -p "$CONFIG/mango"

cp -a "$ROOT/mango/." "$CONFIG/mango/"

chmod +x "$CONFIG/mango/scripts/"*.sh
chmod +x "$CONFIG/mango/scripts/"*.py

# =====================================
# DMS
# =====================================

mkdir -p "$CONFIG/dms/plugins"

cp "$ROOT/dms/settings.json" "$CONFIG/dms/"
cp "$ROOT/dms/plugin_settings.json" "$CONFIG/dms/"
cp "$ROOT/dms/plugins.lock.json" "$CONFIG/dms/"

# =====================================
# Keybinding Cheat Sheet
# =====================================

PLUGIN="$CONFIG/dms/plugins/KeybindingCheatSheet"

if [[ ! -e "$PLUGIN" ]]; then
    git clone \
        https://github.com/stvnwrgs/dms-keybindings-cheat-sheet.git \
        "$PLUGIN"

    git -C "$PLUGIN" checkout \
        65ce39ae417e3a08374d028b08fc18bdcb0ba046
else
    echo "Keybinding Cheat Sheet already exists; skipping."
fi

# =====================================
# Kitty
# =====================================

mkdir -p "$CONFIG/kitty"

cp "$ROOT/kitty/kitty.conf" "$CONFIG/kitty/"

# =====================================
# Lock screen helper
# =====================================

mkdir -p "$HOME/.local/bin"

install -m 755 \
    "$ROOT/dms-lock-english" \
    "$HOME/.local/bin/dms-lock-english"

# =====================================
# Finish
# =====================================

echo
echo "User configuration installed successfully."
echo "Backup: $BACKUP"
echo
echo "Remaining manual steps:"
echo "1. Install required system packages."
echo "2. Restore DMS registry plugins."
echo "3. Enable Kitty theme generation in DMS."
echo "4. Configure wallpaper and desktop widgets."
echo "5. Configure SilentSDDM separately."
