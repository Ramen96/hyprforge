-- Example binds, see https://wiki.hypr.land/configuring/core/binds/ for more
require("Keybindings.apps")
require("Keybindings.workspace")
require("Keybindings.window_focus")
require("Keybindings.multimedia")

---------------------
---- KEYBINDINGS ----
---------------------
local app = require("Default_Apps.app")
local mainMod = "SUPER"

-----------------
---- GENERAL ----
-----------------

-- Lanunch terminal
hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd(app.terminal))

-- Close Window
local closeWindowBind = hl.bind(mainMod .. " + Q", hl.dsp.window.close())
-- closeWindowBind:set_enabled(false)

-- Quit hyprland session
hl.bind(
	mainMod .. " + M",
	hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'")
)

-- Pseudo mode
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo())

-- Toggle split
hl.bind(mainMod .. " + T", hl.dsp.layout("togglesplit")) -- dwindle only

-- Scratchpad workspace
-- grave = '~' the backtick/tilda key
hl.bind(mainMod .. " + grave", hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + grave", hl.dsp.window.move({ workspace = "special:magic" }))

-- Scroll through workspaces
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize windows
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })
