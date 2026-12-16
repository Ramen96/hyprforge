#!/bin/sh
# Live wallpaper picker: arrow keys preview, Enter keeps, Esc reverts.
# Runs inside a floating Ghostty window (see the keybind in Keybindings/apps.lua).
# If the active theme is "Wallpaper", keeping a new wallpaper rebuilds the theme from it.

# fzf runs previews with $SHELL. Force sh, since fish can't read ${VAR} syntax.
export SHELL=/bin/sh

walldir="$HOME/Pictures/Wallpapers"
[ -d "$walldir" ] || walldir="$HOME/Pictures"

state="$HOME/.cache/hyprforge/wallpaper"
mkdir -p "$(dirname "$state")"
orig=$(cat "$state" 2>/dev/null)

set_wall() {
    awww img "$1" --transition-type fade --transition-duration 0.4
}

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
    --bind "focus:execute-silent(awww img {} --transition-type fade --transition-duration 0.4)")

if [ -n "$choice" ]; then
    set_wall "$choice"            # Enter: keep it
    echo "$choice" > "$state"
    if [ "$(cat "$HOME/.config/hypr/Themes/current" 2>/dev/null)" = "Wallpaper" ]; then
        # setsid: keep going after this window closes
        setsid -f sh -c '"$HOME/.config/hypr/scripts/wallpaper-theme.py" "$1" &&
            hyprctl dispatch "HyprforgeApplyLook()" >/dev/null' _ "$choice"
    fi
elif [ -n "$orig" ]; then
    set_wall "$orig"              # Esc: put the old one back
fi
