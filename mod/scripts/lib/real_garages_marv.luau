-- Real Garages VI: which of Marv's texts fits what you just did. No game calls here (tests/core_test.luau).
--
-- The words are in real_garages_marvtexts. The save holds, for each text still in his conversation, its id and what it was
-- about (a model's name, or a standout's preset hash, and a lot's id): never a vehicle's number, so a text still reads the
-- same once the vehicle is gone or rebuilt. It also remembers which texts he has sent (Core's `said`), so he doesn't
-- repeat himself until he has run out.

local Marv = {}

Marv.CHANCE = 0.25 -- how often an ordinary vehicle gets a text
Marv.KEEP = 8 -- texts kept in the save (and the conversation); older ones make room
Marv.SPENT = 75000 -- dollars at Rafi's on one car that make him write
Marv.PREVIEW = 100 -- the bubble's line, at most

-- What the picker knows about a vehicle.
export type Vehicle = { name: string, cat: string, kind: string, year: number?, standout: string?, damaged: boolean?,
	armed: boolean?, again: boolean? } -- again: another DriveShaft is on the books

-- What a text needs to be shown: a vehicle's name, year and fee, from what the save holds.
export type Subject = { car: string, model: string?, year: number?, fee: string? } -- model: a standout's plain name

local by_id: { [string]: { n: number, text: string } } = {}

-- the words (real_garages_marvtexts), given by the script or a test
function Marv.load(texts: { { string } })
	by_id = {}
	for n, t in texts do by_id[t[1]] = { n = n, text = t[2] } end
end

function Marv.is(id: string): boolean
	return by_id[id] ~= nil
end

function Marv.number(id: string): number
	return by_id[id].n
end

-- What ref (a model's name, or a standout's preset hash) stands for, and its model key. find: Versions.find.
function Marv.subject(ref: string, models: { [string]: { string } }, find: (ver: number) -> (string?, string?)): (Subject?, string?)
	local name: string?, standout: string? = ref, nil
	if string.match(ref, "^%x%x%x%x%x%x%x%x$") then name, standout = find(tonumber(ref, 16) :: number) end
	if not name then return nil, nil end
	for key, m in models do
		if string.lower(m[1]) == name then
			local plain = string.gsub(m[2], "%s*%(%d%d%d%d%)$", "")
			return { car = standout or plain, model = plain, year = tonumber(string.match(m[2], "%((%d%d%d%d)%)$") or "") }, key
		end
	end
	return nil, nil
end

-- Which placeholders a text has: only what it needs is saved.
function Marv.uses(id: string): (boolean, boolean)
	local t = by_id[id].text
	return string.find(t, "{car}", 1, true) ~= nil or string.find(t, "{year}", 1, true) ~= nil
		or string.find(t, "{fee}", 1, true) ~= nil, string.find(t, "{lot}", 1, true) ~= nil
end

local function set(list: { string }): { [string]: boolean }
	local out = {}
	for _, x in list do out[x] = true end
	return out
end

local TRUCKS = set({ "benson", "biff", "guardiantx2", "hauler", "mule", "packer", "phantom3", "rubble", "tiptruck", "towtruck" })
local MANY_BODIES = set({ "mule", "benson", "packer", "guardiantx2" }) -- "about fifty kinds"
local PANEL_VANS = set({ "boxville", "burrito", "rumpo", "speedo", "shifter", "youga2", "yougaxl" })
local BUSES = set({ "airbus", "bus2", "bus2_dmg", "bus2_frag", "coach", "rentalbus", "shuttle" })
local WORKED = set({ "benson", "burrito", "towtruck", "phantom3" }) -- a stated year, and a working life
local FARM = set({ "baletrailer", "graintrailer", "muckspreader", "sprayer", "spreader", "tractor2" })
local BICYCLES = set({ "bmx", "cruiser", "scorcher", "tribike" })
local CHAIRS = set({ "wheelchair", "mobilityscooter" }) -- filed with the motorcycles, but they aren't
local POLICE = set({ "polmav", "coastguard" })

-- texts for one model, over its category's
local MODEL: { [string]: { string } } = {
	taco = { "V5" }, ambulance = { "P3" }, ambulance2 = { "P3" }, firetruk2 = { "P4" }, riot = { "P5" },
	stockade = { "P6", "Y13" }, rhino = { "M1" }, apc = { "M2" }, patriot3 = { "M3" }, dump = { "E2" },
	tractor2 = { "E3", "Y14" }, airtug = { "E4" }, caddy = { "E5" }, caddy2 = { "E5" },
}

-- texts for one standout, by the game's own name for it
Marv.NAMED = {
	["樱桃波普箱货"] = "S1", ["执法者科奎特"] = "S2", ["英勇风暴"] = "S3",
	["窃取荣誉 300-H"] = "S4", ["毒枭骑士"] = "S5", ["跑路松鸡"] = "S6",
	["守墓人沃尔顿"] = "S7", ["牧师的混混"] = "S8", ["爱之拳尤迦"] = "S9",
	["爱之拳沙玛"] = "S10", ["第三只眼尤迦"] = "S11", ["迷幻酸尤迦"] = "S12",
	["虾仁特惠移位者"] = "S13", ["1776 幻影"] = "S14", ["不朽小轮车"] = "S15",
	["百万富翁小轮车"] = "S16", ["GILF 温莎"] = "S17", ["希恩博士的气垫船"] = "S18",
	["沼泽萨尔的高尔夫球车"] = "S19", ["劳尔的风暴"] = "S20", ["表哥卡洛的茜"] = "S21",
	["公主禧年"] = "S22", ["DIY 查沃斯"] = "S23", ["邪教徒夜刃"] = "S24",
	["特种行动轰鸣车"] = "S25", ["战术高尔夫球车"] = "S26", ["垃圾反叛者"] = "S27",
	["薄荷斯坦尼尔"] = "S28",
} :: { [string]: string }
-- these are about where it came from or what it cost to file: wrong for one Rafi built
local FOUND_ONLY = set({ "S3", "S8", "S10", "S13", "S15", "S20", "S26" })

local ANIMALS = { "大猫", "黑龙", "黑蛾", "黑寡妇", "蓝龙", "变色龙", "柴郡猫", "蜻蜓",
	"火烈鸟", "金圣甲虫", "蜂巢", "大黄蜂", "草蛉", "孔雀", "蜂后" }

local function starts(s: string, with: string): boolean
	return string.sub(s, 1, #with) == with
end

function Marv.is_driveshaft(standout: string?): boolean
	return standout ~= nil and (starts(standout, "传动轴") or starts(standout, "DriveShaft"))
end

type Pool = { ids: { string }, always: boolean }

local function era(year: number): { string }
	if year < 1950 then return { "Y1" }
	elseif year < 1960 then return { "Y2", "Y3" }
	elseif year < 1970 then return { "Y4", "Y5" }
	elseif year < 1980 then return { "Y6", "Y7" }
	elseif year < 1990 then return { "Y8", "Y9" }
	elseif year < 2000 then return { "Y10", "Y11" } end
	return { "Y15" }
end

-- The texts that fit a vehicle just registered, the most particular first. always: he writes whenever he has one left.
function Marv.pools(v: Vehicle): { Pool }
	local out: { Pool } = {}
	local function add(always: boolean, ids: { string }) table.insert(out, { ids = ids, always = always }) end
	if v.standout then
		local own = Marv.NAMED[v.standout]
		if own then add(true, { own }) end
		if v.again and Marv.is_driveshaft(v.standout) then add(true, { "G1" }) end
		if starts(v.standout, "啤酒") or starts(v.standout, "Beer ") then add(true, { "G2" }) end
		for _, a in ANIMALS do if starts(v.standout, a) then add(true, { "G3" }) end end
		add(true, { "G4", "G5", "G6" })
		return out
	end
	if v.armed then add(true, { "M4" }); return out end
	if MODEL[v.name] then add(true, MODEL[v.name]) end
	if v.damaged then add(true, { "F5" }) end
	if CHAIRS[v.name] then add(false, { "O1", "O3" }); return out end
	local flies = v.kind == "heli" or v.kind == "plane"
	if v.cat == "Emergency & Military" then
		if POLICE[v.name] then add(true, { "P1", "P2" })
		elseif not MODEL[v.name] then add(true, { "M4" }) end
	end
	if flies then
		add(true, { if v.kind == "heli" then "A2" else "A1", "A3" })
		return out
	elseif v.kind == "water" then
		add(true, { "W1", "W2", "W3" })
		return out
	end
	if v.year then
		if WORKED[v.name] then add(true, { "Y12" }) end
		-- "a car from {year}" isn't said of a truck
		if not TRUCKS[v.name] and not FARM[v.name] and v.name ~= "stockade" then add(false, era(v.year)) end
	end
	if v.cat == "Vans & Buses" then
		if BUSES[v.name] then add(true, { "V4" })
		elseif PANEL_VANS[v.name] then add(true, { "V1", "V2", "V3", "V6" })
		elseif v.name ~= "taco" then add(true, { "V1", "V2" }) end
	elseif v.cat == "Industrial & Utility" then
		if MANY_BODIES[v.name] then add(true, { "T1", "T2", "T3", "T4", "T5", "T6", "T7" })
		elseif TRUCKS[v.name] then add(true, { "T1", "T2", "T3", "T4", "T5", "T7" })
		elseif FARM[v.name] then add(true, { "E3" })
		elseif not MODEL[v.name] and v.name ~= "golfcarthotrod" then add(true, { "E1" }) end
	elseif v.cat == "Motorcycles & Bicycles" then
		if BICYCLES[v.name] then add(true, { "B3" }) else add(false, { "B1", "B2" }) end
	elseif v.cat == "Super" then
		add(false, { "F1", "F2" })
	elseif v.cat == "Sports Classics" then
		add(false, { "F3", "F4" })
	elseif v.cat ~= "Emergency & Military" then
		add(false, if v.damaged then { "O1", "O3", "O4", "O5", "O6" } else { "O1", "O2", "O3", "O4", "O5", "O6" })
	end
	return out
end

-- what: "reg" (registered), "preset" (Rafi made it into another version), "tracker", "factory" (put back, with money back),
-- "wreck" (brought back), "spent", "armor", "cancel". said: the texts he has sent, by number; shown: the ids still in the
-- conversation; rnd: 0 to 1. The id of the text, or nil when he has nothing to say.
local ONCE: { [string]: string } = { tracker = "R1", factory = "R4", wreck = "R5", spent = "R6", armor = "R7", cancel = "C6" }

function Marv.pick(what: string, v: Vehicle?, said: { [number]: boolean }, shown: { [string]: boolean }, rnd: () -> number): string?
	local function fresh(ids: { string }): { string }
		local out = {}
		for _, id in ids do if not said[by_id[id].n] then table.insert(out, id) end end
		return out
	end
	local function one(ids: { string }): string
		return ids[math.min(#ids, math.floor(rnd() * #ids) + 1)]
	end
	if ONCE[what] then return fresh({ ONCE[what] })[1] end
	if not v then return nil end
	if what == "preset" then
		if not v.standout then return fresh({ "R2" })[1] end
		if #fresh({ "R3" }) > 0 then return "R3" end
		local own = Marv.NAMED[v.standout]
		return if own and not FOUND_ONLY[own] then fresh({ own })[1] else nil
	end
	if what ~= "reg" then return nil end
	local pools = Marv.pools(v)
	local rest: { string } = {}
	for _, p in pools do
		local f = fresh(p.ids)
		-- the first of its sort always gets one
		if #f > 0 and (p.always or #f == #p.ids) then return one(f) end
		if #rest == 0 then rest = f end
	end
	if #pools == 0 or rnd() >= Marv.CHANCE then return nil end
	if #rest > 0 then return one(rest) end
	-- he has sent them all: one again, but not one you can still see
	local again = {}
	for _, id in pools[#pools].ids do if not shown[id] then table.insert(again, id) end end
	return if #again > 0 then one(again) else nil
end

-- The company's milestones, each once: { id, delay in seconds, lot }. emergency: is a model police, fire or military.
function Marv.due(s: any, lots: { any }, kind: (model: string) -> string, emergency: (model: string) -> boolean): { any }
	local out = {}
	local function add(id: string, delay: number, lot: string?)
		if not s.said[by_id[id].n] then table.insert(out, { id = id, delay = delay, lot = lot }) end
	end
	if #s.cars >= 10 then add("C1", 90) end
	local total = 0
	for _, n in s.paid do total += n end
	if total >= 1000000 then add("C2", 150) end
	local land, sea, air = false, false, false
	local marked: { [string]: number } = {}
	for _, c in s.cars do
		local k = kind(c.model)
		if k == "water" then sea = true elseif k == "heli" or k == "plane" then air = true else land = true end
		if emergency(c.model) then marked[c.lot] = (marked[c.lot] or 0) + 1 end
	end
	if land and sea and air then add("C3", 240) end
	local all = #lots > 0
	for _, l in lots do if not s.lots[l.id] then all = false end end
	if all then add("C4", 300) end
	for _, l in lots do
		if (marked[l.id] or 0) >= 2 then add("C5", 200, l.id); break end
	end
	return out
end

-- The bubble's line: the whole text if it fits, else as many whole words/UTF-8 characters as do and "...", so it's clear there's more to read
-- (the user, 2026-12-22: cut after a sentence it looked like the whole message).
local function utf8_safe_cut(s: string, limit: number): number
	if limit >= #s then return #s end
	local at = limit
	-- never split a multi-byte UTF-8 character (continuation bytes are 0x80..0xBF)
	while at > 0 do
		local b = string.byte(s, at + 1)
		if not b or b < 0x80 or b >= 0xC0 then break end
		at -= 1
	end
	return at
end

function Marv.preview(text: string): string
	if #text <= Marv.PREVIEW then return text end
	local limit = Marv.PREVIEW - 3
	local at = utf8_safe_cut(text, limit)
	-- only snap back to a space when cutting inside an ASCII word (avoid jumping back to the space after {car})
	local next_b = string.byte(text, at + 1)
	if next_b and next_b < 0x80 and next_b ~= 0x20 then
		for i = at, math.max(1, at - 24), -1 do
			if string.sub(text, i + 1, i + 1) == " " then at = i; break end
		end
	end
	at = utf8_safe_cut(text, at)
	local s = string.gsub(string.sub(text, 1, at), "[%.,;:]+$", "")
	s = string.gsub(s, "，$", "")
	s = string.gsub(s, "。$", "")
	s = string.gsub(s, "；$", "")
	s = string.gsub(s, "：$", "")
	return s .. "..."
end

-- A text with its names filled in. nil when what it's about isn't known any more.
function Marv.text(id: string, about: Subject?, lot: string?): string?
	local t = by_id[id] and by_id[id].text
	if not t then return nil end
	local needs_car, needs_lot = Marv.uses(id)
	if (needs_car and not about) or (needs_lot and not lot) then return nil end
	if about then
		local a = about :: Subject
		if string.find(t, "{year}", 1, true) and not a.year then return nil end
		-- "a {car}" before a vowel
		if string.find(a.car, "^[AEIO]") then t = string.gsub(t, "%f[%a]([Aa]) {car}", "%1n {car}") end
		t = string.gsub(t, "{car}", function() return a.car end)
		t = string.gsub(t, "{model}", function() return a.model or a.car end)
		t = string.gsub(t, "{year}", function() return tostring(a.year) end)
		t = string.gsub(t, "{fee}", function() return a.fee or "手续费" end)
	end
	return (string.gsub(t, "{lot}", function() return lot or "" end))
end

return Marv
