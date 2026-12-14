-----------------------------
-------- ANIMATIONS ---------
-----------------------------
-- See https://wiki.hypr.land/configuring/core/animations/
-- Speed is the duration in tenths of a second: higher = slower.

-----------------------------
---- CURVES (BEZIER) --------
-----------------------------
hl.curve("easeOutQuint", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
hl.curve("easeInOutCubic", { type = "bezier", points = { { 0.65, 0.05 }, { 0.36, 1 } } })
hl.curve("linear", { type = "bezier", points = { { 0, 0 }, { 1, 1 } } })
hl.curve("almostLinear", { type = "bezier", points = { { 0.5, 0.5 }, { 0.75, 1 } } })
hl.curve("quick", { type = "bezier", points = { { 0.15, 0 }, { 0.1, 1 } } })

-----------------------------
---- SPRINGS ----------------
-----------------------------
-- Lower damping = more wobble. Higher stiffness = snappier.
hl.curve("easy", { type = "spring", mass = 1, stiffness = 238.1191, damping = 24.21279333 })
hl.curve("bouncy", { type = "spring", mass = 1, stiffness = 300, damping = 16 })

-----------------------------
---- GLOBAL / BORDERS -------
-----------------------------
hl.animation({ leaf = "global", enabled = true, speed = 10, bezier = "default" })
hl.animation({ leaf = "border", enabled = true, speed = 5.39, bezier = "easeOutQuint" })

-- Spinning gradient on the active border. Speed 100 = one full turn every 10 seconds.
-- Needs a two-colour border (set in Themes/loader.lua).
hl.animation({ leaf = "borderangle", enabled = true, speed = 100, bezier = "linear", style = "loop" })

-----------------------------
---- WINDOWS ----------------
-----------------------------
-- Moving / resizing windows
hl.animation({ leaf = "windows", enabled = true, speed = 4.79, spring = "easy" })

-- Opening: pops in from 40% with a bouncy overshoot
hl.animation({ leaf = "windowsIn", enabled = true, speed = 4.1, spring = "bouncy", style = "popin 40%" })

-- Closing: kept quick so you're never waiting on it
hl.animation({ leaf = "windowsOut", enabled = true, speed = 5, bezier = "easeOutQuint", style = "gnomed" })

-----------------------------
---- FADES ------------------
-----------------------------
hl.animation({ leaf = "fadeIn", enabled = true, speed = 1.73, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "fade", enabled = true, speed = 3.03, bezier = "quick" })

-----------------------------
---- LAYERS -----------------
-----------------------------
-- Waybar, Fuzzel, notifications, etc.
hl.animation({ leaf = "layersIn", enabled = true, speed = 4, bezier = "easeOutQuint", style = "slide" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 2, bezier = "easeOutQuint", style = "slide" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 1.5, bezier = "linear", style = "fade" })
hl.animation({ leaf = "fadeLayersIn", enabled = true, speed = 1.79, bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1.39, bezier = "almostLinear" })

-----------------------------
---- WORKSPACES -------------
-----------------------------
-- Styles: slide, slidevert, fade, slidefade N%, slidefadevert N%
hl.animation({ leaf = "workspaces", enabled = true, speed = 3, spring = "easy", style = "slidefade 20%" })
hl.animation({ leaf = "workspacesIn", enabled = true, speed = 3, spring = "easy", style = "slidefade 20%" })
hl.animation({ leaf = "workspacesOut", enabled = true, speed = 3, spring = "easy", style = "slidefade 20%" })

-----------------------------
---- ZOOM -------------------
-----------------------------
hl.animation({ leaf = "zoomFactor", enabled = true, speed = 7, bezier = "quick" })
