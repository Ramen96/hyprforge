#!/bin/sh
# Wi-Fi radio toggle for SwayNC (NetworkManager).
#   wifi-toggle.sh          flip it
#   wifi-toggle.sh status   print true/false

enabled() { [ "$(nmcli radio wifi)" = "enabled" ]; }

if [ "$1" = "status" ]; then
    enabled && echo true || echo false
    exit 0
fi

want="$SWAYNC_TOGGLE_STATE"
if [ -z "$want" ]; then
    enabled && want=false || want=true
fi

if [ "$want" = "true" ]; then
    nmcli radio wifi on
else
    nmcli radio wifi off
fi
