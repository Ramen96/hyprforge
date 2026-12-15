#!/bin/sh
# Do not disturb toggle for SwayNC's button grid.
#   dnd-toggle.sh status   print true/false

if [ "$1" = "status" ]; then
    swaync-client -D
    exit 0
fi

case "$SWAYNC_TOGGLE_STATE" in
    true)  swaync-client -dn >/dev/null ;;
    false) swaync-client -df >/dev/null ;;
    *)     swaync-client -d  >/dev/null ;;
esac
