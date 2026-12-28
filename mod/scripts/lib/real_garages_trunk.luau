-- Real Garages VI: the trunks of our vehicles, read from the game and put back (the rules: real_garages_loot; what an inventory looks
-- like: docs/research/trunk-stash.md). Items are added by rgvi-loadout, with the game's own command; without it nothing is kept or put back.

local Core = require("real_garages_core")
local Loot = require("real_garages_loot")
local G = require("real_garages_game")
local Live = require("real_garages_live")
local Facts = require("real_garages_facts")
local Books = require("real_garages_books")
local N = G.N

local Trunk = {}

local NEAR_M = 20.0 -- from the vehicle's middle: beyond, nobody of yours is at its trunk
local NEAR_EVERY_S = 0.5
local BOX_SLOT = 0x23C538BE -- the trunk itself, in the vehicle's inventory
local NONE = 0xFFFFFFFF
local adds = false -- rgvi-loadout can add items

type Item = { id: string, hash: number, slot: number, n: number, kids: number }
local function item(rec: buffer): Item
	return { id = buffer.readstring(rec, 0, 16), hash = buffer.readu32(rec, 0x10), slot = buffer.readu32(rec, 0x24), n = buffer.readu32(rec, 0x30), kids = buffer.readu32(rec, 0x38) }
end

local function inventory(h: string): number
	local ok, id = pcall(N, "INVENTORY::_INVENTORY_GET_INVENTORY_ID_FROM_VEHICLE", "h->i32", h)
	return if ok and type(id) == "number" then id else -1
end

-- What's directly under an item; nil when any of it can't be read.
local function inside(inv: number, of: Item): { Item }?
	local out: { Item } = {}
	for i = 0, of.kids - 1 do
		local rec = buffer.create(0x40)
		local ok, got = pcall(N, "INVENTORY::_INVENTORY_GET_INVENTORY_ITEM_CHILD", "i32,buf,i32,buf->b", inv, buffer.fromstring(of.id), i, rec)
		if not ok or got ~= true then return nil end
		table.insert(out, item(rec))
	end
	return out
end

-- The trunk of a vehicle, and what's in it: "none", "unread" or "ok".
local function open(h: string): (string, number, Item?, { Item })
	local inv = inventory(h)
	local id = bit32.band(inv, NONE)
	if id == NONE or id == 0 then return "none", inv, nil, {} end
	for root = 0, 12 do
		local guid, rec = buffer.create(16), buffer.create(0x40)
		local ok, found = pcall(N, "INVENTORY::_INVENTORY_FIND_GUID_AT_SLOT", "i32,i32,buf->b", inv, root, guid)
		if not ok or found ~= true then continue end
		local ok2, got = pcall(N, "INVENTORY::INVENTORY_GET_INVENTORY_ITEM", "i32,buf,buf,b->b", inv, guid, rec, false)
		local list = if ok2 and got == true then inside(inv, item(rec)) else nil
		for _, box in list or {} do
			if box.slot == BOX_SLOT then
				local things = inside(inv, box)
				return if things then "ok" else "unread", inv, box, things or {}
			end
		end
	end
	return "unread", inv, nil, {}
end

local function hex(raw: string): string
	return (string.gsub(raw, ".", function(ch) return string.format("%02x", string.byte(ch)) end))
end
local function hex8(v: number): string return string.format("%08x", bit32.band(v, NONE)) end

local loot = Loot.new({
	look = function(h: string): (string, { Loot.Found })
		local state, inv, _, things = open(h)
		local bags: { Loot.Found } = {}
		for _, t in things do
			if t.hash ~= Loot.BAG then continue end
			local list = inside(inv, t)
			if not list then return "unread", {} end
			local n: { [number]: number } = {}
			for _, x in list do n[x.hash] = (n[x.hash] or 0) + x.n end
			table.insert(bags, { slot = t.slot, id = t.id, loot = n })
		end
		return state, bags
	end,
	taken = function(h: string, slot: number): boolean
		local _, _, _, things = open(h)
		for _, t in things do if t.slot == slot then return true end end
		return false
	end,
	make = function(h: string) pcall(N, "INVENTORY::_INVENTORY_CAN_VEHICLE_HAVE_INVENTORY", "h->b", h) end,
	add = function(h: string, under: string?, slot: number, hash: number, n: number): boolean
		local state, inv, box = open(h)
		if state ~= "ok" or not box then return false end
		return (pcall(vise.events.emit, "rgvi.item.add", { inventory = hex8(inv), parent = hex(under or box.id), slot = hex8(slot), item = hex8(hash), quantity = hex8(n) }))
	end,
	say = Live.say,
})

pcall(vise.events.on, "rgvi.loadout.ready", function(p: any)
	local can = type(p) == "table" and p.items == true
	if can and not adds then vise.log("[real-garages] trunks: what's in them is kept") end
	adds, Live.keeps_loot = can, can
end)

local near: { [number]: boolean } = {}
local near_t, turn = 0.0, 0

function Trunk.tick(dt: number)
	if not adds or not Live.state or Live.settle_t then return end
	local s = Live.state :: Core.State
	-- nothing arrives while the game is paused: that isn't a refusal
	local pok, paused = pcall(N, "MISC::_GET_PAUSE_STATE_FLAGS", "->b")
	local running = if pok and paused then 0 else dt
	loot.clock += running
	near_t -= dt
	local fresh = near_t <= 0
	if fresh then near_t = NEAR_EVERY_S; near = {} end
	local px, py, pz = 0, 0, 0
	if fresh then px, py, pz = G.pos(G.me()) end
	local changed = false
	local watched: { any } = {}
	for _, c in s.cars do
		local r = Live.R[c.id]
		if not r then continue end
		local h = if G.exists(r.car) then r.car elseif G.exists(r.copy) and not r.verify then r.copy else nil
		-- burnt out or blown up: so is what was in it
		if (c.eng == 0 and c.body == 0) or (h ~= nil and r.out_wreck == h) then
			if c.trunk then
				Live.say(Facts.car_title(c) .. ": wrecked, and what was in its trunk with it")
				c.trunk, changed = nil, true
			end
			r.trunk = nil
			continue
		end
		-- the trunk of one the game registered is its owner's, and the game keeps it
		if not h or h == r.dead or G.wrecked(h) or G.game_registered(h) then continue end
		if fresh then
			local x, y, z = G.pos(h)
			near[c.id] = G.dist(px, py, pz, x, y, z) < NEAR_M
		end
		local st = r.trunk
		if st and st.h == h and st.mode == "watch" then
			if near[c.id] then table.insert(watched, { c, r, h }) end
		else
			r.trunk = loot.step(c, st, h, r.made == h or r.built == h, false, running)
		end
	end
	if #watched > 0 then
		turn = turn % #watched + 1
		local c, r, h = watched[turn][1], watched[turn][2], watched[turn][3]
		local was, new = c.trunk, false
		r.trunk, new = loot.step(c, r.trunk, h, false, true, running)
		if new then
			if Books.commit(s) then
				Live.say(string.format("%s: in its trunk now: %s", Facts.car_title(c), if c.trunk then Loot.words(c.trunk) else "nothing"))
			else
				c.trunk = was
			end
			return
		end
	end
	if changed then Books.commit(s) end
end

return Trunk
