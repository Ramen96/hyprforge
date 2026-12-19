#!/bin/sh
# Wallpaper page of the settings menu (Super+Shift+T > Wallpaper, or Super+W to open the
# settings menu straight on this page). Same keys as every other page:
#   j / k     preview the wallpaper live      / search
#   l, Enter  keep it                         h, q or Esc   back (puts the old one back)
#
# If the active theme is "Wallpaper", the colours follow the preview too: stop on a
# wallpaper for a moment and the desktop takes its colours. Enter keeps them, Esc
# puts the old wallpaper and colours back.

scripts=$(dirname "$(realpath "$0")")
. "$scripts/vfzf.sh"

walldir="$HOME/Pictures/Wallpapers"
[ -d "$walldir" ] || walldir="$HOME/Pictures"

state="$HOME/.cache/hyprforge/wallpaper"
mkdir -p "$(dirname "$state")"
themes="$HOME/.config/hypr/Themes"
gen="$scripts/wallpaper-theme.py"
run="${XDG_RUNTIME_DIR:-/tmp}/hyprforge-wallpicker"   # .pending and .lock
self=$(realpath "$0")

set_wall() {
    "$scripts/setwall.sh" "$1"   # animated, as set in the look menu (Transition)
}

following() {
    [ "$(cat "$themes/current" 2>/dev/null)" = "Wallpaper" ]
}

# Rebuild the Wallpaper theme from an image and apply it, in the background.
# Only the newest request runs: scrolling past a wallpaper doesn't rebuild for it,
# and the lock keeps two rebuilds from overlapping. setsid keeps it going after
# this window closes.
retheme() {
    echo "$1" > "$run.pending"
    setsid -f sh -c '
        sleep 0.25
        [ "$(cat "$0.pending")" = "$1" ] || exit 0
        exec 9>"$0.lock"; flock 9
        [ "$(cat "$0.pending")" = "$1" ] || exit 0
        "$2" "$1" && hyprctl dispatch "HyprforgeApplyLook()"
    ' "$run" "$1" "$gen" > /dev/null 2>&1
}

# --- called by fzf on every move: wallpicker.sh preview <image> ---
if [ "$1" = "preview" ]; then
    set_wall "$2"
    following && retheme "$2"
    exit 0
fi

orig=$(cat "$state" 2>/dev/null)
list=$(find "$walldir" -maxdepth 2 -type f \
        \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' -o -iname '*.gif' \) \
        | sort)
if [ -z "$list" ]; then
    printf 'No wallpapers in %s\nPut some images there and try again.\n\nPress any key.' "$walldir"
    read -r _ 2>/dev/null
    exit 0
fi
# start on the current wallpaper
start=$(printf '%s\n' "$list" | grep -nxF "$orig" | cut -d: -f1)
[ -n "$start" ] || start=1

choice=$(printf '%s\n' "$list" | vfzf \
    --border-label=" Settings › Wallpaper " \
    --header="j/k preview · Enter keep · Esc back · / search" \
    --delimiter / \
    --with-nth -1 \
    --preview 'printf "\033_Ga=d,d=A\033\\\\"; chafa -f kitty --animate=off --size=${FZF_PREVIEW_COLUMNS}x${FZF_PREVIEW_LINES} {}' \
    --preview-window 'right,65%,border-left' \
    --bind "load:pos($start)" \
    --bind "focus:execute-silent('$self' preview {})")

if [ -n "$choice" ]; then
    set_wall "$choice"            # Enter: keep it
    echo "$choice" > "$state"
    following && retheme "$choice"
elif [ -n "$orig" ]; then
    set_wall "$orig"              # Esc: put the old one back
    following && retheme "$orig"  # and its colours (the theme is rebuilt the same)
fi
