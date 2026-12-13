local mainMod = "SUPER"
local theme = require("Themes.loader")
local on = false

local function apply()
	local h = theme.hyprland
	if on then
		hl.config({
			animations = { enabled = false },
			decoration = {
				rounding = 0,
				blur = { enabled = false },
				shadow = { enabled = false },
			},
			general = { gaps_in = 0, gaps_out = 0, border_size = 1 },
		})
	else
		hl.config({
			animations = { enabled = true },
			decoration = {
				rounding = h.rounding,
				blur = { enabled = true },
				shadow = { enabled = true },
			},
			general = {
				gaps_in = h.gaps_in,
				gaps_out = h.gaps_out,
				border_size = h.border_size,
			},
		})
	end
end

hl.bind(mainMod .. " + SHIFT + G", function()
	on = not on
	apply()
	hl.dispatch(hl.dsp.exec_cmd("notify-send 'Game mode' '" .. (on and "On" or "Off") .. "'"))
end)
