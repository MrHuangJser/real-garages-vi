-- Real Garages VI: putting parts on a car and taking them off, for Rafi's.

local G = require("real_garages_game")
local Now = require("real_garages_shop_now")
local Paint = require("real_garages_shop_paint")

local Parts = {}

-- State -----------------------------------------------------------------------------------------------------------
export type Slot = { hash: number, name: string, group: string, parts: { number }, original: number, on: number, no_stock: boolean, tried: { [number]: boolean }, sweeps: { number }, extra: boolean?, one_price: boolean?, material: string?, steps: { [number]: number }?, redraw: boolean?, paint: any, kit: { string }?, with: { item: number, part: number, clears: { [number]: boolean } }?, stock: string?, panel: string?, about: string?, dead: { [number]: boolean }? }
-- The game queues what it's asked and does it some time later (reading the slot straight after says it's still empty,
-- 2026-12-19). ONE CHANGE AT A TIME, read from the game (docs/research/mod-parts.md, "Locked slots"): slots have locks it
-- counts, a paint's finish unlocks its colour slots, and two parts queued for one slot leave a lock behind for good. A Cheetah
-- lost its paint that way and turned red (user, 2026-12-25). So nothing goes on while the last thing is still under way.
-- slot.on is what the slot should hold; what else was tried in it is taken off again a moment later, in case it landed late.
local SWEEP_AT = { 0.25, 0.6 }
local LAND_S = 0.8 -- a part that isn't on by then won't go on

local landing: { car: string, item: number, t: number, hold: Slot? }? = nil -- hold: goes on once what that slot had is off

-- A livery of two parts, a wrap and the design in the slot it opens: one after the other, see Parts.fit_pair.
type Pair = { car: string, wrap: Slot, item: number, layer: Slot, design: number, step: string, t: number, asked: boolean, tries: number, held: number }
Parts.WRAPS, Parts.LAYER = 0x805D8F10, 0x46268FEE
-- What an exhaust sounds like: the last sound and pops put on count, an exhaust brings its own beside yours, and taking one off leaves
-- none (docs/research/mod-parts.md, "Exhaust sound and pops"). So a new one waits until the old is off, and yours go on last.
Parts.EXHAUST, Parts.SOUND, Parts.POPS = 0x80116E55, 0x08D0C216, 0x7F8A045B
local loud = false -- something of that was changed since yours went on
local function is_loud(x: number): boolean
	local slot = G.slot_of_part(x)
	return slot == Parts.EXHAUST or slot == Parts.SOUND or slot == Parts.POPS
end
local HOLD_S = 0.25 -- a design is on once it has stayed on this long: a new wrap shuts its slot a moment later, and it drops off
local pair: Pair? = nil
local ended: boolean? = nil

local function sweep(car: string, slot: Slot)
	-- taking a finish off locks its color out, and the color goes with it: the new one takes the old one's place by itself
	if slot.paint and slot.paint.kind == "finish" then return end
	local now = Parts.snapshot(car)
	for x in slot.tried do
		if x ~= slot.on and now[x] then pcall(G.N, "VEHICLE::_REMOVE_MOD_ITEM_FROM_VEHICLE", "h,u32->", car, x) end
	end
end

function Parts.set_part(car: string, slot: Slot, item: number)
	if slot.original ~= 0 then slot.tried[slot.original] = true end
	local was = slot.on
	slot.on = item
	sweep(car, slot)
	if item ~= 0 and item ~= was then
		local hold = slot.hash == Parts.SOUND or slot.hash == Parts.POPS
		if not hold then G.add_part(car, item) end
		slot.tried[item] = true
		landing = { car = car, item = Paint.main(item), t = 0, hold = if hold then slot else nil } -- (a paint's bundle is never on the car itself)
	end
	local with = slot.with
	if with and item ~= was then
		-- one that goes with another slot's part (No Plate Holder: what hides the bracket, no plate): on with it, off without it
		for x in Parts.snapshot(car) do
			if x == with.part and item ~= with.item or x ~= with.part and item == with.item and with.clears[G.slot_of_part(x)] then
				pcall(G.N, "VEHICLE::_REMOVE_MOD_ITEM_FROM_VEHICLE", "h,u32->", car, x)
			end
		end
		if item == with.item then G.add_part(car, with.part) end
	end
	slot.sweeps = table.clone(SWEEP_AT)
end

-- the later sweeps (SWEEP_AT: seconds after the change)
function Parts.run_sweeps(car: string, slots: { [number]: Slot }, dt: number)
	if Parts.settling() then return end
	for _, slot in slots do
		local due = slot.sweeps
		if #due > 0 then
			for i = 1, #due do due[i] -= dt end
			if due[1] <= 0 then
				table.remove(due, 1)
				sweep(car, slot)
			end
		end
	end
end

-- A car standing still is asleep: new tires, a ride height or a whole preset only show how it sits once something moves it
-- (user, 2026-12-25). So whenever the parts on it change it gets a small lift, and settles on its own springs; a second one for
-- what the game fits late. rest: a page where nothing changes how it sits.
local LOOK_EVERY, NUDGE_AT, LIFT = 0.2, { 0.1, 0.6 }, 0.1 -- metres a second up (0.35 bounced: user)
function Parts.tick_nudge(s: any, dt: number, rest: boolean)
	s.nudge_look = (s.nudge_look or 0) - dt
	if s.nudge_look <= 0 then
		s.nudge_look = LOOK_EVERY
		local sum = 0
		for _, x in G.parts_on(s.car) or {} do sum += x end
		if s.nudge_sum and sum ~= s.nudge_sum and not rest then s.nudges = table.clone(NUDGE_AT) end
		s.nudge_sum = sum
	end
	local due = s.nudges
	if not due or #due == 0 then return end
	for i = 1, #due do due[i] -= dt end
	if due[1] > 0 or s.pinned then return end
	table.remove(due, 1)
	pcall(G.N, "PHYSICS::ACTIVATE_PHYSICS", "h->", s.car)
	pcall(G.N, "ENTITY::SET_ENTITY_VELOCITY", "h,v3->", s.car, 0.0, 0.0, LIFT)
end

-- What a part brings along: Race Prep fits tyres, rim size, camber and suspension, a tyre its own grip, tread and sidewall
-- (2026-12-25), and taking the part off leaves all that. So the shop remembers every part on the car (s.base, renewed after a
-- purchase), and undoing a preview, on any page, takes off whatever came since and fits what it knocked off. The game applies
-- parts late, so after backing out it's looked at again until the car has exactly its own parts (Parts.settle).
-- 9BBFB64C: a model's preset looks (27 unnamed parts on the Vitello): each one repaints the car and swaps parts and
-- suspension kits. Hidden at first because they piled on each other while browsing; back (2026-12-19, user) as a kit,
-- so the snapshot undo takes the last one off before the next shows.
Parts.PRESET_SLOT = 0x9BBFB64C
-- Wheel Kits (tires, wheel sizes, ride height, handling) and Full Kits (paint, rims, interior and often a wheel kit)
local KITS: { [number]: boolean } = { [0x8A4A3454] = true, [0x46E7A30F] = true }

function Parts.is_kit(slot: Slot): boolean
	return (slot.hash == Parts.PRESET_SLOT and slot.name ~= "Body Kit") or KITS[slot.hash] == true
end

function Parts.snapshot(car: string): { [number]: boolean }
	local set = {}
	for _, x in G.parts_on(car) or {} do set[x] = true end
	return set
end

-- What wouldn't come off or go back on however often it was asked (a slot already locked): left alone for the rest of the
-- visit, or no other part would ever get its turn.
local given_up: { [number]: boolean } = {}
local leaving: any = nil -- a visit that ended just after a purchase, see Parts.leave
function Parts.new_visit() given_up, loud, leaving = {}, false, nil end

-- What's on the car that isn't its own, and what's its own and gone. slot: leave this one's own parts out of it.
-- (nor of a second one: a livery's design)
function Parts.strays(car: string, base: { [number]: boolean }, slot: Slot?, other: Slot?): ({ number }, { number })
	local extra, gone = {}, {}
	local now = Parts.snapshot(car)
	for x in now do
		if not base[x] and not given_up[x] and not (slot and slot.tried[x]) and not (other and other.tried[x]) then table.insert(extra, x) end
	end
	for x in base do
		if not now[x] and not given_up[x] and not (slot and x == slot.original) and not (other and x == other.original) then table.insert(gone, x) end
	end
	return extra, gone
end

-- Whether a part tried on went on: it's on the car, or what it brings along is. After a tread of its own was bought, a car took each
-- tyre's tread, grip and sidewall and never listed the tyre: "won't fit", with the new tyres there to see (user, 2026-12-25).
function Parts.went_on(car: string, base: { [number]: boolean }, slot: Slot, look: number): (boolean, { number })
	if Parts.snapshot(car)[look] then return true, {} end
	local came = Parts.strays(car, base, slot)
	return #came > 0, came
end

-- Putting the car right: what's too many off, wait until it is, what's missing on, wait, and look again until it's right.
-- Only what changed: refitting every part the car came in with (156 on a Patriot) on each Race Prep preview crashed the
-- game after a minute of browsing (twice, 2026-12-19/20: no fault logged, the game just went).
-- It outlives the visit: leaving right after a preview is when it matters most.
local QUIET_S, MOST_TURNS = 0.35, 4
type Settling = { car: string, base: { [number]: boolean }, phase: string, t: number, turns: number, put: number, sent: { number }, held: number?, redraw: number?, after: (() -> ())?, quick: boolean?, sounded: boolean? }
local settling: Settling? = nil

function Parts.settling(): boolean return settling ~= nil end

-- Left before what was bought last counted as the car's own (s.base_t): that's done once it's on, or an exhaust's new sound and the
-- one before it both stay (code review, 2026-12-31).
function Parts.leave(s: any) leaving = { s = s, t = s.base_t } end
-- The car still being put right, also after the visit: Sunshine doesn't read its look meanwhile, some of its own may be off.
function Parts.fixing(): string? return if settling then settling.car elseif leaving then leaving.s.car else nil end
-- something bought is waiting to go on: it must get its turn
function Parts.buying(): boolean return settling ~= nil and settling.after ~= nil end

-- Whether the last part asked for is on (or won't come).
function Parts.landed(): boolean return landing == nil and pair == nil end

-- Puts a wrap on and, once it has opened the slot, the design. A design there drops off when the wrap is changed, so it's put on again.
function Parts.fit_pair(car: string, wrap: Slot, item: number, layer: Slot, design: number)
	for _, e in { { wrap, item }, { layer, design } } :: { { any } } do
		local slot, x = e[1], e[2]
		if slot.original ~= 0 then slot.tried[slot.original] = true end
		slot.on, slot.sweeps, slot.tried[x] = x, {}, true
	end
	ended = nil
	pair = { car = car, wrap = wrap, item = item, layer = layer, design = design, step = "wrap", t = 0, asked = false, tries = 0, held = 0 }
end

-- How the last pair went, asked once: on, or not; nil while there's nothing to tell.
function Parts.pair_ended(): boolean?
	local was = ended
	ended = nil
	return was
end

local function put_in(car: string, slot: Slot, item: number, now: { [number]: boolean })
	for x in slot.tried do
		if x ~= item and now[x] then pcall(G.N, "VEHICLE::_REMOVE_MOD_ITEM_FROM_VEHICLE", "h,u32->", car, x) end
	end
	G.add_part(car, item)
end

local function tick_pair(dt: number)
	local p = pair
	if not p then return end
	if not G.exists(p.car) then pair = nil; return end
	if G.refit.busy(p.car) then return end
	p.t += dt
	local now = Parts.snapshot(p.car)
	local function done(on: boolean)
		pair, ended = nil, on
		p.wrap.sweeps, p.layer.sweeps = { SWEEP_AT[1] }, { SWEEP_AT[1] }
		if not on and not now[p.design] then p.layer.on = 0 end
	end
	if p.step == "wrap" then
		if now[p.item] then
			p.step, p.t, p.asked = "design", 0, false
		elseif not p.asked then
			p.asked, p.t = true, 0
			put_in(p.car, p.wrap, p.item, now)
		elseif p.t >= LAND_S then
			done(false)
		end
	elseif now[p.design] then
		p.held += dt
		if p.held >= HOLD_S then done(true) end
	else
		p.held = 0
		if p.asked and p.t < LAND_S then return end
		local ok, locked = pcall(G.N, "VEHICLE::_GET_VEHICLE_MOD_FLAG", "h,u32->b", p.car, p.layer.hash)
		if p.tries >= 2 or (ok and locked == true and p.t >= LAND_S) then
			done(false)
		elseif not (ok and locked == true) then
			p.asked, p.t, p.tries = true, 0, p.tries + 1
			put_in(p.car, p.layer, p.design, now)
		end
	end
end

-- redraw: a part of the car's own to fit again at the end, when nothing else was. Taking a part off doesn't redraw the car,
-- fitting one does. after: what to do once the car is right (fit what was bought). quick: another preview follows, so its own
-- exhaust sound can wait.
function Parts.settle(s: any, redraw: number?, after: (() -> ())?, quick: boolean?)
	if not s.base then
		if after then after() end
		return
	end
	if pair then
		-- (what it asked for last may still be coming)
		if pair.asked then landing = { car = pair.car, item = if pair.step == "wrap" then pair.item else pair.design, t = 0 } end
		pair, ended = nil, nil
	end
	for _, slot in s.touched do
		if not after or slot ~= s.slot then slot.on = slot.original end
		slot.sweeps = {}
	end
	s.kit_dirty = false
	s.seen = s.seen or {} -- parts that came along with others: not the car's look (Visit.close)
	for _, x in (Parts.strays(s.car, s.base)) do s.seen[x] = true end
	if settling and settling.car == s.car and settling.base == s.base then
		settling.after = after or settling.after
		settling.quick = settling.quick and quick
		return
	end
	settling = { car = s.car, base = s.base, phase = "look", t = 0, turns = 0, put = 0, sent = {}, redraw = redraw, after = after, quick = quick }
end

-- Fits something bought before it was shown, once the car is right. The part it had is noted now: by then the page counts the
-- new one as its own, and Stock left the old part on (2026-12-25).
function Parts.fit_later(s: any, slot: Slot, item: number)
	if slot.original ~= 0 then slot.tried[slot.original] = true end
	local car = s.car
	Parts.settle(s, nil, function()
		slot.on = 0
		Parts.set_part(car, slot, item)
	end)
end

-- A car seen without wheels, or as a build with no tires, throws sparks until it's repaired: once its own are back on, not before.
local to_repair: string? = nil
function Parts.repair_after(car: string)
	if settling and settling.car == car then to_repair = car else G.repair(car) end
end

local function finish(w: Settling)
	settling = nil
	if to_repair == w.car then G.repair(w.car); Now.say("wheels back on: repaired for free") end
	to_repair = nil
	if w.after then w.after() end
end

function Parts.tick_settling(dt: number)
	tick_pair(dt)
	if landing then
		landing.t += dt
		local slot = landing.hold
		if slot and G.exists(landing.car) then
			local now, old = Parts.snapshot(landing.car), false
			for x in slot.tried do if x ~= landing.item and now[x] then old = true end end
			if not old or landing.t >= LAND_S then
				landing.hold, landing.t = nil, 0
				G.add_part(landing.car, landing.item)
			end
		end
		if landing.t >= LAND_S or not G.exists(landing.car) or Parts.snapshot(landing.car)[landing.item] then landing = nil end
	end
	if leaving and not settling then
		local l = leaving
		if not G.exists(l.s.car) then
			leaving = nil
		elseif not landing and not pair and not G.refit.busy(l.s.car) then
			l.t -= dt
			if l.t <= 0 then leaving = nil; Parts.rebase(l.s) end
		end
	end
	local w = settling
	if not w then return end
	if not G.exists(w.car) then settling = nil; return end
	G.cargo_again(w.car) -- (the shop may be closed by now)
	if landing or pair or G.refit.busy(w.car) then return end
	w.t += dt
	local extra, gone = Parts.strays(w.car, w.base)
	for _, x in G.trackers_on(w.car) do -- a kit's own tracker never stays on
		if not w.base[x] and not given_up[x] and not table.find(extra, x) then table.insert(extra, x) end
	end
	if not loud and not w.sounded then
		for _, list in { extra, gone } do for _, x in list do if is_loud(x) then loud = true end end end
	end
	if w.phase == "off" then
		if #extra > 0 and w.t < LAND_S then return end
		w.phase, w.t = "on", 0
		if #gone == 0 then w.phase = "look"; return end
		-- (a design waits until its wrap is back and its slot open: the next turn)
		local wrap, held = false, 0
		for _, x in gone do if G.slot_of_part(x) == Parts.WRAPS then wrap = true end end
		for _, x in gone do
			if wrap and G.slot_of_part(x) == Parts.LAYER then held += 1 else G.add_part(w.car, x) end
		end
		w.held = held
		w.put += #gone - held
		Now.say(string.format("undone: %d put back", #gone - held))
	elseif w.phase == "on" then
		if #gone > (w.held or 0) and w.t < LAND_S then return end
		w.phase, w.t = "look", 0
	elseif #extra + #gone == 0 then
		-- right, and still right a moment later
		if w.t < QUIET_S then return end
		if loud and not w.quick then
			-- its own sound and pops off: found missing at the next look, they go on last
			loud, w.sounded, w.t = false, true, 0
			local n = 0
			for x in w.base do
				if is_loud(x) and G.slot_of_part(x) ~= Parts.EXHAUST and not given_up[x] then
					pcall(G.N, "VEHICLE::_REMOVE_MOD_ITEM_FROM_VEHICLE", "h,u32->", w.car, x)
					n += 1
				end
			end
			if n > 0 then w.turns = 0; return end -- (they must get their turn, however many it took to get here)
		end
		if w.redraw and w.put == 0 then
			G.add_part(w.car, w.redraw)
			Now.say(string.format("redrawn with its own %08X", w.redraw))
		end
		finish(w)
	elseif w.turns >= MOST_TURNS then
		local left = {}
		for i = 1, math.min(6, #extra) do table.insert(left, string.format("+%08X", extra[i])) end
		for i = 1, math.min(6, #gone) do
			local ok, locked = pcall(G.N, "VEHICLE::_GET_VEHICLE_MOD_FLAG", "h,u32->b", w.car, G.slot_of_part(gone[i]))
			table.insert(left, string.format("-%08X%s", gone[i], if ok and locked == true then " (slot locked)" else ""))
		end
		Now.say(string.format("not all undone: %d parts too many, %d missing: %s", #extra, #gone, table.concat(left, " ")))
		for _, x in extra do given_up[x] = true end
		for _, x in gone do given_up[x] = true end
		finish(w)
	else
		w.turns += 1
		w.phase, w.t = "off", 0
		for _, x in extra do pcall(G.N, "VEHICLE::_REMOVE_MOD_ITEM_FROM_VEHICLE", "h,u32->", w.car, x) end
		if #extra > 0 then Now.say(string.format("undone: %d parts off", #extra)) end
	end
end

-- Purchases, one at a time. What was bought is the car's own a moment later (s.base_t, rebase); a second one before that would
-- undo the first, paid for and gone (user, 2026-12-25: panels picked quickly, one after the other). So it waits its turn.
function Parts.order(s: any, slot: Slot, run: () -> ())
	s.orders = s.orders or {}
	for _, o in s.orders do if o.slot == slot then return end end
	table.insert(s.orders, { slot = slot, run = run })
	Parts.next_order(s)
end

function Parts.ordered(s: any, slot: Slot?): boolean
	for _, o in s.orders or {} do if not slot or o.slot == slot then return true end end
	return false
end

function Parts.next_order(s: any)
	if not Parts.ordered(s) or s.base_t or Parts.buying() then return end
	table.remove(s.orders, 1).run()
end

-- Some parts Rafi lists aren't the game's own list for the car, and whether one goes on is only known once it's been tried. Bought before
-- that, one the game refuses was paid for and never there (code review, 2026-12-26). So the sale waits for the try; moving on calls it off.
-- True: it waits, and Parts.tried goes on with it.
function Parts.try_first(s: any, slot: Slot, item: number, run: () -> ()): boolean
	if not slot.extra or item == 0 or item == slot.original or (s.fits and s.fits[item]) then return false end
	s.want = { slot = slot, item = item, run = run }
	return true
end

-- A part was tried: on, or it won't go.
function Parts.tried(s: any, item: number, on: boolean)
	if on then s.fits = s.fits or {}; s.fits[item] = true end
	local want = s.want
	if not want or want.item ~= item then return end
	s.want = nil
	if on then Parts.order(s, want.slot, want.run) end
end

-- Every frame: what was bought becomes the car's own a moment after it's on, then the next purchase gets its turn; true when one
-- did. Not while a repair has the body parts off (G.refit): the car would be taken to have none, and lose them.
function Parts.tick_bought(s: any, dt: number): boolean
	if Parts.settling() or not Parts.landed() or G.refit.busy(s.car) then return false end
	if s.base_t then
		s.base_t -= dt
		if s.base_t <= 0 then s.base_t = nil; Parts.rebase(s) end
	end
	if s.base_t or not Parts.ordered(s) then return false end
	Parts.next_order(s)
	return true
end

-- Whether something bought is still going on, or waits to: a repair now would fit the old body parts again.
function Parts.at_work(s: any): boolean
	return s.base_t ~= nil or Parts.settling() or not Parts.landed() or Parts.ordered(s)
end

-- Takes the tracker off, and out of what counts as the car's own: undoing a preview, or leaving, would fit it again.
function Parts.strip_tracker(s: any)
	G.remove_trackers(s.car)
	for _, x in G.TRACKERS do if s.base then s.base[x] = nil end end
end

-- After a purchase: what's on the car is its own now, and what the part changed in other slots is what those came in with.
-- Those pages would put the old part back otherwise.
function Parts.rebase(s: any)
	local before = s.base or {}
	s.base = Parts.snapshot(s.car)
	-- a new exhaust's sound takes the place of the one before it, as its page says
	local changed, came = false, false
	for _, e in { { s.base, before }, { before, s.base } } do
		for x in e[1] do if not e[2][x] and is_loud(x) then changed = true end end
	end
	for x in s.base do if not before[x] and G.slot_of_part(x) == Parts.SOUND then came = true end end
	if came then
		for x in before do if G.slot_of_part(x) == Parts.SOUND then s.base[x] = nil end end
	end
	if s.clean then for _, x in G.TRACKERS do s.base[x] = nil end end -- (one Rafi took off may still be on the list)
	local own: { [number]: number } = {}
	for x in s.base do own[G.slot_of_part(x)] = x end
	for _, list in s.by_group do
		for _, slot in list do
			if Paint.is_bundle(slot.hash) then
				slot.original = Paint.on(slot.hash, s.base)
				slot.on = slot.original
			elseif slot ~= s.bought_slot and not s.base[slot.original] then
				slot.original = own[slot.hash] or 0
				slot.on = slot.original
			end
		end
	end
	if changed then loud = true; Parts.settle(s) end
end

return Parts
