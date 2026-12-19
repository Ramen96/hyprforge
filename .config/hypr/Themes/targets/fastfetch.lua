-- Fastfetch: the system summary a new terminal shows (CachyOS's fish greeting).
--
-- fastfetch/layout.jsonc  the layout, tracked in the repo, with theme colours written
--                         as placeholders: %accent%, %accent2%, %fg%, %muted%, ...
-- fastfetch/config.jsonc  GENERATED: the layout with the active theme's colours filled
--                         in. fastfetch reads it each time it runs, so nothing reloads.
--
-- The fetch is drawn on the terminal's background, which isn't always the theme's:
-- light themes such as Paper keep a dark terminal (their "ghostty" section). So every
-- colour is checked against the terminal's real background, and one that would be too
-- faint there is blended towards the terminal's text colour until it reads clearly.

return function(ctx)
	local lib, c = ctx.lib, ctx.c
	local dir = ctx.home .. "/.config/fastfetch/"

	local f = io.open(dir .. "layout.jsonc")
	if not f then
		return -- fastfetch isn't set up from this repo
	end
	local layout = f:read("a")
	f:close()

	-- the theme's colours, readable on the terminal's background (lib.lua)
	local colors = lib.terminal_colors(ctx.theme, c)

	local out = lib.out(dir .. "config.jsonc")
	out:write(lib.banner("jsonc"))
	out:write((layout:gsub("%%(%w+)%%", function(name)
		return colors[name] -- unknown names are left as they are
	end)))
	out:close()
end
