-- Real Garages VI theft lab (dev only, never shipped). Reads only. Why is getting into a car of yours now and then a car theft?
-- Writes to vise.log ([theft]) what the game says of the car you walk up to, get into and drive, each time that changes, and
-- when the wanted level does: before you get in, in the seat, and after Sunshine hands the car back to the game (at once).
local G = require("real_garages_game")
local LOOK_EVERY_S, REACH_M, WATCH_S, SHOW_S = 0.1, 6.0, 90.0, 4.0

local clock, wait, left, text = 0.0, 0.0, 0.0, ""
local near: string?, near_state = nil, "" -- the car you're beside, on foot
local car: string?, car_state, since = nil, "", 0.0 -- the one you got into
local stars = -1

local function tell(s: string) text, left = s, SHOW_S end
local function ask(name: string, sig: string, h: string): string
	local ok, v = pcall(G.N, name, sig, h)
	return if not ok then "?" elseif v == true then "yes" elseif v == false then "no" else tostring(v)
end
-- two handles: whether you ever owned it, by the game's record, and the game's own theft test (only says yes while you're getting in)
local function pair(name: string, a: string, b: string): string
	local ok, v = pcall(G.N, name, "h,h->b", a, b)
	return if not ok then "?" elseif v == true then "yes" else "no"
end
local function state(h: string): string
	return string.format("THEFT TEST %s, stolen %s, owner list has you %s, mission %s, lock %s, pop %s, registered by the game %s", pair("PED::_IS_PED_STEALING_VEHICLE", G.me(), h),
		ask("VEHICLE::IS_VEHICLE_STOLEN", "h->b", h), pair("ENTITY::_WAS_ENTITY_OWNED_BY_ENTITY", h, G.me()),
		ask("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", h), ask("VEHICLE::GET_VEHICLE_DOOR_LOCK_STATUS", "h->i32", h),
		tostring(G.pop_type(h)), if G.game_registered(h) then "yes" else "no")
end
local function say(what: string) vise.log(string.format("[theft] %.1f s: %s", clock, what)) end

vise.on_tick(function(dt: number)
	clock += dt
	left, wait = math.max(0, left - dt), wait - dt
	if wait > 0 then return end
	wait = LOOK_EVERY_S
	if not G.exists(G.me()) then near, car, stars = nil, nil, -1; return end

	local now = G.wanted()
	if now ~= stars then
		if stars >= 0 then
			say(string.format("WANTED %d -> %d, %s", stars, now, if car then string.format("%.1f s after getting into %s", clock - since, G.model(car)) else "on foot"))
			tell(string.format("Theft lab: wanted %d, noted.", now))
		end
		stars = now
	end

	local inside = G.current_vehicle()
	if inside and inside ~= car then
		car, since, car_state = inside, clock, state(inside)
		say(string.format("got into %s; just before: %s", G.model(inside), if near == inside then near_state else "not seen"))
		say("in the seat: " .. car_state)
		near = nil
	elseif car then
		if not G.exists(car) or (not inside and clock - since > WATCH_S) then
			car = nil
		else
			local s = state(car)
			if s ~= car_state then
				say(string.format("%.1f s after getting in: %s", clock - since, s))
				car_state = s
			end
		end
	end
	if inside then return end

	local x, y, z = G.pos(G.me())
	local v = G.any_car_at(x, y, z, REACH_M)
	if not v then near = nil; return end
	local s = state(v)
	if v ~= near or s ~= near_state then say(string.format("beside %s: %s", G.model(v), s)) end
	near, near_state = v, s
end)

vise.ui.on_hud(function()
	if left <= 0 then return end
	local W, H = vise.ui.viewport_size()
	local tw, th = vise.ui.measure_text(text)
	local x, y = (W - tw) / 2, H * 0.12
	vise.ui.draw_rect(x - 14, y - 8, tw + 28, th + 16, 0, 0, 0, 0.75)
	vise.ui.draw_text(x, y, text, 1, 1, 1, 1)
end)
vise.log("[theft] ready: reads only")
