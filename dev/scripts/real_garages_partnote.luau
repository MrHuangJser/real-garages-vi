-- Real Garages VI part notes (dev only, never shipped). In a vehicle, F8 or LB + R3 (right stick pressed) writes every part on it to
-- vise.log ([part]), with its slot, and which parts changed last: at Rafi's that's the row you're looking at, because it's on the car.
-- Numpad 5 (F7 is the launcher's first person) puts TRY on the vehicle, or takes it off again, and says a second later whether it's on.
local G = require("real_garages_game")
local LOOK_EVERY_S, SHOW_S = 0.5, 4.0
local TRY, TRY_NAME = 0x27796115, "Air suspension?" -- docs/research/mod-parts.md, "Sizes"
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

local trying: { car: string, t: number, want: boolean }? = nil
local function has(car: string): boolean return table.find(G.parts_on(car) or {}, TRY) ~= nil end
local function try_part(dt: number)
	if trying then
		trying.t -= dt
		if trying.t > 0 then return end
		local on = G.exists(trying.car) and has(trying.car)
		tell(string.format("%s %s%s", TRY_NAME, if on then "is ON" else "is OFF", if on == trying.want then "." else ": the game didn't take it."))
		vise.log("[part] try " .. string.format("%08X on %08X: ", TRY, G.model(trying.car)) .. text)
		trying = nil
	elseif vise.input.just_pressed("NUMPAD5") then
		local car = G.current_vehicle()
		if not car then tell("Not in a vehicle."); return end
		local on = has(car)
		if on then pcall(G.N, "VEHICLE::_REMOVE_MOD_ITEM_FROM_VEHICLE", "h,u32->", car, TRY) else G.add_part(car, TRY) end
		trying = { car = car, t = 1.0, want = not on }
	end
end

vise.on_tick(function(dt: number)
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
	local tw, th = vise.ui.measure_text(text)
	local x, y = (W - tw) / 2, H * 0.12
	vise.ui.draw_rect(x - 14, y - 8, tw + 28, th + 16, 0, 0, 0, 0.75)
	vise.ui.draw_text(x, y, text, 1, 1, 1, 1)
end)
vise.log(string.format("[part] ready: %d notes so far. In a vehicle, F8 or LB + R3 takes one, Numpad 5 tries %s", count, TRY_NAME))
