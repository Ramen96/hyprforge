# Shared by the look menu's pages (sourced, not run), so every page looks and
# behaves the same.
#
# fzf with vim-style navigation. The search box starts hidden; / shows it and frees
# the letter keys for typing, Esc hides it again (or goes back if it's already hidden).
#   j / k  (or arrows)   move               g / G   first / last
#   l or Enter           select             h, q or Esc   back
#   /                    search
# Colours come from the active theme (the theme loader's menu target writes them).
# Callers add a title with --border-label, e.g. " Look › Theme ".
# Needs fzf 0.59 or newer.

# fzf runs its commands with $SHELL; fish can't run them
export SHELL=/bin/sh

VIM_KEYS="j,k,g,G,l,h,q,/"

# MENU_FZF_COLORS, MENU_ACCENT, MENU_MUTED (Themes/targets/menu.lua)
MENU_FZF_COLORS="" MENU_ACCENT="1" MENU_MUTED="2"
[ -f "$HOME/.cache/hyprforge/menu.sh" ] && . "$HOME/.cache/hyprforge/menu.sh"

vfzf() {
    fzf --layout=reverse --no-info --cycle --no-input --ansi \
        --border=rounded --border-label-pos=3 --padding=1,2 \
        --highlight-line --pointer='▌' --marker='•' --prompt='  / ' \
        ${MENU_FZF_COLORS:+--color="$MENU_FZF_COLORS"} \
        --bind "j:down,k:up,g:first,G:last,l:accept,h:abort,q:abort" \
        --bind "/:show-input+unbind($VIM_KEYS)" \
        --bind "esc:clear-query+transform:if [ \"\$FZF_INPUT_STATE\" = hidden ]; then echo abort; else echo 'hide-input+rebind($VIM_KEYS)'; fi" \
        "$@"
    vfzf_status=$?
    # An image preview stays on screen after fzf exits (kitty graphics), so clear it
    printf '\033_Ga=d,d=A\033\\' > /dev/tty
    return $vfzf_status
}

# Text helpers for previews: a bold accent title, muted text
menu_title() { printf '\033[1;%sm%s\033[0m\n' "$MENU_ACCENT" "$1"; }
menu_dim()   { printf '\033[%sm%s\033[0m\n' "$MENU_MUTED" "$1"; }
