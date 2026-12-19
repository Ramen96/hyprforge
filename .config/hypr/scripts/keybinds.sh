#!/bin/sh
# Keybind cheat sheet (Super + /). Runs inside a floating Ghostty window.
#
# The list comes from Hyprland itself (hyprctl binds -j), so it always matches the
# config. Each line is a bind's description, written "Category: what it does" in the
# bind's options, e.g. { description = "Apps: Browser" }. Binds without one show up
# under "Other" with their raw dispatcher, so a missing description is easy to spot.
#
#   j / k  (or arrows)   scroll           g / G   top / bottom
#   /                    search (Esc clears it)
#   q or Esc             close
# Needs fzf 0.59 or newer.

# fzf runs its commands with $SHELL; fish can't run them
export SHELL=/bin/sh

# Category order in the list. Anything else goes after these, then "Other".
ORDER='["Apps","Windows","Workspaces","Look","Media","System"]'

list() {
    hyprctl binds -j | jq -r --argjson order "$ORDER" '
        # modmask bits: Shift 1, Ctrl 4, Alt 8, Super 64
        def mods($m): [[64, "Super"], [4, "Ctrl"], [8, "Alt"], [1, "Shift"]]
            | map(select((($m / .[0]) | floor) % 2 == 1) | .[1]);

        def keyname: {
            "mouse:272": "Left drag", "mouse:273": "Right drag", "mouse:274": "Middle click",
            "mouse_down": "Scroll down", "mouse_up": "Scroll up",
            "Return": "Enter", "Escape": "Esc", "space": "Space", "grave": "`",
            "slash": "/", "backslash": "\\", "comma": ",", "period": ".", "minus": "-",
            "equal": "=", "Tab": "Tab", "Print": "Print",
            "XF86AudioRaiseVolume": "Volume up key", "XF86AudioLowerVolume": "Volume down key",
            "XF86AudioMute": "Mute key", "XF86AudioMicMute": "Mic mute key",
            "XF86MonBrightnessUp": "Brightness up key", "XF86MonBrightnessDown": "Brightness down key",
            "XF86AudioNext": "Next key", "XF86AudioPrev": "Previous key",
            "XF86AudioPlay": "Play key", "XF86AudioPause": "Pause key"
        }[.] // (if length == 1 then ascii_upcase else . end);

        def pad($n): . + (if $n > length then " " * ($n - length) else "" end);

        [ to_entries[]
          | .key as $i | .value
          | (if (.description // "") != "" then .description else null end) as $d
          | { i: $i,
              group: ($d // "#\($i)"),
              cat:  (if $d and ($d | test(": ")) then ($d | sub(": .*$"; "")) else (if $d then "General" else "Other" end) end),
              text: (if $d then ($d | sub("^[^:]*: "; "")) else "\(.dispatcher) \(.arg)" end),
              mods: (mods(.modmask) | join(" + ")),
              key:  (.key | keyname) } ]
        | group_by(.group)
        | map(.[0] + { keys:
              ( if length > 2 then "\(.[0].key) … \(.[-1].key)"   # 1 … 0 for the workspace row
                else map(.key) | join(" / ") end ) })
        | map(. + { combo: ([.mods, .keys] | map(select(. != "")) | join(" + ")) })
        | (map(.combo | length) | max) as $w
        | sort_by([ (.cat as $c | if $c == "Other" then 999 else ($order | index($c)) // 998 end), .i ])
        | .[]
        | "\u001b[2m\(.cat | pad(11))\u001b[0m  \u001b[1m\(.combo | pad($w))\u001b[0m   \(.text)"
    '
}

# fzf with the same vim-style keys as the look menu: the search box starts hidden,
# / shows it, Esc hides it again (or closes if it's already hidden).
VIM_KEYS="j,k,g,G,l,h,q,/"
# the look menu's theme colours (Themes/targets/menu.lua), so both windows match
MENU_FZF_COLORS=""
[ -f "$HOME/.cache/hyprforge/menu.sh" ] && . "$HOME/.cache/hyprforge/menu.sh"
list | fzf --ansi --exact --layout=reverse --no-info --no-input --no-sort --cycle \
    --border=rounded --border-label=" Keybinds " --border-label-pos=3 --padding=1,2 \
    --highlight-line --pointer='▌' ${MENU_FZF_COLORS:+--color="$MENU_FZF_COLORS"} \
    --header "j/k scroll  ·  / search  ·  q close" --header-first \
    --bind "j:down,k:up,g:first,G:last,q:abort,h:abort,l:ignore,enter:ignore" \
    --bind "/:show-input+unbind($VIM_KEYS)" \
    --bind "esc:clear-query+transform:if [ \"\$FZF_INPUT_STATE\" = hidden ]; then echo abort; else echo 'hide-input+rebind($VIM_KEYS)'; fi" \
    > /dev/null
