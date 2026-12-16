# Shared by the look menu's pages (sourced, not run), so every page has the same keys.
#
# fzf with vim-style navigation. The search box starts hidden; / shows it and frees
# the letter keys for typing, Esc hides it again (or goes back if it's already hidden).
#   j / k  (or arrows)   move               g / G   first / last
#   l or Enter           select             h, q or Esc   back
#   /                    search
# Needs fzf 0.59 or newer.

# fzf runs its commands with $SHELL; fish can't run them
export SHELL=/bin/sh

VIM_KEYS="j,k,g,G,l,h,q,/"

vfzf() {
    fzf --layout=reverse --no-info --cycle --no-input \
        --bind "j:down,k:up,g:first,G:last,l:accept,h:abort,q:abort" \
        --bind "/:show-input+unbind($VIM_KEYS)" \
        --bind "esc:clear-query+transform:if [ \"\$FZF_INPUT_STATE\" = hidden ]; then echo abort; else echo 'hide-input+rebind($VIM_KEYS)'; fi" \
        "$@"
    vfzf_status=$?
    # An image preview stays on screen after fzf exits (kitty graphics), so clear it
    printf '\033_Ga=d,d=A\033\\' > /dev/tty
    return $vfzf_status
}
