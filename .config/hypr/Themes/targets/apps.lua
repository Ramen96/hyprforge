-- Apps: GTK and Qt app colours, kept consistent with each other.
--
-- Both toolkits use the Breeze widget style, and both get their colours from ONE
-- KDE colour scheme:
--   Qt  (Dolphin, KDE apps): the scheme is applied to kdeglobals with
--       plasma-apply-colorscheme (read through QT_QPA_PLATFORMTHEME=kde)
--   GTK (GTK3 and GTK4/libadwaita): the same scheme is converted to the colour
--       names the Breeze GTK theme reads (gtk-3.0/colors.css, gtk-4.0/colors.css),
--       exactly like KDE's own kde-gtk-config does inside Plasma
-- Because both come from the same file, they can't drift apart.
--
-- Choice (Super+Shift+T > Apps), stored as "apps" in Themes/look:
--   "match"      a scheme generated from the active desktop theme (default)
--   "accent"     neutral dark greys (Breeze Dark's) with the desktop theme's accent colours
--   <scheme>     any installed KDE colour scheme, e.g. BreezeDark, BreezeLight
--
-- Live updates:
--   Qt apps     recolour live (KDE's "palette changed" signal)
--   GTK3 apps   recolour live through KDE's colorreload module (kde-gtk-config), which
--               watches gtk-3.0/colors.css; switched on in gtk-3.0/settings.ini, as Plasma does
--   GTK4 apps   switch dark/light live, but GTK4 reads gtk.css only at startup, so new
--               colours show the next time the app opens (Nautilus, libadwaita apps)

-- Generated schemes, by menu choice
local GENERATED = { match = "Hyprforge", accent = "HyprforgeAccent" }

-- KDE's GTK3 module that reloads gtk-3.0/colors.css whenever it changes
local GTK3_RELOAD = "colorreload-gtk-module"
local GTK3_RELOAD_SO = "/usr/lib/gtk-3.0/modules/libcolorreload-gtk-module.so"

-- Qt apps reload their palette on this signal (0 = palette changed)
local QT_NOTIFY = "dbus-send --session --type=signal /KGlobalSettings org.kde.KGlobalSettings.notifyChange int32:0 int32:0"

-- Add the reload module to gtk-modules in gtk-3.0/settings.ini, keeping the rest of
-- the file as it is. GTK3 apps started afterwards pick up new colours live.
local function enable_gtk3_reload(home)
	local so = io.open(GTK3_RELOAD_SO)
	if not so then
		return -- kde-gtk-config isn't installed
	end
	so:close()
	local path = home .. "/.config/gtk-3.0/settings.ini"
	local f = io.open(path)
	local text = f and f:read("a") or ""
	if f then
		f:close()
	end
	if text:find(GTK3_RELOAD, 1, true) then
		return -- already on
	end

	local lines, start = {}, 1
	while start <= #text do
		local e = text:find("\n", start, true) or (#text + 1)
		lines[#lines + 1] = text:sub(start, e - 1)
		start = e + 1
	end
	local header, section, done
	for i, line in ipairs(lines) do
		if line:match("^%[") then
			section = line:match("^%[(.-)%]")
			if section == "Settings" then header = i end
		elseif section == "Settings" and line:match("^%s*gtk%-modules%s*=") then
			local v = line:match("=%s*(.-)%s*$")
			lines[i] = "gtk-modules=" .. (v == "" and GTK3_RELOAD or v .. ":" .. GTK3_RELOAD)
			done = true
		end
	end
	if not done then
		if header then
			table.insert(lines, header + 1, "gtk-modules=" .. GTK3_RELOAD)
		else
			lines[#lines + 1] = "[Settings]"
			lines[#lines + 1] = "gtk-modules=" .. GTK3_RELOAD
		end
	end
	local w = io.open(path, "w")
	if w then
		w:write(table.concat(lines, "\n") .. "\n")
		w:close()
	end
end

---------------------------------------------------------------
-- colour helpers
---------------------------------------------------------------
local function rgb_of(hex)
	return tonumber(hex:sub(2, 3), 16), tonumber(hex:sub(4, 5), 16), tonumber(hex:sub(6, 7), 16)
end

local function hex_of(r, g, b)
	return ("#%02x%02x%02x"):format(math.floor(r + 0.5), math.floor(g + 0.5), math.floor(b + 0.5))
end

local function triple(hex) -- "#203040" -> "32,48,64" (KDE scheme format)
	local r, g, b = rgb_of(hex)
	return ("%d,%d,%d"):format(r, g, b)
end

local function mix(a, b, t) -- t = 0 gives a, 1 gives b
	local r1, g1, b1 = rgb_of(a)
	local r2, g2, b2 = rgb_of(b)
	return hex_of(r1 + (r2 - r1) * t, g1 + (g2 - g1) * t, b1 + (b2 - b1) * t)
end

local function luminance(hex)
	local r, g, b = rgb_of(hex)
	return (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255
end

---------------------------------------------------------------
-- KDE colour scheme files
---------------------------------------------------------------
local SETS = { "Window", "View", "Button", "Selection", "Tooltip", "Complementary", "Header" }

-- Builds a KDE scheme (as a table) from the active desktop theme
local function scheme_from_theme(c)
	local on_accent = luminance(c.accent) > 0.55 and c.bg or "#ffffff"
	local function set(bg, alt, fg)
		return {
			BackgroundNormal = bg, BackgroundAlternate = alt,
			ForegroundNormal = fg, ForegroundInactive = c.muted, ForegroundActive = c.accent,
			ForegroundLink = c.accent, ForegroundVisited = c.accent2,
			ForegroundNegative = c.error, ForegroundNeutral = c.warning, ForegroundPositive = c.success,
			DecorationFocus = c.accent, DecorationHover = c.accent,
		}
	end
	local s = {
		Window = set(c.surface, c.overlay, c.fg),
		View = set(c.bg, c.surface, c.fg),
		Button = set(c.overlay, c.surface, c.fg),
		Tooltip = set(c.surface, c.bg, c.fg),
		Complementary = set(c.bg, c.surface, c.fg),
		Header = set(c.bg, c.surface, c.fg),
		Selection = set(c.accent, mix(c.accent, c.bg, 0.4), on_accent),
	}
	s.Selection.ForegroundActive = on_accent
	s.WM = { activeBackground = c.bg, activeForeground = c.fg, inactiveBackground = c.bg, inactiveForeground = c.muted }
	return s
end

local function write_scheme(lib, path, s, name, label)
	local f = lib.out(path)
	f:write(lib.banner("hash"))
	f:write("[General]\nColorScheme=" .. name .. "\nName=" .. label .. "\n\n")
	f:write("[KDE]\ncontrast=4\n\n")
	f:write("[ColorEffects:Disabled]\nColor=56,56,56\nColorAmount=0\nColorEffect=0\nContrastAmount=0.65\nContrastEffect=1\nIntensityAmount=0.1\nIntensityEffect=2\n\n")
	f:write("[ColorEffects:Inactive]\nChangeSelectionColor=true\nEnable=false\n\n")
	for _, name in ipairs(SETS) do
		f:write("[Colors:" .. name .. "]\n")
		local keys = {}
		for k in pairs(s[name]) do keys[#keys + 1] = k end
		table.sort(keys)
		for _, k in ipairs(keys) do
			f:write(k .. "=" .. triple(s[name][k]) .. "\n")
		end
		f:write("\n")
	end
	f:write("[WM]\n")
	for _, k in ipairs({ "activeBackground", "activeForeground", "inactiveBackground", "inactiveForeground" }) do
		f:write(k .. "=" .. triple(s.WM[k]) .. "\n")
	end
	return f:close()
end

-- Reads a KDE .colors file into the same table shape (colours as "#rrggbb")
local function read_scheme(path)
	local fh = io.open(path)
	if not fh then
		return nil
	end
	local s, section = {}, nil
	for line in fh:lines() do
		local sec = line:match("^%[(.-)%]$")
		if sec then
			section = sec:match("^Colors:(%a+)$") or (sec == "WM" and "WM") or nil
			if section then s[section] = s[section] or {} end
		elseif section then
			local k, r, g, b = line:match("^(%w+)%s*=%s*(%d+),%s*(%d+),%s*(%d+)")
			if k then s[section][k] = hex_of(tonumber(r), tonumber(g), tonumber(b)) end
		end
	end
	fh:close()
	return s
end

local function find_scheme(home, name)
	for _, dir in ipairs({ home .. "/.local/share/color-schemes/", "/usr/share/color-schemes/" }) do
		local p = dir .. name .. ".colors"
		local fh = io.open(p)
		if fh then
			fh:close()
			return p
		end
	end
end

---------------------------------------------------------------
-- GTK: the colour names Breeze GTK reads (same mapping as kde-gtk-config)
---------------------------------------------------------------
local function gtk_colors(s)
	local W, V, B, S, T = s.Window, s.View, s.Button, s.Selection, s.Tooltip
	local H = s.Header or W
	local wm = s.WM or {}
	local borders = mix(W.BackgroundNormal, W.ForegroundNormal, 0.2)
	local function dim(fg, bg) return mix(fg, bg, 0.55) end -- disabled text

	local active = {
		theme_fg_color_breeze = W.ForegroundNormal,
		theme_bg_color_breeze = W.BackgroundNormal,
		theme_text_color_breeze = V.ForegroundNormal,
		theme_base_color_breeze = V.BackgroundNormal,
		theme_view_hover_decoration_color_breeze = V.DecorationHover,
		theme_hovering_selected_bg_color_breeze = S.DecorationHover,
		theme_selected_bg_color_breeze = S.BackgroundNormal,
		theme_selected_fg_color_breeze = S.ForegroundNormal,
		theme_view_active_decoration_color_breeze = V.DecorationHover,
		theme_button_background_normal_breeze = B.BackgroundNormal,
		theme_button_decoration_hover_breeze = B.DecorationHover,
		theme_button_decoration_focus_breeze = B.DecorationFocus,
		theme_button_foreground_normal_breeze = B.ForegroundNormal,
		theme_button_foreground_active_breeze = S.ForegroundNormal,
		borders_breeze = borders,
		warning_color_breeze = V.ForegroundNeutral,
		success_color_breeze = V.ForegroundPositive,
		error_color_breeze = V.ForegroundNegative,
	}
	local out = {}
	for k, v in pairs(active) do out[k] = v end

	-- Backdrop (unfocused window): same colours as focused
	local backdrop = {
		theme_unfocused_fg_color_breeze = W.ForegroundNormal,
		theme_unfocused_text_color_breeze = V.ForegroundNormal,
		theme_unfocused_bg_color_breeze = W.BackgroundNormal,
		theme_unfocused_base_color_breeze = V.BackgroundNormal,
		theme_unfocused_selected_bg_color_alt_breeze = S.BackgroundNormal,
		theme_unfocused_selected_bg_color_breeze = S.BackgroundNormal,
		theme_unfocused_selected_fg_color_breeze = S.ForegroundNormal,
		theme_button_background_backdrop_breeze = B.BackgroundNormal,
		theme_button_decoration_hover_backdrop_breeze = B.DecorationHover,
		theme_button_decoration_focus_backdrop_breeze = B.DecorationFocus,
		theme_button_foreground_backdrop_breeze = B.ForegroundNormal,
		theme_button_foreground_active_backdrop_breeze = S.ForegroundNormal,
		unfocused_borders_breeze = borders,
		warning_color_backdrop_breeze = V.ForegroundNeutral,
		success_color_backdrop_breeze = V.ForegroundPositive,
		error_color_backdrop_breeze = V.ForegroundNegative,
	}
	for k, v in pairs(backdrop) do out[k] = v end

	-- Insensitive (disabled): dimmed text, same backgrounds
	local wf, vf, bf = dim(W.ForegroundNormal, W.BackgroundNormal), dim(V.ForegroundNormal, V.BackgroundNormal), dim(B.ForegroundNormal, B.BackgroundNormal)
	local dis = {
		insensitive_fg_color_breeze = wf, insensitive_base_fg_color_breeze = vf,
		insensitive_bg_color_breeze = W.BackgroundNormal, insensitive_base_color_breeze = V.BackgroundNormal,
		insensitive_selected_bg_color_breeze = S.BackgroundNormal, insensitive_selected_fg_color_breeze = S.ForegroundNormal,
		theme_button_background_insensitive_breeze = B.BackgroundNormal,
		theme_button_decoration_hover_insensitive_breeze = B.DecorationHover,
		theme_button_decoration_focus_insensitive_breeze = B.DecorationFocus,
		theme_button_foreground_insensitive_breeze = bf,
		theme_button_foreground_active_insensitive_breeze = S.ForegroundNormal,
		insensitive_borders_breeze = borders,
		warning_color_insensitive_breeze = V.ForegroundNeutral,
		success_color_insensitive_breeze = V.ForegroundPositive,
		error_color_insensitive_breeze = V.ForegroundNegative,
		insensitive_unfocused_fg_color_breeze = wf, theme_unfocused_view_text_color_breeze = vf,
		insensitive_unfocused_bg_color_breeze = W.BackgroundNormal, theme_unfocused_view_bg_color_breeze = V.BackgroundNormal,
		insensitive_unfocused_selected_bg_color_breeze = S.BackgroundNormal,
		insensitive_unfocused_selected_fg_color_breeze = S.ForegroundNormal,
		theme_button_background_backdrop_insensitive_breeze = B.BackgroundNormal,
		theme_button_decoration_hover_backdrop_insensitive_breeze = B.DecorationHover,
		theme_button_decoration_focus_backdrop_insensitive_breeze = B.DecorationFocus,
		theme_button_foreground_backdrop_insensitive_breeze = bf,
		theme_button_foreground_active_backdrop_insensitive_breeze = S.ForegroundNormal,
		unfocused_insensitive_borders_breeze = borders,
		warning_color_insensitive_backdrop_breeze = V.ForegroundNeutral,
		success_color_insensitive_backdrop_breeze = V.ForegroundPositive,
		error_color_insensitive_backdrop_breeze = V.ForegroundNegative,
	}
	for k, v in pairs(dis) do out[k] = v end

	-- Links, tooltips, content, headers and titlebars
	local misc = {
		link_color_breeze = V.ForegroundLink,
		link_visited_color_breeze = V.ForegroundVisited,
		placeholder_text_color_breeze = V.ForegroundInactive,
		tooltip_text_breeze = T.ForegroundNormal,
		tooltip_background_breeze = T.BackgroundNormal,
		tooltip_border_breeze = mix(T.BackgroundNormal, T.ForegroundNormal, 0.2),
		content_view_bg_breeze = V.BackgroundNormal,
		theme_header_background_breeze = H.BackgroundNormal,
		theme_header_foreground_breeze = H.ForegroundNormal,
		theme_header_background_light_breeze = W.BackgroundNormal,
		theme_header_foreground_backdrop_breeze = H.ForegroundNormal,
		theme_header_background_backdrop_breeze = H.BackgroundNormal,
		theme_header_foreground_insensitive_breeze = wf,
		theme_header_foreground_insensitive_backdrop_breeze = wf,
		theme_titlebar_background_breeze = s.Header and H.BackgroundNormal or (wm.activeBackground or W.BackgroundNormal),
		theme_titlebar_foreground_breeze = s.Header and H.ForegroundNormal or (wm.activeForeground or W.ForegroundNormal),
		theme_titlebar_background_light_breeze = W.BackgroundNormal,
		theme_titlebar_foreground_backdrop_breeze = s.Header and H.ForegroundNormal or (wm.inactiveForeground or W.ForegroundNormal),
		theme_titlebar_background_backdrop_breeze = s.Header and H.BackgroundNormal or (wm.inactiveBackground or W.BackgroundNormal),
		theme_titlebar_foreground_insensitive_breeze = wf,
		theme_titlebar_foreground_insensitive_backdrop_breeze = wf,
	}
	for k, v in pairs(misc) do out[k] = v end
	return out
end

-- libadwaita (GTK4) names mapped onto the Breeze ones, so GNOME apps match too
local ADWAITA_BRIDGE = [[
@define-color window_bg_color @theme_bg_color_breeze;
@define-color window_fg_color @theme_fg_color_breeze;
@define-color view_bg_color @content_view_bg_breeze;
@define-color view_fg_color @theme_fg_color_breeze;
@define-color sidebar_bg_color @content_view_bg_breeze;
@define-color sidebar_fg_color @theme_fg_color_breeze;
@define-color sidebar_backdrop_color @content_view_bg_breeze;
@define-color secondary_sidebar_bg_color @content_view_bg_breeze;
@define-color secondary_sidebar_fg_color @theme_fg_color_breeze;
@define-color card_bg_color @theme_base_color_breeze;
@define-color card_fg_color @theme_fg_color_breeze;
@define-color dialog_bg_color @theme_bg_color_breeze;
@define-color dialog_fg_color @theme_fg_color_breeze;
@define-color popover_bg_color @theme_base_color_breeze;
@define-color popover_fg_color @theme_fg_color_breeze;
@define-color thumbnail_bg_color @theme_base_color_breeze;
@define-color thumbnail_fg_color @theme_fg_color_breeze;
@define-color headerbar_bg_color @theme_header_background_breeze;
@define-color headerbar_fg_color @theme_header_foreground_breeze;
@define-color headerbar_backdrop_color @theme_header_background_breeze;
@define-color headerbar_border_color @borders_breeze;
@define-color borders @borders_breeze;
@define-color accent_color @theme_button_decoration_focus_breeze;
@define-color accent_bg_color @theme_selected_bg_color_breeze;
@define-color accent_fg_color @theme_selected_fg_color_breeze;
@define-color destructive_color @error_color_breeze;
@define-color destructive_bg_color @error_color_breeze;
@define-color destructive_fg_color @theme_selected_fg_color_breeze;
@define-color success_color @success_color_breeze;
@define-color success_bg_color @success_color_breeze;
@define-color warning_color @warning_color_breeze;
@define-color warning_bg_color @warning_color_breeze;
@define-color error_color @error_color_breeze;
@define-color error_bg_color @error_color_breeze;
]]

---------------------------------------------------------------
return function(ctx)
	local lib, home = ctx.lib, ctx.home
	local choice = ctx.user.apps or "match"
	local scheme_name, scheme_path, s
	local scheme_changed = false

	if GENERATED[choice] then
		scheme_name = GENERATED[choice]
		scheme_path = home .. "/.local/share/color-schemes/" .. scheme_name .. ".colors"
		os.execute("mkdir -p " .. home .. "/.local/share/color-schemes")
		local c = ctx.c
		if choice == "accent" then
			-- Breeze Dark's neutral greys, with the theme's accent and status colours
			c = {
				bg = "#141618", surface = "#202326", overlay = "#292c30", fg = "#fcfcfc", muted = "#a1a9b1",
				accent = ctx.c.accent, accent2 = ctx.c.accent2,
				success = ctx.c.success, warning = ctx.c.warning, error = ctx.c.error,
			}
		end
		s = scheme_from_theme(c)
		local label = choice == "accent" and "Hyprforge accent (dark greys, theme accent)" or "Hyprforge (desktop theme)"
		scheme_changed = write_scheme(lib, scheme_path, s, scheme_name, label)
	else
		scheme_name = choice
		scheme_path = find_scheme(home, choice)
		if not scheme_path then
			error("KDE colour scheme '" .. choice .. "' is not installed")
		end
		s = read_scheme(scheme_path)
	end
	for _, name in ipairs({ "Window", "View", "Button", "Selection", "Tooltip" }) do
		if not (s[name] and s[name].BackgroundNormal and s[name].ForegroundNormal) then
			error(scheme_path .. " has no usable [Colors:" .. name .. "] section")
		end
	end

	---- GTK ----
	local colors = gtk_colors(s)
	local names = {}
	for k in pairs(colors) do names[#names + 1] = k end
	table.sort(names)

	local gtk_changed = false
	for _, v in ipairs({ "gtk-3.0", "gtk-4.0" }) do
		local dir = home .. "/.config/" .. v .. "/"
		os.execute("mkdir -p " .. dir)
		local f = lib.out(dir .. "colors.css")
		f:write(lib.banner("css"))
		f:write("/* KDE colour scheme: " .. scheme_name .. " */\n")
		for _, k in ipairs(names) do
			f:write(("@define-color %s %s;\n"):format(k, colors[k]))
		end
		gtk_changed = f:close() or gtk_changed

		local g = lib.out(dir .. "gtk.css")
		g:write(lib.banner("css"))
		g:write("@import 'colors.css';\n")
		if v == "gtk-4.0" then
			g:write("@import 'hyprforge-adwaita.css';\n")
		end
		g:close()
	end
	enable_gtk3_reload(home) -- after the loop, which makes sure gtk-3.0/ exists
	local a = lib.out(home .. "/.config/gtk-4.0/hyprforge-adwaita.css")
	a:write(lib.banner("css"))
	a:write(ADWAITA_BRIDGE)
	a:close()

	local dark = luminance(s.Window.BackgroundNormal) < 0.5
	ctx.apps_dark = dark -- the icons target picks a matching (dark/light) icon variant
	if gtk_changed then
		os.execute(("(gsettings set org.gnome.desktop.interface gtk-theme 'Breeze'; " ..
			"gsettings set org.gnome.desktop.interface color-scheme '%s') >/dev/null 2>&1 &")
			:format(dark and "prefer-dark" or "prefer-light"))
	end

	---- Qt (kdeglobals) ----
	-- plasma-apply-colorscheme skips a scheme that's already active, so if the
	-- generated scheme's colours changed, switch away and back to force a reapply.
	local active
	local kg = io.open(home .. "/.config/kdeglobals")
	if kg then
		local in_general = false
		for line in kg:lines() do
			if line:match("^%[") then in_general = (line == "[General]") end
			if in_general then active = line:match("^ColorScheme=(.+)$") or active end
		end
		kg:close()
	end
	local cmd
	if active ~= scheme_name then
		cmd = "plasma-apply-colorscheme " .. scheme_name
	elseif scheme_changed then
		local other = dark and "BreezeDark" or "BreezeLight"
		cmd = "plasma-apply-colorscheme " .. other .. "; plasma-apply-colorscheme " .. scheme_name
	end
	if cmd then
		-- then tell running Qt apps to reload their palette
		os.execute("(command -v plasma-apply-colorscheme && { " .. cmd .. "; }; " .. QT_NOTIFY .. ") >/dev/null 2>&1 &")
	end
end
