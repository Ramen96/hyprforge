-- Look menu colours: the theme's colours for the menu's fzf lists.
--
-- ~/.cache/hyprforge/menu.sh  GENERATED: sourced by scripts/vfzf.sh. Sets
--   MENU_FZF_COLORS  an fzf --color list
--   MENU_ACCENT      the accent as an ANSI colour, for the menu's icons and titles
--   MENU_MUTED       the muted colour as an ANSI colour, for section names and hints
--
-- The menu runs in the terminal, so colours are made readable on the terminal's real
-- background first (lib.terminal_colors): Paper's dark terminal included.

local function ansi(hex)
	return ("38;2;%d;%d;%d"):format(tonumber(hex:sub(2, 3), 16), tonumber(hex:sub(4, 5), 16), tonumber(hex:sub(6, 7), 16))
end

return function(ctx)
	local lib = ctx.lib
	local t = lib.terminal_colors(ctx.theme, ctx.c)
	local selected = lib.mix(t.bg, t.accent, 0.18) -- the highlighted row's background

	local colors = table.concat({
		"fg:" .. t.fg,
		"fg+:" .. t.fg,
		"bg+:" .. selected,
		"hl:" .. t.accent,
		"hl+:" .. t.accent,
		"pointer:" .. t.accent,
		"marker:" .. t.accent,
		"prompt:" .. t.accent,
		"query:" .. t.fg,
		"header:" .. t.muted,
		"info:" .. t.muted,
		"spinner:" .. t.accent,
		"border:" .. t.muted,
		"separator:" .. t.muted,
		"scrollbar:" .. t.muted,
		"label:" .. t.accent,
		"preview-fg:" .. t.fg,
		"preview-border:" .. t.muted,
		"preview-label:" .. t.accent,
		"gutter:" .. t.bg, -- the column beside unselected rows: invisible
	}, ",")

	os.execute("mkdir -p '" .. ctx.home .. "/.cache/hyprforge'")
	local out = lib.out(ctx.home .. "/.cache/hyprforge/menu.sh")
	out:write(lib.banner("hash"))
	out:write(("MENU_FZF_COLORS='%s'\n"):format(colors))
	out:write(("MENU_ACCENT='%s'\n"):format(ansi(t.accent)))
	out:write(("MENU_MUTED='%s'\n"):format(ansi(t.muted)))
	out:close()
end
