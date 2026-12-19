#!/bin/sh
# hyprforge settings menu (Super+Shift+T). Runs inside a floating Ghostty window.
#
# The main list is grouped into sections. Pick a setting, then pick a value: every
# value previews live as you move, Enter keeps it, Esc puts the old one back.
#   Background  Wallpaper (wallpicker.sh; Super+W opens the menu there), Transition
#   Colours     Theme (Themes/*.json; "Wallpaper" is made from the wallpaper by
#               wallpaper-theme.py), App colours, Icons, Folders
#   Windows     Corners, Window animations and Workspace animations (presets in
#               Look_And_Feel/Animations/Windows and .../Workspaces), Terminal opacity
#   Bar         Preset (waybar/layouts/*.json), Style, Position, Floating
#   System      Network (wlctl) and Bluetooth (bluetui): terminal apps that open in
#               this window; quitting them comes back here
# Direct pages: themepicker.sh wallpaper | network | bluetooth (Super+W, Waybar).
# The panel on the right explains the highlighted setting: the wallpaper itself,
# a theme's colours, a preset's description, or what the setting does.
# Keys (vfzf.sh): j/k move, l or Enter select, h/q/Esc back, / search.
#
# Everything but the theme is saved in Themes/look (JSON) and applies on top of
# whatever theme is active, so it stays put when you switch themes. Changes apply
# with HyprforgeApplyLook() (Themes/loader.lua) rather than a full Hyprland reload,
# so previews don't make the screen jump.

scripts=$(dirname "$(realpath "$0")")
. "$scripts/vfzf.sh"

dir="$HOME/.config/hypr/Themes"
layouts="$HOME/.config/waybar/layouts"
anims="$HOME/.config/hypr/Look_And_Feel/Animations"   # Windows/ and Workspaces/
bar="$dir/look"
self=$(realpath "$0")
wallstate="$HOME/.cache/hyprforge/wallpaper"   # written by wallpicker.sh

[ -s "$bar" ] || echo '{}' > "$bar"

# Light apply; falls back to a full reload if the loader's function isn't there
reload() {
    hyprctl dispatch 'HyprforgeApplyLook()' 2>/dev/null | grep -q '^ok' \
        || hyprctl reload > /dev/null
}

# --- current values -------------------------------------------------------------
look()          { jq -r --arg k "$1" --arg d "$2" '.[$k] // $d | tostring' "$bar"; }
apps_value()    { look apps match; }
icons_value()   { look icons papirus; }
folders_value() { look folders auto; }
anim_value()    { look wallpaper_anim grow; }
win_anim()      { look window_animations smooth; }
ws_anim()       { look workspace_animations smooth; }

# Network: the active connection's name (NetworkManager), or offline
net_value() {
    command -v nmcli >/dev/null || { echo "NetworkManager missing"; return; }
    n=$(nmcli -t -f NAME,TYPE connection show --active 2>/dev/null | grep -v ':loopback$' | head -1 | sed 's/:[^:]*$//; s/\\:/:/g')
    echo "${n:-offline}"
}

# Bluetooth: on or off, and how many devices are connected
bt_value() {
    command -v bluetoothctl >/dev/null || { echo "not installed"; return; }
    p=$(timeout 2 bluetoothctl show 2>/dev/null | awk '/Powered:/ {print $2; exit}')
    case "$p" in
        yes) c=$(timeout 2 bluetoothctl devices Connected 2>/dev/null | grep -c '^Device')
             [ "$c" -gt 0 ] && echo "on · $c connected" || echo "on" ;;
        no)  echo "off" ;;
        *)   echo "no adapter" ;;
    esac
}

# Corners and terminal opacity: the menu's value, or "theme" if left to the theme
corners() {
    jq -r 'if has("rounding") then .rounding|tostring else "theme" end' "$bar"
}
term_opacity() {
    jq -r 'if has("terminal_opacity") then ((.terminal_opacity * 100 | round | tostring) + "%") else "theme" end' "$bar"
}

# A bar setting, falling back to the active preset's value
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

# --- what each setting is, for the panel ----------------------------------------
# title | what it does | its choices
about() {
    case "$1" in
        wallpaper)        echo "Wallpaper|The picture behind your windows, from ~/Pictures/Wallpapers. Moving through the list previews each one.|" ;;
        wallpaper_anim)   echo "Transition|How a new wallpaper appears. It runs at your monitor's refresh rate.|grow  outer  wipe  wave  fade  random  none" ;;
        theme)            echo "Theme|Colours for everything at once: window borders, the bar, terminal, launcher, lock screen, notifications, apps and icons. Wallpaper takes its colours from your wallpaper.|" ;;
        apps)             echo "App colours|Colours for GTK and Qt apps such as Nautilus and Kate. match follows the theme, accent keeps neutral greys with the theme's accent, or pick any installed KDE colour scheme. Apps that are open may need reopening.|match  accent  or a KDE scheme" ;;
        icons)            echo "Icons|The icon set apps use. papirus has folders in your theme's colour, breeze is KDE's own.|papirus  breeze" ;;
        folders)          echo "Folder colour|The colour of Papirus folders. auto picks the one closest to the theme's accent.|auto  or one of 25 colours" ;;
        rounding)         echo "Corners|How round the corners of windows, the bar and menus are. theme uses the theme's own.|theme  0  4  8  12  16  24" ;;
        window_animations)    echo "Window animations|How windows open, close and move, plus menus, popups and fades. Each preset layers several effects, like a scale and a fade together. Open a window after picking one to see it.|smooth  snappy  bouncy  slide  fade  zoom  none" ;;
        workspace_animations) echo "Workspace animations|How switching workspaces looks, and the scratchpad. The arriving and leaving workspaces can move differently, for a layered switch. Switch workspace after picking one to see it.|smooth  glide  slide  vertical  bouncy  snappy  fade  none" ;;
        terminal_opacity) echo "Terminal opacity|How see-through the terminal's background is. theme uses the theme's own.|theme  100%  95%  90%  85%  80%  75%  70%" ;;
        layout)           echo "Bar preset|Which modules the bar shows and where. A preset also brings its own style, position and spacing.|" ;;
        style)            echo "Bar style|pills gives every module its own background, islands gives each section one, solid is a single continuous bar.|pills  islands  solid" ;;
        position)         echo "Bar position|Which edge of the screen the bar sits on.|top  bottom" ;;
        floating)         echo "Floating bar|A floating bar sits away from the screen edge with rounded ends; a docked bar touches the edge.|yes  no" ;;
        network)          echo "Network|Opens wlctl to manage Wi-Fi, Ethernet and VPN connections through NetworkManager: scan, connect, forget networks and share one with a QR code. Press q in it to come back here.|" ;;
        bluetooth)        echo "Bluetooth|Opens bluetui to turn Bluetooth on or off and pair, connect, trust or remove devices. Press q in it to come back here.|" ;;
    esac
}

# Text wrapped at word boundaries to the panel's width
wrap() { fold -s -w "${FZF_PREVIEW_COLUMNS:-60}"; }

# A setting's title, what it does and its choices, for the panel
panel_about() {
    a=$(about "$1")
    menu_title "$(echo "$a" | cut -d'|' -f1)"
    echo
    echo "$a" | cut -d'|' -f2 | wrap
    choices=$(echo "$a" | cut -d'|' -f3)
    if [ -n "$choices" ]; then
        echo
        menu_dim "Choices"
        echo "$choices" | wrap
    fi
}

# Colour swatches for a theme: its main colours, then its terminal colours
swatches() {
    f="$dir/$1.json"
    [ -f "$f" ] || return
    jq -r '
        def h: ascii_downcase | explode | map(if . >= 97 then . - 87 else . - 48 end) | .[0] * 16 + .[1];
        def rgb: .[1:3] as $r | .[3:5] as $g | .[5:7] as $b | "\($r|h);\($g|h);\($b|h)";
        def block: "\u001b[48;2;\(rgb)m      \u001b[0m";
        def small: "\u001b[48;2;\(rgb)m   \u001b[0m";
        def tag: map(. + (" " * (7 - length))) | join("") | "\u001b[\($dim)m\(.)\u001b[0m";
        .colors as $c
        | ([$c.bg, $c.surface, $c.overlay, $c.muted, $c.fg] | map(block) | join(" ")),
          (["bg", "surf", "over", "muted", "text"] | tag),
          "",
          ([$c.accent, $c.accent2, $c.success, $c.warning, $c.error] | map(block) | join(" ")),
          (["accent", "acc2", "ok", "warn", "error"] | tag),
          "",
          ((.ghostty.palette // .terminal // []) as $t
           | if ($t | length) == 16 then ($t[0:8] | map(small) | join("")), ($t[8:16] | map(small) | join("")) else empty end),
          "",
          "corners \(.hyprland.rounding)px  ·  terminal opacity \(((.ghostty.opacity // 0.9) * 100 | round))%",
          (if .description then "", .description else empty end)
    ' --arg dim "$MENU_MUTED" "$f"
}

# --- called by fzf -----------------------------------------------------------------
case "$1" in
    # the main menu's panel: themepicker.sh info <setting>
    info)
        printf '\033_Ga=d,d=A\033\\'   # clear a previous picture
        case "$2" in
            wallpaper)
                w=$(cat "$wallstate" 2>/dev/null)
                menu_title "Wallpaper"
                menu_dim "$(basename "${w:-none set yet}")"
                echo
                if [ -f "$w" ]; then
                    chafa -f kitty --animate=off --size="${FZF_PREVIEW_COLUMNS}x$((FZF_PREVIEW_LINES - 4))" "$w"
                else
                    echo "Put some images in ~/Pictures/Wallpapers, then pick one here."
                fi ;;
            theme)
                t=$(cat "$dir/current")
                menu_title "Theme  ·  $t"
                echo
                swatches "$t"
                echo
                about theme | cut -d'|' -f2 | wrap ;;
            network)
                panel_about network
                echo
                menu_dim "Connected"
                nmcli -t -f NAME,TYPE,DEVICE connection show --active 2>/dev/null | grep -v ':loopback:' \
                    | sed 's/\\:/\x1f/g' | awk -F: '{gsub("\x1f", ":", $1); printf "%s  (%s, %s)\n", $1, $2, $3}' \
                    | sed 's/802-11-wireless/Wi-Fi/; s/802-3-ethernet/Ethernet/' | grep . || echo "nothing"
                w=$(nmcli radio wifi 2>/dev/null)
                [ -n "$w" ] && { echo; menu_dim "Wi-Fi radio"; echo "$w"; } ;;
            bluetooth)
                panel_about bluetooth
                echo
                menu_dim "Connected devices"
                timeout 2 bluetoothctl devices Connected 2>/dev/null | sed -n 's/^Device [^ ]* //p' | grep . || echo "none" ;;
            *)
                panel_about "$2" ;;
        esac
        exit 0 ;;

    # the Theme page's panel: themepicker.sh swatch <theme>
    swatch)
        printf '\033_Ga=d,d=A\033\\'
        menu_title "$2"
        echo
        swatches "$2"
        exit 0 ;;

    # bar and animation preset pages: themepicker.sh preset <layout|Windows|Workspaces> <name>
    preset)
        printf '\033_Ga=d,d=A\033\\'
        [ "$2" = "layout" ] && f="$layouts/$3.json" || f="$anims/$2/$3.json"
        menu_title "$3"
        echo
        jq -r '.description // "No description."' "$f" 2>/dev/null | wrap
        if [ "$2" = "layout" ]; then
            echo
            jq -r '"\(.style // "pills") style  ·  \(.position // "top")  ·  \(if .floating == false then "docked" else "floating" end)"' "$f" 2>/dev/null | while read -r l; do menu_dim "$l"; done
        fi
        exit 0 ;;

    # any other page's panel: themepicker.sh about <setting>
    about)
        printf '\033_Ga=d,d=A\033\\'
        panel_about "$2"
        exit 0 ;;

    # live previews: themepicker.sh set <key> <value>
    set)
        key="$2"; val="$3"
        case "$key" in
            theme)
                # The Wallpaper theme is rebuilt from the current wallpaper each time
                # it's picked, in case the wallpaper changed under another theme
                if [ "$val" = "Wallpaper" ]; then
                    "$scripts/wallpaper-theme.py" "$(cat "$wallstate")" || exit 0
                fi
                echo "$val" > "$dir/current" ;;
            layout)
                # A new preset starts clean: drop its style/position/floating tweaks,
                # keep everything that isn't about the bar
                jq --arg v "$val" '{layout: $v} + (with_entries(select(.key | IN("rounding", "terminal_opacity", "apps", "icons", "folders", "wallpaper_anim", "window_animations", "workspace_animations"))))' \
                    "$bar" > "$bar.tmp" && mv "$bar.tmp" "$bar" ;;
            terminal_opacity)
                if [ "$val" = "theme" ]; then
                    jq 'del(.terminal_opacity)' "$bar" > "$bar.tmp"
                else
                    # the menu shows a percent, the loader wants 0-1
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
        exit 0 ;;

    # Super+W: straight to the wallpaper page; leaving it closes the window
    wallpaper)
        exec "$scripts/wallpicker.sh" ;;
    # Waybar's network icon: straight to the network app; quitting closes the window
    network|bluetooth)
        direct="$1" ;;
esac

# Run a terminal app from the System section, or say how to install it
tool() {
    cmd=$1; install=$2
    if command -v "$cmd" >/dev/null; then
        "$cmd"
    else
        clear
        menu_title "$cmd isn't installed"
        echo
        echo "Install it with:"
        echo "  $install"
        echo
        menu_dim "Press Enter to go back."
        read -r _ < /dev/tty
    fi
}
network_page()   { tool wlctl "paru -S wlctl-bin   (or yay -S wlctl-bin)"; }
bluetooth_page() { tool bluetui "sudo pacman -S bluetui"; }

case "$direct" in
    network) network_page; exit 0 ;;
    bluetooth) bluetooth_page; exit 0 ;;
esac

# --- pages -------------------------------------------------------------------------
# A setting's page, with live preview. Options on stdin.
#   choose <key> <title> <current value> [panel command, {} = the highlighted value]
choose() {
    key="$1"; title="$2"; now="$3"; panel="${4:-'$self' about '$key'}"
    opts=$(cat)
    start=$(printf '%s\n' "$opts" | grep -nx "$now" | cut -d: -f1)
    [ -n "$start" ] || start=1

    # Remember everything so Esc can undo
    cp "$bar" "$bar.undo"; cp "$dir/current" "$dir/current.undo"

    pick=$(printf '%s\n' "$opts" | vfzf \
        --border-label=" Settings › $title " \
        --header="j/k preview · Enter keep · Esc back · / search" \
        --preview "$panel" --preview-window 'right,50%,border-left' \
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

presets() { ls "$1"/*.json 2>/dev/null | xargs -rn1 basename | sed 's/\.json$//'; }

# One row of the main list: key, section (only on a section's first row), icon,
# label and current value. The key is hidden; fzf shows the rest.
row() {
    printf '%s\t\033[%sm%-11s\033[0m \033[%sm%s\033[0m  %-21s %s\n' \
        "$1" "$MENU_MUTED" "$2" "$MENU_ACCENT" "$3" "$4" "$5"
}

pos=1
while :; do
    theme=$(cat "$dir/current")
    wall=$(cat "$wallstate" 2>/dev/null)
    c=$(corners)
    [ "$c" = "theme" ] && c_show="theme ($(jq -r '.hyprland.rounding' "$dir/$theme.json")px)" || c_show="${c}px"
    o=$(term_opacity)
    [ "$o" = "theme" ] && o_show="theme ($(jq -r '((.ghostty.opacity // 0.9) * 100 | round | tostring) + "%"' "$dir/$theme.json"))" || o_show="$o"

    # icons: Font Awesome glyphs from the Nerd Font
    menu=$(
        row wallpaper        "BACKGROUND" "" "Wallpaper"        "$(basename "${wall:-none}")"
        row wallpaper_anim   ""           "" "Transition"       "$(anim_value)"
        row theme            "COLOURS"    "" "Theme"            "$theme"
        row apps             ""           "" "App colours"      "$(apps_value)"
        row icons            ""           "" "Icons"            "$(icons_value)"
        row folders          ""           "" "Folder colour"    "$(folders_value)"
        row rounding         "WINDOWS"    "" "Corners"          "$c_show"
        row window_animations    ""       "" "Window animations"    "$(win_anim)"
        row workspace_animations ""       "" "Workspace animations" "$(ws_anim)"
        row terminal_opacity ""           "" "Terminal opacity" "$o_show"
        row layout           "BAR"        "" "Preset"           "$(bar_value layout)"
        row style            ""           "" "Style"            "$(bar_value style)"
        row position         ""           "" "Position"         "$(bar_value position)"
        row floating         ""           "" "Floating"         "$(bar_value floating)"
        row network          "SYSTEM"     "" "Network"          "$(net_value)"
        row bluetooth        ""           "" "Bluetooth"        "$(bt_value)"
    )

    sel=$(printf '%s\n' "$menu" | vfzf \
        --border-label=" Settings " \
        --delimiter='\t' --with-nth=2.. \
        --header="j/k move · Enter change · Esc close · / search" \
        --preview "'$self' info {1}" --preview-window 'right,50%,border-left' \
        --bind "load:pos($pos)" \
        | cut -f1)
    [ -n "$sel" ] || exit 0
    # come back to the same row after a page
    pos=$(printf '%s\n' "$menu" | cut -f1 | grep -nx "$sel" | cut -d: -f1)

    case "$sel" in
        wallpaper)
            "$scripts/wallpicker.sh" ;;
        wallpaper_anim)
            printf 'grow\nouter\nwipe\nwave\nfade\nrandom\nnone\n' | choose wallpaper_anim "Transition" "$(anim_value)" ;;
        theme)
            # "Wallpaper" first (once there's a wallpaper to make it from), then the rest
            { [ -s "$wallstate" ] && echo Wallpaper
              presets "$dir" | grep -vx Wallpaper
            } | choose theme "Theme" "$theme" "'$self' swatch {}" ;;
        apps)
            app_choices | choose apps "App colours" "$(apps_value)" ;;
        icons)
            printf 'papirus\nbreeze\n' | choose icons "Icons" "$(icons_value)" ;;
        folders)
            folder_choices | choose folders "Folder colour" "$(folders_value)" ;;
        rounding)
            printf 'theme\n0\n4\n8\n12\n16\n24\n' | choose rounding "Corners" "$(corners)" ;;
        window_animations)
            # smooth (the default) first, then the rest
            { echo smooth; presets "$anims/Windows" | grep -vx smooth; } \
                | choose window_animations "Window animations" "$(win_anim)" "'$self' preset Windows {}" ;;
        workspace_animations)
            { echo smooth; presets "$anims/Workspaces" | grep -vx smooth; } \
                | choose workspace_animations "Workspace animations" "$(ws_anim)" "'$self' preset Workspaces {}" ;;
        terminal_opacity)
            printf 'theme\n100%%\n95%%\n90%%\n85%%\n80%%\n75%%\n70%%\n' | choose terminal_opacity "Terminal opacity" "$(term_opacity)" ;;
        layout)
            presets "$layouts" | choose layout "Bar preset" "$(bar_value layout)" "'$self' preset layout {}" ;;
        style)
            printf 'pills\nislands\nsolid\n' | choose style "Bar style" "$(bar_value style)" ;;
        position)
            printf 'top\nbottom\n' | choose position "Bar position" "$(bar_value position)" ;;
        floating)
            printf 'yes\nno\n' | choose floating "Floating bar" "$(bar_value floating)" ;;
        network)
            network_page ;;
        bluetooth)
            bluetooth_page ;;
    esac
done
