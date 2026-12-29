-- Real Garages VI loot lab (dev only, never shipped). "Add loot to trunk" in the dev tools app puts a bag with three kinds of loot in the
-- trunk of the vehicle you stand beside: marked bills, cocaine and jewelry. Two bags fit. Through rgvi-loadout's rgvi.item.add, the way
-- the mod puts loot back itself, so no plugin of its own (tools/baglab was the first test of it). Writes to vise.log ([loot]).
-- One item at a time, each looked for in the trunk before the next is asked for: the bag, then its loot under it.
local G = require("real_garages_game")
local N = G.N

local REACH_M = 6.0
local BAG, BOX_SLOT, LOOT_SLOT = 0x7B719277, 0x23C538BE, 0xE2F17C38
local SPACES = { 0x4161789E, 0x334BDC73 } -- the two every trunk has, one bag each
local LOOT = { { 0x0E75D177, 5 }, { 0xE60D02F5, 3 }, { 0x961EDE90, 100 } }
local PATIENCE_S = 2.0 -- for each step

type Item = { id: string, hash: number, slot: number, n: number, kids: number }
type Work = { car: string, call: any, space: number, step: number, asked: boolean, t: number, look: number }
local doing: Work? = nil

local function u32(v: any): number return if type(v) == "number" then bit32.band(v, 0xFFFFFFFF) else 0 end
local function hex8(v: number): string return string.format("%08x", u32(v)) end
local function hex(raw: string): string return (string.gsub(raw, ".", function(ch) return string.format("%02x", string.byte(ch)) end)) end

local function item(rec: buffer): Item
	return { id = buffer.readstring(rec, 0, 16), hash = buffer.readu32(rec, 0x10), slot = buffer.readu32(rec, 0x24), n = buffer.readu32(rec, 0x30), kids = buffer.readu32(rec, 0x38) }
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
-- the trunk and its inventory; nil while the vehicle has none
local function trunk(car: string): (Item?, number)
	local ok, inv = pcall(N, "INVENTORY::_INVENTORY_GET_INVENTORY_ID_FROM_VEHICLE", "h->i32", car)
	if not ok or u32(inv) == 0 or u32(inv) == 0xFFFFFFFF then return nil, -1 end
	for root = 0, 12 do
		local guid, rec = buffer.create(16), buffer.create(0x40)
		local ok1, found = pcall(N, "INVENTORY::_INVENTORY_FIND_GUID_AT_SLOT", "i32,i32,buf->b", inv, root, guid)
		if not ok1 or found ~= true then continue end
		local ok2, got = pcall(N, "INVENTORY::INVENTORY_GET_INVENTORY_ITEM", "i32,buf,buf,b->b", inv, guid, rec, false)
		local box = if ok2 and got == true then at_slot(inside(inv, item(rec)), BOX_SLOT) else nil
		if box then return box, inv end
	end
	return nil, inv
end

local function reply(call: any, ok: boolean, text: string)
	vise.log("[loot] " .. text)
	vise.events.emit("rgvi_phone.reply", { id = call.id, ok = ok, v = text })
end
local function over(ok: boolean, text: string)
	local w = doing
	doing = nil
	if w then reply(w.call, ok, text) end
end

vise.on_tick(function(dt: number)
	local w = doing
	if not w then return end
	w.t += dt
	w.look -= dt
	if w.look > 0 then return end
	w.look = 0.05
	if not w.car or w.car == "" then
		local x, y, z = G.pos(G.me())
		local v = if G.current_vehicle() then nil else G.any_car_at(x, y, z, REACH_M)
		if not v then over(false, "Get out and stand beside the vehicle."); return end
		if G.game_registered(v) then over(false, "Not in a vehicle the game registered."); return end
		w.car = v
	end
	if not G.exists(w.car) then over(false, "The vehicle is gone."); return end
	if w.t > PATIENCE_S then
		over(false, if w.step == 0 and not w.asked then "It has no trunk the game would open." else string.format("It didn't come (step %d). Is rgvi-loadout in?", w.step)); return
	end
	local box, inv = trunk(w.car)
	if not box then pcall(N, "INVENTORY::_INVENTORY_CAN_VEHICLE_HAVE_INVENTORY", "h->b", w.car); return end
	local here = inside(inv, box)
	if w.space == 0 then
		for _, s in SPACES do
			if not at_slot(here, s) then w.space = s; break end
		end
		if w.space == 0 then over(false, "Its trunk is full: two bags are all that fit."); return end
	end
	local mine = at_slot(here, w.space, BAG)
	local want, slot, qty, under, there = BAG, w.space, 1, box, mine
	if w.step > 0 then
		if not mine then over(false, "The bag is gone."); return end
		want, qty = LOOT[w.step][1], LOOT[w.step][2]
		slot, under = LOOT_SLOT, mine
		there = at_slot(inside(inv, mine), LOOT_SLOT, want)
	end
	if there then
		if w.step == #LOOT then over(true, "A bag of loot is in the trunk of the vehicle beside you: marked bills, cocaine and jewelry."); return end
		w.step += 1
		w.asked, w.t = false, 0
	elseif not w.asked then
		w.asked = true
		pcall(vise.events.emit, "rgvi.item.add", { inventory = hex8(inv), parent = hex(under.id), slot = hex8(slot), item = hex8(want), quantity = hex8(qty) })
	end
end)

vise.events.on("rgvi_phone.call", function(c)
	if c.app ~= "ssr-dev" or c.fn ~= "lab.loot" then return end
	if doing then reply(c, false, "Still busy with the last one."); return end
	doing = { car = "", call = c, space = 0, step = 0, asked = false, t = 0, look = 0 }
end)
vise.log("[loot] ready: Add loot to trunk is in the dev tools app")
