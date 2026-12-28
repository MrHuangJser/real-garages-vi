-- What's in the trunks (mod/scripts/lib/real_garages_loot) with a pretend game: luau tests/loot_test.luau. Must end "N passed, 0 failed".
local Loot = require("../mod/scripts/lib/real_garages_loot")

local passed, failed = 0, 0
local function check(ok: any, what: string)
	if ok then passed += 1 else failed += 1; print("FAILED: " .. what) end
end

local BILLS, COKE, RINGS = 1, 25, 10
-- A vehicle: nil storage until it's made, `spaces` places, items there some looks after they're asked for.
local function world(spaces: number)
	local w: any = { cars = {}, said = {}, clock = 0, late = 3, refuse = nil, queue = {}, adds = 0 }
	function w.car(h: string, storage: boolean?) w.cars[h] = { bags = if storage then {} else nil }; return h end
	function w.put(h: string, slot: number, loot: any)
		w.adds += 1000
		table.insert(w.cars[h].bags, { slot = slot, id = "id" .. w.adds, loot = loot })
	end
	function w.pass()
		w.clock += 1
		while w.queue[1] and w.queue[1].at <= w.clock do table.remove(w.queue, 1).run() end
	end
	w.kit = {
		look = function(h)
			local c = w.cars[h]
			if c.unread then return "unread", {} end
			if not c.bags then return "none", {} end
			local out = {}
			for _, b in c.bags do table.insert(out, { slot = b.slot, id = b.id, loot = table.clone(b.loot) }) end
			return "ok", out
		end,
		taken = function(h, slot) return w.cars[h].other == slot end,
		make = function(h) if not w.cars[h].bags then w.cars[h].bags = {} end end,
		say = function(text) table.insert(w.said, text) end,
		add = function(h, under, slot, hash, n)
			w.adds += 1
			local id = "id" .. w.adds
			if w.refuse == hash or w.refuse_at == w.adds then return true end
			table.insert(w.queue, { at = w.clock + w.late, run = function()
				local c = w.cars[h]
				if not c then return end
				if under then
					for _, b in c.bags do if b.id == under then b.loot[hash] = (b.loot[hash] or 0) + n end end
				else
					local at = table.find(Loot.SPACES, slot)
					if at and at <= spaces then table.insert(c.bags, { slot = slot, id = id, loot = {} }) end
				end
			end })
			return true
		end,
	}
	w.loot = Loot.new(w.kit)
	-- so many looks at a car; how often its books changed
	function w.run(car: any, h: string, ours: boolean, near: boolean, n: number): number
		local changes = 0
		for _ = 1, n do
			w.loot.clock += 0.02
			w.pass()
			local new
			car.state, new = w.loot.step(car, car.state, h, ours, near, 0.02)
			if new then changes += 1 end
		end
		return changes
	end
	function w.words(h: string): string
		local bags = {}
		for _, b in w.cars[h].bags or {} do table.insert(bags, Loot.bag(b.loot) or { { 0, 0 } }) end
		return Loot.words(bags)
	end
	return w
end

do -- the list goes into every save
	local seen, twice = {}, false
	for _, k in Loot.KINDS do if seen[k] then twice = true end; seen[k] = true end
	check(#Loot.KINDS == 30 and not twice, "30 kinds of loot, each once")
	check(Loot.KINDS[BILLS] == 0x0E75D177 and Loot.KINDS[COKE] == 0xE60D02F5 and Loot.KINDS[RINGS] == 0x961EDE90, "at their places")
	check(Loot.bag({ [0x0E75D177] = 5, [0x12345678] = 1 }) == nil, "a bag with something unknown in it isn't ours")
	check(#(Loot.bag({}) :: any) == 0, "an empty bag is a bag")
end

local TWO = { { { BILLS, 5 }, { RINGS, 100 }, { COKE, 3 } }, { { BILLS, 12 } } }

do -- made anew: filled, once, and the books stay as they are
	local w, car = world(2), { trunk = TWO } :: any
	w.car("a")
	check(w.run(car, "a", true, false, 40) == 0 and w.adds == 0, "nothing in the first second")
	check(w.run(car, "a", true, true, 200) == 0 and w.words("a") == Loot.words(TWO), "both bags are back as they were: " .. w.words("a"))
	check(w.adds == 6 and car.trunk == TWO, "each thing asked for once")
	check(w.run(car, "a", true, true, 400) == 0 and w.adds == 6, "and never again")
	-- one taken out
	table.remove(w.cars.a.bags, 1)
	check(w.run(car, "a", true, true, 3) == 1 and Loot.words(car.trunk) == "[1x12]", "a bag taken out leaves the books at the third look")
	table.remove(w.cars.a.bags, 1)
	check(w.run(car, "a", true, true, 3) == 1 and car.trunk == nil, "and the last one")
	-- put away and made again: what's gone stays gone
	w.car("b")
	w.run(car, "b", true, true, 400)
	check(w.words("b") == "" and w.adds == 6, "an empty trunk stays empty in the next one")
	w.kit.make("b")
	w.put("b", Loot.SPACES[2], { [0x0E75D177] = 7 })
	check(w.run(car, "b", true, false, 20) == 0 and car.trunk == nil, "not looked at from afar")
	check(w.run(car, "b", true, true, 3) == 1 and Loot.words(car.trunk) == "[1x7]", "a bag put in is on the books")
	w.car("c")
	w.run(car, "c", true, false, 400)
	check(w.words("c") == "[1x7]", "and in the next one")
end

do -- slow, and refused
	local w, car = world(2), { trunk = TWO } :: any
	w.late = 60
	w.car("a")
	w.run(car, "a", true, true, 800)
	check(w.words("a") == Loot.words(TWO) and w.adds == 6, "a slow game gets asked once all the same")
	w, car = world(2), { trunk = TWO } :: any
	w.refuse = Loot.BAG
	w.car("a")
	check(w.run(car, "a", true, true, 800) == 0 and Loot.words(car.trunk) == Loot.words(TWO) and w.adds == 1, "nothing taken: the books keep it all, and it isn't asked again")
	w.kit.make("a"); w.put("a", Loot.SPACES[1], { [0x0E75D177] = 7 })
	check(w.run(car, "a", true, true, 5) == 1 and Loot.words(car.trunk) == "[1x7]" .. Loot.words(TWO), "a bag put in after that is on the books beside what's owed")
	table.remove(w.cars.a.bags, 1)
	check(w.run(car, "a", true, true, 5) == 1 and Loot.words(car.trunk) == Loot.words(TWO), "and off them when it's taken out")
	w.car("b"); w.refuse = nil
	w.run(car, "b", true, true, 400)
	check(w.words("b") == Loot.words(TWO), "the next one gets it")
	w, car = world(1), { trunk = TWO } :: any
	w.car("a")
	w.run(car, "a", true, true, 800)
	check(w.words("a") == "[1x5 10x100 25x3]" and Loot.words(car.trunk) == Loot.words(TWO), "a smaller trunk: the bag that doesn't fit stays on the books")
	-- stopped halfway: any one thing refused, and the next vehicle still gets everything there was
	for at = 1, 6 do
		w, car = world(4), { trunk = TWO } :: any
		w.refuse_at = at
		w.car("a")
		w.run(car, "a", true, true, 800)
		local n: { [number]: number } = {}
		for _, b in car.trunk do for _, x in b do n[x[1]] = (n[x[1]] or 0) + x[2] end end
		check(n[BILLS] == 17 and n[RINGS] == 100 and n[COKE] == 3, "thing " .. at .. " refused: all of it still on the books: " .. Loot.words(car.trunk))
		local books = Loot.words(car.trunk)
		w.car("b")
		w.run(car, "b", true, true, 800)
		check(w.words("b") == books and Loot.words(car.trunk) == books, "and all of it in the next one")
	end
end

do -- things that aren't what they seem
	local w, car = world(4), { trunk = TWO } :: any
	w.car("a", true); w.cars.a.unread = true
	check(w.run(car, "a", true, true, 300) == 0 and car.trunk == TWO and w.adds == 0, "can't be read: not empty, and nothing put in")
	w.cars.a.unread = false
	w.run(car, "a", true, true, 300)
	check(w.words("a") == Loot.words(TWO), "filled once it can be")
	w.cars.a.unread = true
	check(w.run(car, "a", true, true, 50) == 0 and car.trunk == TWO, "unreadable later: the books stay")
	w.cars.a.unread, w.cars.a.bags = false, nil
	check(w.run(car, "a", true, true, 50) == 0 and car.trunk == TWO, "its storage gone altogether: the books stay")

	-- one that was standing there already (a script reload) is right as it is
	w, car = world(4), { trunk = TWO } :: any
	w.car("a", true); w.put("a", Loot.SPACES[1], { [0x0E75D177] = 12 })
	w.run(car, "a", false, true, 300)
	check(w.adds == 1000 and Loot.words(car.trunk) == "[1x12]", "a car found standing isn't filled")
	w, car = world(4), { trunk = TWO } :: any
	w.car("a", true)
	w.run(car, "a", false, true, 300)
	check(w.words("a") == Loot.words(TWO) and w.adds == 6, "one found empty is the game's in the place of ours: filled")
	-- a bag put in before we got to it
	w, car = world(4), { trunk = TWO } :: any
	w.car("a", true); w.run(car, "a", true, true, 10); w.put("a", Loot.SPACES[1], { [0x0E75D177] = 7 })
	w.run(car, "a", true, true, 400)
	check(w.words("a") == "[1x7]" .. Loot.words(TWO) and Loot.words(car.trunk) == w.words("a"), "a bag put in before it's filled: that one and ours")

	-- another mod's
	w, car = world(4), {} :: any
	w.car("a", true); w.put("a", Loot.SPACES[1], { [0x0E75D177] = 5, [0x12345678] = 1 })
	check(w.run(car, "a", true, true, 50) == 0 and car.trunk == nil, "a bag with something else in it isn't kept")
	w.put("a", Loot.SPACES[2], { [0xE60D02F5] = 2 })
	check(w.run(car, "a", true, true, 50) == 1 and Loot.words(car.trunk) == "[25x2]", "the one beside it is")
	w, car = world(4), { trunk = { { { BILLS, 1 } } } } :: any
	w.car("a", true); w.cars.a.other = Loot.SPACES[1]
	w.run(car, "a", true, true, 300)
	check(w.cars.a.bags[1].slot == Loot.SPACES[2], "a space with something else in it is left alone")
	w, car = world(4), { trunk = { { { 31, 1 } } } } :: any
	w.car("a")
	check(w.run(car, "a", true, true, 300) == 0 and w.adds == 0 and car.trunk ~= nil, "loot this version doesn't know: kept on the books, nothing asked for")
end

do -- the player is there while it's filled
	local w, car = world(2), { trunk = TWO } :: any
	w.car("a")
	while not (w.cars.a.bags and w.cars.a.bags[1] and next(w.cars.a.bags[1].loot)) do w.run(car, "a", true, true, 1) end
	table.remove(w.cars.a.bags, 1)
	w.run(car, "a", true, true, 400)
	check(w.words("a") == "" and Loot.words(car.trunk) == "[10x100 25x3][1x12]", "taken out half full: what never went in is still owed: " .. Loot.words(car.trunk))
	-- made anew in the middle of it
	w, car = world(2), { trunk = TWO } :: any
	w.car("a")
	w.run(car, "a", true, true, 60)
	w.car("b"); w.cars.a = nil
	w.run(car, "b", true, true, 400)
	check(w.words("b") == Loot.words(TWO) and car.trunk == TWO, "gone while it was filled: the next one gets it all")
end

do -- many at once: one after another, all of them right
	local w, cars = world(6), {}
	for i = 1, 8 do cars[i] = { trunk = { { { BILLS, i } }, { { COKE, i } } } }; w.car("v" .. i) end
	for _ = 1, 1500 do
		w.loot.clock += 0.02
		w.pass()
		for i, c in cars :: { any } do c.state = w.loot.step(c, c.state, "v" .. i, true, false, 0.02) end
	end
	local ok = true
	for i, c in cars do if w.words("v" .. i) ~= Loot.words(c.trunk) then ok = false end end
	check(ok, "eight vehicles at once")
end

print(string.format("%d passed, %d failed", passed, failed))
if failed > 0 then error("tests failed") end
