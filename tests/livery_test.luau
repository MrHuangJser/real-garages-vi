-- Rafi's liveries: how they're sorted, and the page where a design, its style and its color are picked together. Run by swap_test.py.
do
	local function check(ok: boolean, what: string)
		INSIDE_TALLY[if ok then 1 else 2] += 1
		if not ok then print("FAILED: liveries: " .. what) end
	end
	local all, twice = {}, 0
	for _, f in WRAP_DATA.finishes do for _, g in f[3] do for _, p in g[2] do if all[p] then twice += 1 end; all[p] = true end end end
	local parts = { 0x111 }
	for p in all do table.insert(parts, p) end
	local kinds = WRAPS.kinds(parts)
	local names, n = {}, 0
	for _, k in kinds do table.insert(names, k.name); n += #k.parts end
	check(twice == 0 and n == #parts, "every wrap is in one menu: " .. n .. " of " .. #parts)
	check(table.concat(names, ", ") == "Made for This Vehicle, Gloss, Matte, Metallic, Color, Chrome, Fade, Pattern, Curated", "the menus: " .. table.concat(names, ", "))
	check(#kinds[2].sub == 13 and kinds[2].sub[1].name == "Whites & Creams" and #kinds[2].sub[13].parts == 250 and kinds[2].wrap and kinds[2].sub[1].wrap, "gloss by color, and all 250")
	check(kinds[7].sub == nil and kinds[1].wrap == false and kinds[9].wrap == false, "fades are one list; a finished livery is no wrap")
	check(#WRAPS.kinds({ 0x0F356A32, 0x111 }) == 2 and WRAPS.kinds({ 0x0F356A32 })[1].sub == nil, "only what the vehicle has")
	check(WRAPS.price(0x0F356A32) == 400 and WRAPS.price(0x3F4A6072) == 550 and WRAPS.price(0x111) == nil, "by its finish")

	-- the Aleutian's (docs/research/mod-parts.md)
	local label: { [number]: string } = { [0x7F131E67] = "Twin Stripe", [0x6CF2FC75] = "Twin Stripe Outline", [0x4791107D] = "Twin Stripe Shaded", [0x21D79FC6] = "Phat Stripe",
		[0x392ED55F] = "Livery 5", [0xFEB98E92] = "Livery Layer 2 1", [0x4FC940E1] = "Livery Layer 2 3", [0x0F356A32] = "Licorice", [0x3F4A6072] = "Licorice", [0x9] = "Bison Deluxe 12", [0xA] = "Bison Deluxe 2" }
	local function name_of(x: number): string return label[x] or string.format("%X", x) end
	local list = { 0xFEB98E92, 0x4791107D, 0x392ED55F, 0x21D79FC6, 0x7F131E67, 0x4FC940E1, 0x6CF2FC75 }
	local f = WRAPS.designs(list, name_of)
	check(#f == 3 and f[1].name == "Phat Stripe" and f[2].name == "Twin Stripe" and f[3].name == "Other Designs", "families, the nameless last")
	check(f[2].styles[1] == 0x7F131E67 and #f[2].styles == 3 and f[3].styles[1] == 0x392ED55F and #f[3].styles == 3, "the plain style first")
	check(#WRAPS.designs({ 0xFEB98E92, 0x4FC940E1 }, name_of) == 0, "what every vehicle has isn't a design of its own")
	check(WRAPS.designs({ 0x9, 0xA }, name_of)[1].styles[1] == 0xA, "2 before 12")
	for p, family in WRAP_DATA.families do check(WRAPS.family(p, "?") == family, "the shops' own family") end

	local on: { [number]: boolean } = {}
	local fitted, settled, noted, bill, ended, landed, orders = {}, 0, "", 0, nil :: boolean?, true, {}
	local GRAY, FADE = 0, 0 -- a gray in gloss, and a fade
	for _, f in WRAP_DATA.finishes do
		if f[1] == "Fade" then FADE = f[3][1][2][1] end
		if f[1] == "Gloss" then for _, g in f[3] do if g[1] == "Grays" then GRAY = g[2][1] end end end
	end
	local mods: any = {
		real_garages_shop_now = { say = function() end, note = function(x) noted = x end },
		real_garages_shop_names = { preset_label = {}, part_name = name_of, show = name_of },
		real_garages_shop_wraps = WRAPS,
		real_garages_shop_slots = { fill = function() end, swatch = function(x) return if x == FADE then nil else { 1, 0, 0 } end, redraw_part = function() return 5 end },
		real_garages_shop_prices = { tag = function(x) return "$" .. x end, price_of = function(_, slot) return if slot.hash == WRAPS.SLOT then 400 else 500 end, book_add = function() end, pay_for_work = function(_, x) bill += x; return true, nil, 0 end },
		real_garages_shop_parts = { strays = function() return {}, {} end, settle = function() settled += 1 end, landed = function() return landed end, settling = function() return false end, snapshot = function() return on end,
			pair_ended = function() local was = ended; ended = nil; return was end, set_part = function(_, slot, x) on[slot.on] = nil; slot.on = x end,
			order = function(_, _, run) run() end,
			fit_pair = function(_, wrap, item, layer, look)
				on[wrap.on], on[layer.on] = nil, nil
				wrap.on, layer.on = item, look
				on[item], on[look] = true, true
				table.insert(fitted, name_of(item) .. " " .. name_of(look))
			end },
	}
	local Page = LIVERY(function(name) return if name == "real_garages_lang" then LANG else mods[name] end)
	local wrap: any = { hash = WRAPS.SLOT, parts = { 0x0F356A32, 0x3F4A6072, GRAY, FADE, 0x111 }, original = 0, on = 0 }
	local layer: any = { hash = WRAPS.LAYER, parts = list, original = 0, on = 0 }
	local s: any = { car = "CAR", keeps = true, by_group = { ["Paint & Wraps"] = { wrap, layer } }, sel = {}, top = {}, touched = {}, base = {}, bought = 0, preview_t = 0 }
	local menus, at = Page.studio(s, wrap)
	check(menus[1].design and menus[1].name == Page.NAME and #menus == #Page.kinds(s, wrap) + 1 and at == nil, "the studio: the designs first, then the wraps")
	check(Page.on(s) and #Page.rows(s) == 3 and Page.right(s) == "Stock", "three families")
	Page.open(s)
	Page.start(s, (Page.rows(s))[2].family)
	s.level = 3
	s.last_wrap = 0x0F356A32
	Page.mix(s)
	check(Page.mixing(s) and Page.price(s, 0x0F356A32) == 900 and s.slot == wrap, "color and design are both charged")
	-- its page: the styles are the rows, LB and RB the finishes, left and right the colors
	local rows, crumb = Page.mix_rows(s)
	check(#rows == 3 and rows[1].text == "Twin Stripe" and rows[3].text == "Twin Stripe Outline" and rows[1].right == "$900" and crumb == "Customizable Livery  >  Twin Stripe", "a row a style: " .. crumb)
	check(#s.pair.tabs == 3 and Page.color(s) == 0x0F356A32 and Page.strip(s).tab == "Gloss", "a finished livery has no place there")
	Page.step(s, 1, 0.1)
	check(Page.color(s) == GRAY and s.preview_t == 0.1 and Page.strip(s).right == "Grays  1 / 2", "right: the next color: " .. Page.strip(s).right)
	Page.step(s, 1, 0)
	check(Page.color(s) == 0x0F356A32, "round the end")
	Page.turn(s, 1, 0)
	check(Page.color(s) == 0x3F4A6072 and Page.strip(s).tab == "Matte" and s.pair.at == 1, "RB: the same color in the next finish")
	Page.turn(s, 1, 0)
	check(Page.strip(s).tab == "Fade" and Page.strip(s).colors == nil and not Page.strip(s).jump, "a fade has no swatch and no shades")
	Page.turn(s, 1, 0)
	check(Page.color(s) == 0x0F356A32, "back where it was left")
	Page.shade(s, 0)
	check(Page.color(s) == GRAY, "Y: the next shades")
	Page.shade(s, 0)
	Page.show(s, 0x0F356A32)
	check(fitted[1] == "Licorice Twin Stripe", "both go on")
	-- picked before it's seen: paid for once it's on
	Page.show(s, 0x0F356A32)
	landed = false
	Page.press(s, 0x0F356A32)
	check(bill == 0, "nothing is paid for before it's on")
	landed, ended = true, true
	Page.tick(s)
	check(bill == 900 and wrap.original == 0x0F356A32 and layer.original == 0x7F131E67 and s.bought == 1 and s.base_t ~= nil, "then both are the car's own")
	Page.press(s, 0x0F356A32)
	check(bill == 900 and noted == "Already on.", "not twice")
	s.pair.at = 2
	check(Page.price(s, 0x0F356A32) == 500 and (Page.mix_rows(s))[1].right == "OWNED" and (Page.mix_rows(s))[1].tick, "only the style is new")
	Page.show(s, 0x0F356A32)
	ended = false
	Page.tick(s)
	Page.press(s, 0x0F356A32)
	check(bill == 900 and Page.refused(s, 0x0F356A32) and layer.original == 0x7F131E67, "one that won't go on isn't sold")
	-- a new color on the plain page keeps the design that was paid for
	s.pair = nil
	Page.keep(s)
	check(s.pair.plain and not Page.mixing(s) and Page.price(s, 0x3F4A6072) == 400, "the design stays with another wrap")
	Page.show(s, 0x3F4A6072)
	ended = true
	Page.tick(s)
	on[0x7F131E67] = nil
	Page.press(s, 0x3F4A6072)
	check(bill == 900 and wrap.original == 0x0F356A32, "not paid for when it isn't all on")
	s.pair = nil
	check((Page.rows(s))[1].off == true and #Page.rows(s) == 4, "there's a way to take it off")
	Page.open(s, "Phat Stripe")
	check(s.sel[Page.LEVEL] == 2, "back on the family it was at")
	Page.off(s)
	check(wrap.original == 0 and layer.original == 0 and wrap.on == 0 and layer.on == 0 and bill == 900 and s.redraw.part == 5, "both off, for free")
end
