#!/bin/sh
# Update checker for Waybar (custom/updates): official repos, AUR and Flatpak.
#   updates.sh        print Waybar JSON. Shows one icon when anything has an update,
#                     and nothing (the module hides) when you're up to date.
#   updates.sh run    update everything in a terminal (what clicking the icon does)
#
# Official repos are checked with checkupdates (from pacman-contrib), which uses a
# separate copy of the package database, so it never touches your system's.

ICON="󰏕"

aur_helper() {
    if command -v paru > /dev/null; then echo paru
    elif command -v yay > /dev/null; then echo yay
    fi
}

if [ "$1" = "run" ]; then
    helper=$(aur_helper)
    echo ":: System and AUR"
    if [ -n "$helper" ]; then "$helper" -Syu; else sudo pacman -Syu; fi
    if command -v flatpak > /dev/null; then
        echo; echo ":: Flatpak"
        flatpak update
    fi
    pkill -RTMIN+9 waybar   # recheck straight away
    echo; printf 'Done. Press Enter to close.'
    read -r _
    exit 0
fi

count() { grep -c . 2> /dev/null || true; }

repo=0; aur=0; flat=0
command -v checkupdates > /dev/null && repo=$(checkupdates 2> /dev/null | count)
helper=$(aur_helper)
[ -n "$helper" ] && aur=$("$helper" -Qua 2> /dev/null | count)
command -v flatpak > /dev/null && flat=$(flatpak remote-ls --updates --columns=application 2> /dev/null | count)
total=$((repo + aur + flat))

if [ "$total" -eq 0 ]; then
    echo '{"text": "", "tooltip": "Up to date", "class": "none"}'
    exit 0
fi

tip="<b>$total update(s)</b>\nPackages: $repo"
[ -n "$helper" ] && tip="$tip\nAUR ($helper): $aur"
command -v flatpak > /dev/null && tip="$tip\nFlatpak: $flat"
command -v checkupdates > /dev/null || tip="$tip\n(install pacman-contrib for repo checks)"
tip="$tip\n\nClick to update"

jq -nc --arg text "<span size=\"x-large\">$ICON</span>" --arg tip "$tip" --arg total "$total" \
    '{text: $text, tooltip: ($tip | gsub("\\\\n"; "\n")), class: "pending", alt: $total}'
