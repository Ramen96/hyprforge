#!/bin/sh
# hyprforge look picker (Super+Shift+T). Runs inside a floating Ghostty window.
#
# Main menu: pick what to change, then pick a value.
#   - Theme            colours, opacity and default corners (Themes/*.json)
#   - Corners          rounding for the whole desktop, or the theme's own
#   - Bar preset       module arrangement (waybar/layouts/*.json)
#   - Bar style        pills | islands | solid
#   - Bar position     top | bottom
#   - Bar floating     yes | no
# In every list the arrow keys preview live, Enter keeps, Esc goes back and undoes.
# Esc on the main menu closes the picker.
#
# Corners and bar settings are saved in Themes/look (JSON) and apply on top of
# whatever theme is active, so they stay put when you switch themes.
#
# Changes are applied with HyprforgeApplyLook() (defined in Themes/loader.lua)
# instead of a full Hyprland reload, so previews don't make the screen jump.

# fzf runs its commands with $SHELL; fish can't run them
export SHELL=/bin/sh

dir="$HOME/.config/hypr/Themes"
layouts="$HOME/.config/waybar/layouts"
bar="$dir/look"
self=$(realpath "$0")

# Older versions kept these settings in Themes/waybar
[ ! -e "$bar" ] && [ -e "$dir/waybar" ] && mv "$dir/waybar" "$bar"
[ -s "$bar" ] || echo '{}' > "$bar"

# Light apply; falls back to a full reload if the loader's function isn't there
reload() {
    hyprctl dispatch 'HyprforgeApplyLook()' 2>/dev/null | grep -q '^ok' \
        || hyprctl reload > /dev/null
}

# --- called by fzf for live previews: themepicker.sh set <key> <value> ---
if [ "$1" = "set" ]; then
    key="$2"; val="$3"
    case "$key" in
        theme)
            echo "$val" > "$dir/current" ;;
        layout)
            # A new preset starts clean: drop style/position/floating tweaks, keep corners
            jq --arg v "$val" '{layout: $v} + (if has("rounding") then {rounding: .rounding} else {} end)' \
                "$bar" > "$bar.tmp" && mv "$bar.tmp" "$bar" ;;
        rounding)
            if [ "$val" = "theme" ]; then
                jq 'del(.rounding)' "$bar" > "$bar.tmp"
            else
                jq --argjson v "$val" '.rounding = $v' "$bar" > "$bar.tmp"
            fi
            mv "$bar.tmp" "$bar" ;;
        floating)
            [ "$val" = "yes" ] && b=true || b=false
            jq --argjson v "$b" '.floating = $v' "$bar" > "$bar.tmp" && mv "$bar.tmp" "$bar" ;;
        *)
            jq --arg k "$key" --arg v "$val" '.[$k] = $v' "$bar" > "$bar.tmp" && mv "$bar.tmp" "$bar" ;;
    esac
    reload
    exit 0
fi

# Current value of a bar setting, falling back to the active preset's value
bar_value() {
    v=$(jq -r --arg k "$1" 'if has($k) then .[$k] else empty end' "$bar")
    if [ -z "$v" ]; then
        preset=$(jq -r '.layout // "pills"' "$bar")
        v=$(jq -r --arg k "$1" 'if has($k) then .[$k] else empty end' "$layouts/$preset.json" 2>/dev/null)
    fi
    case "$1:$v" in
        floating:true) v=yes ;;
        floating:false) v=no ;;
        layout:) v=pills ;;
        style:) v=pills ;;
        position:) v=top ;;
        floating:) v=yes ;;
    esac
    echo "$v"
}

# Second-level list with live preview. $1 = key, $2 = current value, options on stdin
choose() {
    key="$1"; now="$2"
    opts=$(cat)
    start=$(printf '%s\n' "$opts" | grep -nx "$now" | cut -d: -f1)
    [ -n "$start" ] || start=1

    # Remember everything so Esc can undo
    cp "$bar" "$bar.undo"; cp "$dir/current" "$dir/current.undo"

    pick=$(printf '%s\n' "$opts" | fzf \
        --prompt="$key > " --layout=reverse --no-info --cycle \
        --header="arrows preview  ·  Enter keep  ·  Esc back" \
        --bind "start:pos($start)" \
        --bind "focus:execute-silent('$self' set '$key' {})")

    if [ -n "$pick" ]; then
        "$self" set "$key" "$pick"
    else
        mv "$bar.undo" "$bar"; mv "$dir/current.undo" "$dir/current"
        reload
    fi
    rm -f "$bar.undo" "$dir/current.undo"
}

# Corners: the menu's value, or "theme" if it's left to the theme
corners() {
    jq -r 'if has("rounding") then .rounding|tostring else "theme" end' "$bar"
}

while :; do
    theme=$(cat "$dir/current")
    c=$(corners)
    [ "$c" = "theme" ] && c_show="theme ($(jq -r '.hyprland.rounding' "$dir/$theme.json")px)" || c_show="${c}px"
    menu=$(printf '%s\t%-14s %s\n' \
        theme    "Theme"        "$theme" \
        rounding "Corners"      "$c_show" \
        layout   "Bar preset"   "$(bar_value layout)" \
        style    "Bar style"    "$(bar_value style)" \
        position "Bar position" "$(bar_value position)" \
        floating "Bar floating" "$(bar_value floating)")

    sel=$(printf '%s\n' "$menu" | fzf \
        --prompt="Look > " --layout=reverse --no-info --cycle \
        --delimiter='\t' --with-nth=2.. \
        --header="Enter change  ·  Esc close" \
        | cut -f1)

    case "$sel" in
        theme)
            ls "$dir"/*.json | xargs -n1 basename | sed 's/\.json$//' | choose theme "$theme" ;;
        rounding)
            printf 'theme\n0\n4\n8\n12\n16\n24\n' | choose rounding "$(corners)" ;;
        layout)
            ls "$layouts"/*.json | xargs -n1 basename | sed 's/\.json$//' | choose layout "$(bar_value layout)" ;;
        style)
            printf 'pills\nislands\nsolid\n' | choose style "$(bar_value style)" ;;
        position)
            printf 'top\nbottom\n' | choose position "$(bar_value position)" ;;
        floating)
            printf 'yes\nno\n' | choose floating "$(bar_value floating)" ;;
        *)
            exit 0 ;;
    esac
done
