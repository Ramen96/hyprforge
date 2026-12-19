-------------------
---- AUTOSTART ----
-------------------

-- See https://wiki.hypr.land/configuring/core/autostart/

-- Autostart necessary processes (like notifications daemons, status bars, etc.)
-- Or execute your favorite apps at launch like this:
--
local app = require("Default_Apps.app")

hl.on("hyprland.start", function()
	-- Keep Ghostty running in the background with no window, so a new terminal
	-- (Super+Return runs plain "ghostty") opens in it straight away instead of
	-- starting the whole app each time. Windows opened with --class or -e, like
	-- the look menu, still get their own Ghostty.
	hl.exec_cmd("ghostty --gtk-single-instance=true --initial-window=false --quit-after-last-window-closed=false")
	hl.exec_cmd("swaync")
	hl.exec_cmd("steam -silent")
	hl.exec_cmd("waybar")
	hl.exec_cmd("wl-paste --watch cliphist store")
	hl.exec_cmd("hypridle")
	hl.exec_cmd("blueman-applet")
	hl.exec_cmd("gsettings set org.gnome.desktop.interface cursor-theme 'breeze_cursors'")
	hl.exec_cmd("~/.config/hypr/scripts/xdpi.sh")
	hl.exec_cmd("~/.config/hypr/scripts/nightshift.sh auto")
	hl.exec_cmd("sh -c 'ls ~/.config/hypr/Themes/*.json | entr -n hyprctl dispatch \"HyprforgeApplyLook()\"'")
	hl.exec_cmd("awww-daemon")
	hl.exec_cmd("sh -c 'sleep 1; awww img \"$(cat ~/.cache/hyprforge/wallpaper)\"'")
end)
