-- Real Garages VI pier lab (dev only, never shipped): which of the game's own pieces Rafi's Workshop could be built from.
-- A small map editor: the piece in your hand follows where you look; what you place is kept in vise.storage and put back after a reload or a restart.
--   F6 (or LB + L3): the next piece in your hand. Shift + F6: the one before, or the same again right after placing one. Semicolon (Shift: back): the next group.
--   Comma / period: turns it. Minus / equals: down / up. With Shift: slowly.
--   Hold Ctrl: snaps to the end or side of a placed piece of the same kind.
--   F8 (or LB + R3): places it. Slash: picks up the placed piece nearest to where you look. Delete: takes away the one in your hand, or else that nearest one.
--   With nothing in your hand, F8 notes every piece standing within 200 m in the log, also those placed with Kerosene's Spooner.
--     In a boat: holds it still as the game's Dock does; again, also from the pier, lets it go.
--   Ctrl + Shift + F6: a whole platform on the water ahead of you, also from a boat.
--   Ctrl + F6 twice: takes everything away, and whatever lies loose within 80 m.
-- In a boat it also shows the water left under the hull at the bow, middle and stern, and logs every bit of damage with it.
-- Once a load it lists every boat's size and how far its hull goes below its middle.
-- The same keys as the boat lab and partnote: not together with them.
local G = require("real_garages_game")
local MODELS = require("real_garages_models")
local NAMES = require("real_garages_pierlab_names")
local N = G.N
local OBJECTS = 3 -- _GET_ENTITIES_NEAR_POINT's type
local SHOW_S, WAIT_S, GAP_M = 8.0, 20.0, 2.0
local NEAR_M, FAR_M = 1.5, 60.0 -- how far from you a piece can be put
local TURN_S, LIFT_S, SLOW = math.rad(60), 1.5, 0.15 -- radians and metres a second, and with Shift
local BACK_M = 200.0 -- a saved piece is made once you're this near
local FEET_M = 1.0 -- a ped's position is about this far above its feet
local STAND_S = 1.0 -- this long at one height counts as standing

-- sit: on water, its middle this far above the surface (a pontoon floats with its middle there); hang: made to hang, its middle goes on the surface everywhere
-- top: on water, its top this far above the surface
type Piece = { name: string, group: string, sit: number?, hang: boolean?, top: number? }
local PIECES: { Piece } = {
	{ name = "prefab_am_pontoon_01", group = "Pier", sit = 0 },
	{ name = "prop_am_barge_01a", group = "Pier", sit = -1.38 },
	{ name = "prop_am_barge_02a", group = "Pier", sit = -1.38 },
	{ name = "prop_am_gangway_01a", group = "Pier" },
	{ name = "prop_am_gangway_02a", group = "Pier" },
	{ name = "prop_am_ramp_boat_01a", group = "Pier" },
	{ name = "prop_am_ramp_boat_02a", group = "Pier" },
	{ name = "prop_am_dock_fender_01b", group = "Pier", hang = true },
	{ name = "prop_am_dock_ropetyre_02a", group = "Pier", hang = true },
	{ name = "prop_am_dock_chaintyre_01a", group = "Pier", hang = true },
	{ name = "prop_am_dock_mooring_02a", group = "Pier" },
	{ name = "prop_am_dock_mooring_03a", group = "Pier" },
	{ name = "prop_am_dock_mooring_06a", group = "Pier" },
	{ name = "prop_am_bollard_wood_01a", group = "Pier" },
	{ name = "prop_am_lifering_01a", group = "Pier" },
	{ name = "prop_am_buoy_dock_03a", group = "Pier", sit = 0 },
	-- (tw10_*: the map's own near Wild Hog Point; the game only has them while you're around there)
	{ name = "tw10_09d_boat_jetty", group = "Other decks and huts", sit = 0 },
	{ name = "tw10_11e_jetty", group = "Other decks and huts", sit = 0 },
	{ name = "tw10_11e_boathouse", group = "Other decks and huts", sit = 0 },
	{ name = "tw10_11d_build6_boathouse", group = "Other decks and huts", sit = 0 },
	{ name = "prop_am_container_flatrack_lowered", group = "Other decks and huts" },
	{ name = "prop_am_steel_sheet_01a", group = "Other decks and huts" },
	{ name = "prop_am_steel_sheet_02a", group = "Other decks and huts" },
	{ name = "prop_am_pontoon_floats_01a", group = "Other decks and huts", sit = 0 },
	{ name = "prefab_am_cabin_portable_01a", group = "Other decks and huts" },
	{ name = "prefab_am_cabin_portable_02a", group = "Other decks and huts" },
	{ name = "prefab_am_beach_hut_02a", group = "Other decks and huts" },
	{ name = "prop_am_boat_hoist_01a", group = "Boat yard" },
	{ name = "prop_am_boat_hoist_03a", group = "Boat yard" },
	{ name = "prop_am_boat_hoist_02b", group = "Boat yard" },
	{ name = "prop_am_boatlift_01a", group = "Boat yard", hang = true },
	{ name = "prop_am_boatlift_01b", group = "Boat yard", hang = true },
	{ name = "prop_am_crane_dock_02a", group = "Boat yard" },
	{ name = "prop_am_crane_dock_03a", group = "Boat yard" },
	{ name = "prop_am_trailer_boat_03a", group = "Boat yard" },
	{ name = "prop_am_trailer_boat_07a", group = "Boat yard" },
	{ name = "prop_am_trailer_smallboats_empty_01a", group = "Boat yard" },
	{ name = "prop_am_boat_covered_lurepredator_01a", group = "Boat yard" },
	{ name = "prop_am_boat_covered_bombora_01a", group = "Boat yard" },
	{ name = "prop_am_outboard_rack_01a", group = "Boat yard" },
	{ name = "prop_am_outboard_rack_04a", group = "Boat yard" },
	{ name = "prop_am_dock_dieseldelivery_01a", group = "Boat yard" },
	{ name = "prop_am_dock_electricbox_04a", group = "Boat yard" },
	{ name = "prop_am_cart_dock_02a", group = "Boat yard" },
	{ name = "prop_am_tool_cabinet_01a", group = "Workshop" },
	{ name = "prop_am_toolbox_04a", group = "Workshop" },
	{ name = "prop_am_toolbox_05a", group = "Workshop" },
	{ name = "prop_am_workbench_metal_01a", group = "Workshop" },
	{ name = "prop_am_workbench_wood_01a", group = "Workshop" },
	{ name = "prop_am_workbench_wood_04a", group = "Workshop" },
	{ name = "prop_am_storage_cabinet_01a", group = "Workshop" },
	{ name = "prop_am_compressor_01a", group = "Workshop" },
	{ name = "prop_am_compressor_02a", group = "Workshop" },
	{ name = "prop_am_welder_trolley_01a", group = "Workshop" },
	{ name = "prop_am_tank_welder_oxy_01a", group = "Workshop" },
	{ name = "prop_am_engine_hoist_01a", group = "Workshop" },
	{ name = "prop_am_car_jack_01a", group = "Workshop" },
	{ name = "prop_am_truck_jack_01a", group = "Workshop" },
	{ name = "prop_am_scrap_car_engine_v8_01a", group = "Workshop" },
	{ name = "prop_am_tyre_changer_01a", group = "Workshop" },
	{ name = "prop_am_shelf_tyres_01a", group = "Workshop" },
	{ name = "prop_am_tyre_new_01b", group = "Workshop" },
	{ name = "prop_am_barrel_oildrum_rack_01a", group = "Workshop" },
	{ name = "prop_am_jerrycan_01a", group = "Workshop" },
	{ name = "prop_am_stepladder_03a", group = "Workshop" },
	{ name = "prop_am_tank_fuel_06a", group = "Workshop" },
	{ name = "prop_am_metal_canopy_01a", group = "Cover and light" },
	{ name = "prop_am_gazebo_11a", group = "Cover and light" },
	{ name = "prop_am_gazebo_08a", group = "Cover and light" },
	{ name = "prop_am_container_01a", group = "Cover and light" },
	{ name = "prop_am_container_02a", group = "Cover and light" },
	{ name = "prop_am_container_03a", group = "Cover and light" },
	{ name = "prop_am_worklight_01a", group = "Cover and light" },
	{ name = "prop_am_worklight_02a", group = "Cover and light" },
	{ name = "prop_am_worklight_03a", group = "Cover and light" },
	{ name = "prop_am_floodlight_01a", group = "Cover and light" },
	{ name = "prop_am_trailer_generator_01a", group = "Cover and light" },
	{ name = "prop_am_generator_01a", group = "Cover and light" },
	{ name = "prop_am_chair_deck_01a", group = "Rafi's things" },
	{ name = "prop_am_chair_fold_01a", group = "Rafi's things" },
	{ name = "prop_am_bbq_smoker_01a", group = "Rafi's things" },
	{ name = "prop_am_bbq_02a", group = "Rafi's things" },
	{ name = "prop_am_windsock_01a", group = "Rafi's things" },
	{ name = "prop_am_flagpole_01a", group = "Rafi's things" },
}

type Placed = { name: string, model: string, x: number, y: number, z: number, h: number, lo: { number }?, hi: { number }?,
	obj: string?, before: { [string]: boolean }?, asked: boolean, t: number, gave_up: boolean, still: number, feet: number, stood: boolean }
local function placed(name: string, x: number, y: number, z: number, h: number): Placed
	return { name = name, model = vise.mm3_64(name), x = x, y = y, z = z, h = h, asked = false, t = 0, gave_up = false, still = 0, feet = 0, stood = false }
end
local shown: Placed? = nil -- the piece in your hand
local kept: { Placed } = {}
local lift, turn, again = 0.0, nil :: number?, false -- the hand's height over the surface, its heading; again: one was just placed
local going: { [string]: number } = {} -- objects asked to go, and how often
local at = vise.storage.get("pierlab_at4")
local index: number = if type(at) == "number" then at else 0

local text, left = "", 0.0
local queue: { string } = {}
local function say(s: string) table.insert(queue, "[pier] " .. s) end
local function tell(s: string) text, left = s, SHOW_S; say(s) end
-- Written at every change. The build before the last clearing stays in pierlab_last.
local function save()
	local list = {}
	for _, p in kept do table.insert(list, { p.name, p.x, p.y, p.z, p.h }) end
	if vise.storage.set("pierlab_build", list) == false then tell("The build could NOT be saved.") end
end
local function feet(m: number): string return string.format("%.1f", m * 3.28084) end

-- Every object within so many metres, by the middle.
local function objects(x: number, y: number, z: number, far: number): { string }
	local list: { string } = {}
	local set = N("ITEMSETS::CREATE_ITEMSET", "b->i32", true)
	if N("ITEMSETS::IS_ITEMSET_VALID", "i32->b", set) ~= true then return list end
	local ok, err = pcall(function()
		N("ENTITY::_GET_ENTITIES_NEAR_POINT", "v3,f32,i32,i32->i32", x, y, z, far, set, OBJECTS)
		for i = 0, N("ITEMSETS::GET_ITEMSET_SIZE", "i32->i32", set) - 1 do
			local item = N("ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET", "i32,i32->i32", i, set)
			local h = if item ~= 0 then N("MISC::_GET_OBJECT_FROM_INDEXED_ITEM", "i32->h", item) else nil
			if G.exists(h) then table.insert(list, h) end
		end
	end)
	N("ITEMSETS::DESTROY_ITEMSET", "i32->", set)
	if not ok then say("a search failed: " .. tostring(err)) end
	return list
end
-- The object made for a request: the nearest of its model that wasn't there before and isn't another piece's.
-- (Looked for far out: a 72 m bridge half in the ground doesn't stay where it was asked for, 2026-12-27.)
local MADE_M = 100.0
local function find(p: Placed, within: number): string?
	local best, near = nil :: string?, within
	for _, h in objects(p.x, p.y, p.z, within + 1) do
		if G.model(h) == p.model and not going[h] and not (p.before and p.before[h]) then
			local taken = shown ~= nil and shown.obj == h
			for _, k in kept do if k.obj == h then taken = true end end
			local d = G.dist(p.x, p.y, p.z, G.pos(h))
			if not taken and d < near then best, near = h, d end
		end
	end
	return best
end

-- Claimed first: some stop being the script's own (loose parts, pieces that broke), and the game then ignores the delete (2026-12-27, a pier full of trash).
local function delete(h: string)
	pcall(N, "ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
	pcall(N, "OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(h))
end
-- Asked for, but not there yet when it was dropped (F6 pressed fast left those behind, 2026-12-27): taken as soon as they appear.
local late: { Placed } = {}
local function drop(p: Placed)
	local h = p.obj or (if p.asked then find(p, MADE_M) else nil)
	if h and G.exists(h) then
		delete(h)
		going[h] = 1
	elseif p.asked and not p.obj and not p.gave_up then
		p.t = 0
		table.insert(late, p)
		return
	end
	G.model_done(p.model)
end
local function tick_late(dt: number)
	for i = #late, 1, -1 do
		local p = late[i]
		p.t += dt
		local h = find(p, MADE_M)
		if h then delete(h); going[h] = 1 end
		if h or p.t > WAIT_S then table.remove(late, i); G.model_done(p.model) end
	end
end
-- Everything loose within 80 m that nobody holds or wears: what the pieces shed. A thing of the map's own comes back when the area loads again.
-- A piece of ours from an earlier load isn't loose (population 8) and on no list: it goes by its model (a pontoon was left there, 2026-12-27).
local SWEEP_M = 80
local OURS: { [string]: string } = {}
for _, p in PIECES do OURS[vise.mm3_64(p.name)] = p.name end
local function sweep(): number
	local x, y, z = G.pos(G.me())
	local set, n = N("ITEMSETS::CREATE_ITEMSET", "b->i32", true), 0
	local ok, err = pcall(function()
		N("ENTITY::_GET_ENTITIES_NEAR_POINT", "v3,f32,i32,i32->i32", x, y, z, SWEEP_M, set, OBJECTS)
		for i = 0, N("ITEMSETS::GET_ITEMSET_SIZE", "i32->i32", set) - 1 do
			local item = N("ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET", "i32,i32->i32", i, set)
			local h = if item ~= 0 then N("MISC::_GET_OBJECT_FROM_INDEXED_ITEM", "i32->h", item) else nil
			if G.exists(h) and (G.pop_type(h) == 0 or (OURS[G.model(h)] and G.pop_type(h) == 8)) and not going[h] and N("ENTITY::IS_ENTITY_ATTACHED", "h->b", h) == false then
				delete(h)
				going[h] = 1
				n += 1
			end
		end
	end)
	N("ITEMSETS::DESTROY_ITEMSET", "i32->", set)
	if not ok then say("the sweep failed: " .. tostring(err)) end
	return n
end
-- Every piece of the list standing within 200 m, whoever placed it (Kerosene's Spooner doesn't save): name, place and turn, for the workshop.
local function note_all()
	local x, y, z = G.pos(G.me())
	local set, n = N("ITEMSETS::CREATE_ITEMSET", "b->i32", true), 0
	local ok, err = pcall(function()
		N("ENTITY::_GET_ENTITIES_NEAR_POINT", "v3,f32,i32,i32->i32", x, y, z, 200.0, set, OBJECTS)
		for i = 0, N("ITEMSETS::GET_ITEMSET_SIZE", "i32->i32", set) - 1 do
			local item = N("ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET", "i32,i32->i32", i, set)
			local h = if item ~= 0 then N("MISC::_GET_OBJECT_FROM_INDEXED_ITEM", "i32->h", item) else nil
			local name = if G.exists(h) and G.pop_type(h) ~= 0 then OURS[G.model(h)] else nil -- (0: the map's own)
			if name then
				local px, py, pz = G.pos(h)
				local rok, rx, ry, rz = pcall(N, "ENTITY::GET_ENTITY_ROTATION", "h,i32->v3", h, 2)
				say(string.format("placed: { \"%s\", %.2f, %.2f, %.2f, %.3f }, turn %s, population %d", name, px, py, pz, G.heading(h),
					if rok and type(rx) == "number" then string.format("%.2f %.2f %.2f", rx, ry :: number, rz :: number) else "?", G.pop_type(h)))
				n += 1
			end
		end
	end)
	N("ITEMSETS::DESTROY_ITEMSET", "i32->", set)
	if not ok then say("the note failed: " .. tostring(err)) end
	tell(string.format("%d pieces noted.", n))
end
local function clear()
	local list = {}
	for _, p in kept do table.insert(list, { p.name, p.x, p.y, p.z, p.h }) end
	if #list > 0 then vise.storage.set("pierlab_last", list) end
	if shown then drop(shown) end
	for _, p in kept do drop(p) end
	shown, kept = nil, {}
	save()
end

local function put(p: Placed)
	local h = p.obj
	if not h then return end
	pcall(N, "ENTITY::FREEZE_ENTITY_POSITION", "h,b->", h, true)
	pcall(N, "ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", h, p.x, p.y, p.z, false, false, false, 0.0)
	pcall(N, "ENTITY::SET_ENTITY_HEADING", "h,f32->", h, p.h)
end

local function solid(p: Placed, on: boolean)
	if p.obj then pcall(N, "ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", p.obj, on, false, false) end
end

-- Whether a spot is over a piece already placed.
local function over_piece(x: number, y: number): boolean
	for _, p in kept do
		local lo, hi = p.lo, p.hi
		if lo and hi then
			local dx, dy = x - p.x, y - p.y
			local right, ahead = dx * math.cos(p.h) + dy * math.sin(p.h), -dx * math.sin(p.h) + dy * math.cos(p.h)
			if right > lo[1] and right < hi[1] and ahead > lo[2] and ahead < hi[2] then return true end
		end
	end
	return false
end
-- Where you look, on the level you stand at, NEAR_M to FAR_M from you.
local function aim(): (number, number, number)
	local x, y, z = G.pos(G.current_vehicle() or G.me())
	local level = z - FEET_M
	local ok, cx, cy, cz = pcall(N, "CAMERA::GET_GAMEPLAY_CAM_COORD", "->v3")
	local rok, rx, _, rz = pcall(N, "CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
	if not ok or not rok or type(cx) ~= "number" or type(rx) ~= "number" then
		local h = G.heading(G.me())
		return x - math.sin(h) * 5, y + math.cos(h) * 5, level
	end
	local yaw: number, down: number = rz :: any, -math.sin(rx)
	local reach = if down > 0.01 then math.min(FAR_M * 2, math.max(0, (cz :: any) - level) / down * math.cos(rx)) else FAR_M * 2
	local dx, dy = (cx :: any) - math.sin(yaw) * reach - x, (cy :: any) + math.cos(yaw) * reach - y
	local far = math.sqrt(dx * dx + dy * dy)
	if far < 0.01 then dx, dy, far = -math.sin(yaw), math.cos(yaw), 1 end
	local by = math.clamp(far, NEAR_M, FAR_M) / far
	return x + dx * by, y + dy * by, level
end
-- The height a piece stands at there: on a placed piece you're standing on too, else on the water or the ground.
local function rest_z(piece: Piece, lo: { number }, hi: { number }, x: number, y: number, level: number): number
	local mx, my = G.pos(G.me())
	local floor, wet = level, false
	if G.current_vehicle() or not (over_piece(x, y) and over_piece(mx, my)) then
		local water, ground = G.water_z(x, y, level), G.ground_z(x, y, level)
		wet = water ~= nil and (ground == nil or ground < water)
		floor = (if wet then water else ground) or level
	end
	if wet and piece.sit then return floor + piece.sit end
	if wet and piece.top then return floor + piece.top - hi[3] end
	return if piece.hang or wet then floor else floor - lo[3]
end

local function piece_of(name: string): Piece?
	for _, p in PIECES do if p.name == name then return p end end
	return nil
end
-- Asks the game for the piece; false while its model still has to load.
local function make(p: Placed): boolean
	local lo, hi = G.box(p.model)
	if not lo or not hi then G.request_model(p.model); return false end
	p.lo, p.hi = lo, hi
	local before: { [string]: boolean } = {}
	for _, h in objects(p.x, p.y, p.z, MADE_M * 1.5) do if G.model(h) == p.model then before[h] = true end end
	p.before = before
	local ok, asked = pcall(N, "VISE::_CREATE_OBJECT", "u64,v3,b->i32", p.model, p.x, p.y, p.z, false)
	p.asked, p.t = true, 0
	if not ok or asked ~= 1 then
		p.gave_up = true
		tell(p.name .. ": the game refused it (" .. tostring(asked) .. ").")
	end
	return true
end

local function show(step: number)
	local same = false
	if shown then drop(shown); shown = nil elseif again and step < 0 then step, same = 0, true end
	again = false
	index = (index - 1 + step) % #PIECES + 1
	vise.storage.set("pierlab_at4", index)
	local piece = PIECES[index]
	local ok, valid = pcall(N, "STREAMING::IS_MODEL_VALID", "u64->b", vise.mm3_64(piece.name))
	if not ok or valid ~= true then tell(string.format("%d of %d, %s: the game doesn't have it.", index, #PIECES, piece.name)); return end
	if not same then lift = 0 end
	local x, y, level = aim()
	shown = placed(piece.name, x, y, level, turn or G.heading(G.me()))
	turn = (shown :: Placed).h
end
local function next_group(step: number)
	local from = PIECES[math.max(index, 1)].group
	local i = math.max(index, 1)
	repeat i = (i - 1 + step) % #PIECES + 1 until PIECES[i].group ~= from
	while step < 0 and i > 1 and PIECES[i - 1].group == PIECES[i].group do i -= 1 end -- back: at that group's first
	again = false
	show(i - index)
end

-- With Ctrl: against the end or side of the nearest placed piece of the same kind, level and in line with it. nil: none within 40 m.
local function snap(p: Placed, x: number, y: number): (number?, number?, number?, number?)
	local bx, by, bz, bh, near = nil :: number?, nil :: number?, nil :: number?, nil :: number?, 40.0
	local lo, hi = p.lo, p.hi
	if not lo or not hi then return nil end
	local wide, long = hi[1] - lo[1], hi[2] - lo[2]
	for _, k in kept do
		if k.model == p.model then
			for _, o in { { 0, long }, { 0, -long }, { wide, 0 }, { -wide, 0 } } do
				local kx = k.x + math.cos(k.h) * o[1] - math.sin(k.h) * o[2]
				local ky = k.y + math.sin(k.h) * o[1] + math.cos(k.h) * o[2]
				local d = G.dist(x, y, 0, kx, ky, 0)
				if d < near then bx, by, bz, bh, near = kx, ky, k.z, k.h, d end
			end
		end
	end
	return bx, by, bz, bh
end

-- The piece in your hand, every frame.
local function tick_hand(dt: number)
	local p = shown
	if not p or not p.obj or not p.lo or not p.hi then return end
	if not G.exists(p.obj) then shown = nil; return end
	local pace = if vise.input.is_down("SHIFT") then SLOW else 1
	if vise.input.is_down("COMMA") then p.h += TURN_S * pace * dt end
	if vise.input.is_down("PERIOD") then p.h -= TURN_S * pace * dt end
	if vise.input.is_down("EQUALS") then lift += LIFT_S * pace * dt end
	if vise.input.is_down("MINUS") then lift -= LIFT_S * pace * dt end
	p.h %= 2 * math.pi
	turn = p.h
	local piece = piece_of(p.name)
	if not piece then return end
	local x, y, level = aim()
	p.x, p.y, p.z = x, y, rest_z(piece, p.lo, p.hi, x, y, level) + lift
	if vise.input.is_down("CTRL") then
		local sx, sy, sz, sh = snap(p, x, y)
		if sx and sy and sz and sh then p.x, p.y, p.z, p.h, turn = sx, sy, sz, sh, sh end
	end
	put(p)
end
local function place(p: Placed)
	put(p)
	solid(p, true)
	table.insert(kept, p)
	shown, again = nil, true
	save()
	tell(string.format("Placed: %s. %d in the build.", p.name, #kept))
	say(string.format("kept: { \"%s\", %.2f, %.2f, %.2f, %.3f },", p.name, p.x, p.y, p.z, p.h))
end
-- The placed piece nearest to where you look, off the build; its edge counts, so a long pontoon isn't far.
local function take_nearest(): Placed?
	local x, y = aim()
	local best, near = nil :: number?, 6.0
	for i, p in kept do
		local lo, hi = p.lo, p.hi
		if p.obj and lo and hi then
			local dx, dy = x - p.x, y - p.y
			local right, ahead = dx * math.cos(p.h) + dy * math.sin(p.h), -dx * math.sin(p.h) + dy * math.cos(p.h)
			local ox, oy = right - math.clamp(right, lo[1], hi[1]), ahead - math.clamp(ahead, lo[2], hi[2])
			-- (over several: the smallest, a cleat before the pontoon under it)
			local d = math.sqrt(ox * ox + oy * oy) + (hi[1] - lo[1]) * (hi[2] - lo[2]) * 0.001
			if d < near then best, near = i, d end
		end
	end
	if not best then tell("No placed piece where you look."); return nil end
	local p = table.remove(kept, best) :: Placed
	save()
	return p
end
local function pick_up()
	if shown then tell("Place the one in your hand first, or Delete it."); return end
	local p = take_nearest()
	if not p then return end
	shown, again = p, false
	p.stood, turn = false, p.h
	solid(p, false)
	for i, piece in PIECES do if piece.name == p.name then index = i end end
	local piece, x, y, level = piece_of(p.name), aim()
	lift = 0
	if piece and p.lo and p.hi then lift = p.z - rest_z(piece, p.lo, p.hi, x, y, level) end
	tell("Picked up: " .. p.name)
end
-- A piece of the list that's on no build: the one in your hand at a reload, or one of the Spooner's.
local function stray(): string?
	local x, y, level = aim()
	local best, near = nil :: string?, 8.0
	for _, h in objects(x, y, level, 120.0) do
		local name = OURS[G.model(h)]
		if name and G.pop_type(h) == 8 and not going[h] then
			local mine = false
			for _, k in kept do if k.obj == h then mine = true end end
			local lo, hi = G.box(G.model(h))
			local ox, oy, oz = G.pos(h)
			local a = G.heading(h)
			local dx, dy = x - ox, y - oy
			local right, ahead = dx * math.cos(a) + dy * math.sin(a), -dx * math.sin(a) + dy * math.cos(a)
			if lo and hi then right, ahead = right - math.clamp(right, lo[1], hi[1]), ahead - math.clamp(ahead, lo[2], hi[2]) end
			local d = math.sqrt(right * right + ahead * ahead)
			if not mine then
				say(string.format("on no build: %s at %.1f %.1f %.1f, %.0f m from where you look", name, ox, oy, oz, d))
				if d < near then best, near = h, d end
			end
		end
	end
	return best
end
local function take_away()
	local left_over = if shown then nil else stray()
	if left_over then
		tell("Gone: " .. OURS[G.model(left_over)])
		delete(left_over)
		going[left_over] = 1
		return
	end
	local p = shown or take_nearest()
	shown, again = nil, false
	if p then drop(p); tell("Gone: " .. p.name) end
end

-- What the last session or load placed: still standing, or made again.
local function load_build()
	local list = vise.storage.get("pierlab_build")
	if type(list) ~= "table" then return end
	for _, e in list do table.insert(kept, placed(e[1], e[2], e[3], e[4], e[5])) end
	if #kept > 0 then tell(string.format("Your build: %d pieces.", #kept)) end
end
local function tick_piece(p: Placed, dt: number)
	if p.obj then
		if G.exists(p.obj) then return end
		p.obj, p.asked = nil, false -- gone with the area it was in: made again
	end
	if p.gave_up then return end
	if not p.asked then
		local x, y, z = G.pos(G.me())
		if G.dist(x, y, z, p.x, p.y, p.z) > BACK_M then return end
		local there = if p ~= shown then find(p, 0.5) else nil
		if there then
			p.lo, p.hi = G.box(p.model)
			if p.lo then p.obj = there end
			return
		end
		p.t += dt
		if not make(p) and p.t > WAIT_S then p.gave_up = true; tell(p.name .. ": it never loaded.") end
		return
	end
	p.t += dt
	local h = find(p, MADE_M)
	if h then
		p.obj = h
		put(p)
		if p == shown then solid(p, false) end
	elseif p.t > WAIT_S then
		p.gave_up = true
		tell(p.name .. ": asked for, but it never appeared.")
	end
end

-- On foot above its floor plan, at one height for a second, higher than its underside: it holds you.
local function standing(p: Placed, dt: number)
	local lo, hi = p.lo, p.hi
	if p.stood or not p.obj or not lo or not hi or G.current_vehicle() then return end
	local x, y, z = G.pos(G.me())
	local dx, dy = x - p.x, y - p.y
	local right, ahead = dx * math.cos(p.h) + dy * math.sin(p.h), -dx * math.sin(p.h) + dy * math.cos(p.h)
	local soles = z - FEET_M - p.z
	local over = right > lo[1] and right < hi[1] and ahead > lo[2] and ahead < hi[2] and soles > lo[3] + 0.3 and soles < hi[3] + 0.6
	if not over or math.abs(soles - p.feet) > 0.03 then
		p.still, p.feet = 0, soles
		return
	end
	p.still += dt
	if p.still >= STAND_S then
		p.stood = true
		say(string.format("%s HOLDS YOU: feet %.2f m below its top.", p.name, hi[3] - soles))
	end
end

-- The platform (user, 2026-12-27: one big deck with a crane and gear on it, not a pier glued together): two pontoons side by side, the second turned
-- round so their winches aren't next to each other. Six looked samey: each has the same winch and hatches in the same places (user). Only on water.
local DECK, DEEP_M = "prefab_am_pontoon_01", 1.5
local function build_platform()
	local model = vise.mm3_64(DECK)
	local lo, hi = G.box(model)
	if not lo or not hi then G.request_model(model); tell("Loading, press it again in a moment."); return end
	local car = G.current_vehicle()
	local from = car or G.me()
	local x, y, z = G.pos(from)
	local h = G.heading(from)
	local wide, long = hi[1] - lo[1], hi[2] - lo[2]
	local start = GAP_M + (if car then (G.dims(G.model(car)) or 5) / 2 else 0)
	local function at_deck(ahead: number, side: number): (number, number)
		return x - math.sin(h) * ahead + math.cos(h) * side, y + math.cos(h) * ahead + math.sin(h) * side
	end
	local mx, my = at_deck(start + long / 2, 0)
	local water = G.water_z(mx, my, z)
	local land = water == nil
	for _, ahead in { start, start + long / 2, start + long } do
		for _, side in { -wide, 0, wide } do
			local px, py = at_deck(ahead, side)
			local ground = G.ground_z(px, py, water or z)
			if water and ground and ground > water - DEEP_M then land = true end
		end
	end
	if not water or land then tell("Part of it would be on land or in shallow water. Go further out, a boat is fine."); return end
	for _, side in { -1, 1 } do
		local px, py = at_deck(start + long / 2, side * wide / 2)
		local ph = if side > 0 then (h + math.pi) % (2 * math.pi) else h
		table.insert(kept, placed(DECK, px, py, water, ph))
		say(string.format("platform: { \"%s\", %.2f, %.2f, %.2f, %.3f }", DECK, px, py, water, ph))
	end
	save()
	tell(string.format("A platform, %.0f x %.0f ft.", 2 * wide * 3.28084, long * 3.28084))
end

-- Holds the boat you're in as the game's own Dock does (docs/research/boat-docking.md), or lets it go; says every few seconds how far it moved.
local held: { boat: string, x: number, y: number, z: number, h: number, t: number }? = nil
local function hold_boat()
	local boat = G.current_vehicle()
	if held then
		if G.exists(held.boat) then
			pcall(N, "VEHICLE::SET_BOAT_ANCHOR", "h,b->", held.boat, false)
			pcall(N, "VEHICLE::SET_BOAT_REMAINS_ANCHORED_WHILE_PLAYER_IS_DRIVER", "h,b,b->", held.boat, false, false)
		end
		held = nil
		tell("Boat let go.")
		return
	end
	if not boat or G.model_type(G.model(boat)) ~= "boat" then return end
	local a, ae = pcall(N, "VEHICLE::SET_BOAT_REMAINS_ANCHORED_WHILE_PLAYER_IS_DRIVER", "h,b,b->", boat, true, false)
	local b, be = pcall(N, "VEHICLE::SET_BOAT_ANCHOR", "h,b->", boat, true)
	local c, ce = pcall(N, "VEHICLE::_SET_ANCHOR_DRIFT_DISTANCE", "h,f32->", boat, 0.0)
	if not (a and b and c) then say(string.format("hold refused: %s %s %s", tostring(ae), tostring(be), tostring(ce))) end
	local x, y, z = G.pos(boat)
	held = { boat = boat, x = x, y = y, z = z, h = G.heading(boat), t = 0 }
	tell("Boat held.")
end
local function tick_held(dt: number)
	local d = held
	if not d then return end
	if not G.exists(d.boat) then held = nil; return end
	d.t += dt
	if d.t < 5 then return end
	d.t = 0
	local x, y = G.pos(d.boat)
	local ok, on = pcall(N, "VEHICLE::IS_BOAT_ANCHORED", "h->b", d.boat)
	say(string.format("held: moved %.2f m, turned %.3f, anchored %s, you're %s", G.dist(x, y, 0, d.x, d.y, 0), G.heading(d.boat) - d.h, if ok then tostring(on) else "?",
		if G.current_vehicle() == d.boat then "in it" else "off it"))
end

-- The room between the lowest point of the hull and the bottom, along the boat's middle; "?" where the game gives no ground.
local under, last_h, last_e, last_b, note_t = "", "", 100, 100, 0.0
local function depth(dt: number)
	local boat = G.current_vehicle()
	if not boat or G.model_type(G.model(boat)) ~= "boat" then under, last_h = "", ""; return end
	local lo, hi = G.box(G.model(boat))
	if not lo or not hi then under = "This boat's size can't be read."; return end
	local x, y, z = G.pos(boat)
	local h = G.heading(boat)
	local least, bits = math.huge, {}
	for _, p in { { "bow", hi[2] * 0.9 }, { "middle", 0 }, { "stern", lo[2] * 0.9 } } do
		local far = p[2] :: number
		local ground = G.ground_z(x - math.sin(h) * far, y + math.cos(h) * far, z)
		local room = if ground then z + lo[3] - ground else nil
		if room then least = math.min(least, room) end
		table.insert(bits, string.format("%s %s", p[1], if room then feet(room) .. " ft" else "?"))
	end
	local e, b = G.health(boat)
	local eng, body = e or 0, b or 0
	under = string.format("Under the hull: %s%s   Engine %d%%, body %d%%", table.concat(bits, ", "), if least < 0.3 then "   TOUCHING" else "", eng, body)
	note_t -= dt
	local hurt = boat == last_h and (eng < last_e or body < last_b)
	if boat ~= last_h or hurt or note_t <= 0 then
		note_t = 10
		say(string.format("%s%s: %s at %.1f %.1f %.2f heading %.2f, water at %.2f", if hurt then "DAMAGE. " else "", (MODELS[G.model(boat)] or { "?" })[1], under, x, y, z, h, G.water_z(x, y, z) or -99))
	end
	last_h, last_e, last_b = boat, eng, body
end

-- Every boat in the game, from its model's box: nothing is spawned. low: from the boat's own middle down to its lowest point.
local function list_boats()
	local list = {}
	for key, m in MODELS :: any do
		if m[3] == "Boats" or G.model_type(key) == "boat" then
			local lo, hi = G.box(key)
			table.insert(list, if lo and hi then string.format("%s len %.1f wide %.1f low %.2f", m[1], hi[2] - lo[2], hi[1] - lo[1], -lo[3]) else m[1] .. " no size")
		end
	end
	table.sort(list)
	for i = 1, #list, 4 do say("boats: " .. table.concat(list, "; ", i, math.min(i + 3, #list))) end
end

-- Which of the long pieces the game can make here: asked a few a tick, longest first; they become the last group.
local asking, known = 0, {} :: { { name: string, len: number, line: string } }
local function tick_names()
	if asking > #NAMES then return end
	for _ = 1, 10 do
		asking += 1
		local name = NAMES[asking]
		if not name then
			table.sort(known, function(a, b) return a.len > b.len end)
			say(string.format("the game knows %d of %d pier names here", #known, #NAMES))
			local list = table.clone(known) -- the sea bridges first, in their order, then the longest
			table.sort(list, function(a, b)
				local function rank(n: string): number
					return if string.find(n, "sea_bridge", 1, true) then 0 elseif string.find(n, "rig", 1, true) then 2 elseif string.find(n, "cargo_ship", 1, true) or string.find(n, "_tank_", 1, true)
						or string.find(n, "m_crane", 1, true) then 3 else 1
				end
				local ra, rb = rank(a.name), rank(b.name)
				if ra ~= rb then return ra < rb end
				local sa, sb = ra == 0, rb == 0
				if (sa and sb) or a.len == b.len then return a.name < b.name end
				return a.len > b.len
			end)
			for _, k in list do
				if not OURS[vise.mm3_64(k.name)] then
					local ship = string.find(k.name, "cargo_ship", 1, true) or string.find(k.name, "rig", 1, true) or string.find(k.name, "_tank_", 1, true) or string.find(k.name, "m_crane", 1, true)
					table.insert(PIECES, if ship then { name = k.name, group = "Rig and ship parts" } else { name = k.name, group = "Long concrete", top = 1.5 })
					OURS[vise.mm3_64(k.name)] = k.name
				end
			end
			local x, y, z = G.pos(G.me())
			for _, h in objects(x, y, z, 250.0) do
				local name = OURS[G.model(h)]
				if name and G.pop_type(h) ~= 0 then
					local ox, oy, oz = G.pos(h)
					say(string.format("standing: %s at %.1f %.1f %.1f, population %d, %.0f m away", name, ox, oy, oz, G.pop_type(h), G.dist(x, y, z, ox, oy, oz)))
				end
			end
			for i = 1, #known, 4 do
				local line = {}
				for k = i, math.min(i + 3, #known) do table.insert(line, known[k].line) end
				say("knows " .. table.concat(line, "; "))
			end
			return
		end
		local model = vise.mm3_64(name)
		local ok, valid = pcall(N, "STREAMING::IS_MODEL_VALID", "u64->b", model)
		if ok and valid == true then
			local lo, hi = G.box(model)
			local len = if lo and hi then math.max(hi[1] - lo[1], hi[2] - lo[2]) else 0
			table.insert(known, { name = name, len = len, line = if lo and hi then string.format("%s %.1f x %.1f x %.1f mid %.0f %.0f", name, hi[1] - lo[1], hi[2] - lo[2], hi[3] - lo[3],
				(lo[1] + hi[1]) / 2, (lo[2] + hi[2]) / 2) else name .. " no size" })
		end
	end
end

local every, cleared, sure = 0.0, false, 0.0 -- sure: the time left for the second Ctrl + F6
vise.on_tick(function(dt: number)
	left, every, sure = math.max(0, left - dt), every - dt, sure - dt
	for _ = 1, 8 do -- VISE takes 16 lines a tick
		if #queue == 0 then break end
		vise.log(table.remove(queue, 1) :: string)
	end
	if not vise.native.available() then return end
	if not cleared then cleared = true; load_build(); pcall(list_boats) end
	pcall(tick_names)
	local ok, out = pcall(N, "PED::IS_PED_RUNNING_MOBILE_PHONE_TASK", "h,b->b", G.me(), false)
	if not (ok and out == true) then
		local shift, ctrl, lb = vise.input.is_down("SHIFT"), vise.input.is_down("CTRL"), vise.input.pad_is_down("LB")
		if vise.input.just_pressed("F6") then
			if ctrl and shift then build_platform()
			elseif ctrl and sure > 0 then
				sure = 0
				clear()
				tell(string.format("Everything taken away, %d loose bits with it.", sweep()))
			elseif ctrl then
				sure = 4
				tell(string.format("Take ALL %d pieces away? Ctrl + F6 again.", #kept))
			else show(if shift then -1 else 1) end
		elseif vise.input.just_pressed("SEMICOLON") then next_group(if shift then -1 else 1)
		elseif vise.input.just_pressed("SLASH") then pick_up()
		elseif vise.input.just_pressed("DELETE") then take_away()
		elseif lb and vise.input.pad_just_pressed("L3") then
			show(1)
		elseif vise.input.just_pressed("F8") or (lb and vise.input.pad_just_pressed("R3")) then
			local p = shown
			if held or (G.current_vehicle() and not p) then
				hold_boat()
			elseif p then
				if p.obj then place(p) end
			else
				note_all()
			end
		end
	end
	local hok, herr = pcall(tick_hand, dt)
	if not hok then say("the hand failed: " .. tostring(herr)); if shown then drop(shown) end; shown = nil end
	if every > 0 then return end
	every = 0.25
	tick_held(0.25)
	pcall(depth, 0.25)
	pcall(tick_late, 0.25)
	if shown then tick_piece(shown, 0.25) end
	for _, p in kept do tick_piece(p, 0.25); standing(p, 0.25) end
	for h, tries in going do
		if not G.exists(h) then going[h] = nil
		elseif tries >= 20 then say("one piece wouldn't go"); going[h] = nil
		else delete(h); going[h] = tries + 1 end
	end
end)

vise.ui.on_hud(function()
	local W, H = vise.ui.viewport_size()
	local hand, keys = "", ""
	local p = shown
	if p then
		local lo, hi, piece = p.lo, p.hi, PIECES[index]
		hand = string.format("%s: %s  (%d of %d)%s", piece.group, (string.gsub(string.gsub(p.name, "^pr%a+_am_", ""), "_", " ")), index, #PIECES,
			if p.gave_up then "  not available" elseif not p.obj or not lo or not hi then "  loading..." else string.format("  %s x %s x %s ft", feet(hi[1] - lo[1]), feet(hi[2] - lo[2]), feet(hi[3] - lo[3])))
		keys = "F8 place   F6 next   Shift+F6 back   ; next group   , . turn   - = down, up   Shift slowly   Ctrl snap   Delete drop"
	end
	for i, line in { if left > 0 then text else "", hand, keys, under } do
		if line ~= "" then
			local tw, th = vise.ui.measure_text(line)
			local x, y = (W - tw) / 2, H * (0.07 + 0.05 * i)
			vise.ui.draw_rect(x - 14, y - 8, tw + 28, th + 16, 0, 0, 0, 0.75)
			vise.ui.draw_text(x, y, line, 1, 1, 1, 1)
		end
	end
end)
vise.log(string.format("[pier] ready: %d pieces. F6 or LB + L3 takes one in your hand, F8 or LB + R3 places it", #PIECES))
