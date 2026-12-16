-- Hyprland: gaps, borders (two-colour gradient), rounding, blur, background colour
return function(ctx)
	local c, h, rgb = ctx.c, ctx.h, ctx.lib.rgb
	hl.config({
		general = {
			gaps_in = h.gaps_in,
			gaps_out = h.gaps_out,
			border_size = h.border_size,
			col = {
				active_border = {
					colors = { rgb(c.accent), rgb(c.accent2) },
					angle = 45,
				},
			},
		},
		decoration = {
			rounding = ctx.r,
			blur = {
				enabled = true,
				size = h.blur_size or 8,
				passes = h.blur_passes or 3,
			},
		},
		misc = {
			background_color = rgb(c.bg),
			disable_hyprland_logo = true,
		},
	})
end
