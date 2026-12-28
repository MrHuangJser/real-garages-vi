-- Real Garages VI boat lab (dev only, never shipped): what lies on a boat, and what each of its loads puts there.
--   Ctrl + F6: a note of the boat you're in or stand beside: its parts, prop sets and every object on it ([boat] in vise.log).
--     For two minutes after it, says when one of those objects is taken, and whenever your scuba state changes.
--   Shift + F6, in a boat that stands still: puts on each load the model takes, one after the other, notes what
--     it brings and takes it off again; what the boat had comes back at the end. The same key stops it.
--   F6 (or LB + L3): puts the scuba gear on the boat you're in and leaves it on, or takes it off again.
--   F8 (or LB + R3): removes the nearest empty vehicle within 40 m that isn't the street's or the one you're in, the plugin's way.
-- A load is a part that makes objects of its own (docs/research/mod-parts.md, "Loose cargo", and boat-gear.md).
local G = require("real_garages_game")
local MODELS = require("real_garages_models")
local N = G.N
local SHOW_S, ON_S, OFF_S, WATCH_S = 5.0, 3.0, 1.5, 120.0
local CLEAR_S = 8.0 -- how long a load's things may take to go before the next is tried
-- A part that brings gear you can use, one for each boat that has any (docs/research/boat-gear.md)
local GEAR: { [string]: number } = {
	bombora = 0x16D76531,
	calder = 0xEE44D1E3,
	clarion = 0x2E12E63E,
	dibnah = 0x5D07DE0C,
	dinghy = 0x2249F1DB,
	hemming = 0x6ED42DF3,
	lurepredator = 0xF6FC814A,
	marquis = 0x8D77E025,
	nepa = 0x125B2DAB,
	rhode = 0x7B9F883B,
	seaenchantress = 0xE226E309,
	shasa = 0x998FBFE4,
	skivvy = 0xBD1A39B0,
	speeder700gt = 0x92E9EF26,
	squalo = 0x663A971A,
	tao = 0xD5FB47D8,
	torlan = 0xDA58C4A8,
	yakuruna = 0x4B907B2D,
	fortune = 0x4C62F0A8,
}
local OBJECTS = 3 -- _GET_ENTITIES_NEAR_POINT's type
local SCUBA_FLAG = 206 -- said to be the ped's "is scuba"

-- The slots whose parts put objects on a boat: exterior props, interior accessories, utility rack, cargo, loose cargo
local PROP_SLOTS = { [0x232D2B5F] = true, [0xD628C6AD] = true, [0x707A6C65] = true, [0xD450D996] = true, [G.CARGO_SLOT] = true }
-- Every part a boat takes in them (docs/research/part-lookup.md)
local LOADS: { [string]: string } = {
	airgator = "1F259DEB 2573AD23 332A306C 582DFE3A 9DBEB9FE DF4EC44E F5CB2A72 25097266 4EEC4449 58959BC6 6155C6AE 98FA26C3 031E6D4D 0DC85D01 52EE659C 6522FDB8 13072F83 2C5D8D24 5519BA97 7CCA560A 859E21AD EBCD827A",
	blade500 = "DC6F22DC 1A30E956 25A30303 56F2AD85 6E803C8A 7B067EA5 7E9140BF F54F22DF FBAD4C3D",
	bombora = "2C532AA3 16D76531 4CD84F6F 54A7FD57 561761ED 849AFBB0 AA315CFF ACB08F1E C2B7C9B4 C4BCEC70 EB10BD49 FC2F636E",
	calder = "3970AD1B 4C86D8D5 8BF46C7B C2EC58A7 EB7DC93A EE44D1E3 F4ED962B",
	clarion = "196B7994 2ACD2DD6 2E12E63E 60DEAED6 79FA8D3D 7A63F382 9FB32152 AA0A0F8C C671870E D82EA2B2",
	cretacean = "12A2DA42 1A17A8EE 980A5849 D2F2E7C2 EAD3DBDD",
	dibnah = "C330B119 F1248A21 0978F645 14C012BD 2F97BE27 39D2B51C 553F6388 5D07DE0C A31FD662",
	dinghy = "384E9594 B7F08540 2249F1DB 5DB5E384 6D8367EC 8D6CEDC5 9CD8CA96 AA1AE51A B0B60F08 C932234C CADC0A9B EC79E636 FBC01BE6",
	flatdeck = "2A5F2B67 46F06272 67D5AEA3 7E5ACE38 D669C1B5 FD54B6F2 41B2F6F3 025697E0 3FDD2B08 658A1A83 704ED493 DA7D31D2",
	fortune = "15454240 2C0B6FCC 765E044C BE1B13C5 D3DD3F49",
	hemming = "505C00D0 728F9FC7 07AE7C46 0A527D3C 0FB5BC20 1267881D 1CC22348 6ED42DF3 7314CFEC 7D41E446 97F54214 EF97CB23 F5C7D1EC",
	lurepredator = "65AE4742 809B43C7 ABE51A6A 2AEB549C 8283188D CBF8BA5E 00D40EFA 297ECFFD 4744374D 4ACD2B80 6D08E7FC D3377816 F2A5E90A F6FC814A F971F8C6",
	marquis = "0636B02A 220BD41E 2B02E4E9 3F96B46F 481DD226 57364D1F 8D77E025 B73B0551",
	nepa = "125B2DAB 2A538C69 322EAEB1 4E3D7210 52598C9D 5DBD8395 651C9FEA 6E27B200 9B25D736 C068D685 FD0D24B9",
	pontoon = "287ECC06 310AF78F 5FFA65AF 6416E666 706E7B2E 9716E839 9761A915 C4CE0525 CCE60FBC FEC382EE 1B938198 42716179 42A6EBF0 91B0DB1D 91FCA153 A8AB77CC",
	rhode = "33E8CB06 D6CC90CF 114B50FE 53E2C449 9BF23B47 04F7563E 22E8E9E4 2386ACD9 3E82942A 7B9F883B 865F79FB AC3871B6 B68D57AE CA1C075C DD4C5CDF",
	seacab = "3BFE5A82 3FBE205C 4452FB38 A6C8EB31 C02C645D",
	seaenchantress = "C0213A93 0389CF41 1591F351 4362B892 6015EA91 63F8EFB4 686134D9 6D77BB11 A586BC0E CAC44CC5 D5ED495C E226E309",
	shasa = "12056F6B 085AA064 4E9D592C 90A0DF1A 998FBFE4 9EEF7BB7 A2B70BDB CD9461AC F90C6629",
	skivvy = "7DB6D456 B6884600 1FEAC39D 025F2737 403C925B 486FC144 729B93F0 A623DEC0 BD1A39B0 CE8634EC ECCD8A35 F2077307 FAC1AC07 FB387D19 FF0A2EAE",
	speeder700gt = "09A9A2A0 439FA411 80A71AE8 84AF7903 92E9EF26 D090AFB2 E50F4289 F18FB14F",
	squalo = "173B4716 1EE93AAA 27C16F4A 5C060183 663A971A 7EFDFCBE AFEAB9F3 CD976498 CE37B9AC DE4D0B83",
	tao = "1877790D 1A1096A4 49D4697B 6B291212 AA341C88 C9E5735C D5FB47D8",
	torlan = "9922AE70 AD132782 0201709C 151A7914 2B9BDBB1 306783F4 40B025C1 662DF0C3 69CCBE2A 8DA90540 DA58C4A8 F8F8766B",
	yakuruna = "CB1340A5 2D626C35 4B907B2D 5093CB0E 51BCFC90 59657F05 7B5658F4 E06BA8E3 F06090C5",
}
local KNOWN: { [string]: string } = {} -- by model
for _, name in {
	"prop_am_lifevest_01a",
	"prop_am_wetsuit_fin_01b",
	"prop_am_equipment_diving_01a",
	"prop_am_fin_diving_02a",
	"prop_am_fin_diving_01a",
	"prop_am_leaflet_diving_01a",
	"prop_am_wetsuit_fin_01a",
	"prop_am_tank_scuba_01b",
	"prop_am_champagne_bleuterd_cooler_02a",
	"prop_am_champagne_bleuterd_cooler_01a",
	"prop_am_champagne_bleuterd_cooler_04a",
	"prop_am_champagne_cooler_01a",
	"prop_am_con_bag_player_fish_cooler_01a",
	"prop_am_ice_cooler_01a",
	"prop_am_tank_scuba_01a",
	"prop_am_book_diving_row_01a",
	"prop_am_watercooler_01a",
	"prop_am_watercooler_bottle_01a",
	"prop_am_clutter_diving_02a",
	"prop_am_vape_02a",
	"prop_am_vape_02b",
	"prop_am_tobacco_dripvape_01a",
	"prop_am_tobacco_dripvape_02a",
	"prop_am_tobacco_vapeamin_02a",
	"prop_am_vape_01b",
} do KNOWN[vise.mm3_64(name)] = name end

local text, left = "", 0.0
local queue: { string } = {}
local function tell(s: string) text, left = s, SHOW_S end
local function say(s: string) table.insert(queue, "[boat] " .. s) end

local function model_of(h: string): string
	local ok, m = pcall(G.model, h)
	return if ok and type(m) == "string" then m else "0x0"
end
local function name_of(m: string): string return string.sub(m, 3) .. (if KNOWN[m] then " " .. KNOWN[m] else "") end

local function from_set(fill: (set: number) -> ()): { string }
	local list: { string } = {}
	local set = N("ITEMSETS::CREATE_ITEMSET", "b->i32", true)
	if N("ITEMSETS::IS_ITEMSET_VALID", "i32->b", set) ~= true then return list end
	local ok, err = pcall(fill, set)
	if ok then
		for i = 0, N("ITEMSETS::GET_ITEMSET_SIZE", "i32->i32", set) - 1 do
			local item = N("ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET", "i32,i32->i32", i, set)
			local h = if item ~= 0 then N("MISC::_GET_OBJECT_FROM_INDEXED_ITEM", "i32->h", item) else nil
			if G.exists(h) then table.insert(list, h) end
		end
	else
		say("a search failed: " .. tostring(err))
	end
	N("ITEMSETS::DESTROY_ITEMSET", "i32->", set)
	return list
end

-- Every object on or right beside a boat, with where it is on it (right, ahead, up).
type Thing = { h: string, model: string, at: string }
local function things_on(boat: string): { Thing }
	local x, y, z = G.pos(boat)
	local l, w = G.dims(G.model(boat))
	local half_w, half_l = (w or 4) / 2 + 1, (l or 12) / 2 + 1
	local list: { Thing } = {}
	for _, h in from_set(function(set) N("ENTITY::_GET_ENTITIES_NEAR_POINT", "v3,f32,i32,i32->i32", x, y, z, math.max(half_w, half_l) + 1, set, OBJECTS) end) do
		local ox, oy, oz = G.pos(h)
		local a = math.rad(G.heading(boat))
		local dx, dy = ox - x, oy - y
		local right, ahead = dx * math.cos(a) + dy * math.sin(a), -dx * math.sin(a) + dy * math.cos(a)
		if math.abs(right) <= half_w and math.abs(ahead) <= half_l then
			table.insert(list, { h = h, model = model_of(h), at = string.format("%.1f/%.1f/%.1f", right, ahead, oz - z) })
		end
	end
	return list
end

local function describe(list: { Thing }): { string }
	local out = {}
	for _, t in list do
		local ok, inv = pcall(N, "ENTITY::_GET_INVENTORY_HASH_FROM_ENTITY", "h->u32", t.h)
		local ok2, tied = pcall(N, "ENTITY::IS_ENTITY_ATTACHED", "h->b", t.h)
		table.insert(out, string.format("%s at %s inv %s%s", name_of(t.model), t.at, if ok and type(inv) == "number" then string.format("%08X", inv) else "?",
			if ok2 and tied then " attached" else ""))
	end
	return out
end
local function say_list(what: string, list: { string }, per: number)
	if #list == 0 then say(what .. ": none") end
	for i = 1, #list, per do say(what .. ": " .. table.concat(list, "; ", i, math.min(i + per - 1, #list))) end
end

local function boat_name(h: string): string
	local m = MODELS[G.model(h)]
	return if m then m[1] else "?"
end
local function is_boat(h: string): boolean return LOADS[boat_name(h)] ~= nil or G.model_type(G.model(h)) == "boat" end
local function boat_here(): string?
	local v = G.current_vehicle()
	if v then return v end
	local x, y, z = G.pos(G.me())
	local best, near = nil, 25.0
	for _, h in G.near_vehicles() do
		local d = G.dist(x, y, z, G.pos(h))
		if d < near and is_boat(h) then best, near = h, d end
	end
	return best
end

local function loads_on(h: string): { number }
	local list = {}
	for _, p in G.parts_on(h) or {} do if PROP_SLOTS[G.slot_of_part(p)] then table.insert(list, p) end end
	return list
end

-- ---- a note, and what's taken after it ------------------------------------------------
local watched: { Thing }, watch_left = {}, 0.0
local function note()
	local boat = boat_here()
	if not boat then tell("No boat here."); return end
	local parts = {}
	for _, p in G.parts_on(boat) or {} do table.insert(parts, string.format("%08X:%08X", G.slot_of_part(p), p)) end
	table.sort(parts)
	local list = things_on(boat)
	say(string.format("note: %s, population %d, %d parts, %d objects", boat_name(boat), G.pop_type(boat), #parts, #list))
	local loads = {}
	for _, p in loads_on(boat) do table.insert(loads, string.format("%08X", p)) end
	say_list("loads", loads, 8)
	say_list("part", parts, 8)
	say_list("object", describe(list), 3)
	for i = 0, 7 do
		local ok, ps = pcall(N, "PROPSET::_GET_VEHICLE_PROP_SET", "h,i32->h", boat, i)
		if ok and type(ps) == "string" and vise.native.handle_valid(ps) then
			local inside = {}
			for _, h in from_set(function(set) N("PROPSET::_GET_ENTITIES_FROM_PROP_SET", "h,i32,u64,b,b->i32", ps, set, "0x0000000000000000", false, false) end) do
				table.insert(inside, name_of(model_of(h)))
			end
			say_list("prop set " .. i, inside, 6)
		end
	end
	watched, watch_left = list, WATCH_S
	local found = {}
	for _, t in list do if KNOWN[t.model] then table.insert(found, KNOWN[t.model]) end end
	tell(string.format("%s noted: %d objects, %d loads. %s", boat_name(boat), #list, #loads, if #found > 0 then table.concat(found, ", ") else "No known gear."))
end

local function watch(dt: number)
	if watch_left <= 0 then return end
	watch_left -= dt
	for i = #watched, 1, -1 do
		local t = watched[i]
		if not G.exists(t.h) then
			say("gone since the note: " .. name_of(t.model) .. " at " .. t.at)
			table.remove(watched, i)
		end
	end
end

-- ---- you: scuba and breath --------------------------------------------------------------
local was = ""
local function you()
	local me = G.me()
	local ok, flag = pcall(N, "PED::GET_PED_CONFIG_FLAG", "h,i32,b->b", me, SCUBA_FLAG, true)
	local ok2, breath = pcall(N, "PED::_GET_PED_UNDERWATER_BREATH_REMAINING", "h->f32", me)
	local now = if ok then tostring(flag) else "can't be read"
	if now ~= was then
		say(string.format("you: scuba %s, breath left %s", now, if ok2 then string.format("%.1f", breath :: number) else "?"))
		was = now
	end
end

-- ---- every load, one after the other ---------------------------------------------------
type Sweep = { boat: string, list: { number }, i: number, t: number, on: boolean, before: { [string]: boolean }, had: { number }, found: number, left: { Thing }, waited: number }
local sweep: Sweep? = nil
local function off(boat: string, part: number) pcall(N, "VEHICLE::_REMOVE_MOD_ITEM_FROM_VEHICLE", "h,u32->", boat, part) end
local function finish(s: Sweep, why: string)
	if G.exists(s.boat) then
		for _, p in loads_on(s.boat) do off(s.boat, p) end
		for _, p in s.had do G.add_part(s.boat, p) end
	end
	say(string.format("sweep of %s %s: %d of %d loads tried, %d with scuba gear or a vape", boat_name(s.boat), why, math.min(s.i, #s.list), #s.list, s.found))
	tell(string.format("Loads %s: %d tried, %d with scuba gear or a vape.", why, math.min(s.i, #s.list), s.found))
	sweep = nil
end
local function start()
	if sweep then finish(sweep, "stopped"); return end
	local boat = G.current_vehicle()
	local loads = if boat then LOADS[boat_name(boat)] else nil
	if not boat or not loads then tell("Get in a boat that takes loads."); return end
	local list = {}
	for hex in string.gmatch(loads, "%x+") do table.insert(list, tonumber(hex, 16) :: number) end
	local had = loads_on(boat)
	for _, p in had do off(boat, p) end
	sweep = { boat = boat, list = list, i = 0, t = OFF_S, on = false, before = {}, had = had, found = 0, left = {}, waited = 0 }
	local names = {}
	for _, p in had do table.insert(names, string.format("%08X:%08X", G.slot_of_part(p), p)) end
	say(string.format("sweep of %s: %d loads, it had: %s", boat_name(boat), #list, if #names > 0 then table.concat(names, " ") else "none"))
end
local function step(s: Sweep, dt: number)
	if not G.exists(s.boat) or G.current_vehicle() ~= s.boat then finish(s, "stopped"); return end
	G.cargo_again(s.boat) -- so the game doesn't stop making loads (rgvi-loadout 2.8.0)
	s.t -= dt
	if s.t > 0 then return end
	if s.on then
		local new = {}
		for _, t in things_on(s.boat) do
			if not s.before[t.h] then
				table.insert(new, t)
			end
		end
		local gear = false
		for _, t in new do
			local name = KNOWN[t.model]
			gear = gear or name == "prop_am_equipment_diving_01a" or name == "prop_am_tobacco_dripvape_01a" -- (tanks and fins are only for show)
		end
		if gear then s.found += 1 end
		local fitted = table.find(G.parts_on(s.boat) or {}, s.list[s.i]) ~= nil
		say_list(string.format("load %s %08X:%08X%s", boat_name(s.boat), G.slot_of_part(s.list[s.i]), s.list[s.i], if fitted then "" else " (not taken)"), describe(new), 3)
		tell(string.format("Load %d of %d, %08X: %d objects%s", s.i, #s.list, s.list[s.i], #new, if gear then ", SCUBA GEAR OR A VAPE" else ""))
		off(s.boat, s.list[s.i])
		s.on, s.t, s.left, s.waited = false, OFF_S, new, 0
		return
	end
	-- a clean deck first: the last load is off and everything it brought is gone
	local still = 0
	for _, t in s.left do if G.exists(t.h) then still += 1 end end
	local on = s.i > 0 and table.find(G.parts_on(s.boat) or {}, s.list[s.i]) ~= nil
	if (still > 0 or on) and s.waited < CLEAR_S then
		s.waited += 0.5
		s.t = 0.5
		return
	end
	if still > 0 or on then say(string.format("not clean before the next: %d things left, the part %s", still, if on then "is still on" else "is off")) end
	s.i += 1
	if s.i > #s.list then finish(s, "done"); return end
	s.before = {}
	for _, t in things_on(s.boat) do s.before[t.h] = true end
	G.add_part(s.boat, s.list[s.i])
	s.on, s.t = true, ON_S
end

-- ---- the gear, left on ------------------------------------------------------------------
local fitting: { boat: string, part: number, want: boolean, t: number }? = nil
local function gear(dt: number, pressed: boolean)
	if fitting then
		G.cargo_again(fitting.boat)
		fitting.t -= dt
		if fitting.t > 0 then return end
		local on = G.exists(fitting.boat) and table.find(G.parts_on(fitting.boat) or {}, fitting.part) ~= nil
		local there = ""
		for _, t in things_on(fitting.boat) do
			if KNOWN[t.model] == "prop_am_equipment_diving_01a" then there = " Gear on deck: " .. describe({ t })[1] end
		end
		if on and there == "" then there = " NO usable gear seen yet; look for yourself." end
		local text_now = string.format("Scuba gear is %s%s", if on then "ON" else "OFF", if on == fitting.want then "." else ": the game didn't take it.")
		say("gear" .. there)
		if on then text_now ..= if string.find(there, "NO", 1, true) then there else " It's on deck." end
		say(string.format("gear %08X: %s", fitting.part, text_now))
		tell(text_now)
		fitting = nil
	elseif pressed then
		local boat = G.current_vehicle()
		local part = if boat then GEAR[boat_name(boat)] else nil
		if sweep then tell("Wait until the loads are done."); return end
		if not boat or not part then tell("No scuba gear in the game for this one."); return end
		local on = table.find(G.parts_on(boat) or {}, part) ~= nil
		if on then
			off(boat, part)
		else
			for _, p in loads_on(boat) do -- a slot takes one
				if G.slot_of_part(p) == G.slot_of_part(part) then say(string.format("gear takes the place of %08X", p)); off(boat, p) end
			end
			G.add_part(boat, part)
		end
		fitting = { boat = boat, part = part, want = not on, t = 3.0 }
	end
end

-- ---- a vehicle of ours that a delete left there --------------------------------------------
-- Let go first, the plugin's delete a second later (it only takes one no script holds), then looked whether it's gone.
local going: { h: string, name: string, t: number, asked: boolean }? = nil
vise.events.on("rgvi.deleted", function(p: any) if going then say("the plugin's delete answered " .. tostring(type(p) == "table" and p.result)) end end)
local function clear(dt: number, pressed: boolean)
	if going then
		going.t -= dt
		if going.t > 0 then return end
		if not going.asked then
			going.asked, going.t = true, 2.0
			G.remove_built(going.h)
			return
		end
		local line = string.format("%s is %s", going.name, if G.exists(going.h) then "still there" else "gone")
		say("removing: " .. line)
		tell(line .. ".")
		going = nil
	elseif pressed then
		local mine = G.current_vehicle()
		local x, y, z = G.pos(G.me())
		local best, best_d = nil :: string?, 40.0
		for _, h in G.near_vehicles() do
			-- never a street one, one with a driver, or one the game registered
			if h ~= mine and G.pop_type(h) ~= 6 and G.ped_in_seat(h, -1) == nil and not G.game_registered(h) then
				local d = G.dist(x, y, z, G.pos(h))
				if d < best_d then best, best_d = h, d end
			end
		end
		if not best then tell("Nothing to remove within 130 ft."); return end
		local name = boat_name(best)
		say(string.format("removing: %s, %.0f m away, population %d%s", name, best_d, G.pop_type(best), if G.last_vehicle() == best then ", your last vehicle" else ""))
		G.release(best)
		going = { h = best, name = name, t = 1.0, asked = false }
	end
end

local every = 0.0
vise.on_tick(function(dt: number)
	left, every = math.max(0, left - dt), every - dt
	for _ = 1, 8 do -- VISE takes 16 lines a tick
		if #queue == 0 then break end
		vise.log(table.remove(queue, 1) :: string)
	end
	-- keyboard only, and never with the phone out: the D-pad is the phone's, and a test ran while the user was on it (2026-12-27)
	local ok, out = pcall(N, "PED::IS_PED_RUNNING_MOBILE_PHONE_TASK", "h,b->b", G.me(), false)
	local phone = ok and out == true
	if phone and sweep then finish(sweep, "stopped, the phone is out") end
	local f6 = not phone and vise.input.just_pressed("F6") -- (the user's keyboard has no numpad)
	local shift, ctrl = vise.input.is_down("SHIFT"), vise.input.is_down("CTRL")
	if f6 and ctrl then note() elseif f6 and shift then start() end
	if sweep then step(sweep, dt) end
	gear(dt, (f6 and not shift and not ctrl) or (not phone and vise.input.pad_is_down("LB") and vise.input.pad_just_pressed("L3")))
	clear(dt, not phone and (vise.input.just_pressed("F8") or (vise.input.pad_is_down("LB") and vise.input.pad_just_pressed("R3"))))
	if every > 0 then return end
	every = 0.5
	watch(0.5)
	you()
end)

vise.ui.on_hud(function()
	if left <= 0 then return end
	local W, H = vise.ui.viewport_size()
	local tw, th = vise.ui.measure_text(text)
	local x, y = (W - tw) / 2, H * 0.12
	vise.ui.draw_rect(x - 14, y - 8, tw + 28, th + 16, 0, 0, 0, 0.75)
	vise.ui.draw_text(x, y, text, 1, 1, 1, 1)
end)
vise.log("[boat] ready: F6 or LB + L3 puts scuba gear on the boat you're in or takes it off, Shift + F6 tries every load, Ctrl + F6 notes the boat, F8 or LB + R3 removes the nearest empty vehicle")
