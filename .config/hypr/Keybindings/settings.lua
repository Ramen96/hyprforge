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
hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd(app.terminal), { description = "Apps: Terminal" })

-- Close Window
local closeWindowBind = hl.bind(mainMod .. " + Q", hl.dsp.window.close(), { description = "Windows: Close window" })
-- closeWindowBind:set_enabled(false)

-- Quit hyprland session
hl.bind(
	mainMod .. " + M",
	hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"),
	{ description = "System: Log out of Hyprland" }
)

-- Pseudo mode
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo(), { description = "Windows: Pseudotile" })

-- Toggle split
hl.bind(mainMod .. " + T", hl.dsp.layout("togglesplit"), { description = "Windows: Toggle split direction" }) -- dwindle only

-- Scratchpad workspace
-- grave = '~' the backtick/tilda key
hl.bind(mainMod .. " + grave", hl.dsp.workspace.toggle_special("magic"), { description = "Workspaces: Show / hide scratchpad" })
hl.bind(mainMod .. " + SHIFT + grave", hl.dsp.window.move({ workspace = "special:magic" }), { description = "Workspaces: Send window to scratchpad" })

-- Scroll through workspaces
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }), { description = "Workspaces: Next workspace" })
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }), { description = "Workspaces: Previous workspace" })

-- Move/resize windows
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { description = "Windows: Move window", mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { description = "Windows: Resize window", mouse = true })
