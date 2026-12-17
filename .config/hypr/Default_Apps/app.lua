----------------------
---- DEFAULT APPS ----
----------------------

-- Programs the keybinds open. Your own picks go in Default_Apps/local.lua (git-ignored,
-- written by install.sh when it asks for your browser), which overrides these, e.g.
--   return { browser = "zen-browser" }
local apps = {
	terminal = "ghostty",
	fileManager = "nautilus",
	menu = "fuzzel",
	-- your system's default browser, until local.lua names one
	browser = 'gtk-launch "$(xdg-settings get default-web-browser)"',
}

local ok, mine = pcall(require, "Default_Apps.local")
if ok and type(mine) == "table" then
	for k, v in pairs(mine) do
		apps[k] = v
	end
end

return apps
