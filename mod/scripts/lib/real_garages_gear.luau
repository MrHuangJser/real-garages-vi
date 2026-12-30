-- Real Garages VI: scuba gear for a boat, bought as it's registered or later on its page (docs/research/boat-gear.md). It's a part of the game's own that
-- puts usable gear on deck, so a look keeps it like any other part and nothing new goes in the save.

local Data = require("real_garages_data")
local Core = require("real_garages_core")
local G = require("real_garages_game")
local Live = require("real_garages_live")
local Facts = require("real_garages_facts")
local Notices = require("real_garages_notices")
local Books = require("real_garages_books")
local Lang = require("real_garages_lang")
local T = Lang.t

local Gear = {}

Gear.WHAT = "Scuba gear" -- in Spending

-- The gear for this boat (model: its name): what it costs, and whether it takes the place of cargo on it now. nil when the game has
-- none for this model, or it's on board already.
function Gear.offer(h: string, model: string): { part: number, price: number, swaps: boolean }?
	local part = Data.scuba.parts[model]
	if not part then return nil end
	local on = G.parts_on(h)
	if not on then return nil end -- no telling what it has
	local swaps, slot = false, G.slot_of_part(part)
	if slot == 0 then return nil end
	for _, x in on :: { number } do
		if x == part or Data.scuba.others[x] then return nil end
		if G.slot_of_part(x) == slot then swaps = true end
	end
	return { part = part, price = Live.cost(Data.scuba.price), swaps = swaps }
end

-- The look with the gear in it, for the car on the books: a save made before the game has fitted it has it too.
function Gear.in_look(c: Core.Car, part: number)
	local slot, items = G.slot_of_part(part), { part }
	for _, x in Books.look(c.look) or {} do
		if x ~= part and G.slot_of_part(x) ~= slot then table.insert(items, x) end
	end
	table.sort(items)
	c.look = Live.records.hold(items)
end

-- For a boat on the books, by its look: "has" it, "add" it, "swap" (it takes the place of cargo); nil when the game has none for it.
-- Asked for every boat each time the app wants its status, so an answer is kept until the look changes.
local known: { [number]: { look: string?, says: string? } } = {}
function Gear.state(c: Core.Car, model: string): string?
	local part = Data.scuba.parts[model]
	if not part then return nil end
	local k = known[c.id]
	if k and k.look == c.look and k.says then return k.says end
	local look = Books.look(c.look)
	if not look then return nil end
	local slot = G.slot_of_part(part)
	if slot == 0 then return nil end
	local says = "add"
	for _, x in look :: { number } do
		if x == part or Data.scuba.others[x] then says = "has"; break end
		if G.slot_of_part(x) == slot then says = "swap" end
	end
	known[c.id] = { look = c.look, says = says }
	return says
end

-- Paid for: put on the boat, a moment later looked whether it's on. Not on after WAIT_S: what it had comes back, and the money; and
-- when it was bought with the registration (undo: its fee, and what takes the vehicle out of the world's lists), that goes too.
-- The part is on at once, what it brings comes later, and only while the game is kept at it (G.cargo_again): in game nothing
-- came when that stopped after 0.5 s (2026-12-27), so MAKE_S more once it's on.
local TRY_S, WAIT_S, MAKE_S = 0.5, 6.0, 10.0
type Undo = { fee: number, forget: (id: number) -> () }
type Fitting = { id: number, r: any, h: string, part: number, had: { number }, price: number, cash: boolean, undo: Undo?, t: number, try_t: number, make_t: number? }
local fitting: { Fitting } = {}

function Gear.fit(id: number, h: string, part: number, price: number, cash: boolean, undo: Undo?)
	local had, slot = {}, G.slot_of_part(part)
	for _, x in G.parts_on(h) or {} do
		if x ~= part and G.slot_of_part(x) == slot then
			table.insert(had, x)
			pcall(G.N, "VEHICLE::_REMOVE_MOD_ITEM_FROM_VEHICLE", "h,u32->", h, x)
		end
	end
	G.add_part(h, part)
	table.insert(fitting, { id = id, r = Live.run(id), h = h, part = part, had = had, price = price, cash = cash, undo = undo, t = 0, try_t = 0 })
end

local function failed(f: Fitting, c: Core.Car)
	if G.exists(f.h) then
		pcall(G.N, "VEHICLE::_REMOVE_MOD_ITEM_FROM_VEHICLE", "h,u32->", f.h, f.part)
		for _, x in f.had do G.add_part(f.h, x) end
	end
	local t = Core.copy(Live.state :: Core.State)
	local car = Core.car(t, c.id) :: Core.Car
	local title, undo, back = Facts.car_title(car), f.undo, f.price
	if undo then
		-- it came with the registration: that's undone too (user, 2026-12-27)
		Core.remove_car(t, car.id)
		Core.charge(t, "reg", -f.price, Gear.WHAT)
		Core.charge(t, "reg", -undo.fee, title)
		back += undo.fee
	else
		local items = {}
		for _, x in Books.look(car.look) or {} do if x ~= f.part then table.insert(items, x) end end
		for _, x in f.had do if not table.find(items, x) then table.insert(items, x) end end
		table.sort(items)
		car.look = Live.records.hold(items)
		Core.charge(t, "reg", -f.price, Gear.WHAT, car.id)
	end
	-- never twice, also when the save doesn't take it now: it goes in with the next change
	if not Books.commit(t) then Live.state = t end
	G.refund(back, if f.cash then back else 0)
	if undo then undo.forget(c.id) end
	Live.say(string.format("%s: the scuba gear %08X didn't go on, %s$%d back", title, f.part, if undo then "not registered, " else "", back))
	Notices.sunshine(T(if undo then "No scuba gear. Registration paid back." else "The scuba gear didn't fit. Money back."))
end

-- Whether this one's gear is still being put on
function Gear.busy(id: number): boolean
	for _, f in fitting do if f.id == id and not f.make_t then return true end end
	return false
end

function Gear.tick(dt: number)
	for i = #fitting, 1, -1 do
		local f = fitting[i]
		local s = Live.state
		local c = if s and Live.R[f.id] == f.r then Core.car(s, f.id) else nil
		if not c then
			table.remove(fitting, i) -- a load, or off the books: the payment went back with the save, or the gear stays on their boat
		else
			f.t += dt
			f.try_t += dt
			local there = G.exists(f.h)
			if there then G.cargo_again(f.h) end -- or the game makes no more loads once its deck was empty
			if f.make_t then
				f.make_t = (f.make_t :: number) + dt
				if (f.make_t :: number) >= MAKE_S or not there then table.remove(fitting, i) end
			elseif f.try_t >= TRY_S or not there then
				f.try_t = 0
				local on = there and table.find(G.parts_on(f.h) or {}, f.part) ~= nil
				if on then
					f.make_t = 0
					if Books.update_look(c, f.h) then Books.commit(s :: Core.State) end
					Live.say(string.format("%s: scuba gear on board (%08X, %.1f s)", Facts.car_title(c), f.part, f.t))
				elseif not there or f.t >= WAIT_S then
					table.remove(fitting, i)
					failed(f, c)
				else
					G.add_part(f.h, f.part)
				end
			end
		end
	end
end

return Gear
