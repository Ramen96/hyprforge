-------------------
---- AUTOSTART ----
-------------------

-- See https://wiki.hypr.land/configuring/core/autostart/

-- Autostart necessary processes (like notifications daemons, status bars, etc.)
-- Or execute your favorite apps at launch like this:
--
local app = require("Default_Apps.app")

hl.on("hyprland.start", function()
	hl.exec_cmd("echo 'Xft.dpi: 144' | xrdb -merge")
	hl.exec_cmd("steam -silent")
	hl.exec_cmd("waybar & hyprpaper")
	hl.exec_cmd(app.browser)
	hl.exec_cmd("wl-paste --watch cliphist store")
	hl.exec_cmd("hypredle")
	hl.exec_cmd("blueman-applet")
	hl.exec_cmd("sh -c 'ls ~/.config/hypr/Themes/* | entr -n hyprctl reload'")
	hl.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 1.0")
	hl.exec_cmd("gsettings set org.gnome.desktop.interface gtk-theme 'Breeze'")
	hl.exec_cmd("gsettings set org.gnome.desktop.interface icon-theme 'breeze'")
	hl.exec_cmd("gsettings set org.gnome.desktop.interface cursor-theme 'breeze_cursors'")
	hl.exec_cmd("gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'")
	hl.exec_cmd("~/.config/hypr/scripts/xdpi.sh")
	hl.exec_cmd("sh -c 'ls ~/.config/hypr/Themes/*.json | entr -n hyprctl dispatch \"HyprforgeApplyLook()\"'")
	hl.exec_cmd("awww-daemon")
	hl.exec_cmd("sh -c 'sleep 1; awww img \"$(cat ~/.cache/hyprforge/wallpaper)\"'")
	hl.exec_cmd("swaync")
end)
