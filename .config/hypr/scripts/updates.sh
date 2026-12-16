#!/bin/sh
# Update checker for Waybar (custom/updates): official repos, AUR and Flatpak.
#   updates.sh        print Waybar JSON. Shows one icon when anything has an update,
#                     and nothing (the module hides) when you're up to date.
#   updates.sh run    update everything in a terminal (what clicking the icon does)
#
# Repos:   checkupdates (pacman-contrib). It uses a separate copy of the package
#          database, so checking never touches your system's.
# AUR:     Shelly (CachyOS's package manager) if installed, otherwise paru or yay.
# Flatpak: flatpak itself.
# Updating uses `shelly upgrade all` (repos + AUR + Flatpak in one go) when Shelly
# is installed, otherwise paru/yay/pacman followed by flatpak.

ICON="󰏕"

have() { command -v "$1" > /dev/null; }

aur_helper() {
    if have paru; then echo paru
    elif have yay; then echo yay
    fi
}

if [ "$1" = "run" ]; then
    if have shelly; then
        echo ":: Shelly: repos, AUR and Flatpak"
        shelly upgrade all
    else
        helper=$(aur_helper)
        echo ":: System and AUR"
        if [ -n "$helper" ]; then "$helper" -Syu; else sudo pacman -Syu; fi
        if have flatpak; then
            echo; echo ":: Flatpak"
            flatpak update
        fi
    fi
    pkill -RTMIN+9 waybar   # recheck straight away
    echo; printf 'Done. Press Enter to close.'
    read -r _
    exit 0
fi

count() { grep -c . 2> /dev/null || true; }

# AUR: number of pending updates, and which tool found them
aur=0; aur_src=""
if have shelly; then
    aur_src="Shelly"
    aur=$(shelly list-updates aur --json 2> /dev/null | jq 'if type == "array" then length else 0 end' 2> /dev/null)
    [ -n "$aur" ] || aur=0
else
    helper=$(aur_helper)
    if [ -n "$helper" ]; then
        aur_src="$helper"
        aur=$("$helper" -Qua 2> /dev/null | count)
    fi
fi

repo=0; flat=0
have checkupdates && repo=$(checkupdates 2> /dev/null | count)
have flatpak && flat=$(flatpak remote-ls --updates --columns=application 2> /dev/null | count)
total=$((repo + aur + flat))

if [ "$total" -eq 0 ]; then
    echo '{"text": "", "tooltip": "Up to date", "class": "none"}'
    exit 0
fi

tip="<b>$total update(s)</b>\nPackages: $repo"
[ -n "$aur_src" ] && tip="$tip\nAUR ($aur_src): $aur"
have flatpak && tip="$tip\nFlatpak: $flat"
have checkupdates || tip="$tip\n(install pacman-contrib for repo checks)"
tip="$tip\n\nClick to update"

jq -nc --arg text "<span size=\"x-large\">$ICON</span>" --arg tip "$tip" --arg total "$total" \
    '{text: $text, tooltip: ($tip | gsub("\\\\n"; "\n")), class: "pending", alt: $total}'
