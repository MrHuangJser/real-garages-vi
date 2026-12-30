-- Real Garages VI: Rafi's places at Wild Hog Point (Data.workshop): the floating platform at his dock and the shelter, tools and lights
-- of his workshop, made of the game's own pieces while you're near and taken away again, and boats tied up at the dock. The shop itself is Rafi's
-- script's. The pieces are only for show: the app's Settings turn them all off, and his places work without them.

local Data = require("real_garages_data")
local G = require("real_garages_game")
local Live = require("real_garages_live")
local Lang = require("real_garages_lang")
local T = Lang.t

local Workshop = {}

local OFF = "workshop_platform_off" -- vise.storage: how you like it, for every save (nothing about a playthrough)
local MAKE_M, DROP_M = 900.0, 1100.0 -- made this near, taken away this far
local SEEN_M = 1500 -- and the dock drawn from this far: by itself the game shows a piece only from so near that a fast boat ran into it (user, 2026-12-27)
local SHED_SEEN_M = 500 -- the workshop, many small things, from this far (as tried in game)
local EVERY_S, WAIT_S = 0.25, 10.0
local FOUND_M = 15.0 -- a new piece turns up this near to where it was asked for (the game pushes one out of another)
local ROOM_M = 2.0 -- never made on top of you: this far round a piece has to be clear
local OURS = 8 -- the population type of an object a script made
local OBJECTS = 3 -- _GET_ENTITIES_NEAR_POINT's kind

type Piece = { name: string, model: string, x: number, y: number, bottom: number, h: number, z: number, lo: { number }?, hi: { number }?,
	obj: string?, before: { [string]: boolean }?, asked: boolean, t: number, rest: boolean, seen: number, land: boolean }
-- deck: so many of the first pieces have to be there before the rest is made on or in them
type Site = { name: string, at: { number }, deck: number, pieces: { Piece }, whole: boolean }
local pieces: { Piece } = {}
local sites: { Site } = {}
local function site(name: string, at: { number }, deck: number, list: any, seen: number, land: boolean)
	local s: Site = { name = name, at = at, deck = deck, pieces = {}, whole = false }
	for _, p in list do
		local piece: Piece = { name = p[1], model = vise.mm3_64(p[1]), x = p[2], y = p[3], bottom = p[4], z = p[4], h = math.rad(p[5]),
			asked = false, t = 0, rest = false, seen = seen, land = land }
		table.insert(s.pieces, piece)
		table.insert(pieces, piece)
	end
	table.insert(sites, s)
end
site("the platform", Data.workshop.middle, 2, Data.workshop.platform, SEEN_M, false)
site("the shelter", Data.workshop.shed_middle, 1, Data.workshop.shed, SHED_SEEN_M, true)

local off = vise.storage.get(OFF) == true
function Workshop.platform_on(): boolean return not off end

local function objects(p: Piece): { string }
	local list: { string } = {}
	local set = G.N("ITEMSETS::CREATE_ITEMSET", "b->i32", true)
	if G.N("ITEMSETS::IS_ITEMSET_VALID", "i32->b", set) ~= true then return list end
	pcall(function()
		G.N("ENTITY::_GET_ENTITIES_NEAR_POINT", "v3,f32,i32,i32->i32", p.x, p.y, p.z, FOUND_M, set, OBJECTS)
		for i = 0, G.N("ITEMSETS::GET_ITEMSET_SIZE", "i32->i32", set) - 1 do
			local item = G.N("ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET", "i32,i32->i32", i, set)
			local h = if item ~= 0 then G.N("MISC::_GET_OBJECT_FROM_INDEXED_ITEM", "i32->h", item) else nil
			if G.exists(h) and G.model(h) == p.model and G.pop_type(h) == OURS then table.insert(list, h) end
		end
	end)
	G.N("ITEMSETS::DESTROY_ITEMSET", "i32->", set)
	return list
end

-- The nearest of its model a script made, that wasn't there before and isn't another piece's.
local function find(p: Piece, within: number): string?
	local best, near = nil :: string?, within
	for _, h in objects(p) do
		local taken = p.before ~= nil and p.before[h] == true
		for _, q in pieces do if q ~= p and q.obj == h then taken = true end end
		local x, y, z = G.pos(h)
		local d = G.dist(p.x, p.y, p.z, x, y, z)
		if not taken and d < near then best, near = h, d end
	end
	return best
end

local function put(p: Piece, h: string)
	-- turned before it's frozen: frozen first, the light tower's beam stayed the way it was made, 45 degrees off its lamps. And never to break:
	-- a carport tried there fell over (both the user, 2026-12-27)
	pcall(G.N, "ENTITY::FREEZE_ENTITY_POSITION", "h,b->", h, false)
	pcall(G.N, "ENTITY::SET_ENTITY_HEADING", "h,f32->", h, p.h)
	pcall(G.N, "ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", h, p.x, p.y, p.z, false, false, false, 0.0)
	pcall(G.N, "ENTITY::SET_ENTITY_HEADING", "h,f32->", h, p.h)
	pcall(G.N, "PHYSICS::SET_DISABLE_BREAKING", "h,b->", h, true)
	pcall(G.N, "PHYSICS::SET_DISABLE_FRAG_DAMAGE", "h,b->", h, true)
	pcall(G.N, "ENTITY::FREEZE_ENTITY_POSITION", "h,b->", h, true)
	pcall(G.N, "ENTITY::SET_ENTITY_LOD_DIST", "h,i32->", h, p.seen)
end

-- Claimed first: the game ignores the delete of one that's no longer the script's.
local function delete(h: string)
	pcall(G.N, "ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
	pcall(G.N, "OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(h))
end
-- Asked for, but not there yet when it was to go: taken as soon as it turns up, and nothing new is made meanwhile.
local late: { Piece } = {}
local function take(p: Piece)
	local h = p.obj or (if p.asked then find(p, FOUND_M) else nil)
	if h and G.exists(h) then
		delete(h :: string)
	elseif p.asked and not p.obj then
		local q = table.clone(p)
		q.t = 0
		table.insert(late, q)
	end
	p.obj, p.asked, p.before, p.t = nil, false, nil, 0
end

local function tick_late(dt: number)
	for i = #late, 1, -1 do
		local p = late[i]
		p.t += dt
		local h = find(p, FOUND_M)
		if h then delete(h) end
		if h or p.t > WAIT_S then table.remove(late, i) end
	end
end

local function on_you(p: Piece, x: number, y: number): boolean
	local lo, hi = p.lo, p.hi
	if not lo or not hi then return true end
	local dx, dy = x - p.x, y - p.y
	local right, ahead = dx * math.cos(p.h) + dy * math.sin(p.h), -dx * math.sin(p.h) + dy * math.cos(p.h)
	return right > lo[1] - ROOM_M and right < hi[1] + ROOM_M and ahead > lo[2] - ROOM_M and ahead < hi[2] + ROOM_M
end

-- A vehicle somebody left where it goes: not on top of that either.
local function on_car(p: Piece): boolean
	local lo, hi = p.lo, p.hi
	if not p.land or not lo or not hi then return false end
	return G.any_car_at(p.x, p.y, p.z, math.max(hi[1], hi[2], -lo[1], -lo[2]) + 1) ~= nil
end

-- One step for the first piece that isn't there: true while there's one to wait for.
local function make(p: Piece, x: number, y: number, dt: number): boolean
	if p.obj then
		if G.exists(p.obj) then return false end
		-- gone while you're here (blown up, or cleared by the game): back after you've been away
		p.obj, p.asked, p.before, p.rest = nil, false, nil, true
	end
	if p.rest then return false end
	p.t += dt
	if p.asked then
		local h = find(p, FOUND_M)
		if h then
			p.obj, p.before, p.t = h, nil, 0
			put(p, h)
			G.model_done(p.model)
			return false
		end
	else
		local lo, hi = G.box(p.model)
		if lo and hi and G.model_loaded(p.model) then
			p.lo, p.hi, p.z = lo, hi, p.bottom - lo[3]
			-- left from before the scripts were loaded again
			local there = find(p, 0.5)
			if there then p.obj, p.t = there, 0; put(p, there); return false end
			if on_you(p, x, y) or on_car(p) then p.t = 0; return false end
			p.before = {}
			for _, h in objects(p) do (p.before :: any)[h] = true end
			local ok, asked = pcall(G.N, "VISE::_CREATE_OBJECT", "u64,v3,b->i32", p.model, p.x, p.y, p.z, false)
			p.asked, p.t = ok and asked == 1, 0
			if not p.asked then
				p.rest = true
				Live.say(string.format("workshop: the game refused %s (%s)", p.name, tostring(asked)))
			end
			return not p.rest
		end
		G.request_model(p.model)
	end
	if p.t < WAIT_S then return true end
	Live.say(string.format("workshop: %s %s", p.name, if p.asked then "never turned up" else "didn't load"))
	take(p)
	G.model_done(p.model)
	p.rest = true
	return false
end

-- Boats: the one you leave at the workshop's water spot is tied up, and let go as you get back in (the game's own Dock prompt comes from the
-- map's data only: docs/research/boat-docking.md).
local aboard: string? = nil
local tied: string? = nil
local function tie(x: number, y: number, z: number)
	local v = G.current_vehicle()
	if v then
		if v == tied then G.anchor(v, false); tied = nil end
		aboard = v
		return
	end
	local h = aboard
	aboard = nil
	if not h or not G.exists(h) or G.model_type(G.model(h)) ~= "boat" then return end
	local bx, by, bz = G.pos(h)
	if Workshop.spot(bx, by, bz, 0) then
		G.anchor(h, true)
		tied = h
		Live.say("workshop: a boat tied up")
	end
end

-- The workshop's spot nearest to a place, if within its radius and so many metres more.
function Workshop.spot(x: number, y: number, z: number, more: number): any
	local best, near = nil, math.huge
	for _, s in Data.workshop.spots do
		local d = G.dist(x, y, z, s.at[1], s.at[2], s.at[3])
		if d <= s.radius + more and d < near then best, near = s, d end
	end
	return best
end

local wait_t, was_gen = 0.0, nil :: any
local quiet = false
function Workshop.tick(dt: number)
	-- every frame, or the game puts new cars on the track again; those already there drive on
	if quiet then pcall(G.N, "VEHICLE::SET_RANDOM_VEHICLE_DENSITY_MULTIPLIER_THIS_FRAME", "f32->", 0.0) end
	wait_t += dt
	if wait_t < EVERY_S then return end
	local step = wait_t
	wait_t = 0
	if Live.gen ~= was_gen then Workshop.forget(); was_gen = Live.gen end
	local x, y, z = G.pos(G.me())
	quiet = false
	for _, s in Data.workshop.spots do
		if s.quiet and G.dist(x, y, z, s.at[1], s.at[2], s.at[3]) < s.quiet then quiet = true end
	end
	if #late > 0 then tick_late(step) end
	for _, s in sites do
		local d = G.dist(x, y, z, s.at[1], s.at[2], s.at[3])
		if d > DROP_M or off then
			for _, p in s.pieces do
				if p.obj or p.asked then take(p) end
				p.rest, p.t = false, 0
			end
			s.whole = false
		elseif d < MAKE_M and #late == 0 then
			local waiting = false
			for i, p in s.pieces do
				if make(p, x, y, step) or (i <= s.deck and not p.obj) then waiting = true; break end
			end
			local n = 0
			for _, p in s.pieces do if p.obj then n += 1 end end
			if not waiting and n == #s.pieces and not s.whole then Live.say(string.format("workshop: %s is up, %d pieces", s.name, n)) end
			s.whole = n == #s.pieces
		end
	end
	local c = Data.workshop.middle
	if G.dist(x, y, z, c[1], c[2], c[3]) < MAKE_M then tie(x, y, z) end
end

-- Another save, or the script going: the pieces and handles of before
function Workshop.forget()
	for _, p in pieces do
		take(p)
		p.rest = false
	end
	for _, s in sites do s.whole = false end
	aboard, tied = nil, nil
end

function Workshop.set_platform(want: any): (boolean, string?)
	if type(want) ~= "boolean" then return false, T("No such choice.") end
	if vise.storage.set(OFF, not want) == false then return false, T("Couldn't save that.") end
	off = not want
	Live.say("workshop: platform " .. (if want then "on" else "off"))
	return true, nil
end

return Workshop
