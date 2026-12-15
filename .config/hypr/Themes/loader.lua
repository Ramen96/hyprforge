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

-- which theme is active
local f = io.open(dir .. "current")
local name = f and f:read("l") or "default"
if f then
	f:close()
end

-- load that theme's JSON
local tf = assert(io.open(dir .. name .. ".json"))
local theme = assert(json.decode(tf:read("a")))
tf:close()

local c = theme.colors
local h = theme.hyprland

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
		rounding = h.rounding,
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
local css = io.open(home .. "/.config/waybar/colors.css", "w")
if css then
	css:write(banner("css"))
	for k, v in pairs(c) do
		css:write(("@define-color %s %s;\n"):format(k, v))
	end
	css:close()
end

local r = h.rounding

-- Waybar: layout + shape
local w = theme.waybar or {}
local floating = w.floating ~= false
local gap = floating and h.gaps_out or 0

local layout = io.open(home .. "/.config/waybar/layout.jsonc", "w")
if layout then
	layout:write(banner("jsonc"))
	layout:write(([[{
    "height": %d,
    "margin-top": %d,
    "margin-left": %d,
    "margin-right": %d
}
]]):format(w.height or 32, gap, gap, gap))
	layout:close()
end

local shape = io.open(home .. "/.config/waybar/shape.css", "w")
if shape then
	shape:write(banner("css"))
	shape:write(("* { border-radius: %dpx; }\n"):format(r))
	if floating then
		shape:write("window#waybar { background: transparent; border-radius: 0; }\n")
	else
		shape:write("window#waybar { background: @bg; border-radius: 0; }\n")
		shape:write(".modules-left, .modules-center, .modules-right { margin: 4px 6px; }\n")
	end
	shape:close()
end

-- config changes need a full Waybar reload, not just CSS
os.execute("pkill -USR2 waybar")

-- Fuzzel: colours + rounding
local function fz(hex)
	return hex:sub(2) .. "ff"
end
local fzl = io.open(home .. "/.config/fuzzel/theme.ini", "w")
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
local hl_lock = io.open(home .. "/.config/hypr/hyprlock-theme.conf", "w")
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
local ansi = theme.terminal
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
local gt = io.open(home .. "/.config/ghostty/theme.conf", "w")
if gt then
	gt:write(banner("hash"))
	gt:write("background = " .. c.bg .. "\n")
	gt:write("foreground = " .. c.fg .. "\n")
	local g = theme.ghostty or {}
	gt:write(("background-opacity = %.2f\n"):format(g.opacity or 0.9))
	if (g.opacity or 0.9) < 1 then
		gt:write("background-blur = true\n")
	end
	gt:write("cursor-color = " .. c.accent .. "\n")
	gt:write("selection-background = " .. c.overlay .. "\n")
	gt:write("selection-foreground = " .. c.fg .. "\n")
	for i, v in ipairs(ansi) do
		gt:write(("palette = %d=%s\n"):format(i - 1, v))
	end
	gt:close()
end

os.execute("pkill -USR2 ghostty")

-- Neovim: tell running instances to re-ask Ghostty for its colours. The short delay gives
-- Ghostty time to finish reloading first; the trailing & keeps Hyprland from waiting on it.
os.execute("(sleep 0.3; pkill -USR1 -x nvim) &")

-- SwayNC: notifications + control centre
-- Writes theme.css (colours + rounding). The hand-written style.css imports it.
os.execute("mkdir -p " .. home .. "/.config/swaync")
local nc = io.open(home .. "/.config/swaync/theme.css", "w")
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
os.execute("pgrep -x swaync >/dev/null && swaync-client -rs >/dev/null 2>&1 &")

-- Network button in the SwayNC panel: show an Ethernet or Wi-Fi icon to match how
-- this machine is connected (backgrounded so it never holds up a reload)
os.execute(home .. "/.config/hypr/scripts/network-toggle.sh label >/dev/null 2>&1 &")

return theme
