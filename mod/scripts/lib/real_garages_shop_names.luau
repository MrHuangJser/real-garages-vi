-- Real Garages VI: what Rafi calls a part.

local G = require("real_garages_game")
local Now = require("real_garages_shop_now")
local Order = require("real_garages_order")
local Lang = require("real_garages_lang")
local T = Lang.t
Order.load(require("real_garages_sizes"))
local TWINS: { [number]: number } = require("real_garages_twins") -- a rear rim has the name of the same rim on the Rims page

local Names = {}

-- Names -----------------------------------------------------------------------------------------------------------
-- One long "HHHHHHHH Name" text: looked up a part at a time with string.find (a single C call), never split up
-- (23,000 lines in Luau would cost more steps than VISE allows a frame).
-- the names, in four files by the hash's top two bits (VISE refuses a module over 256 KiB), each loaded when needed
local NAMES: { [number]: string } = {}
local name_cache: { [number]: string } = {}

Names.SLOT_INFO = {} :: { [number]: { group: string, name: string } }
for _, s in G.SLOTS do Names.SLOT_INFO[s[1]] = { group = s[2], name = s[3] } end

-- Kerosene's "Engine Tune" changes nothing about the engine: all of it is grip and suspension (2026-12-25)
Names.SETUP_SLOT = 0xFB1F80FF
if Names.SLOT_INFO[Names.SETUP_SLOT] then Names.SLOT_INFO[Names.SETUP_SLOT].name = "Handling Setup" end

-- "Suspension" and the two Ride Height pages do the same thing to the same field, all four wheels or one end (2026-12-26): side by side,
-- under one name. The user, on a Jugular: the charm hangs on the front bumper, Towing is at the back.
Names.SLOT_INFO[0xE6DE018F] = { group = "Wheels & Tires", name = "Ride Height" }
Names.TOWING_SLOT = 0x8D608FF1
Names.SLOT_INFO[0x40665BB5] = { group = "Performance", name = "Tire Grip" } -- (what the tires hold on, and nothing to see: user, 2026-12-30)
-- Performance is for parts that change stats (user, 2026-12-26): two steering racks do, and nobody knows what the one Weight left does
-- (Kerosene's "Race Prep" and "Pro Builds" by the words of the game's own shops: user, 2026-12-30)
Names.SLOT_INFO[0x8A4A3454] = { group = "Performance", name = "Wheel Kits" }
Names.SLOT_INFO[0x46E7A30F] = { group = "Performance", name = "Full Kits" }
Names.SLOT_INFO[0x4C41A65E] = { group = "Performance", name = "Steering Rack" }
Names.SLOT_INFO[0x9C0E774C] = { group = "Body", name = "Weight" }
-- A window tint set is three tints: windscreen, front and rear windows ("Front 10% Back 40%"). These three pages are the tints
-- themselves, the four after them only say which of the three a piece of glass takes (files, 2026-12-30).
Names.SLOT_INFO[0xA008B82C] = { group = "Windows & Interior", name = "Windscreen Tint" }
Names.SLOT_INFO[0x8ECA95B0] = { group = "Windows & Interior", name = "Window Tint (Front)" }
Names.SLOT_INFO[0xA6C3459D] = { group = "Windows & Interior", name = "Window Tint (Rear)" }
Names.SLOT_INFO[0x1466F110] = { group = "Windows & Interior", name = "Windscreen Glass" }
Names.SLOT_INFO[0x75139CD6] = { group = "Windows & Interior", name = "Window Glass (Front)" }
Names.SLOT_INFO[0x312AAB15] = { group = "Windows & Interior", name = "Window Glass (Rear)" }
Names.SLOT_INFO[0x40C38113] = { group = "Windows & Interior", name = "Rear Windscreen Glass" }
if Names.SLOT_INFO[0xA657751C] then Names.SLOT_INFO[0xA657751C].name = "Chassis Color" end -- paint for a dozen pieces underneath
if Names.SLOT_INFO[0xE03DFE17] then Names.SLOT_INFO[0xE03DFE17].name = "Spring & Shock Color" end -- four paint pieces, nothing else

-- What a page is for, under the list of pages, where the name doesn't say it or the car doesn't show it (user, 2026-12-26). Beside the
-- chart letters are counted: none longer than ABOUT_MOST.
Names.ABOUT = {} :: { [number]: string }
Names.ABOUT_MOST = "Override: the tires' shape. Only looks."
for line, slots in {
	["Lower 2.0 in or more: air suspension."] = { 0xE6DE018F }, ["Front only. Adds to Ride Height."] = { 0x5DABD1FE }, ["Rear only. Adds to Ride Height."] = { 0xD2BA6A19 },
	["The whole wheel, tire included."] = { 0x70CC453C }, ["How much is rim, the rest is tire."] = { 0x39D5E253 },
	["How wide the wheels are."] = { 0xAFF34718 }, ["How far out the wheels sit."] = { 0x2709D15C, 0x8B99C9BC }, ["Where the rim sits in the tire."] = { 0x6132676B },
	-- (in the files the rim's size and offset of one end replace the ones for all four, the others go on top of them)
	["Front only. Overrides Rim Size."] = { 0xC603838C }, ["Rear only. Overrides Rim Size."] = { 0x8CBB1281 },
	["Front only. Overrides Rim Offset."] = { 0x53C722E4 }, ["Rear only. Overrides Rim Offset."] = { 0x3DB98196 },
	["Front only. Adds to Wheel Size."] = { 0x011A656D }, ["Rear only. Adds to Wheel Size."] = { 0xF58F0E57 },
	["Front only. Adds to Wheel Width."] = { 0x5B3D6626 }, ["Rear only. Adds to Wheel Width."] = { 0x3E67C803 },
	["Front only. Adds to Track Width."] = { 0x45331854 }, ["Rear only. Adds to Track Width."] = { 0x7C20A488 },
	["Front only. Adds to Wheel Spacing."] = { 0xE2CC7268 }, ["Rear only. Adds to Wheel Spacing."] = { 0x79259AC6 },
	["Rear override. Stock: same as front."] = { 0xCD3C05E8, 0x113E14BB }, ["Only on some rims, like Forgbilt or TORQ."] = { 0xF898A14E, 0x5461695B },
	["Removes your wheels! Not recommended."] = { 0x975AC445 }, ["Colors the tires' sides."] = { 0x5247AAE2 },
	["How far the wheels lean."] = { 0x22102152 },
	["Front only. Adds to Camber."] = { 0xF75A745A }, ["Rear only. Adds to Camber."] = { 0x96C92330 }, -- (they stack: the user, in game)
	["Overrides grip from tires or kits."] = { 0x40665BB5 }, ["Override: the tires' tread. Only looks."] = { 0x892F1B11 }, ["Override: the tires' sides. Only looks."] = { 0x17937B6A },
	[Names.ABOUT_MOST] = { 0x85BE39BE }, ["Changes grip: on the road or off it."] = { Names.SETUP_SLOT },
	["More power."] = { 0x1324C9DA, 0xDA2AA669, 0xBA5DEDEE }, ["More power. The same at every stage."] = { 0x845694EE }, ["More power. Most exhausts bring one."] = { 0x3850B474 },
	["Replaces tires, handling, ride height."] = { 0x8A4A3454 }, ["Replaces paint, rims and interior."] = { 0x46E7A30F }, ["Exhausts bring their own level."] = { 0x08D0C216 }, ["Most exhausts bring level 2."] = { 0x7F8A045B },
	["Faster gear changes."] = { 0x03BC4FB4 },
	-- no brake part has a number for braking, and the game's own figure stays the same (research/mod-parts.md, "Brakes")
	["Only looks: braking stays the same."] = { 0x814A6407, 0xEE557CC2, 0xE2F7859B, 0xC98DBEA6, 0x98B9B49A, 0x7280F71F },
	["Which of the three tints it takes."] = { 0x1466F110, 0x75139CD6, 0x312AAB15, 0x40C38113 },
	["How far the wheels steer."] = { 0x4C41A65E },
	["Only shows on seats made for it."] = { 0x1ACE9851, 0xB93C5532, 0xD3EB6F9D, 0xE176C1C8, 0xCCFD18D5 },
	["How much less damage the body takes."] = { 0x76694229 }, ["The frame and suspension underneath."] = { 0xA657751C },
	["Always both sides: a limit of the game."] = { 0x6DE8311A, 0xE68E11F7 }, -- (fender and door materials: no part of the game does one side)
	-- (only on the vehicles _shop_panels names)
	["The left one goes with the Body Shell."] = {}, ["Also changes the left front fender."] = {}, ["Scrapyard ones change both sides."] = {}, ["Removes the stock rear lid and spoiler."] = {},
	["Lowers an engine figure by 10%."] = { 0x613DC7F2 }, ["What it changes isn't known."] = { 0x9C0E774C, 0xA4AD2ACA, 0xAC58BF7E },
} do
	for _, slot in slots do Names.ABOUT[slot] = line end
end

Names.preset_label = {} :: { [number]: string } -- unnamed preset parts: "Preset Look N", set as the slot is built

-- The setups a car takes, by kind and from mild to strong, numbered as this car has them ("Road Setup 2").
local SETUPS: { { any } } = require("real_garages_setups")
function Names.sort_setups(parts: { number }): { number }
	local out = {}
	for _, kind in SETUPS do
		local n = 0
		for _, x in kind[2] do
			if table.find(parts, x) then
				n += 1
				Names.preset_label[x] = kind[1] .. " " .. n
				table.insert(out, x)
			end
		end
	end
	for _, x in parts do if not table.find(out, x) then table.insert(out, x) end end
	return out
end

-- No name anywhere: shown by its number.
function Names.nameless(h: number): boolean
	return string.sub(Names.part_name(h), 1, 5) == "Part "
end

-- the line under a ride height, stock too: no longer than "10 at a time", which it replaces: the page has no letters left beside the chart
-- on_car: every part on it, for the rear one that brings air bags on its own
function Names.air_line(slot: number, item: number, on_car: { [number]: boolean }?): string?
	if slot == 0x5DABD1FE or slot == 0xD2BA6A19 then return T("Air bags: use Ride Height.") end -- (one end doesn't always bring them: user)
	if slot ~= 0xE6DE018F then return nil end
	if Order.has_air(item) then return T("Comes with air suspension.") end
	for x in on_car or {} do
		if Order.has_air(x) and G.slot_of_part(x) == 0xD2BA6A19 then return T("Air bags from the rear.") end
	end
	return T("Static suspension.")
end

function Names.part_name(h: number): string
	local size = Order.size_name(h) -- before our own labels: Slots.fill numbers every part without a name ("Ride Height 7")
	if size then return size end
	if Names.preset_label[h] then return Names.preset_label[h] end
	if TWINS[h] then h = TWINS[h] end
	local hit = name_cache[h]
	if hit then return hit end
	local part = h // 1073741824
	local text = NAMES[part]
	if text == nil then
		local ok, got = pcall(require, "real_garages_partnames_" .. part)
		text = if ok and type(got) == "string" then "\n" .. got else "\n"
		NAMES[part] = text
		if not (ok and type(got) == "string") then Now.say("part names " .. part .. " didn't load: " .. tostring(got)) end
	end
	local key = string.format("\n%08X ", h)
	local at = string.find(text, key, 1, true)
	local name
	if at then
		local stop = string.find(text, "\n", at + 1, true)
		name = string.sub(text, at + #key, (stop or 0) - 1)
	else
		name = string.format("Part %08X", h)
	end
	name_cache[h] = name
	return name
end

-- A part's name as the player reads it. Never for telling parts apart: that's part_name, which is always the English one.
-- In another language it's ours if the list has it, else English (the game's own words can't be had: research/languages.md).
function Names.show(h: number): string
	local english = Names.part_name(h)
	local name, found = Lang.name(english)
	if found then return name end
	local color = string.match(english, "^(.+)'s Shift$")
	if color then return T("{color}'s Shift", { color = Lang.name(color) }) end
	return english
end

-- The longest of the lines under the list of pages, in the player's language
local about_code, about_most = "", ""
function Names.about_most(): string
	if about_code == Lang.code then return about_most end
	about_code, about_most = Lang.code, T(Names.ABOUT_MOST)
	for _, line in Names.ABOUT do if Lang.letters(T(line)) > Lang.letters(about_most) then about_most = T(line) end end
	return about_most
end

-- What a part adds to the engine ("+20", "+10%"), or nil: nothing in the game's files says it does.
local FX: { [string]: string } = require("real_garages_partfx")
local gains: { [number]: string | false } = {} -- asked every frame, so each part is looked up once
function Names.engine_gain(h: number): string?
	local known = gains[h]
	if known == nil then
		known = false
		local key = string.format("%08X", h)
		for gain, parts in FX do
			if string.find(parts, key, 1, true) then known = gain; break end
		end
		gains[h] = known
	end
	return known or nil
end

-- the line under a slot's parts: what the one you're on adds, and what the car has now
local function has_gains(slot: any): boolean
	if slot.gains == nil then
		slot.gains = false
		for _, p in slot.parts do if Names.engine_gain(p) then slot.gains = true; break end end
	end
	return slot.gains
end

-- a page for looks whose parts change stats too: it stays where the game has it and says so (user, 2026-12-26). The same line on every
-- row, or the number of rows would change with it.
function Names.also_line(slot: any): string?
	if slot.hash == 0x8CB81681 then return T("Most affect handling.") end -- Spoiler: 387 of 395
	if slot.hash == 0xF6A0EA1C then return T("Some affect handling.") end -- Aero: 3 of 7
	if slot.hash == 0x80116E55 and has_gains(slot) then return T("Some add power.") end -- Exhaust: 8 of 547
	return nil
end

function Names.gain_line(slot: any, item: number): string?
	if not has_gains(slot) then return nil end
	local now = if slot.original == 0 then "+0" else (Names.engine_gain(slot.original) or "+0")
	local this = if item == 0 then "+0" else (Names.engine_gain(item) or "+0")
	return if item == slot.original then T("Engine {n}, fitted now.", { n = this }) else T("Engine {n}. Fitted now: {now}.", { n = this, now = now })
end

-- Names from the game (research, dev installs only): X on a part asks the game for its words two ways, its
-- own hash as a text label (VISE::_GET_TEXT_LABEL) and every value _ITEMDATABASE_FILLOUT_UI_DATA writes for it.
local function game_text(label: number): string?
	local out = buffer.create(256)
	local ok, n = pcall(G.N, "VISE::_GET_TEXT_LABEL", "u32,buf,i32->i32", label, out, 256)
	if ok and type(n) == "number" and n > 0 then return buffer.readstring(out, 0, n) end
	return nil
end

function Names.probe_name(item: number)
	local own = game_text(item)
	Now.say(string.format("name probe %08X (%s): own hash as label -> %s", item, Names.part_name(item), tostring(own)))
	local ui = buffer.create(4096)
	local ok, err = pcall(G.N, "ITEMDATABASE::_ITEMDATABASE_FILLOUT_UI_DATA", "u32,buf,i32->", item, ui, 0)
	if not ok then Now.say("  ui data failed: " .. tostring(err)); return end
	local hex, hits, last = {}, {}, 0
	for o = 0, 4092, 4 do
		local v = buffer.readu32(ui, o)
		if v ~= 0 then
			last = o
			local words = game_text(v)
			if words then table.insert(hits, string.format("+%X %08X \"%s\"", o, v, words)) end
		end
	end
	for o = 0, math.min(last, 124), 4 do table.insert(hex, string.format("%08X", buffer.readu32(ui, o))) end
	Now.say(string.format("  ui data: last non-zero at +%X; first cells %s", last, table.concat(hex, " ")))
	Now.say("  words: " .. (if #hits > 0 then table.concat(hits, "; ") else "none"))
	-- the cells at +8 and +0x10 hold addresses (2026-12-19): what's there
	for _, o in { 8, 16 } do
		local at = buffer.readu32(ui, o) + buffer.readu32(ui, o + 4) * 4294967296
		if at ~= 0 then
			local mem = vise.memory.read(at, 64)
			if not mem then
				Now.say(string.format("  +%X -> %X: unreadable", o, at))
			else
				local cells, txt, found = {}, {}, {}
				for i = 0, 60, 4 do
					local v = buffer.readu32(mem, i)
					table.insert(cells, string.format("%08X", v))
					local w = if v ~= 0 then game_text(v) else nil
					if w then table.insert(found, string.format("+%X \"%s\"", i, w)) end
				end
				for i = 0, 63 do
					local c = buffer.readu8(mem, i)
					table.insert(txt, if c >= 32 and c < 127 then string.char(c) else ".")
				end
				Now.say(string.format("  +%X -> %X: %s", o, at, table.concat(cells, " ")))
				Now.say(string.format("    text %s; labels %s", table.concat(txt), if #found > 0 then table.concat(found, "; ") else "none"))
				-- a text object (2026-12-19): +0x10 length, +0x20 the characters' address
				local len = buffer.readu32(mem, 0x10)
				local sat = buffer.readu32(mem, 0x20) + buffer.readu32(mem, 0x24) * 4294967296
				local sm = if sat > 65536 and len > 0 and len < 512 then vise.memory.read(sat, len * 2) else nil
				if sm then
					local a, w = {}, {}
					for i = 0, len - 1 do
						local c = buffer.readu8(sm, i)
						table.insert(a, if c >= 32 and c < 127 then string.char(c) else ".")
					end
					for i = 0, len * 2 - 2, 2 do
						local c = buffer.readu16(sm, i)
						table.insert(w, if c >= 32 and c < 127 then string.char(c) else ".")
					end
					Now.say(string.format("    characters at %X (%d): \"%s\" / utf16 \"%s\"", sat, len, table.concat(a), table.concat(w)))
				end
				-- and one more hop: the first cell as an address
				local at2 = buffer.readu32(mem, 0) + buffer.readu32(mem, 4) * 4294967296
				local m2 = if at2 > 65536 then vise.memory.read(at2, 64) else nil
				if m2 then
					local t2 = {}
					for i = 0, 63 do
						local c = buffer.readu8(m2, i)
						table.insert(t2, if c >= 32 and c < 127 then string.char(c) else ".")
					end
					Now.say(string.format("    first cell -> %X: text %s", at2, table.concat(t2)))
				end
			end
		end
	end
end

return Names
