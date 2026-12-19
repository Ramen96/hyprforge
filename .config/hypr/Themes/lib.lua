---------------------------------------------------------------
-- Shared helpers for the theme loader and its targets.
-- Nothing here knows about any particular app.
---------------------------------------------------------------
local json = require("dkjson")

local lib = {}

lib.home = os.getenv("HOME")
lib.json = json

---------------------------------------------------------------
-- Big DO NOT EDIT banner for every generated file
---------------------------------------------------------------
local BANNER = {
	"!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!",
	"!!  GENERATED FILE - DO NOT EDIT                          !!",
	"!!                                                        !!",
	"!!  This file is rewritten by ~/.config/hypr/Themes/      !!",
	"!!  loader.lua every time Hyprland reloads. Anything you  !!",
	"!!  change here WILL be lost.                             !!",
	"!!                                                        !!",
	"!!  To change colours, rounding, opacity and so on:       !!",
	"!!    - edit a theme JSON in ~/.config/hypr/Themes/       !!",
	"!!    - or copy one, rename it, and make a new theme      !!",
	"!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!",
}

-- style: "css" (/* */), "jsonc" (//) or "hash" (#)
function lib.banner(style)
	local out = {}
	if style == "css" then
		table.insert(out, "/*")
		for _, l in ipairs(BANNER) do
			table.insert(out, " * " .. l)
		end
		table.insert(out, " */")
	else
		local mark = (style == "jsonc") and "// " or "# "
		for _, l in ipairs(BANNER) do
			table.insert(out, mark .. l)
		end
	end
	return table.concat(out, "\n") .. "\n\n"
end

---------------------------------------------------------------
-- A writer for generated files. It collects everything, and on close()
-- only touches the file if the contents changed. close() returns true when
-- it did, so a target reloads its app only when there's something new.
---------------------------------------------------------------
function lib.out(path)
	local buf = {}
	return {
		write = function(_, s)
			buf[#buf + 1] = s
		end,
		close = function()
			local new = table.concat(buf)
			local f = io.open(path)
			local old = f and f:read("a")
			if f then
				f:close()
			end
			if old == new then
				return false
			end
			local fw = io.open(path, "w")
			if fw then
				fw:write(new)
				fw:close()
			end
			return true
		end,
	}
end

-- Read a JSON file. Returns the data, or nil and a reason.
function lib.read_json(path)
	local f = io.open(path)
	if not f then
		return nil, "file not found"
	end
	local text = f:read("a")
	f:close()
	local data, _, err = json.decode(text)
	if data == nil then
		return nil, "invalid JSON (" .. tostring(err) .. ")"
	end
	return data
end

-- "#1e1e2e" -> "rgb(1e1e2e)" (Hyprland and hyprlock colour format)
function lib.rgb(hex)
	return "rgb(" .. hex:sub(2) .. ")"
end

---------------------------------------------------------------
-- Colour maths, for apps drawn on the terminal's background
---------------------------------------------------------------
local function channels(hex)
	return tonumber(hex:sub(2, 3), 16), tonumber(hex:sub(4, 5), 16), tonumber(hex:sub(6, 7), 16)
end

-- Relative luminance (WCAG), 0 = black, 1 = white
function lib.luminance(hex)
	local function lin(v)
		v = v / 255
		return v <= 0.04045 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4
	end
	local r, g, b = channels(hex)
	return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b)
end

-- WCAG contrast ratio between two colours, 1 to 21
function lib.contrast(a, b)
	local la, lb = lib.luminance(a), lib.luminance(b)
	if la < lb then la, lb = lb, la end
	return (la + 0.05) / (lb + 0.05)
end

-- Blend a towards b by t (0 = a, 1 = b)
function lib.mix(a, b, t)
	local r1, g1, b1 = channels(a)
	local r2, g2, b2 = channels(b)
	local function m(x, y) return math.floor(x + (y - x) * t + 0.5) end
	return ("#%02x%02x%02x"):format(m(r1, r2), m(g1, g2), m(b1, b2))
end

-- Blend a colour towards fg, a little at a time, until it reads on bg
function lib.readable(hex, bg, fg, need)
	local t = 0
	while lib.contrast(lib.mix(hex, fg, t), bg) < need and t < 1 do
		t = t + 0.1
	end
	return lib.mix(hex, fg, math.min(t, 1))
end

-- The theme's colours, made readable on the terminal's real background. Light
-- themes such as Paper keep a dark terminal (their "ghostty" section), so their
-- own text colour would vanish there. bg and fg are the terminal's; every other
-- colour is lightened (or darkened) just enough to stand out on it.
function lib.terminal_colors(theme, c)
	local g = theme.ghostty or {}
	local bg = g.background or c.bg
	local towards = lib.luminance(bg) > 0.5 and "#000000" or "#ffffff"
	local fg = lib.readable(g.foreground or c.fg, bg, towards, 4.5)
	local out = { bg = bg, fg = fg }
	for k, v in pairs(c) do
		if out[k] == nil then
			out[k] = lib.readable(v, bg, fg, 3.0)
		end
	end
	return out
end

-- Desktop notification that never blocks Hyprland
function lib.notify(title, body)
	local function q(s)
		return "'" .. tostring(s):gsub("'", "") .. "'"
	end
	os.execute("notify-send -a Hyprforge -i dialog-warning-symbolic " .. q(title) .. " " .. q(body) .. " >/dev/null 2>&1 &")
end

return lib
