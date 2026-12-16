-- Fuzzel: colours, rounding and border width (theme.ini, included by fuzzel.ini)
return function(ctx)
	local c, h = ctx.c, ctx.h

	-- Fuzzel wants RRGGBBAA with no #
	local function fz(hex)
		return hex:sub(2) .. "ff"
	end

	local f = ctx.lib.out(ctx.home .. "/.config/fuzzel/theme.ini")
	f:write(ctx.lib.banner("hash"))
	f:write("[colors]\n")
	f:write("background=" .. fz(c.bg) .. "\n")
	f:write("text=" .. fz(c.fg) .. "\n")
	f:write("match=" .. fz(c.accent) .. "\n")
	f:write("selection=" .. fz(c.overlay) .. "\n")
	f:write("selection-text=" .. fz(c.fg) .. "\n")
	f:write("selection-match=" .. fz(c.accent2) .. "\n")
	f:write("border=" .. fz(c.accent) .. "\n")
	f:write(("[border]\nradius=%d\nwidth=%d\n"):format(ctx.r, h.border_size))
	f:close()
	-- Fuzzel reads its config each time it opens, so there's nothing to reload
end
