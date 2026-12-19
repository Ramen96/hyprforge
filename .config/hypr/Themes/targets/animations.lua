-- Animations: how windows open, close and move, and how workspaces switch, picked
-- separately in the look menu.
--
--   Look_And_Feel/Animations/Windows/<name>.json     windows, menus, popups, fades, borders
--   Look_And_Feel/Animations/Workspaces/<name>.json  workspaces and the scratchpad
-- Themes/look holds the choices ("window_animations", "workspace_animations"),
-- "smooth" by default. Applied live with hl.curve() and hl.animation(), so the next
-- window you open or workspace you switch to uses them.
--
-- Several leaves play at once, which is how presets layer effects: a window opening
-- runs windowsIn (scale or slide) together with fadeIn, and a workspace switch runs
-- workspacesIn on the arriving workspace and workspacesOut on the leaving one.
--
-- A preset has:
--   description  one line for the look menu
--   curves       named bezier curves and springs, as hl.curve() takes them
--   animations   per leaf of Hyprland's animation tree: speed (tenths of a second,
--                higher = slower), bezier or spring (a curve name), and style
--   enabled      false turns its part off (the "none" presets)
-- Each preset's curves get a private name when registered (win_easy, ws_easy), so a
-- window preset and a workspace preset can both define, say, "bouncy" differently.
--
-- Every leaf below is set on each apply, so nothing is left over from the last
-- preset. A leaf a preset leaves out copies its parent, which is how Hyprland itself
-- fills in unset leaves (windowsIn falls back to windows, windows to global).

local DEFAULT = "smooth"

-- leaf, parent and which preset it comes from, parents first
local LEAVES = {
	{ "global", nil, "win" },
	{ "border", "global", "win" },
	{ "borderangle", "global", "win" },
	{ "zoomFactor", "global", "win" },
	{ "windows", "global", "win" },
	{ "windowsIn", "windows", "win" },
	{ "windowsOut", "windows", "win" },
	{ "windowsMove", "windows", "win" },
	{ "layers", "global", "win" },
	{ "layersIn", "layers", "win" },
	{ "layersOut", "layers", "win" },
	{ "fade", "global", "win" },
	{ "fadeIn", "fade", "win" },
	{ "fadeOut", "fade", "win" },
	{ "fadeSwitch", "fade", "win" },
	{ "fadeShadow", "fade", "win" },
	{ "fadePopupsIn", "fade", "win" },
	{ "fadePopupsOut", "fade", "win" },
	{ "fadeLayersIn", "fade", "win" },
	{ "fadeLayersOut", "fade", "win" },
	{ "workspaces", "global", "ws" },
	{ "workspacesIn", "workspaces", "ws" },
	{ "workspacesOut", "workspaces", "ws" },
	{ "specialWorkspace", "workspaces", "ws" },
	{ "specialWorkspaceIn", "specialWorkspace", "ws" },
	{ "specialWorkspaceOut", "specialWorkspace", "ws" },
}

local KINDS = {
	win = { folder = "Windows", key = "window_animations", label = "Window animations" },
	ws = { folder = "Workspaces", key = "workspace_animations", label = "Workspace animations" },
}

return function(ctx)
	local lib = ctx.lib
	local root = ctx.home .. "/.config/hypr/Look_And_Feel/Animations/"

	-- The chosen preset of one kind, falling back to smooth
	local function load(kind)
		local k = KINDS[kind]
		local name = ctx.user[k.key]
		name = type(name) == "string" and name or DEFAULT
		local preset, err = lib.read_json(root .. k.folder .. "/" .. name .. ".json")
		if not preset and name ~= DEFAULT then
			lib.notify(k.label, ("Couldn't load the %s preset (%s). Using %s."):format(name, err, DEFAULT))
			preset, err = lib.read_json(root .. k.folder .. "/" .. DEFAULT .. ".json")
		end
		if not preset then
			lib.notify(k.label, "Couldn't load any preset: " .. tostring(err))
		end
		return preset
	end

	-- Every leaf's settings from one preset. Leaves it doesn't define copy their
	-- parent; leaves that belong to the other kind come from `base`, the other
	-- preset's result (so a workspace preset builds on the window preset's global).
	local function resolve(preset, kind, base)
		local out = {}
		if preset.enabled == false then
			for _, l in ipairs(LEAVES) do
				out[l[1]] = { enabled = false }
			end
			return out
		end
		local curves = type(preset.curves) == "table" and preset.curves or {}
		for name, def in pairs(curves) do
			hl.curve(kind .. "_" .. name, def)
		end
		local function curve(name) -- the private name, if the preset defines it
			return (name and curves[name]) and (kind .. "_" .. name) or name
		end
		local anims = type(preset.animations) == "table" and preset.animations or {}
		for _, l in ipairs(LEAVES) do
			local leaf, parent, owner = l[1], l[2], l[3]
			local spec = anims[leaf]
			if not spec and owner ~= kind and base[leaf] then
				out[leaf] = base[leaf] -- the other preset's part, e.g. global for workspaces
			elseif spec then
				out[leaf] = {
					enabled = spec.enabled ~= false,
					speed = spec.speed,
					bezier = curve(spec.bezier),
					spring = curve(spec.spring),
					style = spec.style,
				}
			else
				out[leaf] = (parent and (out[parent] or base[parent])) or { enabled = true, speed = 10, bezier = "default" }
			end
		end
		return out
	end

	local win_preset, ws_preset = load("win"), load("ws")
	if not win_preset or not ws_preset then
		return -- leave whatever Hyprland has now
	end
	local win = resolve(win_preset, "win", {})
	local ws = resolve(ws_preset, "ws", win)

	for _, l in ipairs(LEAVES) do
		local s = (l[3] == "ws" and ws or win)[l[1]]
		hl.animation({
			leaf = l[1],
			enabled = s.enabled ~= false,
			speed = s.speed,
			bezier = s.bezier,
			spring = s.spring,
			style = s.style,
		})
	end
end
