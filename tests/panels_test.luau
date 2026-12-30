-- Rafi's panels: which pages a vehicle gets, what's on them, and what taking one off costs (run by swap_test.py).
do
	local function check(what: string, ok: boolean)
		INSIDE_TALLY[if ok then 1 else 2] += 1
		if not ok then print("FAILED panels: " .. what) end
	end
	local both, two = { front = true, rear = true }, { front = true, rear = false }
	local FRONT, REAR, LEFT, DOORS, SKIRTS = 0x00137DC6, 0xD318B641, 0x15C4CA9B, 0xE68E11F7, 0x52DB7BF0
	local p = PANELS.page(FRONT, "caracara4x4", both, 0)
	check("four doors: a page for the front ones", p ~= nil and p.name == "Doors (Front)" and #p.parts == 3 and p.parts[1] == 0xBE3932FB)
	check("and one for the rear ones", (PANELS.page(REAR, "caracara4x4", both, 0) or {}).name == "Doors (Rear)")
	check("two doors: just Doors", (PANELS.page(FRONT, "caracara4x4", two, 0) or {}).name == "Doors" and PANELS.page(REAR, "caracara4x4", two, 0) == nil)
	check("no doors at all: no page, unless something's in the slot", PANELS.page(FRONT, "caracara4x4", { front = false, rear = false }, 0) == nil
		and PANELS.page(FRONT, "caracara4x4", { front = false, rear = false }, 0xBE3932FB) ~= nil)
	check("a vehicle whose kit has none, or that isn't known", PANELS.page(FRONT, "no such model", both, 0) == nil and PANELS.page(LEFT, nil, both, 0) == nil)
	check("no zone, no material: a Jugular's doors, a Caracara's skirts", PANELS.page(DOORS, "jugular", both, 0) == nil and PANELS.page(SKIRTS, "caracara4x4", both, 0) == nil)
	local m = PANELS.page(DOORS, "caracara4x4", both, 0)
	check("door material: the body's paint first", m ~= nil and m.name == "Door Material" and m.panel == "Doors" and m.parts[1] == 0x0D4B6F95 and #m.parts == 4)
	check("not one of ours", not PANELS.ours(0xAD04B881) and PANELS.ours(DOORS) and PANELS.ours(LEFT) and #PANELS.SLOTS == 9)
	-- the paint shop's two-tone finds its parts for each of them
	for _, slot in PANELS.SLOTS do
		local page = PANELS.page(slot, "cheetah2", both, 0)
		if page and page.panel then
			local on: { [number]: boolean } = {}
			for _, c in PAINT.PAGES do if c.kind == "color" and c.paint == 2 then on[PAINT.brings(c.hash, PAINT.list(c)[1])[1]] = true end end
			PAINT.add_materials(slot, page.parts, on)
			local x, off = PAINT.panel(slot, page.parts, 2)
			check(page.name .. " in the second paint, and back", x ~= nil and off == page.parts[1])
		end
	end
	-- fenders of a model's own, and the widebody kits
	local l, r = PANELS.page(LEFT, "rancher", two, 0), PANELS.page(0x32418394, "rancher", two, 0)
	check("a Rancher's own fenders, after Remove", l ~= nil and r ~= nil and #l.parts == 3 and l.parts[1] == 0x41A00147 and l.parts[2] == 0x1F28458E and r.parts[2] == 0xC807DA9E)
	check("a side without any", #(PANELS.page(LEFT, "bobcatxl", two, 0) or { parts = {} }).parts == 1 and #(PANELS.page(0x32418394, "bobcatxl", two, 0) or { parts = {} }).parts == 2)
	check("asking twice gives the same page", #(PANELS.page(LEFT, "rancher", two, 0) or { parts = {} }).parts == 3 and #(PANELS.page(LEFT, "caracara4x4", both, 0) or { parts = {} }).parts == 1)
	check("widebody kits: the Elegy's and the Comet 88's", PANELS.body_kit("elegy") == 0xDD804EE6 and PANELS.body_kit("cometretro") == 0x6840FEC1
		and PANELS.body_kit("comet7") == nil and PANELS.body_kit(nil) == nil and PANELS.KIT[0xDD804EE6] == true)
	local names: { [number]: string } = {}
	PANELS.label(names)
	local seen, twice = {}, false
	for _, slot in PANELS.SLOTS do
		for _, x in (PANELS.page(slot, "cheetah2", both, 0) or { parts = {} }).parts do twice = twice or seen[x] == true; seen[x] = true end
	end
	check("no part on two pages", not twice)
	check("names", names[0xBE3932FB] == "Remove" and names[0x32ECDFD5] == "Remove Left" and names[0x69B40D18] == "Remove" and names[0x4B6145BC] == "Twill Weave Gloss Carbon"
		and names[0x08B5E4D1] == "Scrapyard Left 2" and names[0x30719D6F] == "Scrapyard Right 2" and names[0x8F273D6E] == "Scrapyard 2"
		and names[0x6840FEC1] == "Widebody Kit" and names[0x64EC5115] == "Fender 2")
	-- Remove on a page that's there already
	local hood = { 1, 2 }
	PANELS.add_remove(0x659DA09B, hood, { "659DA09B69B40D18-" })
	check("a hood's Remove is first", #hood == 3 and hood[1] == 0x69B40D18)
	PANELS.add_remove(0x659DA09B, hood, { "659DA09B69B40D18-" })
	check("and only there once", #hood == 3 and hood[1] == 0x69B40D18)
	local other = { 1, 2 }
	PANELS.add_remove(0x659DA09B, other, { "659DA09B12345678-" }); PANELS.add_remove(0xAD04B881, other, nil)
	check("a kit that doesn't take it", #other == 2)
	-- what it costs
	local Prices = PRICES_LIB({ exports = {} }, function(name)
		if name == "real_garages_core" then return { times = function(n, x) return n * x end } end
		if name == "real_garages_data" then return { garage = { prices = { remove = 50, scrap = 100, wear = {}, class = { Super = 2 }, slots = { { "hood", 1800 } }, step = 0.08, step_max = 1.6, cap = 10000 } }, scuba = { price = 1 } } end
		if name == "real_garages_shop_panels" then return PANELS end
		if name == "real_garages_shop_names" then local function name(x) return if x == 3 then "Damaged Hood 1" else "Hood " .. x end; return { part_name = name, show = name } end
		return if name == "real_garages_shop_slots" then { armor_price = {}, scuba = {} } elseif name == "real_garages_shop_parts" then { is_kit = function() return false end } else {}
	end)
	local page: any = { name = "Hood", parts = hood }
	check("off: $50 on any car", Prices.price_of({ class = "Super" }, page, 1) == 50 and Prices.price_of({}, page, 1) == 50)
	check("the first hood costs what it did", Prices.price_of({}, page, 2) == 1800 and Prices.price_of({}, { name = "Hood", parts = { 1, 2 } }, 1) == 1800)
	local dent: any = { name = "Hood", parts = { 1, 2, 3 } }
	check("a dented one is $100 anywhere on the page", Prices.price_of({ class = "Super" }, dent, 3) == 100)
	check("and so is a scrapyard door", Prices.price_of({}, { name = "Doors", parts = { 0xBE3932FB, 0x08B5E4D1 } }, 2) == 100)
	check("free is free", Prices.price_of({ free = true }, page, 1) == 0)
end
