--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

-- See https://wiki.hypr.land/configuring/core/rules/

-- Example window rules that are useful

local suppressMaximizeRule = hl.window_rule({
	-- Ignore maximize requests from all apps. You'll probably like this.
	name = "suppress-maximize-events",
	match = { class = ".*" },

	suppress_event = "maximize",
})
-- suppressMaximizeRule:set_enabled(false)

hl.window_rule({
	-- Fix some dragging issues with XWayland
	name = "fix-xwayland-drags",
	match = {
		class = "^$",
		title = "^$",
		xwayland = true,
		float = true,
		fullscreen = false,
		pin = false,
	},

	no_focus = true,
})

-- Layer rules also return a handle.
-- local overlayLayerRule = hl.layer_rule({
--     name  = "no-anim-overlay",
--     match = { namespace = "^my-overlay$" },
--     no_anim = true,
-- })
-- overlayLayerRule:set_enabled(false)

-- Hyprland-run windowrule
hl.window_rule({
	name = "move-hyprland-run",
	match = { class = "hyprland-run" },

	move = "20 monitor_h-120",
	float = true,
})

-- Look menu (Super+Shift+T, and Super+W for its wallpaper page): floating,
-- centred, with room for the wallpaper preview
hl.window_rule({
	name = "float-themepicker",
	match = { class = "^com\\.hyprforge\\.themepicker$" },

	float = true,
	center = true,
	-- Golden ratio: 56% of the screen's height tall, 1.618 times that wide
	-- (0.56 x 1.618 = 0.906), so the shape is the same on any monitor. Rule sizes
	-- are numbers or expressions of monitor_w / monitor_h, not percentages.
	size = "monitor_h*0.906 monitor_h*0.56",
})

-- Keybind cheat sheet (Super+/): floating, centred
hl.window_rule({
	name = "float-keybinds",
	match = { class = "^com\\.hyprforge\\.keybinds$" },

	float = true,
	center = true,
	size = "900 700",
})
