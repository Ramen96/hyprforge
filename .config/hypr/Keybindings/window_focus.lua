local app = require("Default_Apps.app")
local mainMod = "SUPER"

-- Move focus with mainMod + H/J/K/L (vim directions)
hl.bind(mainMod .. " + H", hl.dsp.focus({ direction = "left" }), { description = "Windows: Focus left" })
hl.bind(mainMod .. " + J", hl.dsp.focus({ direction = "down" }), { description = "Windows: Focus down" })
hl.bind(mainMod .. " + K", hl.dsp.focus({ direction = "up" }), { description = "Windows: Focus up" })
hl.bind(mainMod .. " + L", hl.dsp.focus({ direction = "right" }), { description = "Windows: Focus right" })
