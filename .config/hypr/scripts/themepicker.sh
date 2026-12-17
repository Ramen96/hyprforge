#!/bin/sh
# hyprforge look picker (Super+Shift+T). Runs inside a floating Ghostty window.
#
# Main menu: pick what to change, then pick a value.
#   - Wallpaper        the wallpaper page (wallpicker.sh). Super+W opens the menu here
#   - Transition       the animation when the wallpaper changes (setwall.sh)
#   - Theme            colours, opacity and default corners (Themes/*.json). "Wallpaper"
#                      is made from the current wallpaper by wallpaper-theme.py
#   - Corners          rounding for the whole desktop, or the theme's own
#   - Term opacity     Ghostty's background opacity, or the theme's own
#   - Apps             GTK + Qt app colours: match the desktop theme, theme accent on
#                      dark greys, or any installed KDE colour scheme (Breeze Dark, ...)
#   - Icons            papirus (with coloured folders) | breeze, for GTK and Qt apps
#   - Folders          Papirus folder colour: auto (closest to the theme's accent) or fixed
#   - Bar preset       module arrangement (waybar/layouts/*.json)
#   - Bar style        pills | islands | solid
#   - Bar position     top | bottom
#   - Bar floating     yes | no
# Vim-style keys in every list (vfzf.sh): j/k move and preview, l or Enter select,
# h/q/Esc back (undoes the preview), / search. Esc on the main menu closes it.
#
# Corners, terminal opacity, app colours and bar settings are saved in Themes/look (JSON) and apply on top of
# whatever theme is active, so they stay put when you switch themes.
#
# Changes are applied with HyprforgeApplyLook() (defined in Themes/loader.lua)
# instead of a full Hyprland reload, so previews don't make the screen jump.

scripts=$(dirname "$(realpath "$0")")
. "$scripts/vfzf.sh"

dir="$HOME/.config/hypr/Themes"
layouts="$HOME/.config/waybar/layouts"
bar="$dir/look"
self=$(realpath "$0")
wallstate="$HOME/.cache/hyprforge/wallpaper"   # written by wallpicker.sh

[ -s "$bar" ] || echo '{}' > "$bar"

# Light apply; falls back to a full reload if the loader's function isn't there
reload() {
    hyprctl dispatch 'HyprforgeApplyLook()' 2>/dev/null | grep -q '^ok' \
        || hyprctl reload > /dev/null
}

# --- called by fzf for the main menu's picture: the current wallpaper ---
if [ "$1" = "show-wallpaper" ]; then
    w=$(cat "$wallstate" 2>/dev/null)
    [ -f "$w" ] || exit 0
    printf '\033_Ga=d,d=A\033\\'
    exec chafa -f kitty --animate=off --size="${FZF_PREVIEW_COLUMNS}x${FZF_PREVIEW_LINES}" "$w"
fi

# --- called by fzf for live previews: themepicker.sh set <key> <value> ---
if [ "$1" = "set" ]; then
    key="$2"; val="$3"
    case "$key" in
        theme)
            # The Wallpaper theme is rebuilt from the current wallpaper each time it's
            # picked, in case the wallpaper changed while another theme was active
            if [ "$val" = "Wallpaper" ]; then
                "$HOME/.config/hypr/scripts/wallpaper-theme.py" "$(cat "$wallstate")" || exit 0
            fi
            echo "$val" > "$dir/current" ;;
        layout)
            # A new preset starts clean: drop style/position/floating tweaks, keep corners
            jq --arg v "$val" '{layout: $v} + (with_entries(select(.key == "rounding" or .key == "terminal_opacity" or .key == "apps" or .key == "icons" or .key == "folders" or .key == "wallpaper_anim")))' \
                "$bar" > "$bar.tmp" && mv "$bar.tmp" "$bar" ;;
        apps|icons|folders|wallpaper_anim)
            jq --arg k "$key" --arg v "$val" '.[$k] = $v' "$bar" > "$bar.tmp" && mv "$bar.tmp" "$bar" ;;
        terminal_opacity)
            if [ "$val" = "theme" ]; then
                jq 'del(.terminal_opacity)' "$bar" > "$bar.tmp"
            else
                # menu shows percent, the loader wants 0-1
                jq --argjson v "$(echo "$val" | sed 's/%//; s/^/0./; s/^0\.100$/1/')" '.terminal_opacity = $v' "$bar" > "$bar.tmp"
            fi
            mv "$bar.tmp" "$bar" ;;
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

    pick=$(printf '%s\n' "$opts" | vfzf \
        --prompt="$key / " \
        --header="j/k preview  ·  / search  ·  Enter keep  ·  Esc back" \
        --bind "load:pos($start)" \
        --bind "focus:execute-silent('$self' set '$key' {})")

    if [ -n "$pick" ]; then
        "$self" set "$key" "$pick"
    else
        mv "$bar.undo" "$bar"; mv "$dir/current.undo" "$dir/current"
        reload
    fi
    rm -f "$bar.undo" "$dir/current.undo"
}

# App colours: "match", "accent" or a KDE colour scheme name
apps_value() {
    jq -r '.apps // "match"' "$bar"
}

# Icons and folder colour
icons_value()   { jq -r '.icons // "papirus"' "$bar"; }
folders_value() { jq -r '.folders // "auto"' "$bar"; }
folder_choices() {
    printf 'auto\n'
    printf '%s\n' adwaita black blue bluegrey breeze brown carmine cyan darkcyan deeporange \
        green grey indigo magenta nordic orange palebrown paleorange pink red teal violet \
        white yaru yellow
}

# Installed KDE colour schemes (minus the ones hyprforge generates itself)
app_choices() {
    printf 'match\naccent\n'
    ls ~/.local/share/color-schemes/*.colors /usr/share/color-schemes/*.colors 2>/dev/null \
        | xargs -rn1 basename | sed 's/\.colors$//' | grep -v '^Hyprforge' | sort -u
}

# Terminal opacity: the menu's value as a percent, or "theme"
term_opacity() {
    jq -r 'if has("terminal_opacity") then ((.terminal_opacity * 100 | round | tostring) + "%") else "theme" end' "$bar"
}

# Wallpaper transition (setwall.sh): the menu's value, or the default
anim_value() {
    jq -r '.wallpaper_anim // "grow"' "$bar"
}

# Corners: the menu's value, or "theme" if it's left to the theme
corners() {
    jq -r 'if has("rounding") then .rounding|tostring else "theme" end' "$bar"
}

# Super+W: open straight on the wallpaper page; leaving it closes the window
if [ "$1" = "wallpaper" ]; then
    exec "$scripts/wallpicker.sh"
fi

while :; do
    theme=$(cat "$dir/current")
    wall=$(cat "$wallstate" 2>/dev/null)
    c=$(corners)
    [ "$c" = "theme" ] && c_show="theme ($(jq -r '.hyprland.rounding' "$dir/$theme.json")px)" || c_show="${c}px"
    o=$(term_opacity)
    [ "$o" = "theme" ] && o_show="theme ($(jq -r '((.ghostty.opacity // 0.9) * 100 | round | tostring) + "%"' "$dir/$theme.json"))" || o_show="$o"
    menu=$(printf '%s\t%-14s %s\n' \
        wallpaper "Wallpaper"   "$(basename "${wall:-none}")" \
        wallpaper_anim "Transition" "$(anim_value)" \
        theme    "Theme"        "$theme" \
        rounding "Corners"      "$c_show" \
        terminal_opacity "Term opacity" "$o_show" \
        apps     "Apps"         "$(apps_value)" \
        icons    "Icons"        "$(icons_value)" \
        folders  "Folders"      "$(folders_value)" \
        layout   "Bar preset"   "$(bar_value layout)" \
        style    "Bar style"    "$(bar_value style)" \
        position "Bar position" "$(bar_value position)" \
        floating "Bar floating" "$(bar_value floating)")

    sel=$(printf '%s\n' "$menu" | vfzf \
        --prompt="Look / " \
        --delimiter='\t' --with-nth=2.. \
        --header="j/k move  ·  / search  ·  Enter change  ·  Esc close" \
        --preview "'$self' show-wallpaper" \
        --preview-window 'right,55%,border-left' \
        | cut -f1)

    case "$sel" in
        wallpaper)
            "$scripts/wallpicker.sh" ;;
        wallpaper_anim)
            printf 'grow\nouter\nwipe\nwave\nfade\nrandom\nnone\n' | choose wallpaper_anim "$(anim_value)" ;;
        theme)
            # "Wallpaper" first (once there's a wallpaper to make it from), then the rest
            { [ -s "$wallstate" ] && echo Wallpaper
              ls "$dir"/*.json | xargs -n1 basename | sed 's/\.json$//' | grep -vx Wallpaper
            } | choose theme "$theme" ;;
        apps)
            app_choices | choose apps "$(apps_value)" ;;
        icons)
            printf 'papirus\nbreeze\n' | choose icons "$(icons_value)" ;;
        folders)
            folder_choices | choose folders "$(folders_value)" ;;
        terminal_opacity)
            printf 'theme\n100%%\n95%%\n90%%\n85%%\n80%%\n75%%\n70%%\n' | choose terminal_opacity "$(term_opacity)" ;;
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
