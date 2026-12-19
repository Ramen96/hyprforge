---------------------------------------------------------------
-- hyprforge theme loader (core)
--
-- Reads the active theme and your look settings, checks the theme, then
-- hands both to each target in Themes/targets/. Every target themes one app:
-- it writes that app's generated file and reloads the app only if the file
-- changed. This file knows nothing about any particular app.
--
-- To theme a new app: add Themes/targets/<app>.lua and its name to TARGETS.
---------------------------------------------------------------
local lib = require("Themes.lib")
local validate = require("Themes.validate")

local dir = lib.home .. "/.config/hypr/Themes/"

-- Order matters only for timing: Hyprland first, so the desktop changes first.
local TARGETS = { "hyprland", "waybar", "fuzzel", "hyprlock", "ghostty", "swaync", "apps", "icons", "fastfetch", "animations", "menu" }

-- The active theme. One table refilled in place on every apply, so other files
-- holding it (game mode) always see the current values.
local theme = {}

local function current_name()
	local f = io.open(dir .. "current")
	local name = f and f:read("l")
	if f then
		f:close()
	end
	return (name and name ~= "") and name or "Default"
end

-- Loads and checks a theme. Returns it, or nil and a short reason.
local function load_theme(name)
	local t, err = lib.read_json(dir .. name .. ".json")
	if not t then
		return nil, err
	end
	local problems = validate(t)
	if #problems > 0 then
		return nil, table.concat(problems, "\n")
	end
	return t
end

local function apply()
	-- Your picks from the Super+Shift+T menu
	local user = lib.read_json(dir .. "look") or {}

	-- Load the chosen theme. If it's broken, say why and keep what's on screen.
	local name = current_name()
	local t, err = load_theme(name)
	if not t then
		lib.notify("Theme " .. name .. " not applied", err)
		if next(theme) ~= nil then
			return -- keep the previous theme
		end
		-- Nothing applied yet (e.g. first login): fall back to Default
		t, err = load_theme("Default")
		if not t then
			lib.notify("Default theme not applied either", err)
			return
		end
	end

	for k in pairs(theme) do
		theme[k] = nil
	end
	for k, v in pairs(t) do
		theme[k] = v
	end

	-- Corner rounding: the menu's choice wins over the theme's, everywhere
	theme.hyprland.rounding = tonumber(user.rounding) or theme.hyprland.rounding

	-- Targets get only real colours: a setting such as "bar_border": "none" stays in
	-- theme.colors for the target that understands it, but never reaches the others
	local colors = {}
	for k, v in pairs(theme.colors) do
		if type(v) == "string" and v:match("^#%x%x%x%x%x%x$") then
			colors[k] = v
		end
	end

	local ctx = {
		theme = theme,
		c = colors,
		h = theme.hyprland,
		r = theme.hyprland.rounding,
		user = user,
		home = lib.home,
		lib = lib,
	}

	-- Run every target. A broken target is reported but can't stop the others.
	for _, target in ipairs(TARGETS) do
		local mod = "Themes.targets." .. target
		package.loaded[mod] = nil -- pick up edits to a target without a full reload
		local ok, run = pcall(require, mod)
		if ok then
			ok, err = pcall(run, ctx)
		else
			err = run
		end
		if not ok then
			lib.notify("Theme target " .. target .. " failed", tostring(err))
		end
	end

	-- Game mode keeps its stripped-down look if it's on
	if HyprforgeGameModeReapply then
		HyprforgeGameModeReapply()
	end
end

apply()

-- Apply the theme and look settings without a full Hyprland reload. Used by the
-- Super+Shift+T menu and the theme-file watcher:
--   hyprctl dispatch 'HyprforgeApplyLook()'
-- Returns a harmless dispatcher, because hyprctl dispatch expects one.
function HyprforgeApplyLook()
	apply()
	return hl.dsp.exec_cmd("true")
end

return theme
