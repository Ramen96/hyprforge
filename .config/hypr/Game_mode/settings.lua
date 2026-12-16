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

-- Records the state for the SwayNC toggle (scripts/gamemode-toggle.sh reads it)
local state_file = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/hyprforge-gamemode"
local function save_state()
    local f = io.open(state_file, "w")
    if f then
        f:write(on and "true" or "false")
        f:close()
    end
end

local function set(state, why)
    if on == state then return end
    on = state
    apply()
    save_state()
    -- -a sets the app name (the group header in SwayNC), -i a real icon from the
    -- icon theme. The -symbolic version is a flat outline that SwayNC tints with
    -- the theme's accent colour, instead of Breeze's full-colour icon.
    hl.dispatch(hl.dsp.exec_cmd(
        "notify-send -a 'Game mode' -i input-gaming-symbolic 'Game mode' '"
            .. (on and "On" or "Off") .. " (" .. why .. ")'"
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
local function manual_set(state)
    auto = false
    manual = game_running() -- only "sticks" while a game is open
    set(state, "manual")
end

hl.bind(mainMod .. " + SHIFT + G", function()
    manual_set(not on)
end, { description = "System: Game mode on/off" })

-- For scripts (the SwayNC toggle): hyprctl dispatch 'HyprforgeGameMode(true)'
-- Pass true/false to set it, or nothing to flip it. Returns a harmless dispatcher,
-- because hyprctl dispatch expects one.
function HyprforgeGameMode(state)
    if state == nil then state = not on end
    manual_set(state)
    return hl.dsp.exec_cmd("true")
end

-- The theme loader can re-apply the look without a full reload (HyprforgeApplyLook).
-- That would put gaps, blur and rounding back mid-game, so it calls this afterwards.
function HyprforgeGameModeReapply()
    if on then
        apply()
    end
end

save_state() -- a reload resets game mode to off, so the file must say so too
