-- Real Garages VI: Rafi's Customizable Livery page (user, 2026-12-30: as in the game's own shops, "but with all of the choices"). You pick a
-- design; on its page up and down are its styles, left and right the colors, LB and RB the finishes, and both parts are on the vehicle at once.
-- They're two parts: the color is a wrap in one slot, and opens the slot the design goes in (docs/research/mod-parts.md, "Customizable liveries").

local Now = require("real_garages_shop_now")
local Names = require("real_garages_shop_names")
local Parts = require("real_garages_shop_parts")
local Slots = require("real_garages_shop_slots")
local Prices = require("real_garages_shop_prices")
local Wraps = require("real_garages_shop_wraps")
local Lang = require("real_garages_lang")
local T = Lang.t

local Livery = {}

Livery.LEVEL = 10
Livery.NAME = "Customizable Livery"
Livery.STUDIO = "Livery Studio" -- the designs and every wrap, on the paint shop's first page (user, 2026-12-31: "just as extensive as the paint shop")
local REDRAW_S = 0.7
for i, x in { 0xFEB98E92, 0x35755AB6, 0x4FC940E1 } do Names.preset_label[x] = "Plain Layer " .. i end

-- s.livery: this vehicle's wraps, layer and families of designs. Worked out once for each list of pages.
local function of(s: any): any
	if s.livery and s.livery.list == s.by_group then return s.livery end
	local l: any = { list = s.by_group, families = {} }
	for _, slot in s.by_group["Paint & Wraps"] or {} do
		if slot.hash == Wraps.SLOT then l.wrap = slot elseif slot.hash == Wraps.LAYER then l.layer = slot end
	end
	if l.wrap and l.layer then
		Slots.fill(l.layer, s.base)
		l.families = Wraps.designs(l.layer.parts, Names.part_name)
	end
	s.livery = l
	return l
end

-- Whether it has designs of its own to go through.
function Livery.on(s: any): boolean return #of(s).families > 0 end
function Livery.layer(s: any): any return of(s).layer end
-- The design that's on, 0 for none: many vehicles come with one of the plain layers
local function design_on(l: any): number
	local x = if l.layer then l.layer.original else 0
	return if Wraps.PLAIN[x] then 0 else x
end
function Livery.has_design(s: any): boolean return design_on(of(s)) ~= 0 end

-- What's on, for the paint shop's row
function Livery.right(s: any): string
	local l = of(s)
	local on = if design_on(l) ~= 0 then design_on(l) elseif l.wrap then l.wrap.original else 0
	return if on ~= 0 then Names.show(on) else T("Stock")
end

function Livery.rows(s: any): ({ any }, string)
	local l, rows = of(s), {} :: { any }
	if design_on(l) ~= 0 then table.insert(rows, { text = T("Take It Off"), right = T("FREE"), off = true }) end
	for _, f in l.families do
		local on = table.find(f.styles, l.layer.original) ~= nil
		table.insert(rows, { text = Lang.name(f.name), tick = on, right = if on then Names.show(l.layer.original) else tostring(#f.styles), family = f })
	end
	return rows, T(Livery.STUDIO) .. "  >  " .. T(Livery.NAME)
end

-- The page opens on the family that's on. name: coming back, on the one it was at.
function Livery.open(s: any, name: string?)
	s.pair, s.kinds_up = nil, nil
	local at = 1
	local rows = Livery.rows(s)
	for i, r in rows do if r.tick then at = i end end
	for i, r in rows do if name and r.family and r.family.name == name then at = i end end
	s.level, s.sel[Livery.LEVEL], s.top[Livery.LEVEL] = Livery.LEVEL, at, math.max(1, at - 2)
end

-- s.pair: the design that goes with every color looked at. plain: it's the one the vehicle has, on a wrap's page.
function Livery.start(s: any, family: any)
	local l = of(s)
	s.pair = { slot = l.layer, wrap = l.wrap, name = family.name, styles = family.styles, at = table.find(family.styles, l.layer.original) or 1, no = {} }
	s.slot = l.wrap
end
-- A new wrap by itself would lose the design that was paid for (its slot shuts for a moment): it goes back on with each.
function Livery.keep(s: any)
	local l = of(s)
	local on = design_on(l)
	if on == 0 then return end
	s.pair = { slot = l.layer, wrap = l.wrap, name = Livery.NAME, styles = { on }, at = 1, no = {}, plain = true }
end

function Livery.kinds(s: any, slot: any): { any }
	if slot.wrap_kinds and slot.wrap_count == #slot.parts then return slot.wrap_kinds end
	slot.wrap_kinds, slot.wrap_count = Wraps.kinds(slot.parts), #slot.parts
	return slot.wrap_kinds
end

-- The Livery Studio's menus: the designs first, then the wraps. And the row it opens on, when a design is on.
function Livery.studio(s: any, slot: any): ({ any }, number?)
	local kinds = table.clone(Livery.kinds(s, slot))
	if not Livery.on(s) then return kinds, nil end
	local l = of(s)
	table.insert(kinds, 1, { name = Livery.NAME, parts = l.families, has = {}, design = true })
	return kinds, if design_on(l) ~= 0 then 1 else nil
end

-- A design's page: its styles are the rows, left and right go through the colors, LB and RB through the finishes (user, 2026-12-30: the
-- game's own layout). It opens on the color looked at last, or the one that's on.
function Livery.mix(s: any)
	local p = s.pair
	p.tabs, p.tab, p.col, p.was = Wraps.tabs(Livery.kinds(s, p.wrap)), 1, 1, {}
	for _, item in { p.wrap.original, s.last_wrap or 0 } do
		for i, tab in p.tabs do
			if tab.has[item] then p.tab, p.col = i, table.find(tab.parts, item) or 1 end
		end
	end
end

function Livery.shows(s: any): boolean return s.pair ~= nil and s.level == 3 end
function Livery.mixing(s: any): boolean return Livery.shows(s) and s.pair.tabs ~= nil end
local function design(s: any): number return s.pair.styles[s.pair.at] end
local function key(s: any, item: number, look: number?): string return item .. "|" .. (look or design(s)) end
function Livery.color(s: any): number
	local p = s.pair
	return if p.tabs[p.tab] then p.tabs[p.tab].parts[p.col] else 0
end

local function changed(s: any, delay: number)
	s.pair.want = nil
	s.last_wrap = Livery.color(s)
	s.preview_t = delay
end
-- The next or the last color, round the ends
function Livery.step(s: any, dir: number, delay: number)
	local p = s.pair
	local tab = p.tabs[p.tab]
	if not tab then return end
	p.col = (p.col - 1 + dir) % #tab.parts + 1
	changed(s, delay)
end
-- The first color of the next shades: a finish has 250
function Livery.shade(s: any, delay: number)
	local p = s.pair
	local tab = p.tabs[p.tab]
	if not tab or #tab.groups < 2 then return end
	p.col = tab.groups[Wraps.group_at(tab, p.col) % #tab.groups + 1].from
	changed(s, delay)
end
-- Another finish, in the same color where it has it; else where it was left
function Livery.turn(s: any, dir: number, delay: number)
	local p = s.pair
	local from = p.tabs[p.tab]
	if #p.tabs < 2 then return end
	p.was[p.tab] = p.col
	p.tab = (p.tab - 1 + dir) % #p.tabs + 1
	p.col = Wraps.same(from, p.col, p.tabs[p.tab], Names.part_name) or p.was[p.tab] or 1
	changed(s, delay)
end

-- What a color costs here: only what isn't on yet.
function Livery.price(s: any, item: number, look: number?): number
	local p, sum = s.pair, 0
	local style = look or design(s)
	if item ~= p.wrap.original then sum += Prices.price_of(s, p.wrap, table.find(p.wrap.parts, item) or 1) end
	if style ~= p.slot.original then sum += Prices.price_of(s, p.slot, table.find(p.slot.parts, style) or 1) end
	return sum
end
function Livery.owned(s: any, item: number, look: number?): boolean
	return item == s.pair.wrap.original and (look or design(s)) == s.pair.slot.original
end
function Livery.refused(s: any, item: number, look: number?): boolean return s.pair.no[key(s, item, look)] == true end

function Livery.mix_rows(s: any): ({ any }, string)
	local rows, item = {}, Livery.color(s)
	for i, look in s.pair.styles do
		local on = Livery.owned(s, item, look)
		rows[i] = { text = Names.show(look), tick = on,
			right = if on then T("OWNED") elseif Livery.refused(s, item, look) then T("WON'T FIT") else Prices.tag(Livery.price(s, item, look)) }
	end
	return rows, T(Livery.NAME) .. "  >  " .. Lang.name(s.pair.name)
end

-- What's over the rows: the finish between LB and RB, the colors around the one that's on, and its name. A pattern has no swatch.
Livery.SWATCHES = 11
Livery.STRIP_PIECES = 100 -- what that and Y's hint take at most of what the game draws
function Livery.strip(s: any): any
	local p = s.pair
	local tab = p.tabs[p.tab]
	if not tab then return nil end
	local n, g = #tab.parts, tab.groups[Wraps.group_at(tab, p.col)]
	local out: any = { tab = T(tab.name), name = Names.show(tab.parts[p.col]), jump = #tab.groups > 1,
		right = (if g.name ~= "" then T(g.name) .. "  " else "") .. p.col .. " / " .. n }
	if Slots.swatch(tab.parts[p.col]) then
		local many = math.min(Livery.SWATCHES, n)
		out.at, out.colors = many // 2 + 1, {}
		for i = 1, many do out.colors[i] = Slots.swatch(tab.parts[(p.col - 1 + i - out.at) % n + 1]) or false end
	end
	return out
end

function Livery.note(s: any): string
	if s.pair.plain then return T("With your {design}.", { design = Names.show(design(s)) }) end
	return T("Left and right: the color. Up and down: the style.")
end

-- Puts the color under the highlight on, with the design.
function Livery.show(s: any, item: number)
	local p = s.pair
	s.touched[p.wrap.hash], s.touched[p.slot.hash] = p.wrap, p.slot
	local extra, gone = {}, {}
	if s.base then extra, gone = Parts.strays(s.car, s.base, p.wrap, p.slot) end
	if s.kit_dirty or #extra + #gone > 0 then
		Parts.settle(s) -- something else a preview left goes first
		s.preview_t = 0.01
		return
	end
	s.fit_check, s.shown = nil, true
	p.trying, p.on = key(s, item), nil
	Parts.fit_pair(s.car, p.wrap, item, p.slot, design(s))
end

local function commit(s: any, item: number)
	local p = s.pair
	local layer, wrap, look = p.slot, p.wrap, design(s)
	local now = Parts.snapshot(s.car)
	if Parts.settling() then return end
	if not now[item] or not now[look] then return end -- (it was changed again meanwhile: nothing to pay for)
	local price = Livery.price(s, item)
	local paid, why, cash = true, nil, 0
	if price > 0 then paid, why, cash = Prices.pay_for_work(s, price) end
	if not paid then Now.note(why or T("That didn't go through.")); return end
	if price > 0 then Prices.book_add(s, "Livery: " .. Names.part_name(look) .. ", " .. Names.part_name(item), price, cash) end
	wrap.original, wrap.on, layer.original, layer.on = item, item, look, look
	s.bought_slot = wrap
	s.bought += 1
	s.kit_dirty = false
	s.base_t = 0.4
	Now.note(T("{part} fitted.", { part = Names.show(look) .. ", " .. Names.show(item) }))
	Now.say(string.format("bought livery %s (%08X) in %s (%08X)", Names.part_name(look), look, Names.part_name(item), item))
end

-- Picked: paid for only once both are seen on the vehicle.
function Livery.press(s: any, item: number)
	local p = s.pair
	if item == 0 then return end
	if Livery.owned(s, item) then
		Now.note(T("Already on."))
	elseif not s.keeps then
		Now.note(T("Register this car with Sunshine to keep parts."))
	elseif Livery.refused(s, item) then
		Now.note(T("Rafi: that design won't go on with this one."))
	elseif p.on == key(s, item) and s.preview_t <= 0 and Parts.landed() and not Parts.settling() then
		Parts.order(s, p.wrap, function() if s.pair == p then commit(s, item) end end)
	else
		p.want = item
		if s.preview_t <= 0 and Parts.landed() then s.preview_t = 0.01 end
	end
end

-- Every frame: how the last try went, and what was picked before it was on.
function Livery.tick(s: any)
	local on = Parts.pair_ended()
	local p = s.pair
	if on == nil or not p or not p.trying then return end
	if on then
		p.on = p.trying
	else
		p.no[p.trying] = true
		Now.say("the design wouldn't go on: " .. p.trying)
	end
	local want = p.want
	if want and key(s, want) == p.trying then
		p.want = nil
		Livery.press(s, want)
	end
end

-- The design and its color off: the paint is seen again.
function Livery.off(s: any)
	local l = of(s)
	if not s.keeps then Now.note(T("Register this car with Sunshine to keep parts.")); return end
	if Parts.settling() or not Parts.landed() then Now.note(T("Rafi: let me finish this first.")); return end
	Parts.order(s, l.wrap, function()
		for _, slot in { l.layer, l.wrap } do
			s.touched[slot.hash] = slot
			Parts.set_part(s.car, slot, 0)
			slot.original = 0
		end
		s.redraw = { part = Slots.redraw_part(s, l.wrap), t = REDRAW_S }
		s.bought_slot = l.wrap
		s.bought += 1
		s.base_t = 1.0
		s.sel[Livery.LEVEL], s.top[Livery.LEVEL] = 1, 1
		Now.note(T("Back to stock."))
		Now.say("livery taken off")
	end)
end

return Livery
