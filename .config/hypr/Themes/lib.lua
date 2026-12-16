---------------------------------------------------------------
-- Shared helpers for the theme loader and its targets.
-- Nothing here knows about any particular app.
---------------------------------------------------------------
local json = require("dkjson")

local lib = {}

lib.home = os.getenv("HOME")
lib.json = json

---------------------------------------------------------------
-- Big DO NOT EDIT banner for every generated file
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
function lib.banner(style)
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

---------------------------------------------------------------
-- A writer for generated files. It collects everything, and on close()
-- only touches the file if the contents changed. close() returns true when
-- it did, so a target reloads its app only when there's something new.
---------------------------------------------------------------
function lib.out(path)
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
			if old == new then
				return false
			end
			local fw = io.open(path, "w")
			if fw then
				fw:write(new)
				fw:close()
			end
			return true
		end,
	}
end

-- Read a JSON file. Returns the data, or nil and a reason.
function lib.read_json(path)
	local f = io.open(path)
	if not f then
		return nil, "file not found"
	end
	local text = f:read("a")
	f:close()
	local data, _, err = json.decode(text)
	if data == nil then
		return nil, "invalid JSON (" .. tostring(err) .. ")"
	end
	return data
end

-- "#1e1e2e" -> "rgb(1e1e2e)" (Hyprland and hyprlock colour format)
function lib.rgb(hex)
	return "rgb(" .. hex:sub(2) .. ")"
end

-- Desktop notification that never blocks Hyprland
function lib.notify(title, body)
	local function q(s)
		return "'" .. tostring(s):gsub("'", "") .. "'"
	end
	os.execute("notify-send -a Hyprforge -i dialog-warning-symbolic " .. q(title) .. " " .. q(body) .. " >/dev/null 2>&1 &")
end

return lib
