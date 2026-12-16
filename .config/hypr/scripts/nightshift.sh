#!/bin/sh
# Night shift (warm screen) with hyprsunset, switching itself at sunset and sunrise.
#   nightshift.sh          toggle by hand (lasts until the next sunrise or sunset)
#   nightshift.sh status   print true/false (SwayNC's toggle button)
#   nightshift.sh auto     background loop started from autostart
# SwayNC passes the wanted state in $SWAYNC_TOGGLE_STATE.
#
# Sun times come from the weather cache (weather.sh), so they match your location.
# Without weather data it falls back to FALLBACK_ON / FALLBACK_OFF.

TEMP=4000            # lower = warmer (try 3500 for very warm, 5000 for subtle)
AUTO=1               # 0 = never switch automatically, the button only
FALLBACK_ON="19:00"
FALLBACK_OFF="07:00"

scripts="$HOME/.config/hypr/scripts"
cache="$HOME/.cache/hyprforge/weather.json"
override="$HOME/.cache/hyprforge/nightshift-override"   # "<on|off> <until epoch>"
mkdir -p "$HOME/.cache/hyprforge"

running() { pgrep -x hyprsunset > /dev/null; }
turn_on()  { running || (hyprsunset -t "$TEMP" > /dev/null 2>&1 &); }
turn_off() { pkill -x hyprsunset; }

# Sets $rise and $sunset (epoch seconds, today)
sun_times() {
    rise=""; sunset=""
    if [ -f "$cache" ]; then
        rise=$(date -d "$(jq -r '.weather[0].astronomy[0].sunrise' "$cache")" +%s 2>/dev/null)
        sunset=$(date -d "$(jq -r '.weather[0].astronomy[0].sunset' "$cache")" +%s 2>/dev/null)
    fi
    [ -n "$rise" ] || rise=$(date -d "$FALLBACK_OFF" +%s)
    [ -n "$sunset" ] || sunset=$(date -d "$FALLBACK_ON" +%s)
}

# true if it's night now
is_night() {
    sun_times
    now=$(date +%s)
    [ "$now" -ge "$sunset" ] || [ "$now" -lt "$rise" ]
}

# epoch of the next sunrise or sunset
next_change() {
    sun_times
    now=$(date +%s)
    if [ "$now" -lt "$rise" ]; then echo "$rise"
    elif [ "$now" -lt "$sunset" ]; then echo "$sunset"
    else echo $(( rise + 86400 )); fi
}

case "$1" in
    status)
        running && echo true || echo false
        exit 0
        ;;
    auto)
        [ "$AUTO" = 1 ] || exit 0
        # Only one loop at a time (autostart and a manual run can't double up)
        exec 9> "$HOME/.cache/hyprforge/nightshift.lock"
        flock -n 9 || exit 0
        while :; do
            # Keep sun times fresh (weather.sh only refetches when its cache is old)
            "$scripts/weather.sh" refresh > /dev/null 2>&1
            want=""
            if [ -f "$override" ]; then
                read -r o_state o_until < "$override"
                if [ "$(date +%s)" -lt "${o_until:-0}" ]; then want="$o_state"; else rm -f "$override"; fi
            fi
            if [ -z "$want" ]; then
                is_night && want=on || want=off
            fi
            if [ "$want" = on ]; then turn_on; else turn_off; fi
            sleep 60
        done
        ;;
esac

# Manual toggle: holds until the next sunrise/sunset, then auto takes over again
want="$SWAYNC_TOGGLE_STATE"
if [ -z "$want" ]; then
    running && want=false || want=true
fi

if [ "$want" = "true" ]; then
    turn_on;  echo "on $(next_change)" > "$override"
else
    turn_off; echo "off $(next_change)" > "$override"
fi
