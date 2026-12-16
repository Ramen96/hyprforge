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

-- Theme picker (Super+Shift+T): small floating window, centred
hl.window_rule({
	name = "float-themepicker",
	match = { class = "^com\\.hyprforge\\.themepicker$" },

	float = true,
	center = true,
	size = "400 500",
})

-- Wallpaper picker (Super+W): floating, centred, room for the preview
hl.window_rule({
	name = "float-wallpicker",
	match = { class = "^com\\.hyprforge\\.wallpicker$" },

	float = true,
	center = true,
	size = "60% 60%",
})

-- Keybind cheat sheet (Super+/): floating, centred
hl.window_rule({
	name = "float-keybinds",
	match = { class = "^com\\.hyprforge\\.keybinds$" },

	float = true,
	center = true,
	size = "900 700",
})
