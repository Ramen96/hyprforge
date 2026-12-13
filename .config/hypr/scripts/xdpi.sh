#!/bin/sh
sleep 1
scale=$(hyprctl monitors -j | jq '.[0].scale')
dpi=$(awk "BEGIN { printf \"%d\", 96 * $scale }")
echo "Xft.dpi: $dpi" | xrdb -merge
