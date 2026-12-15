local app = require("Default_Apps.app")
local mainMod = "SUPER"

hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(app.fileManager))
hl.bind(mainMod .. " + F", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + N", hl.dsp.exec_cmd("swaync-client -t -sw"))
hl.bind(mainMod .. " + SHIFT + N", hl.dsp.exec_cmd("~/.config/hypr/scripts/nightshift.sh"))
hl.bind(mainMod .. " + Space", hl.dsp.exec_cmd(app.menu))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.exec_cmd("hyprshot -m region --clipboard-only"))
hl.bind(mainMod .. " + V", hl.dsp.exec_cmd("cliphist list | fuzzel --dmenu | wl-copy"))
hl.bind("CTRL + ALT + Q", hl.dsp.exec_cmd("hyprlock"))
hl.bind(mainMod .. " + B", hl.dsp.exec_cmd(app.browser))
hl.bind(mainMod .. " + Escape", hl.dsp.exec_cmd("~/.config/hypr/scripts/powermenu.sh"))
hl.bind(
	mainMod .. " + SHIFT + T",
	hl.dsp.exec_cmd("ghostty --class=com.hyprforge.themepicker -e ~/.config/hypr/scripts/themepicker.sh")
)
hl.bind(
	mainMod .. " + W",
	hl.dsp.exec_cmd("ghostty --class=com.hyprforge.wallpicker -e ~/.config/hypr/scripts/wallpicker.sh")
)
