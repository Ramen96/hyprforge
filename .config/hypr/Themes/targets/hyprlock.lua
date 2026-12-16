-- hyprlock: theme variables (hyprlock-theme.conf, sourced by hyprlock.conf)
-- Each colour is written twice: $name as rgb(...) and $name_hex as plain hex
-- (for Pango markup, e.g. the placeholder text colour).
return function(ctx)
	local lib = ctx.lib
	local f = lib.out(ctx.home .. "/.config/hypr/hyprlock-theme.conf")
	f:write(lib.banner("hash"))
	for k, v in pairs(ctx.c) do
		f:write(("$%s = %s\n"):format(k, lib.rgb(v)))
		f:write(("$%s_hex = %s\n"):format(k, v:sub(2)))
	end
	f:write(("$rounding = %d\n$border_size = %d\n"):format(ctx.r, ctx.h.border_size))
	f:close()
	-- hyprlock reads its config each time it starts, so there's nothing to reload
end
