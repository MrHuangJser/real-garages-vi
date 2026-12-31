--!strict
-- Real Garages VI: what Rafi does with a vehicle's panels beyond the shops: doors, front fenders, trunk, body shell, side skirts, door handles and badges in another
-- paint, carbon, plastic or metal, and panels taken off (user, 2026-12-29). All of it is the game's own parts, sold by no shop
-- (docs/research/mod-parts.md, "Panels"). No game calls: tests/panels_test.luau tests it.

local Panels = {}

local T = require("real_garages_lang").t
local TABLE: { materials: { { any } }, models: { [string]: string } } = require("real_garages_panels") :: any

export type Page = { name: string, parts: { number }, panel: string?, about: string?, dead: { [number]: boolean }? } -- dead: parts that do nothing on this model

local NAMES: { [string]: { string } } = { -- the page under Body, and the panel in the paint shop
	D = { "Door Material", "Doors" }, F = { "Fender Material", "Fenders" }, T = { "Trunk Material", "Trunk" }, B = { "Body Shell Material", "Body Shell" },
	S = { "Side Skirt Material", "Side Skirts" }, H = { "Door Handle Material", "Door Handles" }, G = { "Badge Material", "Badges" },
}
Panels.SKIRTS = 0x52DB7BF0 -- shut until the car has side skirts
Panels.HANDLES, Panels.BADGES, Panels.TRIM = 0x35C7E31D, 0x341C88CA, 0xD2D6ADDC -- (a Trim, as the shops sell it, is the exterior trim, the handles and the badges in one)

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
	-- the same two paints on a front bumper, hood, rear bumper and trunk (user, 2026-12-30: they were numbered, at a new part's price)
	[0xE7A4B1F5] = { 0xACD34668, 0xC7982E93, 0xE3BC1C51, 0xF5EDF853 },
	[0x659DA09B] = { 0xF25D2E8F, 0x28BB0A14, 0x819FA4D5, 0x088E9511 },
	[0x8D48FD33] = { 0x7C74E5B0, 0x6EA49ED9, 0x283F255A, 0x7F943EAB },
	[0xB55E9119] = { 0xFB749308, 0x3428C72D, 0x36D31459, 0x5531F16A },
}
local SCRAPPED: { [number]: boolean } = {}
-- The four of a panel look the same, matte (user, in game, 2026-12-30): one is sold, the others are only listed when one is on.
Panels.SAME = {} :: { [number]: boolean }
for _, list in SCRAP do
	for i, x in list do
		SCRAPPED[x] = true
		if i % 4 ~= 1 then Panels.SAME[x] = true end
	end
end
-- Whether it's scrap: one low price, whatever its place on the page.
function Panels.scrap(part: number, name: string): boolean return SCRAPPED[part] == true or string.sub(name, 1, 8) == "Damaged " end

-- Badge Delete hides two pieces by name; these are the models that have either (all 327 read, 2026-12-30; research/mod-parts.md, "Badges").
Panels.BADGE_DELETE = 0xDC1CC282
local BADGED = " airbus akane aleutian allander arcturus asterope2 astron baller2 baller8 banshee bison bison1800 bison3800 bison4 bison900 blista2 bobcatxl bogan buccaneer buffalo buffalo6 caracara4x4 carbonizzare cavalcade3 chavosxs comet7 coquette cypher devanity dominator dominator7 dominator9 dorado drafter dubsta elegy emerus emperor feroci futo gauntlet4 granger granger3600lx gresleyxt grouse growler guardiantx2 intruder jubilee jugular landstalker2 lowline manana marshall meritlx minivan montagne montagnepu montagnexl mule neon paragon parkland pmp700 primo raiden rancher rebel reblagts reclaimer riata ruiner sandking_4dr sandkingxt schafter3 schafters schutzen sentinelclassic2 shifter shuttle spritz stallion stanier stanierg2 sugoi sultan thrax toros trotter tulip tulip2 vectre vigero3 vitello vivanite vstr willard windsor2 xls yosemite youga2 zion2 "
function Panels.has_badges(model: string?): boolean return model == nil or string.find(BADGED, " " .. model .. " ", 1, true) ~= nil end

Panels.REMOVE = {} :: { [number]: boolean } -- every part that takes a panel off: one low price
for _, o in OFF do for _, x in o.parts do Panels.REMOVE[x] = true end end
for _, x in Panels.ALSO do Panels.REMOVE[x] = true end

local MATERIAL: { [number]: { any } } = {}
Panels.SLOTS = {} :: { number }
for _, m in TABLE.materials do MATERIAL[m[2]] = m; table.insert(Panels.SLOTS, m[2]) end
for slot in OFF do table.insert(Panels.SLOTS, slot) end
table.sort(Panels.SLOTS)

function Panels.label(into: { [number]: string })
	for _, m in TABLE.materials do
		for _, r in m[4] do into[r[2]] = r[1] end
		for _, r in m[5] or {} do into[r[2]] = r[1] end
	end
	for x in Panels.REMOVE do into[x] = "Remove" end
	for x in Panels.KIT do into[x] = "Widebody Kit" end
	for slot, list in SCRAP do
		local doors = slot == FRONT or slot == REAR
		for i, x in list do
			local n = (i - 1) % 4 + 1
			into[x] = "Scrapyard" .. (if not doors then "" elseif i <= 4 then " Left" else " Right") .. (if n > 1 then " " .. n else "")
		end
	end
	for _, sides in FENDERS do
		for _, side in sides do for i, x in side do into[x] = "Fender " .. i end end
	end
	into[0x32ECDFD5], into[0x935E1F04] = "Remove Left", "Remove Right"
end

-- Front fenders the game's models number otherwise than the parts expect (all 146 read, 2026-12-30; research/mod-parts.md, "Panels"). The Comet S2's
-- left one counts as body shell: what's for the left fender does nothing, and the shell's material changes it. On five both count as the left one.
local LEFT, RIGHT = 0x15C4CA9B, 0x32418394
local LEFT_IS_SHELL: { [string]: boolean } = { comet7 = true }
local BOTH_LEFT: { [string]: boolean } = { buffalo = true, dominator9 = true, grouse = true, impaler6 = true, meritlx = true }
local function odd_fenders(slot: number, model: string?, page: Page): Page
	if not model then return page end
	local shell, both = LEFT_IS_SHELL[model], BOTH_LEFT[model]
	if shell and slot == 0x6DE8311A then page.panel, page.about = "Fender (Right)", "The left one goes with the Body Shell."
	elseif shell and slot == 0x07FD5385 then page.about = "Also changes the left front fender."
	elseif both and slot == LEFT then page.about = "Scrapyard ones change both sides." end
	if (shell and slot == LEFT) or (both and slot == RIGHT) then
		local dead = {}
		for _, x in SCRAP[slot] do dead[x] = true end
		page.dead = dead
	end
	return page
end

-- Engine in the back: what's sold as a Hood there is the rear lid, the piece the Trunk's Remove hides. That one can't take a bought hood off, and the
-- Hood's own Remove only took the Comet S2's material off (both seen in game by the user, 2026-12-30; the others from the parts' records).
local HOOD, TRUNK = 0x659DA09B, 0xB55E9119
local REAR_LID: { [string]: boolean } = { cheetah2 = true, comet7 = true, coquette4 = true, furia = true, infernus2 = true, italirsx = true, tempesta = true,
	thrax = true, vitello = true, zorrusso = true }
-- What an ordinary page of a panel says and leaves out on this model.
function Panels.on_model(slot: number, model: string?): (string?, { [number]: boolean }?)
	if not model or not REAR_LID[model] then return nil, nil end
	if slot == TRUNK then return "Removes the stock rear lid and spoiler.", nil end
	if slot == HOOD and model == "comet7" then return nil, { [Panels.ALSO[HOOD]] = true } end
	return nil, nil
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
		if m[5] and string.find(letters, string.lower(m[1]), 1, true) then for _, r in m[5] do table.insert(parts, r[2]) end end
		return odd_fenders(slot, model, { name = NAMES[m[1]][1], panel = NAMES[m[1]][2], parts = parts })
	end
	local o = OFF[slot]
	if not o then return nil end
	if takes and o.letter == "f" then letters = "f" end -- (a kit with fenders on it but none off)
	if fitted == 0 and (not string.find(letters, o.letter, 1, true) or slot == FRONT and not doors.front or slot == REAR and not doors.rear) then return nil end
	local own = if model then FENDERS[model] else nil
	if own and o.letter == "f" then
		local parts = table.clone(o.parts)
		for _, x in own[if slot == 0x15C4CA9B then 1 else 2] do table.insert(parts, x) end
		return odd_fenders(slot, model, { name = o.name, parts = parts })
	end
	return odd_fenders(slot, model, { name = if slot == FRONT and doors.rear then "Doors (Front)" else o.name, parts = table.clone(o.parts) })
end

-- The Trim page changes parts that have a page of their own now: say which. pages: the ones beside it.
function Panels.trim_note(slot: number, pages: { any }?): string?
	if slot ~= Panels.TRIM then return nil end
	local handles, badges = false, false
	for _, page in pages or {} do
		handles = handles or page.hash == Panels.HANDLES
		badges = badges or page.hash == Panels.BADGES
	end
	return if handles and badges then T("Also changes handles and badges.") elseif handles then T("Also changes the door handles.") elseif badges then T("Also changes the badges.") else nil
end

-- Whether this slot is one of ours at all.
function Panels.ours(slot: number): boolean return MATERIAL[slot] ~= nil or OFF[slot] ~= nil end

-- Puts Remove first on a page the vehicle's kit takes it for. kit: the slot's lists of parts ("<slot><part>...-<part>...").
function Panels.add_remove(slot: number, parts: { number }, kit: { string }?, model: string?)
	local x = Panels.ALSO[slot]
	local _, dead = Panels.on_model(slot, model)
	if not x or (dead and dead[x]) then return end
	local at = table.find(parts, x)
	local takes = at ~= nil
	for _, list in kit or {} do if string.find(list, string.format("%08X", x), 9, true) then takes = true end end
	if not takes then return end
	if at then table.remove(parts, at) end
	table.insert(parts, 1, x)
end

return Panels
