------------------
---- MONITORS ----
------------------

-- See https://wiki.hypr.land/configuring/core/monitors/
hl.monitor({
	output = "",
	mode = "highres",
	position = "auto",
	scale = "auto",
})

hl.config({ xwayland = { force_zero_scaling = true } })
