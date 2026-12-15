#!/bin/sh
# Night shift (warm screen) with hyprsunset.
#   nightshift.sh          flip it
#   nightshift.sh status   print true/false (for SwayNC's toggle button)
# SwayNC passes the wanted state in $SWAYNC_TOGGLE_STATE.

TEMP=4000   # lower = warmer (try 3500 for very warm, 5000 for subtle)

running() { pgrep -x hyprsunset >/dev/null; }

if [ "$1" = "status" ]; then
    running && echo true || echo false
    exit 0
fi

want="$SWAYNC_TOGGLE_STATE"
if [ -z "$want" ]; then
    running && want=false || want=true
fi

if [ "$want" = "true" ]; then
    running || (hyprsunset -t "$TEMP" >/dev/null 2>&1 &)
else
    pkill -x hyprsunset
fi
