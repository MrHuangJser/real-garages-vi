-- Real Garages VI trespass check (dev only, never shipped). Reads only. Does the game count you as trespassing where you stand?
-- On and off with its button in the dev tools app, which this script answers itself; it stays as you left it over a reload.
-- Shows it at the top of the screen and writes to vise.log ([trespass]) each time it changes: for picking a new lot.
-- LAW::_IS_TRESPASSING_IN_ANY_AREA(ped, kinds): three kinds of area, a bit each; the game's scripts always ask for all of them (7).
local G = require("real_garages_game")
local EVERY_S = 0.25
local clock, wait, last, text = 0.0, 0.0, "", ""
local on = vise.storage.get("on") == true

local function ask(kinds: number): string
	local ok, v = pcall(G.N, "LAW::_IS_TRESPASSING_IN_ANY_AREA", "h,i32->b", G.me(), kinds)
	return if not ok then "?" elseif v == true then "yes" else "no"
end

vise.on_tick(function(dt: number)
	if not on then return end
	clock += dt
	wait -= dt
	if wait > 0 then return end
	wait = EVERY_S
	if not G.exists(G.me()) then text = ""; return end
	local any = ask(7)
	local now = string.format("%s (kinds 1, 2, 4: %s, %s, %s), wanted %d, %s", any, ask(1), ask(2), ask(4), G.wanted(),
		if G.current_vehicle() then "in a vehicle" else "on foot")
	local x, y, z = G.pos(G.me())
	text = string.format("Trespassing here: %s   (%.1f, %.1f, %.1f)", string.upper(any), x, y, z)
	if now ~= last then
		last = now
		vise.log(string.format("[trespass] %.0f s, at %.1f, %.1f, %.1f: %s", clock, x, y, z, now))
	end
end)

vise.events.on("rgvi_phone.call", function(c)
	if c.app ~= "ssr-dev" or c.fn ~= "lab.trespass" then return end
	on = not on
	vise.storage.set("on", on)
	text, last, wait = "", "", 0
	vise.log("[trespass] " .. (if on then "on" else "off"))
	vise.events.emit("rgvi_phone.reply", { id = c.id, ok = true,
		v = if on then "Trespass check is ON: the answer is at the top of the screen as you move." else "Trespass check is OFF." })
end)

vise.ui.on_hud(function()
	if text == "" then return end
	local W, H = vise.ui.viewport_size()
	local tw, th = vise.ui.measure_text(text)
	local x, y = (W - tw) / 2, H * 0.06
	vise.ui.draw_rect(x - 14, y - 8, tw + 28, th + 16, 0, 0, 0, 0.75)
	vise.ui.draw_text(x, y, text, 1, 1, 1, 1)
end)
vise.log("[trespass] ready, " .. (if on then "on" else "off") .. ": its button is in the dev tools app")
