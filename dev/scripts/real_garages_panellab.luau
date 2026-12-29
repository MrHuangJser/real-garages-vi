-- Real Garages VI panel lab (dev only, never shipped). In a vehicle: F6 or LB + L3 (left stick pressed) puts the next of STEPS on it (Shift + F6 the
-- one before), F8 or LB + R3 puts it back as it came. Says a moment later what the game took; [panel] in vise.log. Not at Rafi's: his undo compares
-- the whole car. The parts are the game's own, sold by no shop (docs/research/mod-parts.md, "Panels").
local G = require("real_garages_game")
local WAIT_S, SHOW_S = 1.2, 8.0
local STEPS: { { name: string, parts: { number } } } = {
	{ name = "Front doors off", parts = { 0xBE3932FB } },
	{ name = "Left front door off", parts = { 0x32ECDFD5 } },
	{ name = "All doors off", parts = { 0xBE3932FB, 0xD36285C3 } },
	{ name = "Front fenders off", parts = { 0x41A00147, 0x7ADFC6D3 } },
	{ name = "Doors, fenders, hood and front bumper off", parts = { 0xBE3932FB, 0xD36285C3, 0x41A00147, 0x7ADFC6D3, 0x69B40D18, 0x946DE78B } },
	{ name = "Carbon doors", parts = { 0x4B6145BC } },
	{ name = "Carbon doors, fenders, trunk and skirts", parts = { 0x4B6145BC, 0x3D38D1A4, 0xACBB6693, 0x5F47DEF9 } },
	{ name = "Carbon body shell", parts = { 0x218276AA } },
	{ name = "Two-Tone doors", parts = { 0xAF1CB339 } },
	{ name = "Two-Tone doors, fenders, trunk and skirts", parts = { 0xAF1CB339, 0x66310C27, 0x16B673B5, 0x3986E84B } },
	{ name = "Two-Tone body shell", parts = { 0xF1366EDD } },
	{ name = "Scrapyard left door and fender", parts = { 0x08B5E4D1, 0x8F273D6E } },
}
local ours: { [number]: boolean } = {}
for _, s in STEPS do for _, p in s.parts do ours[p] = true end end

local text, left = "", 0.0
local function tell(s: string) text, left = s, SHOW_S; vise.log("[panel] " .. s) end
local function set_of(list: { number }): { [number]: boolean }
	local out = {}
	for _, p in list do out[p] = true end
	return out
end

local car: string? = nil -- the one being worked on, how it came, and the step it's at (0: as it came)
local came: { number } = {}
local step = 0
local job: { phase: string, t: number, want: { number } }? = nil

-- The parts the car should have: the step's, and what it came with in every other slot
local function wanted(): { number }
	local list, taken = {}, {}
	for _, p in if step > 0 then STEPS[step].parts else {} do table.insert(list, p); taken[G.slot_of_part(p)] = true end
	for _, p in came do if not taken[G.slot_of_part(p)] then table.insert(list, p) end end
	return list
end

local function start(by: number?)
	if job then return end
	local now = G.current_vehicle()
	if now and now ~= car then
		local list = G.parts_on(now)
		if not list then tell("The parts of this vehicle can't be read."); return end
		car, came, step = now, {}, 0
		for _, p in list do if not ours[p] then table.insert(came, p) end end -- (one parked with a step on: that's not how it came)
		vise.log(string.format("[panel] model %08X, %d parts", G.model(now), #list))
	end
	local c = car
	if not c or not G.exists(c) then tell("Get in a vehicle first."); car = nil; return end
	step = if by then (step + by) % (#STEPS + 1) else 0
	local want = wanted()
	local keep = set_of(want)
	-- what's in the way comes off first, and the new parts go on once it's gone: both at once can lock a slot for good
	local slots = {}
	for _, p in want do slots[G.slot_of_part(p)] = p end
	for _, p in G.parts_on(c) or {} do
		if not keep[p] and (ours[p] or slots[G.slot_of_part(p)]) then pcall(G.N, "VEHICLE::_REMOVE_MOD_ITEM_FROM_VEHICLE", "h,u32->", c, p) end
	end
	job = { phase = "off", t = WAIT_S, want = want }
	text, left = "...", SHOW_S
end

local function work(dt: number)
	local j, c = job, car
	if not j then return end
	if not c or not G.exists(c) then job, car = nil, nil; tell("The vehicle is gone."); return end
	j.t -= dt
	if j.t > 0 then return end
	local on = set_of(G.parts_on(c) or {})
	if j.phase == "off" then
		for _, p in j.want do if not on[p] then G.add_part(c, p) end end
		j.phase, j.t = "on", WAIT_S
		return
	end
	job = nil
	local missing, lost, stuck = {}, {}, {}
	local want = set_of(j.want)
	for _, p in j.want do if not on[p] then table.insert(if ours[p] then missing else lost, string.format("%08X", p)) end end
	for p in on do if ours[p] and not want[p] then table.insert(stuck, string.format("%08X", p)) end end
	local name = if step == 0 then "As it came" else string.format("%d of %d: %s", step, #STEPS, STEPS[step].name)
	tell(name .. (if #missing > 0 then string.format(". NOT TAKEN: %s", table.concat(missing, " ")) else "") .. (if #stuck > 0 then ". STILL ON: " .. table.concat(stuck, " ") else ""))
	if #lost > 0 then vise.log(string.format("[panel] %d of its own parts are off with it: %s", #lost, table.concat(lost, " ", 1, math.min(#lost, 16)))) end
end

vise.on_tick(function(dt: number)
	left = math.max(0, left - dt)
	work(dt)
	local lb = vise.input.pad_is_down("LB")
	if vise.input.just_pressed("F6") then start(if vise.input.is_down("SHIFT") then -1 else 1)
	elseif lb and vise.input.pad_just_pressed("L3") then start(1)
	elseif vise.input.just_pressed("F8") or (lb and vise.input.pad_just_pressed("R3")) then start(nil) end
end)

vise.ui.on_hud(function()
	if left <= 0 then return end
	local W, H = vise.ui.viewport_size()
	local tw, th = vise.ui.measure_text(text)
	local x, y = (W - tw) / 2, H * 0.12
	vise.ui.draw_rect(x - 14, y - 8, tw + 28, th + 16, 0, 0, 0, 0.75)
	vise.ui.draw_text(x, y, text, 1, 1, 1, 1)
end)
vise.log(string.format("[panel] ready: %d steps. In a vehicle, F6 or LB + L3 for the next, F8 or LB + R3 back as it came", #STEPS))
