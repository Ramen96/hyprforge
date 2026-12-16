-- SwayNC: colours, rounding and border width (theme.css, imported by style.css),
-- plus the network button's Ethernet/Wi-Fi icon in the control centre.
local ROUNDED = {
	".notification", ".control-center", ".notification-default-action",
	".close-button", ".notification-action", ".widget-title > button",
	".widget-buttons-grid button", ".widget-volume", ".widget-mpris-player",
	".widget-mpris button", ".control-center-list-placeholder",
}

return function(ctx)
	local dir = ctx.home .. "/.config/swaync"
	os.execute("mkdir -p " .. dir)

	local f = ctx.lib.out(dir .. "/theme.css")
	f:write(ctx.lib.banner("css"))
	for k, v in pairs(ctx.c) do
		f:write(("@define-color %s %s;\n"):format(k, v))
	end
	f:write(("\n%s {\n    border-radius: %dpx;\n}\n"):format(table.concat(ROUNDED, ",\n"), ctx.r))
	f:write((".notification, .control-center {\n    border-width: %dpx;\n}\n"):format(ctx.h.border_size))

	-- Only reload if SwayNC is running: at login it may not be up yet, and waiting
	-- on it would hold up Hyprland's startup
	if f:close() then
		os.execute("pgrep -x swaync >/dev/null && swaync-client -rs >/dev/null 2>&1 &")
	end

	-- Ethernet or Wi-Fi icon to match how this machine is connected (backgrounded)
	os.execute(ctx.home .. "/.config/hypr/scripts/network-toggle.sh label >/dev/null 2>&1 &")
end
