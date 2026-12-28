-- Real Garages VI: what's in our vehicles' trunks, so it's still there after a load. The rules; real_garages_trunk asks the game.
-- A vehicle's `trunk` in the books is a list of bags, each a list of { place in KINDS, how many }. No game calls here: tests/loot_test.luau.
--
-- A vehicle made anew has nothing in it, and mostly no trunk storage at all yet: it's filled from the books, one item at a time, each seen
-- in the trunk before the next is asked for. Only then is it watched, and the books follow what's in it. A trunk that can't be read is never
-- taken for an empty one. A bag with anything in it that isn't in KINDS is another mod's business: left alone, and not kept.

local Loot = {}

Loot.BAG = 0x7B719277
Loot.IN_BAG = 0xE2F17C38 -- the slot loot is in
-- The spaces of a trunk, one thing each: one with 2 has the first two, with 4 the first four, and so on up to 10 (docs/research/trunk-stash.md)
Loot.SPACES = { 0x334BDC73, 0x4161789E, 0x487186BE, 0x56FC23D3, 0x69D54985, 0x7A26EA28, 0x0082F6E2, 0xF2B8DB4E, 0xA4F5BFC9, 0xB566E0AB }

-- Everything the game lets into a bag (its item catalog). THE ORDER IS PART OF EVERY SAVE: only add at the end, in the first version of a line.
Loot.KINDS = {
	0x0E75D177, 0x20B875FC, 0x38AA25DF, 0x4D394EFD, 0xFAEF2A6A, -- marked bills
	0xCD1039BD, 0x661B9048, 0x700874C8, 0xB6FB86ED, -- cash, cash stacks, cash cassette, gold
	0x961EDE90, 0xC7E59BAC, 0x8F07F1C7, 0xF0C21B48, 0xC79E8AFA, -- jewelry (2), imitation, precious, necklace
	0x1447376B, 0x2344AD8C, 0x446B2FFD, 0x849EFA14, 0x8F9D8CFA, 0xB09043FB, 0xB86E6A13, 0xBEFB879F, -- acid, purple drank, crystal, shrooms, pills, vape oil, anabolics, weed
	0xC4068DE5, 0xD298FD10, 0xE60D02F5, 0xED5FEE9F, 0xF7E34C21, 0xE9B7B1C7, -- half brick, skimmed brick, cocaine, ecstasy, molly, one without a name
	0x9E86B6B5, 0xA7F4187B, -- two more without a name
}
local place: { [number]: number } = {}
for i, hash in Loot.KINDS do place[hash] = i end

export type Bag = { { number } }
export type Found = { slot: number, id: string, loot: { [number]: number } } -- a bag in a trunk: item -> how many
export type Car = { trunk: { Bag }? }
export type State = { h: string, mode: string, t: number, was: string?, list: { Bag }, owed: { Bag }, b: number, k: number, space: number?, asked: boolean, left: number, last: number, make_t: number }

-- A bag as the books have it, or nil when there's something in it we don't know.
function Loot.bag(loot: { [number]: number }): Bag?
	local out: Bag = {}
	for hash, n in loot do
		if not place[hash] or n < 1 then return nil end
		table.insert(out, { place[hash], n })
	end
	table.sort(out, function(a, b) return a[1] < b[1] end)
	return out
end

local function words(bags: { Bag }?): string
	local out = {}
	for _, b in bags or {} do
		local w = {}
		for _, x in b do table.insert(w, x[1] .. "x" .. x[2]) end
		table.insert(out, "[" .. table.concat(w, " ") .. "]")
	end
	return table.concat(out)
end
Loot.words = words

local SETTLE_S = 1.0 -- a vehicle stands this long before its trunk is touched
local PATIENCE_S = 5.0 -- an item that was asked for and isn't there by then counts as refused (in game: 3 or 4 frames)
local MAKE_EVERY_S = 0.2

-- kit: look(h) -> "none" (no trunk storage yet), "unread", or "ok" and its bags; make(h): has the game make the storage;
-- add(h, under, slot, item, n): asks for an item, under a bag's id or (nil) in the trunk, false if it couldn't; say(text)
function Loot.new(kit: any)
	local self = { clock = 0 } -- stands still while the game is paused
	local busy: State? = nil -- one vehicle is filled at a time

	-- What isn't back in the trunk stays owed: on the books beside what's in it, for the next time this vehicle is made.
	local function stop(s: State, why: string?)
		busy = nil
		s.mode, s.was = "watch", nil
		local rest: Bag = {}
		if s.k > 0 then for k = s.k, #s.list[s.b] do table.insert(rest, s.list[s.b][k]) end end
		if #rest > 0 then table.insert(s.owed, rest) end
		for b = if s.k > 0 then s.b + 1 else s.b, #s.list do table.insert(s.owed, s.list[b]) end
		kit.say(string.format("trunk: %d of %d bags back in it%s", s.b - 1, #s.list, if why then "; " .. why .. ", still owed: " .. words(s.owed) else ""))
	end

	local function fill(s: State, dt: number)
		s.last = self.clock
		s.left -= dt
		if s.left < 0 then return stop(s, "the game didn't take the next thing") end
		local state, bags = kit.look(s.h)
		if state == "none" then
			s.make_t -= dt
			if s.make_t <= 0 then s.make_t = MAKE_EVERY_S; kit.make(s.h) end
		end
		if state ~= "ok" then return end
		local here: { [number]: Found } = {}
		for _, f in bags :: { Found } do here[f.slot] = f end
		if not s.space then
			for _, slot in Loot.SPACES do if not here[slot] and not kit.taken(s.h, slot) then s.space = slot; break end end
			if not s.space then return stop(s, "no space left for a bag") end
		end
		local mine = here[s.space :: number]
		local want = if s.k > 0 then s.list[s.b][s.k] else nil
		if s.k > 0 and not mine then return stop(s, "a bag was taken out while it was being filled") end
		local there = if want then (mine :: Found).loot[Loot.KINDS[want[1]]] else mine
		if not there then
			if s.asked then return end
			if want then s.asked = kit.add(s.h, (mine :: Found).id, Loot.IN_BAG, Loot.KINDS[want[1]], want[2])
			else s.asked = kit.add(s.h, nil, s.space, Loot.BAG, 1) end
			return
		end
		s.k += 1
		s.asked, s.left = false, PATIENCE_S
		if s.k <= #s.list[s.b] then return end
		s.b, s.k, s.space = s.b + 1, 0, nil
		if s.b > #s.list then stop(s) end
	end

	-- One look at a vehicle's trunk. s: what this gave last time, for this vehicle. ours: one this mod just made, so nothing in it is from the
	-- books yet. near: you could have something to do with it. Second: its `trunk` in the books has changed (write them).
	function self.step(car: Car, s: State?, h: string, ours: boolean, near: boolean, dt: number): (State, boolean)
		if not s or s.h ~= h then
			s = { h = h, mode = "new", t = 0, list = {}, owed = {}, b = 1, k = 0, asked = false, left = PATIENCE_S, last = 0, make_t = 0 }
		end
		local st = s :: State
		if st.mode == "new" then
			st.t += dt
			if not car.trunk then st.mode = "watch"; return st, false end
			if st.t < SETTLE_S then return st, false end
			local state, bags = kit.look(h)
			if state == "unread" then return st, false end
			-- One we didn't make, with bags in it, has them from before the scripts were loaded again. Empty, it's one the game made in the
			-- place of ours (a mod shop's repair): the books would have followed if you had taken them out.
			if not ours and #bags > 0 then st.mode = "watch"; return st, false end
			if busy and busy ~= st and self.clock - (busy :: State).last < 1 then return st, false end
			for _, b in car.trunk :: { Bag } do
				local known = true
				for _, x in b do if not Loot.KINDS[x[1]] then known = false end end
				table.insert(if known then st.list else st.owed, b)
			end
			if #st.list == 0 then st.mode = "watch"; return st, false end
			busy, st.mode, st.last = st, "fill", self.clock
		elseif st.mode == "fill" then
			fill(st, dt)
		elseif near then
			local state, bags = kit.look(h)
			if state ~= "ok" then st.was = nil; return st, false end
			local now: { Bag } = {}
			for _, f in bags do
				local b = Loot.bag(f.loot)
				if b then table.insert(now, b) end
			end
			for _, b in st.owed do table.insert(now, b) end
			-- twice the same, so a bag on its way isn't written down half
			local w = words(now)
			if w ~= st.was then st.was = w; return st, false end
			if w == words(car.trunk) then return st, false end
			car.trunk = if #now > 0 then now else nil
			return st, true
		end
		return st, false
	end

	return self
end

return Loot
