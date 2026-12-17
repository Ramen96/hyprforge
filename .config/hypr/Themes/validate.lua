---------------------------------------------------------------
-- Checks a theme before it's applied. Returns a list of problems
-- (empty if the theme is fine). A theme with problems is never applied,
-- so a typo can't break Waybar's CSS or leave the desktop half-themed.
---------------------------------------------------------------
local REQUIRED_COLORS = {
	"bg", "surface", "overlay", "fg", "muted",
	"accent", "accent2", "success", "warning", "error", "tray",
}
-- Optional: bar (Waybar's module background, defaults to surface) and bar_border
-- (an outline around the bar's modules: defaults to accent, "none" turns it off)
local OPTIONAL_COLORS = { "bar", "bar_border" }
local REQUIRED_NUMBERS = { "rounding", "gaps_in", "gaps_out", "border_size" }

local function is_hex(v)
	return type(v) == "string" and v:match("^#%x%x%x%x%x%x$") ~= nil
end

local function check_palette(problems, list, where)
	if list == nil then
		return
	end
	if type(list) ~= "table" or #list ~= 16 then
		table.insert(problems, where .. " must be a list of 16 colours")
		return
	end
	for i, v in ipairs(list) do
		if not is_hex(v) then
			table.insert(problems, ("%s[%d] is not a colour like #1a2b3c"):format(where, i - 1))
		end
	end
end

return function(t)
	local problems = {}

	if type(t.colors) ~= "table" then
		table.insert(problems, "missing the colors section")
	else
		for _, k in ipairs(REQUIRED_COLORS) do
			local v = t.colors[k]
			if v == nil then
				table.insert(problems, "colors." .. k .. " is missing")
			elseif not is_hex(v) then
				table.insert(problems, "colors." .. k .. " is not a colour like #1a2b3c")
			end
		end
		for _, k in ipairs(OPTIONAL_COLORS) do
			local v = t.colors[k]
			if v ~= nil and not is_hex(v) and not (k == "bar_border" and v == "none") then
				table.insert(problems, "colors." .. k .. " is not a colour like #1a2b3c")
			end
		end
	end

	if type(t.hyprland) ~= "table" then
		table.insert(problems, "missing the hyprland section")
	else
		for _, k in ipairs(REQUIRED_NUMBERS) do
			if type(t.hyprland[k]) ~= "number" then
				table.insert(problems, "hyprland." .. k .. " must be a number")
			end
		end
	end

	check_palette(problems, t.terminal, "terminal")

	local g = t.ghostty
	if g ~= nil then
		if type(g) ~= "table" then
			table.insert(problems, "ghostty must be a section")
		else
			if g.opacity ~= nil and (type(g.opacity) ~= "number" or g.opacity < 0 or g.opacity > 1) then
				table.insert(problems, "ghostty.opacity must be between 0 and 1")
			end
			for _, k in ipairs({ "background", "foreground", "cursor", "selection" }) do
				if g[k] ~= nil and not is_hex(g[k]) then
					table.insert(problems, "ghostty." .. k .. " is not a colour like #1a2b3c")
				end
			end
			check_palette(problems, g.palette, "ghostty.palette")
		end
	end

	return problems
end
