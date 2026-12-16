#!/bin/sh
# Live wallpaper picker: arrow keys preview, Enter keeps, Esc reverts.
# Runs inside a floating Ghostty window (see the keybind in Keybindings/apps.lua).
#
# If the active theme is "Wallpaper", the theme follows the preview too: stop on a
# wallpaper for a moment and the desktop takes its colours. Enter keeps them, Esc
# puts the old wallpaper and colours back.

# fzf runs previews with $SHELL. Force sh, since fish can't read ${VAR} syntax.
export SHELL=/bin/sh

walldir="$HOME/Pictures/Wallpapers"
[ -d "$walldir" ] || walldir="$HOME/Pictures"

state="$HOME/.cache/hyprforge/wallpaper"
mkdir -p "$(dirname "$state")"
themes="$HOME/.config/hypr/Themes"
gen="$HOME/.config/hypr/scripts/wallpaper-theme.py"
run="${XDG_RUNTIME_DIR:-/tmp}/hyprforge-wallpicker"   # .pending and .lock
self=$(realpath "$0")

set_wall() {
    awww img "$1" --transition-type fade --transition-duration 0.4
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

choice=$(find "$walldir" -maxdepth 2 -type f \
        \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' -o -iname '*.gif' \) \
        | sort | fzf \
    --prompt="Wallpaper > " \
    --layout=reverse \
    --no-info \
    --cycle \
    --delimiter / \
    --with-nth -1 \
    --preview 'printf "\033_Ga=d,d=A\033\\\\"; chafa -f kitty --animate=off --size=${FZF_PREVIEW_COLUMNS}x${FZF_PREVIEW_LINES} {}' \
    --preview-window 'right,65%,border-left' \
    --bind "focus:execute-silent('$self' preview {})")

if [ -n "$choice" ]; then
    set_wall "$choice"            # Enter: keep it
    echo "$choice" > "$state"
    following && retheme "$choice"
elif [ -n "$orig" ]; then
    set_wall "$orig"              # Esc: put the old one back
    following && retheme "$orig"  # and its colours (the theme is rebuilt the same)
fi
