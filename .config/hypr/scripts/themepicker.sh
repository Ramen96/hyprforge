#!/bin/sh
dir="$HOME/.config/hypr/Themes"
choice=$(ls "$dir"/*.json | xargs -n1 basename | sed 's/\.json$//' | fuzzel --dmenu)
[ -n "$choice" ] || exit 0
echo "$choice" >"$dir/current"
hyprctl reload
