#!/usr/bin/env bash
# hyprforge installer, for Arch-based systems (made on CachyOS):
#
#   curl -fsSL https://raw.githubusercontent.com/Ramen96/hyprforge/main/install.sh | bash
#
# What it does, after showing the plan and asking:
#   1. installs the packages with pacman (any your repos don't have are skipped and listed)
#   2. clones the repo to ~/hyprforge, or updates it if it's already there
#   3. moves configs that would be in the way to ~/hyprforge-backup/<date>/
#   4. links everything into ~/.config with GNU Stow
#   5. makes ~/Pictures/Wallpapers and sets Nautilus to open folders
# Safe to run again: it only installs what's missing and only moves what's in the way.
#
# Settings (environment variables):
#   HYPRFORGE_DIR   where the repo goes (default ~/hyprforge)
#   HYPRFORGE_REPO  where to clone from (default the GitHub repo)
#   HYPRFORGE_YES=1 don't ask, just go (for when there's no terminal to ask on)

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
    # apps
    nautilus gvfs mission-center
    # Neovim (LazyVim) and what its plugins build with
    neovim ripgrep fd tree-sitter-cli lazygit gcc make unzip nodejs npm clang cmake
    # CachyOS's package manager, for the updates icon (skipped elsewhere: paru or yay work too)
    shelly
)

bold=$'\e[1m' red=$'\e[31m' green=$'\e[32m' yellow=$'\e[33m' reset=$'\e[0m'
say()  { printf '%s==>%s %s\n' "$bold" "$reset" "$*"; }
ok()   { printf '  %s✓%s %s\n' "$green" "$reset" "$*"; }
warn() { printf '  %s!%s %s\n' "$yellow" "$reset" "$*"; }
die()  { printf '%serror:%s %s\n' "$red" "$reset" "$*" >&2; exit 1; }

# --- checks ---------------------------------------------------------------------
[ "$(id -u)" -ne 0 ] || die "run this as your normal user, not root. It asks for sudo when it needs it."
command -v pacman >/dev/null || die "this installer is for Arch-based systems (no pacman found)."
command -v sudo >/dev/null || die "sudo is needed to install packages."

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
echo

if [ "${HYPRFORGE_YES:-}" != 1 ]; then
    # curl | bash: the script is on stdin, so ask on the terminal itself
    if ! { exec 3</dev/tty; } 2>/dev/null; then
        die "no terminal to ask on. Run it from a terminal, or set HYPRFORGE_YES=1."
    fi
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

# --- 2. the repo ----------------------------------------------------------------
if [ -d "$DIR/.git" ]; then
    say "Updating $DIR"
    git -C "$DIR" pull --ff-only || warn "couldn't fast-forward (local changes?). Carrying on with what's there."
else
    [ ! -e "$DIR" ] || die "$DIR exists but isn't a git repo. Move it and run this again."
    say "Cloning to $DIR"
    git clone "$REPO" "$DIR"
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

# --- 5. first-run bits -------------------------------------------------------------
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
    echo "    (paru -S hyprshutdown), and shelly is CachyOS-only (the updates icon uses paru or yay instead)."
fi
