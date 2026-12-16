#!/bin/sh
# hyprforge look picker (Super+Shift+T). Runs inside a floating Ghostty window.
#
# Main menu: pick what to change, then pick a value.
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
# Vim-style keys in every list:
#   j / k  (or arrows)   move, previewing live      g / G   first / last
#   l or Enter           select                      h, q or Esc   back (undoes the preview)
#   /                    search: type to filter, Enter picks the top match,
#                        Esc clears the search and returns to j/k mode
# Esc (or h / q) on the main menu closes the picker. Needs fzf 0.59 or newer.
#
# Corners, terminal opacity, app colours and bar settings are saved in Themes/look (JSON) and apply on top of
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
wallstate="$HOME/.cache/hyprforge/wallpaper"   # written by wallpicker.sh

# fzf with vim-style navigation. The search box starts hidden; / shows it and frees
# the letter keys for typing, Esc hides it again (or goes back if it's already hidden).
VIM_KEYS="j,k,g,G,l,h,q,/"
vfzf() {
    fzf --layout=reverse --no-info --cycle --no-input \
        --bind "j:down,k:up,g:first,G:last,l:accept,h:abort,q:abort" \
        --bind "/:show-input+unbind($VIM_KEYS)" \
        --bind "esc:clear-query+transform:if [ \"\$FZF_INPUT_STATE\" = hidden ]; then echo abort; else echo 'hide-input+rebind($VIM_KEYS)'; fi" \
        "$@"
}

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
            # The Wallpaper theme is rebuilt from the current wallpaper each time it's
            # picked, in case the wallpaper changed while another theme was active
            if [ "$val" = "Wallpaper" ]; then
                "$HOME/.config/hypr/scripts/wallpaper-theme.py" "$(cat "$wallstate")" || exit 0
            fi
            echo "$val" > "$dir/current" ;;
        layout)
            # A new preset starts clean: drop style/position/floating tweaks, keep corners
            jq --arg v "$val" '{layout: $v} + (with_entries(select(.key == "rounding" or .key == "terminal_opacity" or .key == "apps" or .key == "icons" or .key == "folders")))' \
                "$bar" > "$bar.tmp" && mv "$bar.tmp" "$bar" ;;
        apps|icons|folders)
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

# Corners: the menu's value, or "theme" if it's left to the theme
corners() {
    jq -r 'if has("rounding") then .rounding|tostring else "theme" end' "$bar"
}

while :; do
    theme=$(cat "$dir/current")
    c=$(corners)
    [ "$c" = "theme" ] && c_show="theme ($(jq -r '.hyprland.rounding' "$dir/$theme.json")px)" || c_show="${c}px"
    o=$(term_opacity)
    [ "$o" = "theme" ] && o_show="theme ($(jq -r '((.ghostty.opacity // 0.9) * 100 | round | tostring) + "%"' "$dir/$theme.json"))" || o_show="$o"
    menu=$(printf '%s\t%-14s %s\n' \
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
        | cut -f1)

    case "$sel" in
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
