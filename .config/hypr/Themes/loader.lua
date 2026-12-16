local json = require("dkjson")
local home = os.getenv("HOME")

---------------------------------------------------------------
-- Big DO NOT EDIT banner for every file this loader generates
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
local function banner(style)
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

local dir = os.getenv("HOME") .. "/.config/hypr/Themes/"

---------------------------------------------------------------
-- Write a generated file only when its contents change, and note it.
-- Apps are only reloaded when their file really changed, which is what
-- keeps theme previews smooth (no needless Waybar/Ghostty restarts).
---------------------------------------------------------------
local changed = {}
local function out(path)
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
			if old ~= new then
				local fw = io.open(path, "w")
				if fw then
					fw:write(new)
					fw:close()
				end
				changed[path] = true
			end
		end,
	}
end

-- The active theme. Kept as one table that is refilled in place on every apply,
-- so other files holding it (game mode) always see the current values.
local theme = {}

local function read_json(path)
	local f = io.open(path)
	if not f then
		return nil
	end
	local data = json.decode(f:read("a"))
	f:close()
	return data
end

local function apply()
	changed = {}

	-- Your picks from the Super+Shift+T menu: corners, bar preset/style/position/floating.
	-- (Themes/look; older installs used Themes/waybar)
	local user = read_json(dir .. "look") or read_json(dir .. "waybar") or {}

	-- which theme is active
	local f = io.open(dir .. "current")
	local name = f and f:read("l") or "default"
	if f then
		f:close()
	end

	-- load that theme's JSON
	local t = assert(read_json(dir .. name .. ".json"), "theme not found: " .. name)
	for k in pairs(theme) do
		theme[k] = nil
	end
	for k, v in pairs(t) do
		theme[k] = v
	end

	local c = theme.colors
	local h = theme.hyprland

	-- Corner rounding: the menu's choice wins over the theme's, everywhere
	local r = tonumber(user.rounding) or h.rounding
	h.rounding = r

	-- apply to Hyprland
	hl.config({
		general = {
			gaps_in = h.gaps_in,
			gaps_out = h.gaps_out,
			border_size = h.border_size,
			col = {
				active_border = {
					colors = { "rgb(" .. c.accent:sub(2) .. ")", "rgb(" .. c.accent2:sub(2) .. ")" },
					angle = 45,
				},
			},
		},
		decoration = {
			rounding = r,
			blur = {
				enabled = true,
				size = h.blur_size or 8,
				passes = h.blur_passes or 3,
			},
		},
		misc = {
			background_color = "rgb(" .. c.bg:sub(2) .. ")",
			disable_hyprland_logo = true,
		},
	})

	-- write Waybar colours
	local css = out(home .. "/.config/waybar/colors.css")
	if css then
		css:write(banner("css"))
		for k, v in pairs(c) do
			css:write(("@define-color %s %s;\n"):format(k, v))
		end
		css:close()
	end


	-- Waybar: layout preset + shape
	-- A layout preset in ~/.config/waybar/layouts/<name>.json sets module placement,
	-- position, floating, height and style. Each setting is taken from, in order:
	--   1. Themes/look        your picks from the Super+Shift+T menu (any theme)
	--   2. the theme's "waybar" section (optional per-theme tweaks)
	--   3. the preset itself
	local w = theme.waybar or {}
	local preset_name = user.layout or w.layout or "pills"
	local preset = {}
	local pf = io.open(home .. "/.config/waybar/layouts/" .. preset_name .. ".json")
	if pf then
		preset = json.decode(pf:read("a")) or {}
		pf:close()
	end

	local function pick(key, default)
		if user[key] ~= nil then return user[key] end
		if w[key] ~= nil then return w[key] end
		if preset[key] ~= nil then return preset[key] end
		return default
	end

	-- dkjson writes an empty Lua table as {}, Waybar needs [] for module lists
	local function list(t)
		return setmetatable(t or {}, { __jsontype = "array" })
	end

	local floating = pick("floating", true)
	local position = pick("position", "top")
	if position ~= "bottom" then
		position = "top" -- only top and bottom are supported
	end
	local style = pick("style", "pills") -- pills | islands | solid
	local gap = floating and h.gaps_out or 0
	local sections = {
		left = list(pick("modules-left", { "hyprland/workspaces" })),
		center = list(pick("modules-center", { "clock" })),
		right = list(pick("modules-right", { "tray", "custom/power" })),
	}

	local bar = {
		position = position,
		height = pick("height", 32),
		spacing = pick("spacing", 6),
		["modules-left"] = sections.left,
		["modules-center"] = sections.center,
		["modules-right"] = sections.right,
		["margin-left"] = gap,
		["margin-right"] = gap,
		["margin-top"] = (position == "bottom") and 0 or gap,
		["margin-bottom"] = (position == "bottom") and gap or 0,
	}

	local layout = out(home .. "/.config/waybar/layout.jsonc")
	if layout then
		layout:write(banner("jsonc"))
		layout:write(json.encode(bar, { indent = true }) .. "\n")
		layout:close()
	end

	-- "custom/power" -> "#custom-power", "hyprland/workspaces" -> "#workspaces"
	local function css_id(m)
		if m:match("^custom/") then return "#custom-" .. m:sub(8) end
		return "#" .. (m:match("/(.+)$") or m)
	end

	local ids = {}
	for _, sec in pairs(sections) do
		for _, m in ipairs(sec) do
			table.insert(ids, "window#waybar " .. css_id(m))
			-- modules tucked inside a group drawer carry the "drawer-child" class
			if m:match("^group/") then
				table.insert(ids, "window#waybar .drawer-child")
			end
		end
	end

	local shape = out(home .. "/.config/waybar/shape.css")
	if shape then
		shape:write(banner("css"))
		shape:write(("/* layout preset: %s, style: %s */\n\n"):format(preset_name, style))
		shape:write(("* { border-radius: %dpx; }\n"):format(r))

		if style == "solid" then
			-- One continuous bar; modules sit directly on it
			shape:write(("window#waybar { background: alpha(@bg, 0.95); border-radius: %dpx; }\n"):format(floating and r or 0))
			if #ids > 0 then
				shape:write(table.concat(ids, ",\n") .. " { background: transparent; }\n")
			end
			shape:write(".modules-left, .modules-center, .modules-right { margin: 0 6px; }\n")
		elseif style == "islands" then
			-- Each non-empty section becomes one rounded island
			shape:write(("window#waybar { background: %s; border-radius: 0; }\n"):format(floating and "transparent" or "@bg"))
			for name, sec in pairs(sections) do
				if #sec > 0 then
					shape:write(("window#waybar .modules-%s { background: @surface; border-radius: %dpx; padding: 0 6px; margin: %s; }\n")
						:format(name, r, floating and "0" or "4px 6px"))
				end
			end
			if #ids > 0 then
				shape:write(table.concat(ids, ",\n") .. " { background: transparent; }\n")
			end
		else
			-- pills: every module is its own pill (style.css draws them)
			if floating then
				shape:write("window#waybar { background: transparent; border-radius: 0; }\n")
			else
				shape:write("window#waybar { background: @bg; border-radius: 0; }\n")
				shape:write(".modules-left, .modules-center, .modules-right { margin: 4px 6px; }\n")
			end
		end
		-- Optional preset key "module-padding": extra breathing room inside every module
		local pad = tonumber(pick("module-padding", nil))
		if pad and #ids > 0 then
			shape:write(table.concat(ids, ",\n") .. (" { padding-left: %dpx; padding-right: %dpx; }\n"):format(pad, pad))
		end
		shape:close()
	end

	-- Waybar restyles itself when its CSS changes (reload_style_on_change), so it only
	-- needs a full restart when the layout itself changed
	if changed[home .. "/.config/waybar/layout.jsonc"] then
		os.execute("pkill -USR2 waybar")
	end

	-- Fuzzel: colours + rounding
	local function fz(hex)
		return hex:sub(2) .. "ff"
	end
	local fzl = out(home .. "/.config/fuzzel/theme.ini")
	if fzl then
		fzl:write(banner("hash"))
		fzl:write("[colors]\n")
		fzl:write("background=" .. fz(c.bg) .. "\n")
		fzl:write("text=" .. fz(c.fg) .. "\n")
		fzl:write("match=" .. fz(c.accent) .. "\n")
		fzl:write("selection=" .. fz(c.overlay) .. "\n")
		fzl:write("selection-text=" .. fz(c.fg) .. "\n")
		fzl:write("selection-match=" .. fz(c.accent2) .. "\n")
		fzl:write("border=" .. fz(c.accent) .. "\n")
		fzl:write(("[border]\nradius=%d\nwidth=%d\n"):format(r, h.border_size))
		fzl:close()
	end

	-- hyprlock: theme variables
	local function rgb(hex)
		return "rgb(" .. hex:sub(2) .. ")"
	end
	local hl_lock = out(home .. "/.config/hypr/hyprlock-theme.conf")
	if hl_lock then
		hl_lock:write(banner("hash"))
		for k, v in pairs(c) do
			hl_lock:write(("$%s = %s\n"):format(k, rgb(v)))
			hl_lock:write(("$%s_hex = %s\n"):format(k, v:sub(2)))
		end
		hl_lock:write(("$rounding = %d\n$border_size = %d\n"):format(r, h.border_size))
		hl_lock:close()
	end

	-- Ghostty: colours
	-- A theme can supply its own 16 colours with a "terminal" array;
	-- otherwise they're built from the theme's colour roles.
	-- The theme's "ghostty" section can give the terminal its own background,
	-- foreground, selection and palette. Light themes use this to keep a dark
	-- terminal (and so a dark Neovim) while the rest of the desktop stays light.
	local g = theme.ghostty or {}
	local ansi = g.palette
		or theme.terminal
		or {
			c.surface,
			c.error,
			c.success,
			c.warning,
			c.accent,
			c.accent2,
			c.accent,
			c.fg,
			c.muted,
			c.error,
			c.success,
			c.warning,
			c.accent,
			c.accent2,
			c.accent,
			c.fg,
		}
	local term_bg = g.background or c.bg
	local term_fg = g.foreground or c.fg
	local gt = out(home .. "/.config/ghostty/theme.conf")
	if gt then
		gt:write(banner("hash"))
		gt:write("background = " .. term_bg .. "\n")
		gt:write("foreground = " .. term_fg .. "\n")
		-- Opacity: the menu's "Term opacity" wins over the theme's
		local opacity = tonumber(user.terminal_opacity) or g.opacity or 0.9
		gt:write(("background-opacity = %.2f\n"):format(opacity))
		if opacity < 1 then
			gt:write("background-blur = true\n")
		end
		gt:write("cursor-color = " .. (g.cursor or c.accent) .. "\n")
		gt:write("selection-background = " .. (g.selection or c.overlay) .. "\n")
		gt:write("selection-foreground = " .. term_fg .. "\n")
		for i, v in ipairs(ansi) do
			gt:write(("palette = %d=%s\n"):format(i - 1, v))
		end
		gt:close()
	end

	local ghostty_changed = changed[home .. "/.config/ghostty/theme.conf"]
	if ghostty_changed then
		os.execute("pkill -USR2 ghostty")
	end

	-- Neovim: tell running instances to re-ask Ghostty for its colours. The short delay gives
	-- Ghostty time to finish reloading first; the trailing & keeps Hyprland from waiting on it.
	if ghostty_changed then
		os.execute("(sleep 0.3; pkill -USR1 -x nvim) &")
	end

	-- SwayNC: notifications + control centre
	-- Writes theme.css (colours + rounding). The hand-written style.css imports it.
	os.execute("mkdir -p " .. home .. "/.config/swaync")
	local nc = out(home .. "/.config/swaync/theme.css")
	if nc then
		nc:write(banner("css"))
		for k, v in pairs(c) do
			nc:write(("@define-color %s %s;\n"):format(k, v))
		end
		local rounded = table.concat({
			".notification", ".control-center", ".notification-default-action",
			".close-button", ".notification-action", ".widget-title > button",
			".widget-buttons-grid button", ".widget-volume", ".widget-mpris-player",
			".widget-mpris button", ".control-center-list-placeholder",
		}, ",\n")
		nc:write(("\n%s {\n    border-radius: %dpx;\n}\n"):format(rounded, r))
		nc:write((".notification, .control-center {\n    border-width: %dpx;\n}\n"):format(h.border_size))
		nc:close()
	end
	-- Only reload if SwayNC is running: at login it may not be up yet, and waiting on it
	-- would hold up Hyprland's startup (the same trap Mako had).
	if changed[home .. "/.config/swaync/theme.css"] then
		os.execute("pgrep -x swaync >/dev/null && swaync-client -rs >/dev/null 2>&1 &")
	end

	-- Network button in the SwayNC panel: show an Ethernet or Wi-Fi icon to match how
	-- this machine is connected (backgrounded so it never holds up a reload)
	os.execute(home .. "/.config/hypr/scripts/network-toggle.sh label >/dev/null 2>&1 &")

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
