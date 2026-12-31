-- Rafi's sections and the menus of the rims (lib/real_garages_shop_sections). Run by swap_test.py.
do
	local function check(ok: boolean, what: string)
		INSIDE_TALLY[if ok then 1 else 2] += 1
		if not ok then print("FAILED: sections: " .. what) end
	end
	local group = "Wheels & Tires"
	local pages = {}
	for _, e in SLOT_LIST do if e[2] == group then table.insert(pages, { name = e[3], hash = e[1] }) end end
	for _, n in { "Rims (Rear)", "Missing Wheels", "Rim Stickers", "Aero Cover Kit", "Something New" } do table.insert(pages, { name = n, hash = 0 }) end
	table.sort(pages, function(a, b) return a.name < b.name end)
	local s: any = { group = group, by_group = { [group] = pages, Body = pages } }
	local split = SECTIONS.split(s)
	local names, total, seen, where = {}, 0, {}, {}
	for _, e in split do
		table.insert(names, e.name)
		for _, p in e.slots do total += 1; check(not seen[p], p.name .. " is in one section"); seen[p] = true; where[p.name] = e.name end
	end
	check(table.concat(names, ", ") == "Rims, Tires, Size & Stance, Brakes, Extras", "the sections: " .. table.concat(names, ", "))
	check(total == #pages, "no page is lost: " .. total .. " of " .. #pages)
	check(split[1].slots[1].name == "Rims" and split[2].slots[1].name == "Tires" and split[2].slots[2].name == "Tires (Rear)" and split[4].slots[1].name == "Brake Sets", "the main page is on top")
	check(where["Rim Size"] == "Size & Stance" and where["Caliper Angle (Rear)"] == "Brakes" and where["Aero Cover Kit"] == "Rims"
		and where["Missing Wheels"] == "Extras" and split[5].slots[#split[5].slots].name == "Missing Wheels" and split[1].slots[#split[1].slots].name == "Rim Stickers" and where["Track Width"] == "Size & Stance" and where["Something New"] == "Extras", "each page where it belongs")
	check(SECTIONS.split(s) == split, "worked out once")
	check(SECTIONS.slots(s) == pages, "no section open: all of them")
	s.section = "Brakes"
	check(SECTIONS.slots(s) == split[4].slots, "a section open: its own")
	s.group, s.section = "Body", nil
	check(SECTIONS.split(s) == nil, "no other group has sections yet")
	check(SECTIONS.split({ group = group, by_group = { [group] = { pages[1], pages[2], pages[30] } } }) == nil, "a few pages stay one list")

	local all, twice, places = {}, 0, {}
	for i, k in RIMKINDS do
		places[k[1]] = i
		for _, p in k[2] do if all[p] then twice += 1 end; all[p] = k[1] end
	end
	check(twice == 0, "a rim is in one menu")
	check(all[0xFA830BE2] == "Muscle" and all[0x11D9EAB7] == "Donk" and all[0x8E1B6A8D] == "Industrial" and all[0xE5BD33D5] == "Truck", "known rims")
	check(places.Muscle < places.Industrial and places.Tuner < places.Aircraft, "the game's menus come first")
	local rear, front
	for r, f in RIMTWINS do if all[f] == "Muscle" then rear, front = r, f; break end end
	local slot = { hash = SECTIONS.RIMS, parts = { 0x8E1B6A8D, 0xFA830BE2, 0x123, 0x11D9EAB7, front } }
	local kinds = SECTIONS.kinds(slot, tostring)
	local got, n = {}, 0
	for i, k in kinds do got[i] = k.name; if i < #kinds then n += #k.parts end end
	check(table.concat(got, ", ") == "Donk, Muscle, Industrial, Other, All, A to Z" and n == #slot.parts, "every rim is in a menu, all of them last: " .. table.concat(got, ", "))
	check(SECTIONS.kind_of(kinds, 0xFA830BE2) == 2 and SECTIONS.kind_of(kinds, 0) == 1, "it opens on the menu of the rim that's on")
	check(#kinds[#kinds].parts == 5, "the last one has them all")
	local back = SECTIONS.kinds({ hash = SECTIONS.REAR, parts = { rear, 0x9 } }, tostring)
	check(back[1].name == "Muscle" and back[2].name == "Other", "a rear rim goes with its twin")
	check(SECTIONS.kinds({ hash = SECTIONS.RIMS, parts = { 0xFA830BE2, front } }, tostring) == nil and SECTIONS.kinds({ hash = 1, parts = slot.parts }, tostring) == nil, "one kind, or another page: a plain list")

	-- tires by brand and by style, lettering by the brand of the tires that are on
	local made = { "Atomic Muscle Tires", "BJ Muscle Tires", "Atomic Off-Road Sand Tires", "Klutz Off-Road Tires", "Atomic Motorbike Sport Tires", "Hawx Race Tires", "Baldur All Terrain Tires", "Part 12345678", "Vintage Atomic Motorbike Tires" }
	local letters = { "White Atomic", "Atomic Spray", "White Wall I", "Redline II", "Red BJ", "Tire Lettering 12", "White Klutz", "Zenshin Spray", "Red Atomic" }
	local function list(names) return function(p) return names[p] end end
	local nine = { 1, 2, 3, 4, 5, 6, 7, 8, 9 }
	local function say(ks) local o = {}; for i, k in ks do o[i] = k.name .. " " .. #k.parts end; return table.concat(o, ", ") end
	local t = SECTIONS.kinds({ hash = SECTIONS.TIRES, parts = nine }, list(made))
	check(say(t) == "By Brand 9, By Style 9, All, A to Z 9", "tires: " .. say(t))
	check(say(t[1].sub) == "Atomic 4, BJ 1, Baldur 1, Hawx 1, Klutz 1, Extras 1", "by brand: " .. say(t[1].sub))
	check(say(t[2].sub) == "All Terrain 1, Motorcycle 2, Muscle 2, Off-Road 1, Race 1, Sand & Paddle 1, Extras 1", "by style: " .. say(t[2].sub))
	local l = SECTIONS.kinds({ hash = SECTIONS.LETTERING, parts = nine }, list(letters))
	check(say(l) == "Atomic 3, BJ 1, Klutz 1, Stripes 2, Zenshin 1, Extras 1, All, A to Z 9", "lettering: " .. say(l))
	local on = { by_group = { [group] = { { hash = SECTIONS.TIRES, original = 6 }, { hash = 0x17937B6A, original = 4 } } } }
	check(SECTIONS.tire_brand(on, list(made)) == "Klutz", "the make on the tire's side")
	on.by_group[group][2].original = 8
	check(SECTIONS.tire_brand(on, list(made)) == "Hawx", "else the tire's own")
	check(l[SECTIONS.kind_of(l, 0, "Klutz")].name == "Klutz" and SECTIONS.kind_of(l, 1, "Klutz") == 1, "lettering opens on your tires' make, or on what's on")

	-- Performance (user, 2026-12-30): setups, wheel kits and the game's builds in menus, intakes and turbos weakest first
	local preps = { "Classic Chopper Setup", "Full Donk Setup", "Slammed Lowrider Setup", "Raked Drag Stance", "Muscle Stance, Raised Rear", "Drift Setup", "Off-Road Setup, Klutz Tires", "Raised Suspension Kit", "Dropped Stance", "Part 0" }
	local r = SECTIONS.kinds({ hash = SECTIONS.WHEEL_KITS, parts = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10 } }, list(preps))
	check(say(r) == "Choppers 1, Donk & Lowrider 2, Drag & Muscle 2, Lowered & Stance 1, Off-Road & Lift 2, Racing & Drift 1, Extras 1, All, A to Z 10", "wheel kits: " .. say(r))
	check(SECTIONS.kinds({ hash = SECTIONS.WHEEL_KITS, parts = { 1, 2 } }, list(preps)) == nil, "a few wheel kits stay one list")
	local setups = { "Off-Road Setup 1", "Road Setup 1", "Standard Setup 1", "Road Setup 2", "Loose Setup 1", "All-Round Setup 1", "Road Setup 3", "Road Setup 4", "Road Setup 5" }
	local h = SECTIONS.kinds({ hash = SECTIONS.SETUPS, parts = nine }, list(setups))
	check(say(h) == "Road 5, Off-Road 1, All-Round 1, Loose 1, Standard 1, All 9", "setups: " .. say(h))
	local builds = { "Retro Build - Elite", "Donk Build - Elite", "Donk Build - Standard, Other Rims", "Donk Build - Standard", "Retro Build - Standard", "Donk Build - Advanced", "Retro Build - Advanced", "Hot Rod Build - Elite", "Donk Build - Elite, Other Rims" }
	local order = table.clone(nine)
	local steps = SECTIONS.arrange_builds(order, list(builds))
	check(table.concat(order, " ") == "4 6 2 3 9 8 5 7 1", "builds from Standard to Elite: " .. table.concat(order, " "))
	check(steps[4] == 1 and steps[3] == 1 and steps[6] == 2 and steps[1] == 3, "charged by their level")
	check(say(SECTIONS.kinds({ hash = SECTIONS.FULL_KITS, parts = order }, list(builds))) == "Donk 5, Hot Rod 1, Retro 3, All 9", "builds by kind")
	local turbo, super, own = 0x03B0DBD7, 0xA543027C, 0x99
	local power = { super, own, 0x12FCDDEE, turbo, 0xE80A248A }
	ORDER.by_gain(power, function(p) return ({ [super] = "+35%", [own] = "+15%", [0x12FCDDEE] = "+15%" })[p] end)
	check(power[1] == 0xE80A248A and power[2] == turbo and power[3] == own and power[4] == 0x12FCDDEE and power[5] == super, "weakest first")
end
