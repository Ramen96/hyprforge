-----------------------------
--------- GAME MODE ---------
-----------------------------
-- Turns off animations, blur, shadows, gaps and rounding for maximum performance.
--
-- Automatic: switches ON when a Proton game window opens (class "steam_app_<id>")
--            and OFF again when the last one closes.
-- Manual:    Super+Shift+G toggles it yourself. A manual toggle takes over until
--            all games are closed, so auto mode never fights you.

local mainMod = "SUPER"
local theme = require("Themes.loader")

local on = false     -- is game mode active right now?
local auto = false   -- was it switched on automatically (so we may switch it off)?
local manual = false -- did you toggle it yourself while a game was running?

-----------------------------
---- APPLY SETTINGS ---------
-----------------------------
local function apply()
    local h = theme.hyprland
    if on then
        hl.config({
            animations = { enabled = false },
            decoration = {
                rounding = 0,
                blur = { enabled = false },
                shadow = { enabled = false },
            },
            general = { gaps_in = 0, gaps_out = 0, border_size = 1 },
        })
    else
        hl.config({
            animations = { enabled = true },
            decoration = {
                rounding = h.rounding,
                blur = { enabled = true },
                shadow = { enabled = true },
            },
            general = {
                gaps_in = h.gaps_in,
                gaps_out = h.gaps_out,
                border_size = h.border_size,
            },
        })
    end
end

local function set(state, why)
    if on == state then return end
    on = state
    apply()
    hl.dispatch(hl.dsp.exec_cmd(
        "notify-send 'Game mode' '" .. (on and "On" or "Off") .. " (" .. why .. ")'"
    ))
end

-----------------------------
---- GAME DETECTION ---------
-----------------------------
-- Proton games get a window class like "steam_app_1422450".
-- To catch a native Linux game too, add its class to EXTRA_GAMES.
local EXTRA_GAMES = {
    -- ["cs2"] = true,
}

local function is_game(w)
    local class = (w and w.class) or ""
    return class:match("^steam_app_%d+$") ~= nil or EXTRA_GAMES[class] == true
end

local function game_running()
    for _, w in ipairs(hl.get_windows()) do
        if is_game(w) then return true end
    end
    return false
end

-----------------------------
---- EVENTS -----------------
-----------------------------
-- A game window opened: switch on (unless you've taken over manually)
hl.on("window.open", function(w)
    if is_game(w) and not on and not manual then
        auto = true
        set(true, "game started")
    end
end)

-- A window was fully removed: if no games are left, switch off and reset
hl.on("window.destroy", function()
    if game_running() then return end
    if on and auto then
        set(false, "game closed")
    end
    auto = false
    manual = false
end)

-- A config reload (e.g. a theme switch) resets this file. Re-enable if a game is still open.
hl.on("config.reloaded", function()
    if game_running() and not on then
        auto = true
        set(true, "game still running")
    end
end)

-----------------------------
---- MANUAL TOGGLE ----------
-----------------------------
hl.bind(mainMod .. " + SHIFT + G", function()
    auto = false
    manual = game_running() -- only "sticks" while a game is open
    set(not on, "manual")
end)
