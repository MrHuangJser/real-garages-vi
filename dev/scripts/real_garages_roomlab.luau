-- Real Garages VI room lab (dev only, never shipped). Reads only. How much room every parking space has, for the biggest vehicle it takes.
-- "Measure spaces" in the dev tools app turns it on and off: near a lot (yours or not) it measures each space for land vehicles once, by
-- itself. "Measure this gap" measures left, right and up from where you stand, facing through it (a gate, a garage door).
-- vise.log, a line per height over the ground: [room] <lot> <space> h<height> f<ahead> b<behind> then for each half metre from 7.5 m behind
-- the space's middle to 7.5 m ahead: the free room to the left and to the right of its middle line, a letter or digit each (0-9 a-v: steps of
-- 0.25 m, v: 7.75 m or more). u: the same upwards, from 1 m over the ground, steps of 0.5 m.
-- Vehicles and people don't count: the rays ask for the world, objects and plants only.
local Data = require("real_garages_data")
local Core = require("real_garages_core")
local G = require("real_garages_game")

-- A place that's marked and not a lot yet: measured by itself as soon as you're near, once, with the switch on or off. For the biggest
-- vehicles it reaches further: 10 m ahead and behind, 5.5 m over the ground, and up in steps of 0.75 m.
local SITES: { any } = {
}
local MASK = 1 + 16 + 256
local NEAR_M, RAYS_A_FRAME = 45.0, 24
local HEIGHTS = { 0.6, 1.2, 2.0, 3.0, 4.2 }
local STATIONS, STEP = 31, 0.5
local DIGITS = "0123456789abcdefghijklmnopqrstuv"
local on = vise.storage.get("on") == true
local kept = vise.storage.get("done") -- measured already, over a reload too; turned on again with nothing left, it starts over
local done: { [string]: boolean } = if type(kept) == "table" then kept :: any else {}
local text, left = "", 0.0
-- The rays to shoot, a few a frame (VISE's scripts have no coroutines), and what to do with how far they got
type Ray = { number }
local queue: { Ray }, got: { number | false }, finish: (() -> ())? = {}, {}, nil

-- How far a ray gets, up to its length. nil: the game didn't answer.
local function ray(x: number, y: number, z: number, dx: number, dy: number, dz: number, len: number): number?
	local ok, d = pcall(function(): number?
		local id = G.N("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32",
			x, y, z, x + dx * len, y + dy * len, z + dz * len, MASK, G.me(), 7)
		local hit, at, normal, ent = buffer.create(16), buffer.create(16), buffer.create(16), buffer.create(16)
		if G.N("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,b->u32", id, hit, at, normal, ent, false) ~= 2 then return nil end
		if buffer.readu8(hit, 0) == 0 then return len end
		local ex, ey, ez = buffer.readf32(at, 0), buffer.readf32(at, 4), buffer.readf32(at, 8)
		return math.min(len, math.sqrt((ex - x) ^ 2 + (ey - y) ^ 2 + (ez - z) ^ 2))
	end)
	return if ok then d else nil
end

local function ask(...: number): number
	table.insert(queue, { ... })
	return #queue
end

local function begin() queue, got, finish = {}, {}, nil end

local function digit(d: number | false, step: number): string
	if not d then return "?" end
	local n = math.clamp(math.floor(d / step), 0, #DIGITS - 1)
	return string.sub(DIGITS, n + 1, n + 1)
end

local function measure(lot: any, i: number)
	begin()
	local s = lot.slots[i]
	local x, y, z, h = s[1], s[2], s[3] - 1, s[4]
	local fx, fy, rx, ry = -math.sin(h), math.cos(h), math.cos(h), math.sin(h)
	local lines: { () -> string } = {}
	local STATIONS = if lot.big then 41 else STATIONS
	local up_step, up_len = if lot.big then 0.75 else 0.5, if lot.big then 24 else 16
	for _, up in if lot.big then { 0.6, 1.2, 2.0, 3.0, 4.2, 5.5 } else HEIGHTS do
		local ahead, behind = ask(x, y, z + up, fx, fy, 0, 15), ask(x, y, z + up, -fx, -fy, 0, 15)
		local first = #queue
		for k = 0, STATIONS - 1 do
			local m = (k - (STATIONS - 1) / 2) * STEP
			local px, py = x + fx * m, y + fy * m
			ask(px, py, z + up, -rx, -ry, 0, 8)
			ask(px, py, z + up, rx, ry, 0, 8)
		end
		table.insert(lines, function()
			local out = {}
			for k = 1, 2 * STATIONS do out[k] = digit(got[first + k], 0.25) end
			return string.format("[room] %s %d h%.1f f%.1f b%.1f %s", lot.id, i, up, got[ahead] or -1, got[behind] or -1, table.concat(out))
		end)
	end
	for _, side in { -1.5, 0, 1.5 } do
		local first = #queue
		for k = 0, STATIONS - 1 do
			local m = (k - (STATIONS - 1) / 2) * STEP
			ask(x + fx * m + rx * side, y + fy * m + ry * side, z + 1, 0, 0, 1, up_len)
		end
		table.insert(lines, function()
			local out = {}
			for k = 1, STATIONS do out[k] = digit(got[first + k], up_step) end
			return string.format("[room] %s %d u%.1f %s", lot.id, i, side, table.concat(out))
		end)
	end
	finish = function()
		for _, line in lines do vise.log(line()) end
		if table.find(got, false) then vise.log(string.format("[room] %s %d: the game didn't answer every ray", lot.id, i)) end
		-- the game's own vehicles around it, which the rays don't see
		for _, v in if lot.big then G.near_vehicles() else {} do
			if not G.exists(v) then continue end
			local vx, vy, vz = G.pos(v)
			local dx, dy = vx - x, vy - y
			if dx * dx + dy * dy > 16 * 16 or math.abs(vz - z) > 6 then continue end
			local l, w = G.dims(G.model(v))
			vise.log(string.format("[room] %s %d has %s %.1f ahead, %.1f right (%.1f x %.1f m, pop %d, heading %.2f)", lot.id, i, G.model(v),
				dx * fx + dy * fy, dx * rx + dy * ry, l or 0, w or 0, G.pop_type(v), G.heading(v)))
		end
		done[lot.id .. i] = true
		vise.storage.set("done", done)
	end
end

-- A place seen from above, once, as soon as you're near: rays straight down every metre, a line for each row ([map] in the log: what's there in
-- steps of 0.25 m over z). Vehicles don't show.
local MAP: any = { id = "calad", x = -1086, y = 3582, w = 112, h = 100, z = 38, top = 14 }
local row = 0

local function map_row(): boolean
	if not MAP or done["map" .. MAP.id] then return false end
	local px, py, pz = G.pos(G.me())
	if G.dist(px, py, pz, MAP.x + MAP.w / 2, MAP.y + MAP.h / 2, MAP.z) > 75 then return false end
	begin()
	local y = MAP.y + row
	for i = 0, MAP.w - 1 do ask(MAP.x + i, y, MAP.z + MAP.top, 0, 0, -1, MAP.top + 2) end
	finish = function()
		local out = {}
		for i, d in got do out[i] = if d then digit(math.max(0, MAP.top - d), 0.25) else "?" end
		vise.log(string.format("[map] %s %d %d %s", MAP.id, MAP.x, y, table.concat(out)))
		row += 1
		if row >= MAP.h then
			done["map" .. MAP.id] = true
			vise.storage.set("done", done)
			text, left = "The place is mapped", 4
		else
			text, left = string.format("Mapping the place, %d of %d", row, MAP.h), 2
		end
	end
	return true
end

local look = 0
local function next_space(): (any, number?, number, number)
	local px, py, pz = G.pos(G.me())
	local best, best_i, best_d, measured, all = nil, nil, NEAR_M, 0, 0
	for _, lot in SITES do
		for i, s in lot.slots do
			local d = G.dist(px, py, pz, s[1], s[2], s[3])
			if not done[lot.id .. i] and d < best_d and G.ground_z(s[1], s[2], s[3]) then best, best_i, best_d = lot, i, d end
		end
	end
	-- not while one of the game's trailers or semis is there (looked at now and then)
	if best then
		look = (look + 1) % 60
		if look ~= 0 then return nil, nil, 0, 0 end
		local s = best.slots[best_i :: number]
		for _, v in G.near_vehicles() do
			local x, y, z = G.pos(v)
			if G.pop_type(v) == 6 and (G.dims(G.model(v)) or 0) > 8 and G.dist(x, y, z, s[1], s[2], s[3]) < 16 then return nil, nil, 0, 0 end
		end
	end
	if best or not on then return best, best_i, 0, 0 end
	for _, lot in Data.lots do
		for i, s in lot.slots do
			if not Core.slot_takes(lot, i, "land") then continue end
			all += 1
			if done[lot.id .. i] then measured += 1; continue end
			local d = G.dist(px, py, pz, s[1], s[2], s[3])
			-- the ground there is loaded (indoors it may not be found)
			if d < best_d and (d < 20 or G.ground_z(s[1], s[2], s[3])) then best, best_i, best_d = lot, i, d end
		end
	end
	return best, best_i, measured, all
end

vise.on_tick(function(dt: number)
	left = math.max(0, left - dt)
	if finish then
		for _ = 1, RAYS_A_FRAME do
			local r = queue[#got + 1]
			if not r then break end
			table.insert(got, ray(r[1], r[2], r[3], r[4], r[5], r[6], r[7]) or false)
		end
		if #got == #queue then
			local f = finish :: () -> ()
			finish = nil
			f()
		end
		return
	end
	if not G.exists(G.me()) then return end
	if map_row() then return end
	local lot, i, measured, all = next_space()
	if lot and i then
		text, left = if all == 0 then string.format("Measuring %s, space %d", lot.name, i) else string.format("Measuring %s, space %d (%d of %d done)", lot.name, i, measured, all), 3
		measure(lot, i)
	elseif on and left == 0 then
		text, left = string.format("Spaces measured: %d of %d. Go to another lot.", measured, all), 1
	end
end)

vise.events.on("rgvi_phone.call", function(c)
	if c.app ~= "ssr-dev" then return end
	if c.fn == "lab.room" then
		on = not on
		vise.storage.set("on", on)
		local _, _, measured, all = next_space()
		if on and measured == all then done = {}; vise.storage.set("done", done) end
		vise.log("[room] " .. (if on then "on" else "off"))
		vise.events.emit("rgvi_phone.reply", { id = c.id, ok = true,
			v = if on then "Measuring is ON: go near each lot, the count is on the screen." else "Measuring is OFF." })
	elseif c.fn == "lab.gap" then
		if finish then vise.events.emit("rgvi_phone.reply", { id = c.id, ok = false, v = "Busy with a space, try again." }); return end
		begin()
		local x, y, z = G.pos(G.me())
		local h = G.heading(G.me())
		local rx, ry = math.cos(h), math.sin(h)
		for _, up in { -0.4, 0.2, 1.0 } do
			ask(x, y, z + up, -rx, -ry, 0, 20)
			ask(x, y, z + up, rx, ry, 0, 20)
		end
		for _, side in { -1.0, 0, 1.0 } do ask(x + rx * side, y + ry * side, z, 0, 0, 1, 20) end
		finish = function()
			local function d(k: number): number return got[k] or 0 end
			local wide = math.min(d(1) + d(2), d(3) + d(4), d(5) + d(6))
			local high = 1 + math.min(d(7), d(8), d(9))
			vise.log(string.format("[room] gap at { %.2f, %.2f, %.2f, %.2f }: %.2f wide, %.2f high", x, y, z, h, wide, high))
			vise.events.emit("rgvi_phone.reply", { id = c.id, ok = true, v = string.format("%.0f ft wide, %.0f ft high", wide * 3.28084, high * 3.28084) })
		end
	end
end)

vise.ui.on_hud(function()
	if left <= 0 or text == "" then return end
	local W, H = vise.ui.viewport_size()
	local tw, th = vise.ui.measure_text(text)
	local x, y = (W - tw) / 2, H * 0.10
	vise.ui.draw_rect(x - 14, y - 8, tw + 28, th + 16, 0, 0, 0, 0.75)
	vise.ui.draw_text(x, y, text, 1, 1, 1, 1)
end)
vise.log("[room] ready, " .. (if on then "on" else "off") .. ": its buttons are in the dev tools app")
