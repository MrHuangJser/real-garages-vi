-- Rafi's Workshop: the platform made, taken away and switched off, and the boat tied up at it (run by swap_test.py).
do
	local function check(what: string, ok: boolean)
		INSIDE_TALLY[if ok then 1 else 2] += 1
		if not ok then print("FAILED workshop: " .. what) end
	end
	local world: { [string]: any } = {}
	local store: { [string]: any } = {}
	local made, sets, refuse, n = {}, {}, nil :: string?, 0
	local me = { 5000.0, 0.0, 0.0 }
	local car: string? = nil
	local anchored: { [string]: boolean } = {}
	local queue: { () -> () } = {}
	local parked: { number }? = nil
	local boxes = { deck = { { -5, -10, -1.5 }, { 5, 10, 1.5 } } } :: any
	local function pretend(name: string, _: string, ...: any): any
		local a = { ... }
		if name == "ITEMSETS::CREATE_ITEMSET" then n += 1; sets[n] = {}; return n
		elseif name == "ITEMSETS::IS_ITEMSET_VALID" then return true
		elseif name == "ENTITY::_GET_ENTITIES_NEAR_POINT" then
			for h, o in world do
				if o.object and math.sqrt((o.x - a[1]) ^ 2 + (o.y - a[2]) ^ 2 + (o.z - a[3]) ^ 2) <= a[4] then table.insert(sets[a[5]], h) end
			end
			return #sets[a[5]]
		elseif name == "ITEMSETS::GET_ITEMSET_SIZE" then return #sets[a[1]]
		elseif name == "ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET" then return a[2] * 100 + a[1] + 1
		elseif name == "MISC::_GET_OBJECT_FROM_INDEXED_ITEM" then return sets[a[1] // 100][a[1] % 100]
		elseif name == "VISE::_CREATE_OBJECT" then
			if a[1] == refuse then return -1 end
			n += 1
			local h = string.format("%016d", n)
			table.insert(made, a[1])
			table.insert(queue, function() world[h] = { object = true, model = a[1], x = a[2] + 1, y = a[3], z = a[4] + 4, pop = 8 } end)
			return 1
		elseif name == "ENTITY::SET_ENTITY_COORDS_NO_OFFSET" then world[a[1]].x, world[a[1]].y, world[a[1]].z = a[2], a[3], a[4]
		elseif name == "ENTITY::SET_ENTITY_HEADING" then world[a[1]].h = a[2]
		elseif name == "OBJECT::DELETE_OBJECT" then world[buffer.tostring(a[1])] = nil
		end
		return nil
	end
	local G = {
		N = pretend, exists = function(h) return h ~= nil and world[h] ~= nil end, model = function(h) return world[h].model end,
		pop_type = function(h) return world[h].pop end, pos = function(h) if h == "me" then return me[1], me[2], me[3] end; local o = world[h]; return o.x, o.y, o.z end,
		dist = function(a, b, c, d, e, f) return math.sqrt((a - d) ^ 2 + (b - e) ^ 2 + (c - f) ^ 2) end,
		me = function() return "me" end, current_vehicle = function() return car end,
		box = function(m) local b = boxes[m] or { { -0.5, -0.5, 0 }, { 0.5, 0.5, 1 } }; return b[1], b[2] end,
		model_loaded = function() return true end, request_model = function() end, model_done = function() end,
		any_car_at = function(x, y, _, r) return if parked and math.sqrt((x - parked[1]) ^ 2 + (y - parked[2]) ^ 2) <= r then "parked" else nil end,
		model_type = function(m) return if m == "dinghy" then "boat" else nil end, anchor = function(h, on) anchored[h] = on end,
	}
	local Live = { gen = 1, say = function() end }
	local Data = { workshop = { middle = { 0, 0, 0 }, spots = { { at = { 0, -30, 0.5, 0 }, radius = 12, water = true } },
		platform = { { "deck", 6, 0, -1.2, 45 }, { "deck", -6, 0, -1.2, -135 }, { "crane", 6, 1, 0.8, 45 }, { "tank", -6, 1, 0.8, 0 } },
		shed_middle = { 0, 5000, 0 }, shed = { { "tent", 0, 5000, 3, 139 }, { "bench", 1, 5000, 3, 139 } } } }
	local vise = { mm3_64 = function(s) return s end, storage = { get = function(k) return store[k] end, set = function(k, v) store[k] = v; return true end } }
	local function new(): any
		return WORKSHOP(vise, function(name) return if name == "real_garages_data" then Data elseif name == "real_garages_game" then G else Live end)
	end
	local W = new()
	local function run(s: number) for _ = 1, s * 4 do W.tick(0.25); for _, f in queue do f() end; table.clear(queue) end end
	local function count(): number local c = 0; for _, o in world do if o.object then c += 1 end end; return c end

	run(5); check("nothing far away", count() == 0)
	me[1] = 200; run(8)
	check("all four pieces", count() == 4 and #made == 4)
	local right = 0
	for _, o in world do
		for _, p in Data.workshop.platform do
			local lo = G.box(p[1])
			if o.model == p[1] and o.x == p[2] and o.y == p[3] and math.abs(o.z - (p[4] - lo[3])) < 1e-9 and math.abs(o.h - math.rad(p[5])) < 1e-9 then right += 1 end
		end
	end
	check("each in its own place", right == 4)
	W = new(); run(8); check("found again after a reload, none made twice", count() == 4 and #made == 4)
	world[(next(world))] = nil; run(5); check("one that's gone isn't made while you're here", count() == 3)
	me[1] = 3000; run(1); check("taken away when you leave", count() == 0)
	me[1] = 200; run(8); check("and back, all of it", count() == 4)
	Live.gen = 2; run(8); check("another save: made anew, once", count() == 4)
	W.set_platform(false); run(1); check("switched off", count() == 0 and not W.platform_on())
	W = new(); run(5); check("still off after a restart", count() == 0)
	me[1], me[2] = 6, 0; W.set_platform(true); run(5); check("never made on top of you", count() == 0)
	me[1] = 200; run(8); check("made once you're clear", count() == 4)
	me[1] = 3000; run(1); W.set_platform(true); refuse = "deck"; me[1] = 200; run(8)
	check("no crane without its deck", count() == 0)
	refuse = nil; me[1] = 3000; run(1); me[1] = 200
	while #queue == 0 do W.tick(0.25) end
	me[1] = 3000; W.tick(0.25); run(2)
	check("asked for as you left: taken when it turns up", count() == 0)
	me[1] = 200; run(8); check("and all of it the next time", count() == 4)
	me[1], me[2] = 200, 5000; run(8); check("the workshop's own, and the dock's gone", count() == 2)
	me[1], me[2] = 200, 0; run(8); check("the dock's again, and the workshop's gone", count() == 4)
	parked = { 0, 5001 }; me[1], me[2] = 200, 5000; run(8); check("not on a car left there", count() == 0)
	parked = nil; run(8); check("made once it's gone", count() == 2)
	W.set_platform(false); run(1); check("one switch for both", count() == 0); W.set_platform(true)
	me[1], me[2] = 200, 0; run(8)
	me[1], me[2] = 0, -30
	world["boat"] = { model = "dinghy", x = 0, y = -28, z = 0.5, pop = 7 }
	car = "boat"; run(1); check("not tied with you in it", anchored["boat"] == nil)
	car = nil; run(1); check("tied up as you get out", anchored["boat"] == true)
	car = "boat"; run(1); check("let go as you get in", anchored["boat"] == false)
	world["boat"].y = -60; car = nil; run(1); check("not out at sea", anchored["boat"] == false)
	check("the spot", W.spot(0, -30, 0, 0) ~= nil and W.spot(0, -100, 0, 0) == nil and W.spot(0, -100, 0, 400) ~= nil)
end

-- What Rafi says as you pull in.
do
	local function check(what: string, ok: boolean)
		INSIDE_TALLY[if ok then 1 else 2] += 1
		if not ok then print("FAILED lines: " .. what) end
	end
	local function of(list: string, line: string?): boolean
		for _, l in LINES.SAYS[list] do if line == "拉菲：" .. l then return true end end
		return false
	end
	local two = function(_: number): number return 2 end
	check("town by day", of("town_day", LINES.greet(false, 12, nil, 0, two)))
	check("not again at once", LINES.greet(false, 12, nil, 60, two) == nil)
	check("the other place has its own turn", of("hog_day", LINES.greet(true, 17, "boat", 60, two)))
	local a, b2 = LINES.greet(false, 18, nil, 300, two), LINES.greet(false, 7, nil, 600, two)
	check("town by night, never the same twice", of("town_night", a) and of("town_night", b2) and a ~= b2)
	check("out there by night", of("hog_night", LINES.greet(true, 0, nil, 900, two)))
	local one = function(_: number): number return 1 end
	check("by what you bring", of("heli", LINES.greet(true, 12, "heli", 1200, one)) and of("plane", LINES.greet(true, 12, "plane", 1500, one)))
	check("a car", of("land", LINES.greet(true, 12, "land", 1800, one)) and of("town_day", LINES.greet(false, 12, "land", 1800, one)))
	for name, list in LINES.SAYS do for _, l in list do check(name .. " fits: " .. l, #l <= 60 and not string.find(l, "Marv", 1, true) and not string.find(l, "马夫", 1, true)) end end
end
