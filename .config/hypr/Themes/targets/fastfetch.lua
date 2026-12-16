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

local MIN_CONTRAST = 3.0 -- WCAG contrast ratio for coloured keys and icons
local TEXT_CONTRAST = 4.5 -- for the main text

local function rgb(hex)
	return tonumber(hex:sub(2, 3), 16), tonumber(hex:sub(4, 5), 16), tonumber(hex:sub(6, 7), 16)
end

local function luminance(hex)
	local function lin(v)
		v = v / 255
		return v <= 0.04045 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4
	end
	local r, g, b = rgb(hex)
	return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b)
end

local function contrast(a, b)
	local la, lb = luminance(a), luminance(b)
	if la < lb then la, lb = lb, la end
	return (la + 0.05) / (lb + 0.05)
end

local function mix(a, b, t)
	local r1, g1, b1 = rgb(a)
	local r2, g2, b2 = rgb(b)
	local function m(x, y) return math.floor(x + (y - x) * t + 0.5) end
	return ("#%02x%02x%02x"):format(m(r1, r2), m(g1, g2), m(b1, b2))
end

-- Blend towards the terminal's text colour, a little at a time, until readable
local function readable(hex, bg, fg, need)
	local t = 0
	while contrast(mix(hex, fg, t), bg) < need and t < 1 do
		t = t + 0.1
	end
	return mix(hex, fg, math.min(t, 1))
end

return function(ctx)
	local lib, c = ctx.lib, ctx.c
	local dir = ctx.home .. "/.config/fastfetch/"

	local f = io.open(dir .. "layout.jsonc")
	if not f then
		return -- fastfetch isn't set up from this repo
	end
	local layout = f:read("a")
	f:close()

	-- the terminal's own colours, if the theme gives it some
	local g = ctx.theme.ghostty or {}
	local bg = g.background or c.bg
	local fg = readable(g.foreground or c.fg, bg, "#ffffff", TEXT_CONTRAST)
	if luminance(bg) > 0.5 then
		fg = readable(g.foreground or c.fg, bg, "#000000", TEXT_CONTRAST)
	end

	local colors = { bg = bg, fg = fg }
	for k, v in pairs(c) do
		if colors[k] == nil then
			colors[k] = readable(v, bg, fg, MIN_CONTRAST)
		end
	end

	local out = lib.out(dir .. "config.jsonc")
	out:write(lib.banner("jsonc"))
	out:write((layout:gsub("%%(%w+)%%", function(name)
		return colors[name] -- unknown names are left as they are
	end)))
	out:close()
end
