-- Waybar: colours, layout preset and shape
--
-- colors.css   every theme colour as @define-color, plus @bar (the modules'
--              background: the theme's "bar" colour, or surface if it has none) and
--              @bar_border (their outline: the theme's "bar_border", or its accent)
-- layout.jsonc module placement, position, height, margins (from the layout preset)
-- shape.css    rounding and the preset's style: pills, islands or solid
--
-- A layout preset in ~/.config/waybar/layouts/<name>.json sets module placement,
-- position, floating, height, spacing, module-padding and style. Each setting is
-- taken from, in order:
--   1. Themes/look        your picks from the Super+Shift+T menu (any theme)
--   2. the theme's "waybar" section (optional per-theme tweaks)
--   3. the preset itself
return function(ctx)
	local lib, c, user, r = ctx.lib, ctx.c, ctx.user, ctx.r
	local wb = ctx.home .. "/.config/waybar/"

	---- colours ----
	local css = lib.out(wb .. "colors.css")
	css:write(lib.banner("css"))
	local keys = {}
	for k in pairs(c) do keys[#keys + 1] = k end
	table.sort(keys) -- same order every time, so the file only changes when a colour does
	for _, k in ipairs(keys) do
		if k ~= "bar_border" then
			css:write(("@define-color %s %s;\n"):format(k, c[k]))
		end
	end
	local no_outline = ctx.theme.colors.bar_border == "none"
	if not c.bar then
		css:write(("@define-color bar %s;\n"):format(c.surface))
	end
	-- "none" turns the outline off (ctx.c never contains it, the loader drops it)
	if not no_outline then
		css:write(("@define-color bar_border %s;\n"):format(c.bar_border or c.accent))
	end
	css:close()

	---- settings: menu > theme > preset ----
	local w = ctx.theme.waybar or {}
	local preset_name = user.layout or w.layout or "pills"
	local preset = lib.read_json(wb .. "layouts/" .. preset_name .. ".json") or {}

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
	local gap = floating and ctx.h.gaps_out or 0
	local sections = {
		left = list(pick("modules-left", { "hyprland/workspaces" })),
		center = list(pick("modules-center", { "clock" })),
		right = list(pick("modules-right", { "tray", "custom/power" })),
	}

	---- layout ----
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
	local layout = lib.out(wb .. "layout.jsonc")
	layout:write(lib.banner("jsonc"))
	layout:write(lib.json.encode(bar, { indent = true }) .. "\n")
	local layout_changed = layout:close()

	---- shape ----
	-- "custom/power" -> "#custom-power", "hyprland/workspaces" -> "#workspaces"
	local function css_id(m)
		if m:match("^custom/") then return "#custom-" .. m:sub(8) end
		return "#" .. (m:match("/(.+)$") or m)
	end

	-- ids:  every module, including those tucked inside a group drawer (they carry
	--       the "drawer-child" class), for rules that apply to all of them
	-- tops: only what sits directly on the bar (a group counts as one), the pills
	local ids, tops = {}, {}
	for _, name in ipairs({ "left", "center", "right" }) do
		for _, m in ipairs(sections[name]) do
			table.insert(ids, "window#waybar " .. css_id(m))
			table.insert(tops, css_id(m)) -- plain ids, so style.css's hover and tray rules still win
			if m:match("^group/") then
				table.insert(ids, "window#waybar .drawer-child")
			end
		end
	end
	local all = table.concat(ids, ",\n")

	local shape = lib.out(wb .. "shape.css")
	shape:write(lib.banner("css"))
	shape:write(("/* layout preset: %s, style: %s */\n\n"):format(preset_name, style))
	shape:write(("* { border-radius: %dpx; }\n"):format(r))
	-- Outline so the bar stands out from the wallpaper: the theme's "bar_border", its
	-- accent if it doesn't set one, or nothing if it sets "none"
	local outline = no_outline and "" or "border: 1px solid alpha(@bar_border, 0.55);"

	if style == "solid" then
		-- One continuous bar; modules sit directly on it
		shape:write(("window#waybar { background: alpha(%s, 0.95); border-radius: %dpx; %s }\n")
			:format(c.bar and "@bar" or "@bg", floating and r or 0, outline))
		if #ids > 0 then
			shape:write(all .. " { background: transparent; }\n")
		end
		shape:write(".modules-left, .modules-center, .modules-right { margin: 0 6px; }\n")
	elseif style == "islands" then
		-- Each non-empty section becomes one rounded island
		shape:write(("window#waybar { background: %s; border-radius: 0; }\n"):format(floating and "transparent" or "@bg"))
		for name, sec in pairs(sections) do
			if #sec > 0 then
				shape:write(("window#waybar .modules-%s { background: @bar; border-radius: %dpx; padding: 0 6px; margin: %s; %s }\n")
					:format(name, r, floating and "0" or "4px 6px", outline))
			end
		end
		if #ids > 0 then
			shape:write(all .. " { background: transparent; }\n")
		end
	else
		-- pills: everything directly on the bar is its own pill. A group drawer is one
		-- pill, and the modules inside it sit on it rather than getting pills of their own.
		if #tops > 0 then
			shape:write(table.concat(tops, ",\n") .. " { background: @bar; " .. outline .. " }\n")
		end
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
		shape:write(all .. (" { padding-left: %dpx; padding-right: %dpx; }\n"):format(pad, pad))
	end
	shape:close()

	-- Waybar restyles itself when its CSS changes (reload_style_on_change), so it only
	-- needs a restart when the layout itself changed
	if layout_changed then
		os.execute("pkill -USR2 waybar")
	end
end
