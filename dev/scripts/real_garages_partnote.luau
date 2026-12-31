-- Real Garages VI part notes (dev only, never shipped). In a vehicle, F8 or LB + R3 (right stick pressed) writes every part on it to
-- vise.log ([part]), with its slot, and which parts changed last: at Rafi's that's the row you're looking at, because it's on the car.
-- F6 or LB + L3 is the next Exhaust Sound level, Shift + F6 or RB + L3 the next Exhaust Pops, to compare while driving.
-- Ctrl + F6 or LB + RB + L3, standing still in a car with the radio on: the radio test. What a visit to Rafi's does, one thing at a time with its
-- number on the screen, to hear which one makes the music hiccup. Again: stops it, and puts everything back.
local G = require("real_garages_game")
local Data = require("real_garages_data") :: any
local Light = require("real_garages_shop_light")
local LOOK_EVERY_S, SHOW_S = 0.5, 4.0
local PER_LINE, LINES_A_TICK = 8, 8 -- VISE takes 16 log lines a tick, and cuts a long one

local kept = vise.storage.get("part_notes")
local count: number = if type(kept) == "number" then kept else 0
local text, left, wait = "", 0.0, 0.0
local queue: { string } = {}
local seen: { car: string?, parts: { [number]: boolean }, change: string } = { car = nil, parts = {}, change = "nothing yet" }

local function tell(s: string) text, left = s, SHOW_S end
local function label(part: number): string return string.format("%08X:%08X", G.slot_of_part(part), part) end

-- Keeps what the last change was, so a note says which part you're looking at.
local function look(car: string): { number }?
	local list = G.parts_on(car)
	if not list then return nil end
	local now: { [number]: boolean } = {}
	for _, p in list do now[p] = true end
	if seen.car ~= car then
		seen = { car = car, parts = now, change = "nothing yet" }
		return list
	end
	local diff = {}
	for p in now do if not seen.parts[p] then table.insert(diff, "+" .. label(p)) end end
	for p in seen.parts do if not now[p] then table.insert(diff, "-" .. label(p)) end end
	if #diff > 0 then
		seen.change = table.concat(diff, " ", 1, math.min(#diff, 12)) .. (if #diff > 12 then string.format(" and %d more", #diff - 12) else "")
	end
	seen.parts = now
	return list
end

local function note(car: string?)
	local list = if car then look(car) else nil
	if not car or not list then tell("Not in a vehicle, or its parts can't be read."); return end
	count += 1
	vise.storage.set("part_notes", count)
	table.insert(queue, string.format("[part] note %d: model %08X, %d parts, last change %s", count, G.model(car), #list, seen.change))
	table.sort(list)
	for i = 1, #list, PER_LINE do
		local row = {}
		for j = i, math.min(i + PER_LINE - 1, #list) do table.insert(row, label(list[j])) end
		table.insert(queue, string.format("[part] note %d on: %s", count, table.concat(row, " ")))
	end
	tell(string.format("Part note %d taken (%d parts).", count, #list))
end

-- F6 or LB + L3: the next Exhaust Sound level, Shift + F6 or RB + L3: the next Exhaust Pops, on the vehicle you drive, to compare them at
-- speed. The old one off first, then the new one on: taking one off leaves no sound at all. What's on last is the vehicle's own.
local LEVELS = {
	{ name = "Exhaust sound", parts = { 0x07DCE204, 0xFE29CE9E, 0x2B5AA90B }, key = "", pad = "LB", at = 0 },
	{ name = "Exhaust pops", parts = { 0xF0C15AA8, 0xBFFF6442, 0xA54BE382, 0x042C0E3E }, key = "SHIFT", pad = "RB", at = 0 },
}
local trying: { car: string, set: any, t: number, added: boolean }? = nil
local function try_part(dt: number)
	local w = trying
	if w then
		w.t -= dt
		if w.t > 0 then return end
		if not G.exists(w.car) then trying = nil; return end
		local item = w.set.parts[w.set.at]
		if not w.added then
			G.add_part(w.car, item)
			w.added, w.t = true, 0.5
			return
		end
		local on = table.find(G.parts_on(w.car) or {}, item) ~= nil
		tell(string.format("%s: level %d of %d%s", w.set.name, w.set.at, #w.set.parts, if on then "" else " (the game didn't take it)"))
		vise.log("[part] " .. text)
		trying = nil
		return
	end
	local f6, l3 = vise.input.just_pressed("F6"), vise.input.pad_just_pressed("L3")
	if not f6 and not l3 then return end
	for _, set in LEVELS do
		if f6 and vise.input.is_down("SHIFT") == (set.key == "SHIFT") or l3 and vise.input.pad_is_down(set.pad) then
			local car = G.current_vehicle()
			if not car then tell("Not in a vehicle."); return end
			local on = G.parts_on(car) or {}
			for i, x in set.parts do
				if table.find(on, x) then
					set.at = i
					pcall(G.N, "VEHICLE::_REMOVE_MOD_ITEM_FROM_VEHICLE", "h,u32->", car, x)
				end
			end
			set.at = set.at % #set.parts + 1
			trying = { car = car, set = set, t = 0.4, added = false }
			return
		end
	end
end

type Step = { name: string, on: (string) -> (), off: (string) -> (), each: ((string) -> ())? }
local ON_S, REST_S = 3.0, 3.0
local test: { car: string, at: number, t: number, on: boolean, home: { number }, black: boolean, cam: number?, light: any }? = nil

local function shop_at(): { number }
	for _, v in Data do
		if type(v) == "table" then
			if type(v.inside) == "table" then return v.inside end
			for _, w in v do if type(w) == "table" and type(w.inside) == "table" then return w.inside end end
		end
	end
	error("Rafi's place isn't in the data")
end
local function freeze(car: string, on: boolean) pcall(G.N, "ENTITY::FREEZE_ENTITY_POSITION", "h,b->", car, on) end
local function no_focus() pcall(G.N, "STREAMING::CLEAR_FOCUS", "->") end
-- as Trip.put_car does it
local function ours(car: string, to: { number }, focus: boolean)
	if focus then pcall(G.N, "STREAMING::SET_FOCUS_POS_AND_VEL", "v3,v3->", to[1], to[2], to[3], 0.0, 0.0, 0.0) end
	pcall(G.N, "STREAMING::REQUEST_COLLISION_AT_COORD", "v3->", to[1], to[2], to[3])
	freeze(car, true)
	pcall(G.N, "ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", car, to[1], to[2], to[3], false, false, false, 0.0)
	pcall(G.N, "ENTITY::SET_ENTITY_HEADING", "h,f32->", car, to[4])
end
-- as Kerosene's teleport does it
local function theirs(car: string, to: { number })
	pcall(G.N, "STREAMING::REQUEST_COLLISION_AT_COORD", "v3->", to[1], to[2], to[3])
	freeze(car, true)
	pcall(G.N, "ENTITY::SET_ENTITY_COORDS", "h,v3,b,b,b,b,f32->", car, to[1], to[2], to[3], false, false, false, false, -1.0)
end
local function home(): { number } return (test :: any).home end
local STEPS: { Step } = {
	{ name = "black screen", on = function() (test :: any).black = true end, off = function() (test :: any).black = false end },
	{ name = "car stopped, driver's tasks cleared", on = function(car)
		pcall(G.N, "ENTITY::SET_ENTITY_VELOCITY", "h,v3->", car, 0.0, 0.0, 0.0)
		freeze(car, true)
		pcall(G.N, "TASK::CLEAR_VEHICLE_TASKS", "h->", car)
		pcall(G.N, "TASK::CLEAR_PED_TASKS", "h->", G.me())
	end, off = function(car) freeze(car, false) end },
	{ name = "your controls, minimap and doors", on = function(car)
		pcall(G.N, "VEHICLE::SET_VEHICLE_HANDBRAKE", "h,b->", car, true)
		pcall(G.N, "VEHICLE::SET_VEHICLE_DOORS_LOCKED", "h,i32->", car, 4)
		Light.set_hud(false)
		Light.set_player_control(false)
	end, off = function(car)
		pcall(G.N, "VEHICLE::SET_VEHICLE_HANDBRAKE", "h,b->", car, false)
		pcall(G.N, "VEHICLE::SET_VEHICLE_DOORS_LOCKED", "h,i32->", car, 1)
		Light.set_hud(true)
		Light.set_player_control(true)
	end },
	{ name = "camera", on = function(car)
		local x, y, z = G.pos(car)
		local ok, cam = pcall(G.N, "CAMERA::CREATE_CAMERA_WITH_PARAMS", "u32,v3,v3,f32,b,i32->i32", vise.joaat("DEFAULT_SCRIPTED_CAMERA"),
			x, y, z + 6.0, -80.0, 0.0, 0.0, 50.0, true, 2)
		if not ok or type(cam) ~= "number" or cam == 0 then return end
		(test :: any).cam = cam
		pcall(G.N, "CAMERA::SET_CAM_ACTIVE", "i32,b->", cam, true)
		pcall(G.N, "CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", true, true, 600, true, false, 0)
	end, off = function()
		local w = test :: any
		if not w.cam then return end
		pcall(G.N, "CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", false, true, 600, true, false, 0)
		pcall(G.N, "CAMERA::SET_CAM_ACTIVE", "i32,b->", w.cam, false)
		pcall(G.N, "CAMERA::DESTROY_CAM", "i32,b->", w.cam, false)
		w.cam = nil
	end },
	{ name = "clock to noon", on = function() local s = {}; (test :: any).light = s; Light.showroom(s, true) end,
		off = function() local w = test :: any; if w.light then Light.showroom(w.light, false); w.light = nil end end },
	{ name = "our move to Rafi's", on = function(car) ours(car, shop_at(), true) end, off = function(car) ours(car, home(), true) end },
	{ name = "our move, streaming left alone", on = function(car) ours(car, shop_at(), false) end, off = function(car) ours(car, home(), false) end },
	{ name = "Kerosene's way to move", on = function(car) theirs(car, shop_at()) end, off = function(car) theirs(car, home()) end },
}
local function stop_test(why: string)
	local w = test
	if not w then return end
	if G.exists(w.car) then
		if w.on then pcall(STEPS[w.at].off, w.car) end
		local x, y, z = G.pos(w.car)
		if G.dist(x, y, z, w.home[1], w.home[2], w.home[3]) > 3 then ours(w.car, w.home, true) end
		freeze(w.car, false)
	end
	no_focus()
	test = nil
	tell("Radio test: " .. why)
	vise.log("[part] radio test: " .. why)
end
local function radio_test(dt: number): boolean
	local f6 = vise.input.just_pressed("F6") and vise.input.is_down("CTRL")
	local pad = vise.input.pad_just_pressed("L3") and vise.input.pad_is_down("LB") and vise.input.pad_is_down("RB")
	if f6 or pad then
		if test then stop_test("stopped, all put back."); return true end
		local car = G.current_vehicle()
		local ok, speed = pcall(G.N, "ENTITY::GET_ENTITY_SPEED", "h->f32", car)
		if not car or not ok or speed > 0.5 or (G.model_type(G.model(car)) or "land") ~= "land" then tell("Radio test: stand still in a car first."); return true end
		local x, y, z = G.pos(car)
		test = { car = car, at = 0, t = REST_S, on = false, home = { x, y, z, G.heading(car) }, black = false }
		tell("Radio test: listen for the numbers.")
		return true
	end
	local w = test
	if not w then return false end
	if G.current_vehicle() ~= w.car then stop_test("you left the car, all put back."); return true end
	w.t -= dt
	if w.t > 0 then return true end
	if w.on then
		pcall(STEPS[w.at].off, w.car)
		w.on, w.t = false, REST_S
		tell(string.format("%d of %d back: %s", w.at, #STEPS, STEPS[w.at].name))
	elseif w.at >= #STEPS then
		stop_test("done. Which numbers hiccuped, and going there or back?")
	else
		freeze(w.car, false)
		no_focus()
		w.at += 1
		w.on, w.t = true, ON_S
		tell(string.format("%d of %d: %s", w.at, #STEPS, STEPS[w.at].name))
		vise.log(string.format("[part] radio test %d: %s", w.at, STEPS[w.at].name))
		local ok, err = pcall(STEPS[w.at].on, w.car)
		if not ok then stop_test("step " .. w.at .. " failed: " .. tostring(err)) end
	end
	return true
end
vise.on_unload(function() pcall(stop_test, "unloaded, all put back.") end)

vise.on_tick(function(dt: number)
	if radio_test(dt) then left = math.max(0, left - dt); return end
	try_part(dt)
	left, wait = math.max(0, left - dt), wait - dt
	for _ = 1, LINES_A_TICK do
		if #queue == 0 then break end
		vise.log(table.remove(queue, 1) :: string)
	end
	local want = vise.input.just_pressed("F8") or (vise.input.pad_is_down("LB") and vise.input.pad_just_pressed("R3"))
	if not want and wait > 0 then return end
	wait = LOOK_EVERY_S
	local car = G.current_vehicle()
	if want then note(car) elseif car then look(car) end
end)

vise.ui.on_hud(function()
	if left <= 0 then return end
	local W, H = vise.ui.viewport_size()
	if test and test.black then vise.ui.draw_rect(0, 0, W, H, 0, 0, 0, 1) end
	local tw, th = vise.ui.measure_text(text)
	local x, y = (W - tw) / 2, H * 0.12
	vise.ui.draw_rect(x - 14, y - 8, tw + 28, th + 16, 0, 0, 0, 0.75)
	vise.ui.draw_text(x, y, text, 1, 1, 1, 1)
end)
vise.log(string.format("[part] ready: %d notes so far. In a vehicle, F8 or LB + R3 takes one, F6 or LB + L3 is the next exhaust sound, Shift + F6 or RB + L3 the next pops", count))
