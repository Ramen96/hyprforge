#!/usr/bin/env bash
# hyprforge installer, for Arch-based systems (made on CachyOS):
#
#   curl -fsSL https://raw.githubusercontent.com/Ramen96/hyprforge/main/install.sh | bash
#
# What it does, after asking which browser you want, showing the plan and asking:
#   1. installs the packages with pacman (any your repos don't have are skipped and listed),
#      plus your browser (from the AUR with paru or yay if that's the only place it is)
#   2. clones the repo to ~/hyprforge, or updates it if it's already there (with the
#      Neovim config, a submodule from github.com/Ramen96/nvim)
#   3. moves configs that would be in the way to ~/hyprforge-backup/<date>/
#   4. links everything into ~/.config with GNU Stow
#   5. sets up Neovim with the nvim repo's own installer (.config/nvim/install-linux.sh)
#   6. makes ~/Pictures/Wallpapers and sets Nautilus to open folders
# Safe to run again: it only installs what's missing and only moves what's in the way.
#
# Settings (environment variables):
#   HYPRFORGE_DIR   where the repo goes (default ~/hyprforge)
#   HYPRFORGE_REPO  where to clone from (default the GitHub repo)
#   HYPRFORGE_YES=1 don't ask, just go (for when there's no terminal to ask on)
#   HYPRFORGE_BROWSER  browser to set up without asking: zen, brave, firefox, librewolf,
#                      floorp, chromium, ungoogled, vivaldi or chrome
#   NVIM_NO_AI=1    set up Neovim without Claude Code and the Avante bridge

set -euo pipefail

REPO=${HYPRFORGE_REPO:-https://github.com/Ramen96/hyprforge.git}
DIR=${HYPRFORGE_DIR:-$HOME/hyprforge}
BACKUP="$HOME/hyprforge-backup/$(date +%Y-%m-%d_%H%M%S)"

# Everything the setup uses. Same list as the README's "Install everything".
PACKAGES=(
    # Hyprland and its tools
    hyprland hyprlock hypridle hyprshot hyprshutdown hyprsunset hyprpolkitagent polkit
    # bar, launcher, notifications, terminal, wallpaper
    waybar fuzzel swaync libnotify ghostty awww chafa fastfetch
    # scripts and the theme system
    git stow jq fzf entr python imagemagick cliphist wl-clipboard xorg-xrdb xdg-utils pacman-contrib
    # audio, media, hardware
    pipewire pipewire-pulse wireplumber pavucontrol playerctl brightnessctl
    bluez bluez-utils blueman upower power-profiles-daemon
    # fonts, GTK and Qt app theming, icons
    ttf-jetbrains-mono-nerd plasma-integration plasma-workspace breeze breeze-gtk breeze-icons papirus-icon-theme
    # apps (steam needs the multilib repo, which CachyOS has on by default)
    nautilus gvfs mission-center steam bluetui
    # (Neovim's packages are installed by its own installer, step 5)
    # CachyOS's package manager, for the updates icon (skipped elsewhere: paru or yay work too)
    shelly
)

# From the AUR, installed with paru or yay if you have one (the settings menu's
# Network page uses wlctl)
AUR_PACKAGES=(wlctl-bin)

# Browsers the installer offers: key | name | packages (first one your repos or the
# AUR have) | commands it may install as (the first one found is used)
BROWSERS=(
    "zen|Zen|zen-browser-bin zen-browser|zen-browser"
    "brave|Brave|brave-bin brave-browser|brave brave-browser"
    "firefox|Firefox|firefox|firefox"
    "librewolf|LibreWolf|librewolf librewolf-bin|librewolf"
    "floorp|Floorp|floorp floorp-bin|floorp"
    "chromium|Chromium|chromium|chromium"
    "ungoogled|Ungoogled Chromium|ungoogled-chromium ungoogled-chromium-bin|chromium ungoogled-chromium"
    "vivaldi|Vivaldi|vivaldi|vivaldi vivaldi-stable"
    "chrome|Google Chrome|google-chrome|google-chrome-stable google-chrome"
)
LOCAL="$DIR/.config/hypr/Default_Apps/local.lua"   # git-ignored, your own picks

bold=$'\e[1m' red=$'\e[31m' green=$'\e[32m' yellow=$'\e[33m' reset=$'\e[0m'
say()  { printf '%s==>%s %s\n' "$bold" "$reset" "$*"; }
ok()   { printf '  %s✓%s %s\n' "$green" "$reset" "$*"; }
warn() { printf '  %s!%s %s\n' "$yellow" "$reset" "$*"; }
die()  { printf '%serror:%s %s\n' "$red" "$reset" "$*" >&2; exit 1; }

# --- checks ---------------------------------------------------------------------
[ "$(id -u)" -ne 0 ] || die "run this as your normal user, not root. It asks for sudo when it needs it."
command -v pacman >/dev/null || die "this installer is for Arch-based systems (no pacman found)."
command -v sudo >/dev/null || die "sudo is needed to install packages."

# An AUR helper, for browsers that are only in the AUR
aur=""
for h in paru yay; do command -v "$h" >/dev/null && { aur=$h; break; }; done

# Ask on the terminal itself: with curl | bash the script is on stdin
asking=0
if [ "${HYPRFORGE_YES:-}" != 1 ]; then
    if ! { exec 3</dev/tty; } 2>/dev/null; then
        die "no terminal to ask on. Run it from a terminal, or set HYPRFORGE_YES=1."
    fi
    asking=1
fi

# --- browser ----------------------------------------------------------------------
# Sets: b_name, b_pkg (repo package or ""), b_aur (AUR package or ""), b_cmds
current=""
[ -f "$LOCAL" ] && current=$(sed -n 's/^[[:space:]]*browser = "\(.*\)",*$/\1/p' "$LOCAL" | head -1)

browser_status() {   # installed / repo:<pkg> / aur:<pkg> / none
    local pkgs=$1 cmds=$2 c p
    for c in $cmds; do command -v "$c" >/dev/null && { echo installed; return; }; done
    for p in $pkgs; do pacman -Si "$p" >/dev/null 2>&1 && { echo "repo:$p"; return; }; done
    [ -n "$aur" ] && { echo "aur:${pkgs%% *}"; return; }
    echo none
}

choice="${HYPRFORGE_BROWSER:-}"
if [ $asking -eq 1 ] && [ -z "$choice" ]; then
    echo
    printf '%sWhich browser should Super + B open?%s\n' "$bold" "$reset"
    i=0
    for b in "${BROWSERS[@]}"; do
        IFS='|' read -r _ name pkgs cmds <<<"$b"
        i=$((i + 1))
        case $(browser_status "$pkgs" "$cmds") in
            installed) tag="installed" ;;
            repo:*)    tag="" ;;
            aur:*)     tag="from the AUR with $aur" ;;
            none)      tag="AUR only: needs paru or yay" ;;
        esac
        printf '  %2d) %-20s %s\n' "$i" "$name" "${tag:+($tag)}"
    done
    if [ -n "$current" ]; then
        printf '   0) keep the current one (%s)\n' "$current"
    else
        printf '   0) none: use your system'\''s default browser\n'
    fi
    while :; do
        printf 'Browser [0]: '
        read -r pick <&3 || pick=0
        pick=${pick:-0}
        case "$pick" in
            0) choice=""; break ;;
            *[!0-9]*) ;;
            *) if [ "$pick" -le ${#BROWSERS[@]} ]; then
                   choice=$(cut -d'|' -f1 <<<"${BROWSERS[$((pick - 1))]}"); break
               fi ;;
        esac
        echo "  pick a number from the list"
    done
fi

b_name="" b_pkg="" b_aur="" b_cmds="" b_state=""
if [ -n "$choice" ]; then
    for b in "${BROWSERS[@]}"; do
        IFS='|' read -r key name pkgs cmds <<<"$b"
        [ "$key" = "$choice" ] || continue
        b_name=$name b_cmds=$cmds
        b_state=$(browser_status "$pkgs" "$cmds")
        case $b_state in
            repo:*) b_pkg=${b_state#repo:} ;;
            aur:*)  b_aur=${b_state#aur:} ;;
        esac
    done
    [ -n "$b_name" ] || die "unknown browser '$choice'. Pick one of: zen brave firefox librewolf floorp chromium ungoogled vivaldi chrome"
fi

# Which packages your repos have. pacman -Si reads the local package lists, so
# nothing is downloaded yet.
available=() missing=()
for p in "${PACKAGES[@]}"; do
    if pacman -Si "$p" >/dev/null 2>&1; then available+=("$p"); else missing+=("$p"); fi
done

# Configs that would be in the way: anything in ~/.config with the same name as a
# folder in the repo that isn't already linked to it.
conflicts=()
if [ -d "$DIR/.config" ]; then
    for src in "$DIR"/.config/*; do
        dst="$HOME/.config/$(basename "$src")"
        if [ -e "$dst" ] || [ -L "$dst" ]; then
            [ "$(readlink -f "$dst")" = "$(readlink -f "$src")" ] || conflicts+=("$dst")
        fi
    done
fi

# --- the plan -------------------------------------------------------------------
echo
printf '%shyprforge installer%s\n\n' "$bold" "$reset"
echo "  Packages:  ${#available[@]} to install with pacman (already installed ones are skipped)"
[ ${#missing[@]} -eq 0 ] || echo "             not in your repos, skipped: ${missing[*]}"
if [ -n "$aur" ]; then
    echo "  AUR:       ${AUR_PACKAGES[*]} with $aur, if not installed yet"
else
    echo "  AUR:       ${AUR_PACKAGES[*]} skipped (needs paru or yay)"
fi
if [ -d "$DIR/.git" ]; then
    echo "  Repo:      update $DIR"
else
    echo "  Repo:      clone to $DIR"
fi
if [ -d "$DIR/.config" ]; then
    if [ ${#conflicts[@]} -eq 0 ]; then
        echo "  Configs:   nothing in the way"
    else
        echo "  Configs:   move these to $BACKUP:"
        printf '             %s\n' "${conflicts[@]}"
    fi
else
    echo "  Configs:   anything in ~/.config that's in the way goes to $BACKUP"
fi
echo "  Then:      link everything into ~/.config with Stow"
if [ -n "${NVIM_NO_AI:-}" ]; then
    echo "  Neovim:    its packages and plugins, with .config/nvim/install-linux.sh"
else
    echo "  Neovim:    its packages, plugins, Claude Code and the Avante bridge, with .config/nvim/install-linux.sh"
fi
if [ -n "$b_name" ]; then
    case $b_state in
        installed) echo "  Browser:   $b_name (already installed), opened with Super + B" ;;
        repo:*)    echo "  Browser:   install $b_name ($b_pkg) and open it with Super + B" ;;
        aur:*)     echo "  Browser:   install $b_name from the AUR with $aur ($b_aur), open it with Super + B" ;;
        none)      echo "  Browser:   $b_name for Super + B. It's only in the AUR, so install it yourself" ;;
    esac
elif [ -n "$current" ]; then
    echo "  Browser:   keep $current"
else
    echo "  Browser:   Super + B opens your system's default browser"
fi
echo

if [ $asking -eq 1 ]; then
    printf 'Go ahead? [y/N] '
    read -r answer <&3 || answer=
    case "$answer" in [yY]*) ;; *) echo "Nothing changed."; exit 0 ;; esac
fi

# --- 1. packages ----------------------------------------------------------------
say "Installing packages"
if [ ${#available[@]} -gt 0 ]; then
    sudo pacman -S --needed --noconfirm "${available[@]}"
fi
ok "packages done"

# The browser on its own, so a conflict (ungoogled-chromium vs chromium, say) can't
# stop everything else from installing
if [ -n "$b_pkg" ]; then
    say "Installing $b_name"
    sudo pacman -S --needed --noconfirm "$b_pkg" || warn "couldn't install $b_pkg. Install it yourself, Super + B is set up for it."
elif [ -n "$b_aur" ]; then
    if [ $asking -eq 1 ]; then
        say "Installing $b_name from the AUR with $aur"
        "$aur" -S --needed "$b_aur" <&3 || warn "couldn't install $b_aur. Install it yourself, Super + B is set up for it."
    else
        warn "$b_name is in the AUR: install it with '$aur -S $b_aur' (not done without a terminal)"
    fi
fi

# AUR packages, the same way: with paru or yay, and only when there's a terminal
# for their prompts
aur_missing=()
for p in "${AUR_PACKAGES[@]}"; do
    pacman -Q "$p" >/dev/null 2>&1 || aur_missing+=("$p")
done
if [ ${#aur_missing[@]} -gt 0 ]; then
    if [ -n "$aur" ] && [ $asking -eq 1 ]; then
        say "Installing from the AUR with $aur: ${aur_missing[*]}"
        "$aur" -S --needed "${aur_missing[@]}" <&3 || warn "couldn't install ${aur_missing[*]}"
    else
        missing+=("${aur_missing[@]}")
    fi
fi

# --- 2. the repo ----------------------------------------------------------------
if [ -d "$DIR/.git" ]; then
    say "Updating $DIR"
    git -C "$DIR" pull --ff-only || warn "couldn't fast-forward (local changes?). Carrying on with what's there."
    # Neovim used to be a plain folder in the repo. Files git doesn't track can keep that
    # folder around after the pull, and the submodule can't be checked out over it.
    if [ -d "$DIR/.config/nvim" ] && [ ! -e "$DIR/.config/nvim/.git" ] && [ -f "$DIR/.gitmodules" ]; then
        mkdir -p "$BACKUP"
        mv "$DIR/.config/nvim" "$BACKUP/nvim-old-folder"
        ok "moved the old Neovim folder to $BACKUP/nvim-old-folder"
    fi
    git -C "$DIR" submodule update --init --recursive || warn "couldn't check out the Neovim config (submodule)"
else
    [ ! -e "$DIR" ] || die "$DIR exists but isn't a git repo. Move it and run this again."
    say "Cloning to $DIR"
    git clone --recurse-submodules "$REPO" "$DIR"
fi

# --- 3. move what's in the way ---------------------------------------------------
mkdir -p "$HOME/.config"
moved=0
for src in "$DIR"/.config/*; do
    dst="$HOME/.config/$(basename "$src")"
    if [ -e "$dst" ] || [ -L "$dst" ]; then
        if [ "$(readlink -f "$dst")" != "$(readlink -f "$src")" ]; then
            [ $moved -eq 1 ] || { say "Moving old configs to $BACKUP"; mkdir -p "$BACKUP"; moved=1; }
            mv "$dst" "$BACKUP/"
            ok "$(basename "$dst")"
        fi
    fi
done

# --- 4. link ---------------------------------------------------------------------
say "Linking into ~/.config"
stow -d "$DIR" -t "$HOME" --restow .
ok "linked"

# --- 5. Neovim --------------------------------------------------------------------
# The config is its own repo (a submodule), with its own installer for its packages,
# Claude Code and plugins. It sees the submodule and leaves the config itself alone.
nvim_installer="$DIR/.config/nvim/install-linux.sh"
if [ -f "$nvim_installer" ]; then
    say "Setting up Neovim"
    NVIM_YES=1 bash "$nvim_installer" || warn "Neovim setup had a problem. Run 'bash $nvim_installer' to see it."
else
    warn "the Neovim config isn't checked out. Run 'git -C $DIR submodule update --init', then 'bash $nvim_installer'."
fi

# --- 6. first-run bits -------------------------------------------------------------
# Super + B: the browser goes in Default_Apps/local.lua (git-ignored), as the first
# command it installed as (or its usual one, if it isn't installed yet)
if [ -n "$b_name" ]; then
    cmd=""
    for c in $b_cmds; do command -v "$c" >/dev/null && { cmd=$c; break; }; done
    cmd=${cmd:-${b_cmds%% *}}
    if [ -f "$LOCAL" ] && grep -q '^[[:space:]]*browser = ' "$LOCAL"; then
        sed -i "s|^\([[:space:]]*\)browser = .*|\1browser = \"$cmd\",|" "$LOCAL"
    elif [ -f "$LOCAL" ] && grep -q '^return {' "$LOCAL"; then
        sed -i "s|^return {|return {\n\tbrowser = \"$cmd\",|" "$LOCAL"
    else
        printf -- '-- Your own picks: overrides Default_Apps/app.lua. Git-ignored, so it stays yours.\n-- install.sh writes the browser here when it asks.\nreturn {\n\tbrowser = "%s",\n}\n' "$cmd" > "$LOCAL"
    fi
    ok "Super + B opens $b_name ($cmd)"
fi

mkdir -p "$HOME/Pictures/Wallpapers"
if command -v xdg-mime >/dev/null; then
    xdg-mime default org.gnome.Nautilus.desktop inode/directory 2>/dev/null || true
fi

# --- done -----------------------------------------------------------------------
echo
printf '%sDone.%s\n\n' "$green$bold" "$reset"
if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && command -v hyprctl >/dev/null; then
    hyprctl reload >/dev/null && ok "Hyprland reloaded"
else
    echo "  Log in to Hyprland to start."
fi
echo "  Put some images in ~/Pictures/Wallpapers, then pick one with Super + W."
echo "  Super + Shift + T opens the look menu, Super + / lists every keybind."
[ $moved -eq 0 ] || echo "  Your old configs are in $BACKUP."
if [ ${#missing[@]} -gt 0 ]; then
    echo
    warn "Not installed (not in your repos): ${missing[*]}"
    echo "    Everything else works without them. On plain Arch, hyprshutdown is in the AUR"
    echo "    (paru -S hyprshutdown), shelly is CachyOS-only (the updates icon uses paru or yay"
    echo "    instead), steam needs the multilib repo turned on in /etc/pacman.conf, and"
    echo "    wlctl-bin is in the AUR (paru -S wlctl-bin), for the settings menu's Network page."
fi
