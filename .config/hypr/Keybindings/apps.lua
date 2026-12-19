local app = require("Default_Apps.app")
local mainMod = "SUPER"

hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(app.fileManager), { description = "Apps: File manager" })
hl.bind(mainMod .. " + F", hl.dsp.window.float({ action = "toggle" }), { description = "Windows: Toggle floating" })
hl.bind(mainMod .. " + N", hl.dsp.exec_cmd("swaync-client -t -sw"), { description = "System: Notification centre" })
hl.bind(mainMod .. " + SHIFT + N", hl.dsp.exec_cmd("~/.config/hypr/scripts/nightshift.sh"), { description = "System: Night shift on/off" })
hl.bind(mainMod .. " + Space", hl.dsp.exec_cmd(app.menu), { description = "Apps: Launcher" })
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.exec_cmd("hyprshot -m region --clipboard-only"), { description = "Apps: Screenshot a region to the clipboard" })
hl.bind(mainMod .. " + V", hl.dsp.exec_cmd("cliphist list | fuzzel --dmenu | wl-copy"), { description = "Apps: Clipboard history" })
hl.bind("CTRL + ALT + Q", hl.dsp.exec_cmd("hyprlock"), { description = "System: Lock screen" })
hl.bind(mainMod .. " + B", hl.dsp.exec_cmd(app.browser), { description = "Apps: Browser" })
hl.bind(mainMod .. " + Escape", hl.dsp.exec_cmd("~/.config/hypr/scripts/powermenu.sh"), { description = "System: Power menu" })
hl.bind(
	mainMod .. " + SHIFT + T",
	hl.dsp.exec_cmd("ghostty --class=com.hyprforge.themepicker -e ~/.config/hypr/scripts/themepicker.sh"),
	{ description = "Look: Settings (wallpaper, theme, animations, bar, network, Bluetooth)" }
)
hl.bind(
	mainMod .. " + W",
	hl.dsp.exec_cmd("ghostty --class=com.hyprforge.themepicker -e ~/.config/hypr/scripts/themepicker.sh wallpaper"),
	{ description = "Look: Settings, on the wallpaper page" }
)
hl.bind(
	mainMod .. " + slash",
	hl.dsp.exec_cmd("ghostty --class=com.hyprforge.keybinds -e ~/.config/hypr/scripts/keybinds.sh"),
	{ description = "System: Keybind cheat sheet (this window)" }
)
