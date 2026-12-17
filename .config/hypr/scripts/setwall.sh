#!/bin/sh
# Set the wallpaper with an animation: setwall.sh <image>
#
# The animation is the look menu's Transition setting ("wallpaper_anim" in
# Themes/look), and it runs at the monitor's refresh rate so it's smooth on a
# high refresh screen (awww's own default is 30 frames a second).
#   grow    a circle opens from the centre (default)
#   outer   a circle closes in from the edges
#   wipe    a straight edge sweeps across at an angle
#   wave    like wipe, with a wavy edge
#   fade    cross-fade
#   random  a different one each time
#   none    switch instantly

img=$1
[ -n "$img" ] || { echo "usage: setwall.sh <image>" >&2; exit 1; }

anim=$(jq -r '.wallpaper_anim // "grow"' "$HOME/.config/hypr/Themes/look" 2>/dev/null)

# fastest connected monitor, capped at awww's limit of 255
fps=$(hyprctl monitors -j 2>/dev/null | jq '[.[].refreshRate] | max | round' 2>/dev/null)
case "$fps" in ''|*[!0-9]*) fps=60 ;; esac
[ "$fps" -gt 255 ] && fps=255

case "$anim" in
    none)   set -- --transition-type none ;;
    fade)   set -- --transition-type fade --transition-duration 0.8 ;;
    outer)  set -- --transition-type outer --transition-pos center --transition-duration 1 ;;
    wipe)   set -- --transition-type wipe --transition-angle 30 --transition-duration 1 ;;
    wave)   set -- --transition-type wave --transition-angle 30 --transition-duration 1.2 ;;
    random) set -- --transition-type random --transition-duration 1 ;;
    *)      set -- --transition-type grow --transition-pos center --transition-duration 1 ;;
esac

exec awww img "$img" "$@" --transition-fps "$fps"
