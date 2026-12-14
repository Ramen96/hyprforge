#!/bin/sh
# Live theme picker: arrow keys preview, Enter keeps, Esc reverts.
# Runs inside a floating Ghostty window (see the keybind in Keybindings/apps.lua).

dir="$HOME/.config/hypr/Themes"
orig=$(cat "$dir/current")

apply() {
    echo "$1" > "$dir/current"
    hyprctl reload > /dev/null
}

themes=$(ls "$dir"/*.json | xargs -n1 basename | sed 's/\.json$//')

# Start with the cursor on the active theme
start=$(printf '%s\n' "$themes" | grep -nx "$orig" | cut -d: -f1)
[ -n "$start" ] || start=1

choice=$(printf '%s\n' "$themes" | fzf \
    --prompt="Theme > " \
    --layout=reverse \
    --no-info \
    --cycle \
    --bind "start:pos($start)" \
    --bind "focus:execute-silent(echo {} > $dir/current && hyprctl reload)")

if [ -n "$choice" ]; then
    apply "$choice"    # Enter: keep the highlighted theme
else
    apply "$orig"      # Esc: go back to what you had
fi
