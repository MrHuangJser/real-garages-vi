-- Real Garages VI: Rafi's long lists in parts: Wheels & Tires in sections, and the rims by the menus the game's own shops have,
-- the rims no shop sells in menus of ours (user, 2026-12-30). No game calls: the offline tests load it.

local KINDS: { { any } } = require("real_garages_rimkinds")
local TWINS: { [number]: number } = require("real_garages_twins")

local Sections = {}

Sections.LEVEL, Sections.KINDS = 8, 9 -- the menu's levels: a group's sections, the menus of the rims
Sections.GROUP = "Wheels & Tires"
Sections.RIMS, Sections.REAR = 0x5FBD8E4D, 0xCD3C05E8
Sections.TIRES, Sections.REAR_TIRES, Sections.LETTERING = 0x90C4FF07, 0x113E14BB, 0x1E262ED5
local SIDEWALL = 0x17937B6A
Sections.SETUPS, Sections.WHEEL_KITS, Sections.FULL_KITS = 0xFB1F80FF, 0x8A4A3454, 0x46E7A30F
Sections.KITS = { [Sections.WHEEL_KITS] = 1, [Sections.FULL_KITS] = 2 } :: { [number]: number } -- on top of Performance and marked: they replace what other pages set (user, 2026-12-30)
Sections.POWER = { [0xBA5DEDEE] = true, [0xDA2AA669] = true } -- Air Intakes, Induction: weakest first (user, 2026-12-30)
local FEW = 8 -- as many pages as the menu shows at once need no sections
local EXTRAS = "Extras" -- a page no word below knows: never lost
local OTHER = "Other"
local ALL = "All, A to Z"

type Rule = { name: string, words: { string }, first: { string }, last: { string }? }
-- The first section with a word of the page's name has the page. first: the pages on top of it, last: at the bottom, the rest are A to Z.
local RULES: { [string]: { Rule } } = {
	["Wheels & Tires"] = {
		-- (at the very bottom: people go through the pages one by one, and this one takes the wheels off: user, 2026-12-30)
		{ name = EXTRAS, words = { "missing wheels" }, first = {}, last = { "Missing Wheels" } },
		{ name = "Brakes", words = { "brake", "caliper" }, first = { "Brake Sets", "Brake Discs", "Calipers" } },
		{ name = "Tires", words = { "tire" }, first = { "Tires" } },
		{ name = "Size & Stance", words = { "size", "offset", "camber", "track", "width", "spacing", "ride height" }, first = {} },
		{ name = "Rims", words = { "rim", "wheel", "cap", "cover", "spoke" }, first = { "Rims" }, last = { "Rim Stickers", "Spoke Stickers", "Wheel Rim Stickers" } },
	},
}
local ORDER = { "Rims", "Tires", "Size & Stance", "Brakes", EXTRAS }

local function section_of(rules: { Rule }, name: string): string
	local low = string.lower(name)
	for _, r in rules do
		for _, w in r.words do if string.find(low, w, 1, true) then return r.name end end
	end
	return EXTRAS
end

-- "Tires (Rear)" goes with "Tires"
local function rank(first: { string }, last: { string }, name: string): number
	local low = table.find(last, name)
	if low then return #first + 1 + low end
	for i, f in first do if name == f or string.sub(name, 1, #f + 2) == f .. " (" then return i end end
	return #first + 1
end

-- The group's sections, or nil when it's one plain list. Worked out once for each list of pages: the menu asks every frame.
function Sections.split(s: any): { { name: string, slots: { any } } }?
	local rules, list = RULES[s.group], s.by_group[s.group]
	if not rules or not list or #list <= FEW then return nil end
	if s.split_list == list then return s.split_in end
	local by: { [string]: { any } } = {}
	for _, slot in list do
		local name = section_of(rules, slot.name)
		by[name] = by[name] or {}
		table.insert(by[name], slot)
	end
	local out = {}
	for _, name in ORDER do
		local slots = by[name]
		if slots then
			local first: { string }, last: { string } = {}, {}
			for _, r in rules do if r.name == name then first, last = r.first, r.last or {} end end
			table.sort(slots, function(a, b)
				local x, y = rank(first, last, a.name), rank(first, last, b.name)
				return if x ~= y then x < y else a.name < b.name
			end)
			table.insert(out, { name = name, slots = slots })
		end
	end
	s.split_list, s.split_in = list, if #out > 1 then out else nil
	return s.split_in
end

-- The pages on the list that's open: the section's, or all of the group's.
function Sections.slots(s: any): { any }
	if s.section then
		for _, e in Sections.split(s) or {} do if e.name == s.section then return e.slots end end
	end
	return s.by_group[s.group]
end

local kind_of: { [number]: number }? = nil

-- Tires by who makes them and by what they're for, from their English names (user, 2026-12-30). The first word that fits counts.
local BRANDS = { "Atomic", "Baldur", "BJ", "Chepalle", "Fukaru", "Hawx", "Klutz", "Litebeam", "NVSpeed", "Reinhart", "Rimbalzo", "Slittari", "Sliders", "Terada", "Zenshin", "Ztampede" }
local STYLES = {
	{ name = "Motorcycle", words = { "Motorbike" } }, { name = "Sand & Paddle", words = { "Paddle", "Sand" } }, { name = "Mud", words = { "Mud" } },
	{ name = "All Terrain", words = { "All Terrain" } }, { name = "Off-Road", words = { "Off-Road" } }, { name = "Rally", words = { "Rally" } }, { name = "Drift", words = { "Drift" } },
	{ name = "Drag", words = { "Drag" } }, { name = "Race", words = { "Race", "Performance" } }, { name = "Sport", words = { "Sport" } }, { name = "Muscle", words = { "Muscle" } },
	{ name = "Lowrider", words = { "Lowrider" } }, { name = "Vintage", words = { "Vintage" } }, { name = "Industrial", words = { "Industrial" } },
	{ name = "Standard", words = { "Standard" } }, { name = "Quad", words = { "Staggered" } },
}
-- Wheel kits by what they're for, from their names (user, 2026-12-30)
local PREPS = {
	{ name = "Choppers", words = { "Chopper" } }, { name = "Donk & Lowrider", words = { "Donk", "Lowrider" } }, { name = "Drag & Muscle", words = { "Drag", "Muscle" } },
	{ name = "Racing & Drift", words = { "Racing", "Drift" } }, { name = "Off-Road & Lift", words = { "Off-Road", "All-Terrain", "Lift", "Raised", "Mud" } },
	{ name = "Lowered & Stance", words = { "Lowered", "Stance" } },
}
local SETUP_ORDER = { "Road", "Off-Road", "All-Round", "Loose", "Standard" }
local LEVELS = { "Standard", "Advanced", "Elite" }
local STRIPES = { name = "Stripes", words = { "White Wall", "Whiteline", "Redline" } }

local function has_word(name: string, word: string): boolean
	return string.find(" " .. name .. " ", " " .. word .. " ", 1, true) ~= nil
end
local function brand_of(name: string): string
	for _, b in BRANDS do if has_word(name, b) then return b end end
	return EXTRAS
end
local function style_of(name: string): string
	for _, st in STYLES do for _, w in st.words do if has_word(name, w) then return st.name end end end
	return EXTRAS
end
local function prep_of(name: string): string
	for _, k in PREPS do for _, w in k.words do if string.find(name, w, 1, true) then return k.name end end end
	return EXTRAS
end
-- "Road Setup 3" -> "Road", "Hot Rod Build - Elite" -> "Hot Rod"
local function before(word: string): (string) -> string
	return function(name)
		local at = string.find(name, word, 1, true)
		return if at then string.sub(name, 1, at - 1) else EXTRAS
	end
end
local function letters_of(name: string): string
	for _, w in STRIPES.words do if string.find(name, w, 1, true) then return STRIPES.name end end
	return brand_of(name)
end

export type Kind = { name: string, parts: { number }, has: { [number]: boolean }, sub: { any }? }
-- parts in menus A to Z by what of() says of their names, what it doesn't know last under Extras
local function sorted(parts: { number }, name_of: (number) -> string, of: (string) -> string): { Kind }
	local by: { [string]: Kind }, out = {}, {}
	for _, p in parts do
		local name = of(name_of(p))
		if not by[name] then by[name] = { name = name, parts = {}, has = {} }; table.insert(out, by[name]) end
		table.insert(by[name].parts, p)
		by[name].has[p] = true
	end
	table.sort(out, function(a, b)
		if (a.name == EXTRAS) ~= (b.name == EXTRAS) then return b.name == EXTRAS end
		return a.name < b.name
	end)
	return out
end

-- The game's own builds, each kind from Standard to Elite; and what each is charged as: by its level, not by its place on the page.
function Sections.arrange_builds(parts: { number }, name_of: (number) -> string): { [number]: number }
	local level, key = {}, {}
	for _, p in parts do
		local name = name_of(p)
		level[p] = 1
		for i, l in LEVELS do if string.find(name, "Build - " .. l, 1, true) then level[p] = i end end
		-- (a motorcycle has each twice, on other rims)
		key[p] = before(" Build")(name) .. (if string.find(name, ", ", 1, true) then " 2 " else " 1 ") .. level[p]
	end
	table.sort(parts, function(a, b) return if key[a] ~= key[b] then key[a] < key[b] else a < b end)
	return level
end

-- Who made the tires the car is on, for the lettering that goes with them: the tire itself, or its sidewall (the game doesn't always list the tire).
function Sections.tire_brand(s: any, name_of: (number) -> string): string?
	local side: string? = nil
	for _, slot in s.by_group[Sections.GROUP] or {} do
		if (slot.hash == Sections.TIRES or slot.hash == SIDEWALL) and slot.original ~= 0 then
			local b = brand_of(name_of(slot.original))
			if b ~= EXTRAS then
				if slot.hash == SIDEWALL then return b end -- (what's seen: it can be another make's than the tire)
				side = b
			end
		end
	end
	return side
end

-- The menus of a page of rims, in the order the parts have there, and all of them last; nil for any other page, and for rims of one kind.
function Sections.kinds(slot: any, name_of: (number) -> string): { Kind }?
	if slot.hash == Sections.LETTERING or slot.hash == Sections.TIRES or slot.hash == Sections.REAR_TIRES then
		if #slot.parts <= FEW then return nil end
		local tires = slot.hash ~= Sections.LETTERING
		local brands = sorted(slot.parts, name_of, if tires then brand_of else letters_of)
		if #brands < 2 then return nil end
		if not tires then
			table.insert(brands, { name = ALL, parts = slot.parts, has = {} })
			return brands
		end
		return { { name = "By Brand", parts = slot.parts, has = {}, sub = brands }, { name = "By Style", parts = slot.parts, has = {}, sub = sorted(slot.parts, name_of, style_of) },
			{ name = ALL, parts = slot.parts, has = {} } }
	end
	local of = if slot.hash == Sections.WHEEL_KITS then prep_of elseif slot.hash == Sections.FULL_KITS then before(" Build") elseif slot.hash == Sections.SETUPS then before(" Setup") else nil
	if of then
		if #slot.parts <= FEW then return nil end
		local kinds = sorted(slot.parts, name_of, of)
		if #kinds < 2 then return nil end
		if slot.hash == Sections.SETUPS then
			table.sort(kinds, function(a, b)
				local x, y = table.find(SETUP_ORDER, a.name) or 9, table.find(SETUP_ORDER, b.name) or 9
				return if x ~= y then x < y else a.name < b.name
			end)
		end
		table.insert(kinds, { name = if slot.hash == Sections.WHEEL_KITS then ALL else "All", parts = slot.parts, has = {} })
		return kinds
	end
	if slot.hash ~= Sections.RIMS and slot.hash ~= Sections.REAR then return nil end
	if not kind_of then
		local map = {}
		for i, k in KINDS do for _, p in k[2] do map[p] = i end end
		kind_of = map
	end
	local lists: { { number } } = {}
	for i = 1, #KINDS + 1 do lists[i] = {} end
	for _, p in slot.parts do
		table.insert(lists[(kind_of :: any)[p] or (kind_of :: any)[TWINS[p] or 0] or #lists], p)
	end
	local out: { Kind } = {}
	for i, parts in lists do
		if #parts > 0 then
			local has = {}
			for _, p in parts do has[p] = true end
			table.insert(out, { name = if KINDS[i] then KINDS[i][1] else OTHER, parts = parts, has = has })
		end
	end
	if #out < 2 then return nil end
	table.insert(out, { name = ALL, parts = slot.parts, has = {} })
	return out
end

-- The row of the menu with this part, else the one with this name, else the first.
function Sections.kind_of(kinds: { Kind }, part: number, name: string?): number
	for i, k in kinds do if k.has[part] then return i end end
	for i, k in kinds do if k.name == name then return i end end
	return 1
end

return Sections
