#!/bin/bash
WALLPAPER_DIR="$HOME/.steam/steam/steamapps/workshop/content/431960"
RANDOM_WALL=$(ls -d $WALLPAPER_DIR/*/ | shuf -n 1)
linux-wallpaperengine --screen-root eDP-1 "$RANDOM_WALL"
