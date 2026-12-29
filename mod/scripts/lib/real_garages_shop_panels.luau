--!strict
-- Real Garages VI: what Rafi does with a vehicle's panels beyond the shops: doors, front fenders, trunk, body shell and side skirts in another
-- paint, carbon or plastic, and panels taken off (user, 2026-12-29). All of it is the game's own parts, sold by no shop
-- (docs/research/mod-parts.md, "Panels"). No game calls: tests/panels_test.luau tests it.

local Panels = {}

local TABLE: { materials: { { any } }, models: { [string]: string } } = require("real_garages_panels") :: any

export type Page = { name: string, parts: { number }, panel: string? }

local NAMES: { [string]: { string } } = { -- the page under Body, and the panel in the paint shop
	D = { "Door Material", "Doors" }, F = { "Fender Material", "Fenders" }, T = { "Trunk Material", "Trunk" }, B = { "Body Shell Material", "Body Shell" },
	S = { "Side Skirt Material", "Side Skirts" },
}
Panels.SKIRTS = 0x52DB7BF0 -- shut until the car has side skirts

-- Parts that only hide a panel. The rear doors' single ones hide the front window too (the game's slip): not sold.
local FRONT, REAR = 0x00137DC6, 0xD318B641
local OFF: { [number]: { letter: string, name: string, parts: { number } } } = {
	[FRONT] = { letter = "d", name = "Doors", parts = { 0xBE3932FB, 0x32ECDFD5, 0x935E1F04 } },
	[REAR] = { letter = "r", name = "Doors (Rear)", parts = { 0xD36285C3 } },
	[0x15C4CA9B] = { letter = "f", name = "Fender (Left)", parts = { 0x41A00147 } },
	[0x32418394] = { letter = "f", name = "Fender (Right)", parts = { 0x7ADFC6D3 } },
}
-- the same for panels that have a page already, on the vehicles whose kit takes it: slot -> part
Panels.ALSO = { [0x659DA09B] = 0x69B40D18, [0xB55E9119] = 0xF71DEC9C, [0xE7A4B1F5] = 0x946DE78B, [0x8D48FD33] = 0xA695E79F, [0xF7DF3BD4] = 0x8CE0D631 } :: { [number]: number }

-- Fenders of their own that some models' presets wear, in no shop (user, 2026-12-29), between Stock and Remove: model -> { left, right }
local FENDERS: { [string]: { { number } } } = {
	bobcatxl = { {}, { 0x7AF91E64 } },
	declasse500 = { { 0x1B72BFFD, 0x76DFF6D6 }, { 0xEAF4DF87 } },
	picador = { { 0x1DA7EFA3 }, { 0x23EC8761 } },
	rancher = { { 0x1F28458E, 0x64EC5115 }, { 0xC807DA9E, 0x9D9C05C7 } },
	reclaimerclassic = { {}, { 0x55C0FECD } },
	riataclassic = { { 0x9C085F7C }, { 0xEDB46697 } },
	walton = { { 0x3E700E8A, 0xCA7F8120 }, { 0x8AEDE511, 0x99278184, 0xF2CEB4D5 } },
	yosemite = { { 0x54EC9B77 }, { 0xA244BA08 } },
	yosemite1500 = { { 0xFB664480, 0xEF242C04 }, {} },
}
-- Widebody kits (user, 2026-12-29: on presets of the BLVD Elegy and the Comet 88). They're in the slot of the 4,151 whole builds, Preset
-- Looks, where nobody would look for them: a page of their own under Body, for the same slot.
Panels.BODY_PAGE = "Body Kit"
local KITS: { [string]: number } = { cometretro = 0x6840FEC1, elegy = 0xDD804EE6 }
Panels.KIT = {} :: { [number]: boolean }
for _, x in KITS do Panels.KIT[x] = true end
function Panels.body_kit(model: string?): number? return if model then KITS[model] else nil end

-- From a scrapyard, in primer or another car's paint (user, 2026-12-29: if it changes how the vehicle looks, he sells it): slot -> parts, left ones
-- first, right ones from the fifth on; a fender's page has one side.
local SCRAP: { [number]: { number } } = {
	[FRONT] = { 0xF458D117, 0x08B5E4D1, 0x9B4B91FE, 0x4FE9B07D, 0xED0D017C, 0x30719D6F, 0x5567B33B, 0xE378AD94 },
	[REAR] = { 0xD3C30FF0, 0xF3D3EFE6, 0xC1015DED, 0xF891BACE, 0x22AFECC5, 0x2C54189E, 0x8C2920BD, 0xC3017728 },
	[0x15C4CA9B] = { 0x53048437, 0x8F273D6E, 0xC40B520A, 0xCD671A2F },
	[0x32418394] = { 0xE204A239, 0x5537F492, 0x35FF35F0, 0x8BC3DA8C },
}
local SCRAPPED: { [number]: boolean } = {}
for _, list in SCRAP do for _, x in list do SCRAPPED[x] = true end end
-- Whether it's scrap: one low price, whatever its place on the page.
function Panels.scrap(part: number, name: string): boolean return SCRAPPED[part] == true or string.sub(name, 1, 8) == "Damaged " end

Panels.REMOVE = {} :: { [number]: boolean } -- every part that takes a panel off: one low price
for _, o in OFF do for _, x in o.parts do Panels.REMOVE[x] = true end end
for _, x in Panels.ALSO do Panels.REMOVE[x] = true end

local MATERIAL: { [number]: { any } } = {}
Panels.SLOTS = {} :: { number }
for _, m in TABLE.materials do MATERIAL[m[2]] = m; table.insert(Panels.SLOTS, m[2]) end
for slot in OFF do table.insert(Panels.SLOTS, slot) end
table.sort(Panels.SLOTS)

function Panels.label(into: { [number]: string })
	for _, m in TABLE.materials do for _, r in m[4] do into[r[2]] = r[1] end end
	for x in Panels.REMOVE do into[x] = "Remove" end
	for x in Panels.KIT do into[x] = "Widebody Kit" end
	for slot, list in SCRAP do
		local doors = slot == FRONT or slot == REAR
		for i, x in list do
			into[x] = if not doors then "Scrapyard " .. i elseif i <= 4 then "Scrapyard Left " .. i else "Scrapyard Right " .. i - 4
		end
	end
	for _, sides in FENDERS do
		for _, side in sides do for i, x in side do into[x] = "Fender " .. i end end
	end
	into[0x32ECDFD5], into[0x935E1F04] = "Remove Left", "Remove Right"
end

-- A panel slot's page for this model; nil when there's none for it. doors: whether it has front and rear ones. fitted: what's in the slot
-- now (0: nothing); a vehicle that came with something there has the page whatever its kit says.
function Panels.page(slot: number, model: string?, doors: { front: boolean, rear: boolean }, fitted: number, takes: boolean?): Page?
	local letters = if model then TABLE.models[model] or "" else ""
	local m = MATERIAL[slot]
	if m then
		if fitted == 0 and not string.find(letters, m[1], 1, true) then return nil end
		local parts = { m[3] }
		for _, r in m[4] do table.insert(parts, r[2]) end
		return { name = NAMES[m[1]][1], panel = NAMES[m[1]][2], parts = parts }
	end
	local o = OFF[slot]
	if not o then return nil end
	if takes and o.letter == "f" then letters = "f" end -- (a kit with fenders on it but none off)
	if fitted == 0 and (not string.find(letters, o.letter, 1, true) or slot == FRONT and not doors.front or slot == REAR and not doors.rear) then return nil end
	local own = if model then FENDERS[model] else nil
	if own and o.letter == "f" then
		local parts = table.clone(o.parts)
		for _, x in own[if slot == 0x15C4CA9B then 1 else 2] do table.insert(parts, x) end
		return { name = o.name, parts = parts }
	end
	return { name = if slot == FRONT and doors.rear then "Doors (Front)" else o.name, parts = table.clone(o.parts) }
end

-- Whether this slot is one of ours at all.
function Panels.ours(slot: number): boolean return MATERIAL[slot] ~= nil or OFF[slot] ~= nil end

-- Puts Remove first on a page the vehicle's kit takes it for. kit: the slot's lists of parts ("<slot><part>...-<part>...").
function Panels.add_remove(slot: number, parts: { number }, kit: { string }?)
	local x = Panels.ALSO[slot]
	if not x then return end
	local at = table.find(parts, x)
	local takes = at ~= nil
	for _, list in kit or {} do if string.find(list, string.format("%08X", x), 9, true) then takes = true end end
	if not takes then return end
	if at then table.remove(parts, at) end
	table.insert(parts, 1, x)
end

return Panels
