-- Real Garages VI cargo lab (dev only, never shipped). Reads only. What does the game keep of a bag with loot, on you and in a trunk?
-- F6 or LB + L3 (left stick pressed) notes everything you have, what the vehicle beside you (or the one you're in) has in it, and the
-- objects around you both. The first note only counts what's yours, each later one says what changed. A vehicle you stand beside is looked at every
-- second by itself. Lines in vise.log ([cargo]): item hash @ slot x quantity, (children), under which item.
-- F8 or LB + R3 (right stick pressed) puts a bag with three kinds of loot in the trunk of the vehicle beside you: only with the dev plugin
-- tools/baglab, which only does it with the `cheat` saves. Everything else here only reads.
-- How it reads: docs/research/trunk-stash.md, "The trunk's own storage".
local G = require("real_garages_game")
local N = G.N
local OBJECTS = 3 -- _GET_ENTITIES_NEAR_POINT's type
local REACH_M, OBJECT_M, WATCH_S = 6.0, 3.0, 1.0
local NODES_A_TICK, OLD_A_TICK, LINES_A_TICK, MAX_NODES, MAX_DEPTH = 40, 400, 8, 12000, 8
local NONE = 0xFFFFFFFF

type Entry = { line: string, qty: number, seen: number }
type Step = { guid: buffer, count: number, i: number, depth: number, under: string }
type Job = { key: string, what: string, inv: number, stack: { Step }, n: number, changes: number, quiet: boolean, first: boolean, old: { string }?, at: number }

local wait, round, notes = 0.0, 0, 0
local queue: { string } = {}
local jobs: { Job } = {}
local kept: { [string]: { [string]: Entry } } = {} -- by inventory: what was in it at the last look, by the item's own id

-- the game's own tip: VISE's overlay isn't seen with frame generation on (larp-more-better 0.9.1, 2026-12-28)
local function tell(s: string)
	if type(vise.gameui) == "table" and vise.gameui.available() then pcall(vise.gameui.notice, "tip", "", s, nil, 5) end
end
local function say(s: string) table.insert(queue, "[cargo] " .. s) end
local function u32(v: any): number return if type(v) == "number" then bit32.band(v, 0xFFFFFFFF) else NONE end

local function inventory(kind: string, h: string): number
	local ok, id = pcall(N, "INVENTORY::_INVENTORY_GET_INVENTORY_ID_FROM_" .. kind, "h->i32", h)
	return if ok and type(id) == "number" then id else -1
end

local function start(key: string, what: string, inv: number, quiet: boolean)
	if u32(inv) == NONE or u32(inv) == 0 then
		if not quiet then say(what .. ": no inventory") end
		return
	end
	local job: Job = { key = key, what = what, inv = inv, stack = {}, n = 0, changes = 0, quiet = quiet, first = kept[key] == nil, old = nil, at = 0 }
	for root = 12, 0, -1 do -- (never below 0: the game doesn't check that)
		local guid, rec = buffer.create(16), buffer.create(0x40)
		local ok, found = pcall(N, "INVENTORY::_INVENTORY_FIND_GUID_AT_SLOT", "i32,i32,buf->b", inv, root, guid)
		if ok and found == true then
			local ok2, got = pcall(N, "INVENTORY::INVENTORY_GET_INVENTORY_ITEM", "i32,buf,buf,b->b", inv, guid, rec, false)
			if ok2 and got == true then
				table.insert(job.stack, { guid = guid, count = buffer.readu32(rec, 0x38), i = 0, depth = 1, under = "root " .. root })
			end
		end
	end
	kept[key] = kept[key] or {}
	table.insert(jobs, job)
end

local function valid(hash: number): string
	local ok, v = pcall(N, "ITEMDATABASE::_ITEMDATABASE_IS_KEY_VALID", "u32,i32->b", hash, 0)
	return if ok and v == false then " UNKNOWN TO THE GAME" else ""
end

local function step(job: Job, map: { [string]: Entry })
	local s = job.stack[#job.stack]
	if s.i >= s.count then table.remove(job.stack); return end
	local rec = buffer.create(0x40)
	local ok, got = pcall(N, "INVENTORY::_INVENTORY_GET_INVENTORY_ITEM_CHILD", "i32,buf,i32,buf->b", job.inv, s.guid, s.i, rec)
	s.i += 1
	if not ok or got ~= true then return end
	job.n += 1
	local hash, slot, kids = buffer.readu32(rec, 0x10), buffer.readu32(rec, 0x24), buffer.readu32(rec, 0x38)
	local qty = buffer.readu32(rec, 0x30)
	local id = buffer.readstring(rec, 0, 16)
	local line = string.format("%08X @%08X", hash, slot)
	local was = map[id]
	if not was or was.qty ~= qty or was.line ~= line then
		job.changes += 1
		if not (job.first and job.key == "you") then
			local how = if job.first then "" elseif was then string.format("CHANGED from x%d: ", was.qty) else "NEW: "
			local flags = string.format("[flags %02X %02X]", buffer.readu8(rec, 0x28), buffer.readu8(rec, 0x3C))
			say(string.format("%s: %s%s x%d (%d) under %s %s%s", job.what, how, line, qty, kids, s.under, flags, valid(hash)))
		end
	end
	map[id] = { line = line, qty = qty, seen = round }
	if kids > 0 and s.depth < MAX_DEPTH then
		local guid = buffer.create(16)
		buffer.copy(guid, 0, rec, 0, 16)
		table.insert(job.stack, { guid = guid, count = kids, i = 0, depth = s.depth + 1, under = string.format("%08X", hash) })
	end
end

local function work()
	local job = jobs[1]
	if not job or #queue > 200 then return end
	local map = kept[job.key]
	if not job.old then
		if job.n == 0 then round += 1 end
		for _ = 1, NODES_A_TICK do
			if #job.stack == 0 or job.n >= MAX_NODES then break end
			step(job, map)
		end
		if #job.stack > 0 and job.n < MAX_NODES then return end
		if job.n >= MAX_NODES then say(job.what .. ": too much to read, the rest is left out") end
		job.old = {}
		for id in map do table.insert(job.old :: { string }, id) end
	end
	local old = job.old :: { string }
	for _ = 1, OLD_A_TICK do
		job.at += 1
		local id = old[job.at]
		if not id then break end
		local e = map[id]
		if e.seen ~= round and job.n < MAX_NODES then
			job.changes += 1
			say(string.format("%s: GONE: %s x%d", job.what, e.line, e.qty))
			map[id] = nil
		end
	end
	if job.at <= #old then return end
	if not job.quiet or job.changes > 0 then say(string.format("%s: inventory %08X, %d items, %d %s", job.what, u32(job.inv), job.n, job.changes, if job.first then "listed" else "changes")) end
	if job.key == "you" then
		tell(string.format("Cargo lab: note %d done, %s.", notes, if job.first then "everything you have counted" else job.changes .. " changes on you"))
	end
	table.remove(jobs, 1)
end

local function objects_near(x: number, y: number, z: number): { string }
	local list: { string } = {}
	local set = N("ITEMSETS::CREATE_ITEMSET", "b->i32", true)
	if N("ITEMSETS::IS_ITEMSET_VALID", "i32->b", set) ~= true then return list end
	pcall(function()
		N("ENTITY::_GET_ENTITIES_NEAR_POINT", "v3,f32,i32,i32->i32", x, y, z, OBJECT_M, set, OBJECTS)
		for i = 0, math.min(N("ITEMSETS::GET_ITEMSET_SIZE", "i32->i32", set), 40) - 1 do
			local item = N("ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET", "i32,i32->i32", i, set)
			local h = if item ~= 0 then N("MISC::_GET_OBJECT_FROM_INDEXED_ITEM", "i32->h", item) else nil
			if G.exists(h) then table.insert(list, h) end
		end
	end)
	N("ITEMSETS::DESTROY_ITEMSET", "i32->", set)
	return list
end

local function vehicle(): string?
	local v = G.current_vehicle()
	if v then return v end
	local x, y, z = G.pos(G.me())
	return G.any_car_at(x, y, z, REACH_M)
end

local function note()
	if #jobs > 1 then tell("Cargo lab: still reading, wait a moment."); return end
	notes += 1
	local x, y, z = G.pos(G.me())
	local v = vehicle()
	say(string.format("==== note %d, vehicle %s", notes, if v then G.model(v) .. (if G.game_registered(v) then " (registered by the game)" else "") else "none"))
	if v then
		start("car" .. v, "vehicle " .. G.model(v), inventory("VEHICLE", v), false)
		if not G.current_vehicle() then -- the trunk is wherever you stand
			local vx, vy, vz = G.pos(v)
			say(string.format("you're %.1f m from its middle", G.dist(x, y, z, vx, vy, vz)))
		end
	end
	for _, h in objects_near(x, y, z) do
		local inv = inventory("OBJECT", h)
		local ox, oy, oz = G.pos(h)
		say(string.format("object %s, %.1f m from you, inventory %08X", G.model(h), G.dist(x, y, z, ox, oy, oz), u32(inv)))
		if u32(inv) ~= NONE then start("object" .. h, "object " .. G.model(h), inv, false) end
	end
	tell(string.format("Cargo lab: note %d started.", notes))
	start("you", "you", inventory("PED", G.me()), false)
end

-- One item at a time, each looked for in the trunk before the next is asked for: the bag, then its loot under it.
local BAG, BOX_SLOT, LOOT_SLOT = 0x7B719277, 0x23C538BE, 0xE2F17C38
local SPACES = { 0x4161789E, 0x334BDC73 } -- the two every trunk has, one bag each
local LOOT = { { 0x0E75D177, 5 }, { 0xE60D02F5, 3 }, { 0x961EDE90, 100 } } -- marked bills, cocaine, jewelry
local PATIENCE = 180 -- ticks for each step
type Item = { id: string, hash: number, slot: number, qty: number, kids: number }
type Bag = { car: string, space: number, step: number, asked: boolean, left: number, ticks: number }
local bag: Bag? = nil

local function hex(raw: string): string return (string.gsub(raw, ".", function(ch) return string.format("%02x", string.byte(ch)) end)) end

local function item(rec: buffer): Item
	return { id = buffer.readstring(rec, 0, 16), hash = buffer.readu32(rec, 0x10), slot = buffer.readu32(rec, 0x24), qty = buffer.readu32(rec, 0x30), kids = buffer.readu32(rec, 0x38) }
end
local function inside(inv: number, of: Item): { Item }
	local list: { Item } = {}
	for i = 0, math.min(of.kids, 40) - 1 do
		local rec = buffer.create(0x40)
		local ok, got = pcall(N, "INVENTORY::_INVENTORY_GET_INVENTORY_ITEM_CHILD", "i32,buf,i32,buf->b", inv, buffer.fromstring(of.id), i, rec)
		if ok and got == true then table.insert(list, item(rec)) end
	end
	return list
end
local function at_slot(list: { Item }, slot: number, hash: number?): Item?
	for _, e in list do
		if e.slot == slot and (not hash or e.hash == hash) then return e end
	end
	return nil
end
-- the trunk's container and its inventory; nil while the vehicle has none
local function trunk(car: string): (Item?, number)
	local inv = inventory("VEHICLE", car)
	if u32(inv) == NONE or u32(inv) == 0 then return nil, inv end
	for root = 0, 12 do
		local guid, rec = buffer.create(16), buffer.create(0x40)
		local ok, found = pcall(N, "INVENTORY::_INVENTORY_FIND_GUID_AT_SLOT", "i32,i32,buf->b", inv, root, guid)
		if ok and found == true then
			local ok2, got = pcall(N, "INVENTORY::INVENTORY_GET_INVENTORY_ITEM", "i32,buf,buf,b->b", inv, guid, rec, false)
			local box = if ok2 and got == true then at_slot(inside(inv, item(rec)), BOX_SLOT) else nil
			if box then return box, inv end
		end
	end
	return nil, inv
end

local function bag_over(why: string)
	bag = nil
	say("bag: " .. why)
	tell("Bag lab: " .. why .. ".")
end
pcall(vise.events.on, "rgvi.bag.added", function(p: any)
	local r = if type(p) == "table" then tostring(p.result) else "?"
	if bag and r ~= "asked" then bag_over(r) end
end)

local function work_bag()
	local b = bag
	if not b then return end
	b.left -= 1
	b.ticks += 1
	if not G.exists(b.car) then bag_over("the vehicle is gone"); return end
	if b.left < 0 then bag_over(string.format("gave up at step %d", b.step)); return end
	local box, inv = trunk(b.car)
	if not box then
		if b.ticks % 10 == 1 then pcall(N, "INVENTORY::_INVENTORY_CAN_VEHICLE_HAVE_INVENTORY", "h->b", b.car) end
		return
	end
	local here = inside(inv, box)
	if b.space == 0 then
		for _, s in SPACES do
			if not at_slot(here, s) then b.space = s; break end
		end
		if b.space == 0 then bag_over("no free space for a bag"); return end
	end
	local mine = at_slot(here, b.space, BAG)
	local want, slot, qty, under = BAG, b.space, 1, box
	local there = mine
	if b.step > 0 then
		if not mine then bag_over("the bag is gone"); return end
		want, qty = LOOT[b.step][1], LOOT[b.step][2]
		slot, under = LOOT_SLOT, mine
		there = at_slot(inside(inv, mine), LOOT_SLOT, want)
	end
	if there then
		say(string.format("bag: step %d, %08X x%d there after %d ticks", b.step, there.hash, there.qty, b.ticks))
		if there.qty ~= qty or not b.asked then bag_over("not what was asked for, see the log"); return end
		if b.step == #LOOT then bag_over("a bag with three kinds of loot is in"); return end
		b.step += 1
		b.asked, b.left, b.ticks = false, PATIENCE, 0
	elseif not b.asked then
		b.asked = true
		local n = function(v: number): string return string.format("%08x", u32(v)) end
		pcall(vise.events.emit, "rgvi.bag.add", { inventory = n(inv), parent = hex(under.id), slot = n(slot), item = n(want), quantity = n(qty) })
	end
end

local function put_bag()
	if bag then return end
	local v = vehicle()
	if not v or G.current_vehicle() then tell("Bag lab: get out and stand beside the vehicle."); return end
	if G.game_registered(v) then tell("Bag lab: not in a car the game registered."); return end
	say("bag: asked for vehicle " .. G.model(v))
	bag = { car = v, space = 0, step = 0, asked = false, left = PATIENCE, ticks = 0 }
end

vise.on_tick(function(dt: number)
	wait -= dt
	for _ = 1, LINES_A_TICK do
		if #queue == 0 then break end
		vise.log(table.remove(queue, 1) :: string)
	end
	if not G.exists(G.me()) then table.clear(jobs); return end
	work()
	if vise.input.just_pressed("F6") or (vise.input.pad_is_down("LB") and vise.input.pad_just_pressed("L3")) then note(); return end
	if vise.input.just_pressed("F8") or (vise.input.pad_is_down("LB") and vise.input.pad_just_pressed("R3")) then put_bag() end
	work_bag()
	if wait > 0 or #jobs > 0 then return end
	wait = WATCH_S
	local v = if G.current_vehicle() then nil else vehicle()
	if v then start("car" .. v, "vehicle " .. G.model(v), inventory("VEHICLE", v), true) end
end)

vise.log("[cargo] ready. F6 or LB + L3 takes a note, F8 or LB + R3 puts a bag in a trunk (needs rgvi-baglab)")
