-- Real Garages VI: where a delivered vehicle is left, chosen the way the game's own delivery app chooses it (Scooter Bros;
-- docs/research/delivery-spots.md). The engine lists the spots of a few kinds near you, parking spaces among them, and the best
-- one that's free is taken: near beats far, level with you beats above or below, and a road's side counts least.
-- No game calls in here: what it needs is handed to it (`Io`), so the offline tests run it.

local Spots = {}

export type Spot = { x: number, y: number, z: number, h: number, way: number, kind: number, score: number }
export type Found = { x: number, y: number, z: number, dx: number, dy: number, way: number } -- way: metres by road, or 0
export type Me = { x: number, y: number, z: number, vx: number, vy: number, vz: number, driving: boolean }
export type Ask = { kind: number, x: number, y: number, z: number, radius: number, reach: number, dx: number, dy: number, dz: number }
export type Io = {
	me: () -> Me,
	start: (ask: Ask) -> number?, -- the engine's search; nil when it won't
	done: (id: number) -> boolean,
	found: (id: number) -> { Found }?,
	stop: (id: number) -> (),
	side: (x: number, y: number, z: number, h: number) -> (number?, number?, number?, number?), -- a road point to that road's edge
	ground: (x: number, y: number, z: number) -> number?, -- dry ground there, or nil
	free: (s: Spot) -> (boolean, string?), -- room for the vehicle, and nobody's space; if not, what's in the way
	hidden: (s: Spot) -> boolean, -- you wouldn't see it appear
	walk: (s: Spot) -> number?, -- asks for a way there on foot; nil when it can't be asked
	walked: (id: number) -> boolean?, -- true or false, nil while it's looking
	walk_end: (id: number) -> (),
}

Spots.ROAD = 0 -- the only kind that's moved to the road's edge
local ORDER = { 3, 1, 2, 0 }

-- The game's own tries, one after the other: how far, how much higher or lower than you (0: any), what each kind of spot is
-- worth, and whether it may only be left where you can't see it.
Spots.TRIES = {
	{ radius = 100, up = 6, road = 0.1, unseen = true },
	{ radius = 125, up = 6, road = 0.4 },
	{ radius = 175, up = 6, road = 0.6 },
	{ radius = 250, up = 10, road = 0.6 },
	{ radius = 500, up = 0, road = 0.6 },
}
local WORTH = { [1] = 0.8, [2] = 1.0, [3] = 1.0 }
-- Driving faster than this, it's left on the road ahead of you
local FAST_MS = 15
local KEEP = 20 -- of one kind, the best
local AHEAD_S = 2 -- ours: while you drive, nothing appears nearer than you go in this time
local SAME_M = 5 -- a spot that was no good rules out the ones this near it
local SEARCH_S, WALK_S = 5, 3 -- how long the engine gets
local LOOKS = 3 -- spots looked at in one frame: each costs a few game calls
local WALKS = 12 -- ways on foot asked for in all, then it's given up

-- What a spot is worth (0 and below: never). d: metres from the point asked about.
function Spots.score(worth: number, radius: number, d: number, way: number, rise: number): number
	local far = if way > 0 and way >= d then way else d
	local s = worth * (radius - far) / radius
	local high = math.abs(rise)
	local level = if high <= 10 then 1 - 0.2 * high / 10 elseif high <= 30 then 0.8 - 0.7 * (high - 10) / 20 else 0.1
	return s * level
end

-- Whether two boxes lying flat touch: middle, heading, half width and half length of each.
function Spots.touch(ax: number, ay: number, ah: number, aw: number, al: number, bx: number, by: number, bh: number, bw: number, bl: number): boolean
	local dx, dy = bx - ax, by - ay
	for i = 1, 4 do
		local h = if i <= 2 then ah else bh
		local ux, uy = math.cos(h), math.sin(h)
		if i % 2 == 0 then ux, uy = -uy, ux end
		local function reach(hh: number, w: number, l: number): number
			local c, s = math.cos(hh), math.sin(hh)
			return math.abs(c * ux + s * uy) * w + math.abs(-s * ux + c * uy) * l
		end
		if math.abs(dx * ux + dy * uy) > reach(ah, aw, al) + reach(bh, bw, bl) then return false end
	end
	return true
end

-- The room a spot needs, as the game leaves it: metres on each side, along, and how far the middle of that is ahead of the spot.
function Spots.room(kind: number): (number, number, number)
	if kind == Spots.ROAD then return 1.35, 5, 5 end
	if kind == 1 then return 1.35, 2.5, 2.5 end
	return 0.3, 0.3, 0
end

-- A search under way. width: the vehicle's, for how far from a road's edge it stands.
-- tick(dt) gives "busy", "none", or "here" and the spot.
function Spots.new(io: Io, width: number): any
	local S = {}
	local try, step, t = 0, "try", 0.0
	local try_of: any, at: Me = nil, nil :: any
	local asked: { { kind: number, id: number } } = {}
	local list: { Spot } = {}
	local next_i, walks = 1, 0
	local bad: { { number } } = {}
	local walking: number? = nil
	S.counts = {} :: { [number]: number } -- found of each kind in the last try, for the log
	S.try = 0
	S.no = {} :: { [string]: number } -- why spots were passed over, all tries together: "2 vehicle" -> how many
	local function no(s: Spot, why: string): boolean
		local k = s.kind .. " " .. why
		S.no[k] = (S.no[k] or 0) + 1
		return false
	end

	local function clean()
		for _, a in asked do io.stop(a.id) end
		if walking then io.walk_end(walking) end
		asked, walking = {}, nil
	end
	S.stop = clean

	local function begin(): boolean
		try += 1
		S.try = try
		local T = Spots.TRIES[try]
		if not T then return false end
		at = io.me()
		local x, y, z, dx, dy, dz = at.x, at.y, at.z, 0, 0, 0
		local speed = math.sqrt(at.vx ^ 2 + at.vy ^ 2 + at.vz ^ 2)
		if at.driving and speed > FAST_MS then
			-- where you'll be in a few seconds, and only roads
			local ahead, more = try * 5, (try - 1) * 10
			x, y, z = x + at.vx * ahead, y + at.vy * ahead, z + at.vz * ahead
			dx, dy, dz = at.vx / speed, at.vy / speed, at.vz / speed
			try_of = { radius = 120 + more, up = 4, worth = { [0] = 0.9, [1] = 1.0 }, unseen = false }
		else
			try_of = { radius = T.radius, up = T.up, worth = { [0] = T.road, [1] = WORTH[1], [2] = WORTH[2], [3] = WORTH[3] }, unseen = T.unseen == true }
		end
		try_of.x, try_of.y, try_of.z = x, y, z
		asked, list, next_i, S.counts = {}, {}, 1, {}
		for _, kind in ORDER do
			if try_of.worth[kind] then
				local id = io.start({ kind = kind, x = x, y = y, z = z, radius = try_of.radius, reach = try_of.radius, dx = dx, dy = dy, dz = dz })
				if id then table.insert(asked, { kind = kind, id = id }) end
			end
		end
		return true
	end

	-- one kind's spots into the list, the best KEEP of them
	local function take(kind: number, found: { Found })
		local got: { Spot } = {}
		S.counts[kind] = #found
		for _, f in found do
			local d = math.sqrt((f.x - try_of.x) ^ 2 + (f.y - try_of.y) ^ 2 + (f.z - try_of.z) ^ 2)
			local rise = f.z - try_of.z
			-- the game's 3.5 m rule: a parking space may not be a floor above you
			local level = (try_of.up == 0 or math.abs(rise) <= try_of.up) and not (kind == 2 and rise >= 3.5)
			local fits = d < try_of.radius and level
			if not fits then no({ kind = kind } :: any, if level then "far" elseif rise > 0 then "above" else "below") end
			local score = if fits then Spots.score(try_of.worth[kind], try_of.radius, d, f.way, rise) else 0
			if score > 0 then
				table.insert(got, { x = f.x, y = f.y, z = f.z, h = math.atan2(-f.dx, f.dy), way = f.way, kind = kind, score = score })
			end
		end
		table.sort(got, function(a, b) return a.score > b.score end)
		for i = 1, math.min(KEEP, #got) do table.insert(list, got[i]) end
	end

	local function was_bad(s: Spot): boolean
		for _, b in bad do
			if math.abs(b[1] - s.x) < SAME_M and math.abs(b[2] - s.y) < SAME_M and math.abs(b[3] - s.z) < SAME_M then return true end
		end
		return false
	end

	local function good(s: Spot): boolean
		if was_bad(s) then return false end
		if s.kind == Spots.ROAD then
			local x, y, z, h = io.side(s.x, s.y, s.z, s.h)
			if x then
				-- in from the edge by half the vehicle and a bit: the road is on its left
				local inward = width / 2 + 0.5
				s.x, s.y, s.z, s.h = x - math.cos(h :: number) * inward, (y :: number) - math.sin(h :: number) * inward, z :: number, h :: number
			end
		end
		if at.driving then
			local me = io.me()
			local clear = AHEAD_S * math.sqrt(me.vx ^ 2 + me.vy ^ 2)
			if (s.x - me.x) ^ 2 + (s.y - me.y) ^ 2 < clear ^ 2 then return no(s, "in your way") end
		end
		local z = io.ground(s.x, s.y, s.z)
		if not z or math.abs(z - s.z) > 2.5 then return no(s, "no ground") end
		s.z = z
		local free, why = io.free(s)
		if not free then return no(s, why or "taken") end
		if try_of.unseen and not io.hidden(s) then return no(s, "in sight") end
		return true
	end

	function S.tick(dt: number): (string, Spot?)
		t += dt
		if step == "try" then
			clean()
			if not begin() then return "none", nil end
			step, t = "search", 0
			return "busy", nil
		end
		if step == "search" then
			if #asked > 0 and t < SEARCH_S then
				-- one kind a frame: a full list is a hundred spots
				for i, a in asked do
					if io.done(a.id) then
						take(a.kind, io.found(a.id) or {})
						io.stop(a.id)
						table.remove(asked, i)
						return "busy", nil
					end
				end
				return "busy", nil
			end
			clean() -- one that takes too long is left out
			table.sort(list, function(a, b) return a.score > b.score end)
			step = "look"
			return "busy", nil
		end
		local s = list[next_i]
		if step == "walk" then
			local yes = io.walked(walking :: number)
			if yes == nil and t < WALK_S then return "busy", nil end
			io.walk_end(walking :: number)
			walking, step = nil, "look"
			-- no answer in time counts as a yes: the way there is a nicety
			local free, why = io.free(s)
			-- carried off meanwhile (a fast travel, a fast car): looked for again from where you are
			local me = io.me()
			local was = math.sqrt((s.x - at.x) ^ 2 + (s.y - at.y) ^ 2)
			if math.sqrt((s.x - me.x) ^ 2 + (s.y - me.y) ^ 2) > was + try_of.radius then
				no(s, "left behind")
				step = "try"
				return "busy", nil
			end
			if yes ~= false and free then return "here", s end
			table.insert(bad, { s.x, s.y, s.z })
			no(s, if yes == false then "no walk" else why or "taken")
			next_i += 1
			if walks >= WALKS then return "none", nil end
			return "busy", nil
		end
		for _ = 1, LOOKS do
			s = list[next_i]
			if not s then step = "try"; return "busy", nil end
			if good(s) then
				walking = io.walk(s)
				if not walking then return "here", s end
				walks += 1
				step, t = "walk", 0
				return "busy", nil
			end
			next_i += 1
		end
		return "busy", nil
	end

	return S
end

return Spots
