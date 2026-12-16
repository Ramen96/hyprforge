-- Ghostty: colours, opacity and blur (theme.conf, included by config.ghostty).
-- Neovim takes its colours from Ghostty, so it's told to refresh too.
--
-- A theme can supply its own 16 colours with a "terminal" array; otherwise
-- they're built from the theme's colour roles. The theme's "ghostty" section can
-- give the terminal its own background, foreground, cursor, selection and palette:
-- light themes use this to keep a dark terminal (and so a dark Neovim).
return function(ctx)
	local c = ctx.c
	local g = ctx.theme.ghostty or {}

	local ansi = g.palette or ctx.theme.terminal or {
		c.surface, c.error, c.success, c.warning, c.accent, c.accent2, c.accent, c.fg,
		c.muted, c.error, c.success, c.warning, c.accent, c.accent2, c.accent, c.fg,
	}
	local bg = g.background or c.bg
	local fg = g.foreground or c.fg
	-- Opacity: the menu's "Term opacity" wins over the theme's
	local opacity = tonumber(ctx.user.terminal_opacity) or g.opacity or 0.9

	local f = ctx.lib.out(ctx.home .. "/.config/ghostty/theme.conf")
	f:write(ctx.lib.banner("hash"))
	f:write("background = " .. bg .. "\n")
	f:write("foreground = " .. fg .. "\n")
	f:write(("background-opacity = %.2f\n"):format(opacity))
	if opacity < 1 then
		f:write("background-blur = true\n")
	end
	f:write("cursor-color = " .. (g.cursor or c.accent) .. "\n")
	f:write("selection-background = " .. (g.selection or c.overlay) .. "\n")
	f:write("selection-foreground = " .. fg .. "\n")
	for i, v in ipairs(ansi) do
		f:write(("palette = %d=%s\n"):format(i - 1, v))
	end

	if f:close() then
		os.execute("pkill -USR2 ghostty")
		-- Neovim re-asks Ghostty for its colours on SIGUSR1. The short delay lets
		-- Ghostty finish reloading first; & keeps Hyprland from waiting on it.
		os.execute("(sleep 0.3; pkill -USR1 -x nvim) &")
	end
end
