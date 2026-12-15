#!/bin/sh
# Game mode toggle for SwayNC. Game mode itself lives in Game_mode/settings.lua.
#   gamemode-toggle.sh          flip it
#   gamemode-toggle.sh status   print true/false

state_file="${XDG_RUNTIME_DIR:-/tmp}/hyprforge-gamemode"

if [ "$1" = "status" ]; then
    [ "$(cat "$state_file" 2>/dev/null)" = "true" ] && echo true || echo false
    exit 0
fi

case "$SWAYNC_TOGGLE_STATE" in
    true)  hyprctl dispatch 'HyprforgeGameMode(true)'  >/dev/null ;;
    false) hyprctl dispatch 'HyprforgeGameMode(false)' >/dev/null ;;
    *)     hyprctl dispatch 'HyprforgeGameMode()'      >/dev/null ;;
esac
