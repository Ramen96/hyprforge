#!/bin/sh
# Network toggle for SwayNC's button grid. Adapts to how you're connected:
#   - on Ethernet: the button turns networking on/off and shows an Ethernet icon
#   - on Wi-Fi:    the button turns the Wi-Fi radio on/off and shows a Wi-Fi icon
#
#   network-toggle.sh          flip it
#   network-toggle.sh status   print true/false (SwayNC's update-command)
#   network-toggle.sh label    set the button's icon in swaync/config.json to match
#                              (run by the theme loader at login and on every reload)

config="$HOME/.config/swaync/config.json"
ICON_ETHERNET='󰈀'
ICON_WIFI=''

mode() {
    # Networking switched off by this button only ever happens in Ethernet mode
    [ "$(nmcli networking)" = "disabled" ] && { echo ethernet; return; }
    nmcli -t -f TYPE,STATE device | grep -q '^ethernet:connected' && { echo ethernet; return; }
    nmcli -t -f TYPE device | grep -q '^wifi$' && { echo wifi; return; }
    echo ethernet
}

is_on() {
    if [ "$(mode)" = "ethernet" ]; then
        [ "$(nmcli networking)" = "enabled" ]
    else
        [ "$(nmcli radio wifi)" = "enabled" ]
    fi
}

set_label() {
    [ -f "$config" ] || return
    if [ "$(mode)" = "ethernet" ]; then icon="$ICON_ETHERNET"; else icon="$ICON_WIFI"; fi
    grep 'network-toggle\.sh' "$config" | grep -qF "\"label\": \"$icon\"" && return
    sed -i --follow-symlinks "/network-toggle\.sh/ s/\"label\": *\"[^\"]*\"/\"label\": \"$icon\"/" "$config"
    pgrep -x swaync >/dev/null && swaync-client -R >/dev/null 2>&1
}

case "$1" in
    status)
        is_on && echo true || echo false
        exit 0
        ;;
    label)
        set_label
        exit 0
        ;;
esac

want="$SWAYNC_TOGGLE_STATE"
if [ -z "$want" ]; then
    is_on && want=false || want=true
fi

if [ "$(mode)" = "ethernet" ]; then
    if [ "$want" = "true" ]; then nmcli networking on; else nmcli networking off; fi
else
    if [ "$want" = "true" ]; then nmcli radio wifi on; else nmcli radio wifi off; fi
fi
set_label
