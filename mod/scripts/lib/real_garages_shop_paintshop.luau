-- Real Garages VI: Rafi's paint shop (Paint & Wraps): pages by what you're painting, where a choice decides what comes next.
-- Whole Car, Body (the first paint), Two-Tone and Accent (the second and third, with the panels they're on), Wheels, Livery & Stickers.
-- The game's own slots say none of that: a color, a finish, a shift and a material for each of up to five paints
-- (docs/research/mod-parts.md, "How paint works").

local G = require("real_garages_game")
local Now = require("real_garages_shop_now")
local Names = require("real_garages_shop_names")
local Paint = require("real_garages_shop_paint")
local Restore = require("real_garages_shop_restore")
local Respray = require("real_garages_respray")
local Parts = require("real_garages_shop_parts")
local Slots = require("real_garages_shop_slots")
local Prices = require("real_garages_shop_prices")

local Shop = {}

Shop.GROUP, Shop.REST = "Paint & Wraps", "Livery & Stickers"
local FACTORY, TYPE = 0x45080836, 0x1B060A0C
local PLACES = { "车身主色", "双色拼色", "点缀配色", "第四喷漆" }

-- What this vehicle has, gathered once as the paint shop opens: s.paint = { by paint: color, finish, shift, panels }, whole, rest
local function gather(s: any)
	local own: any = { { panels = {} }, { panels = {} }, { panels = {} }, { panels = {} } }
	local rest = {}
	s.paint = { own = own, whole = {}, wheels = {} }
	for _, slot in s.by_group[Shop.GROUP] or {} do
		if slot.paint then own[slot.paint.paint][slot.paint.kind] = slot
		elseif slot.hash == FACTORY then s.paint.whole.color = slot
		elseif slot.hash == TYPE then s.paint.whole.finish = slot
		elseif Paint.on_wheels(slot.hash) then
			local w = s.paint.wheels
			if slot.hash == Paint.RIM then w.color = slot
			elseif slot.hash == Paint.RIM_TYPE then w.finish = slot
			elseif slot.hash == Paint.RIM_LAYOUT then w.layout = slot
			else w.caliper = slot end
		else table.insert(rest, slot) end
	end
	for group, list in s.by_group do
		if group == Shop.REST then continue end
		for _, slot in list do
			for n = 2, 4 do
				local on, off = Paint.panel(slot.hash, slot.parts, n)
				if on and own[n].color then
					local ok, locked = pcall(G.N, "VEHICLE::_GET_VEHICLE_MOD_FLAG", "h,u32->b", s.car, slot.hash)
					if not (ok and locked == true) or slot.original == on then
						table.insert(own[n].panels, { slot = slot, on = on, off = off, name = (string.gsub(string.gsub(Names.slot_label(slot), "材质$", ""), " Material$", "")) })
					end
				end
			end
		end
	end
	for n = 2, 4 do table.sort(own[n].panels, function(a, b) return a.name < b.name end) end
	s.by_group[Shop.REST] = if #rest > 0 then rest else nil
	Now.say(string.format("paint shop: panels for the second paint %d, third %d, fourth %d; %d other pages", #own[2].panels, #own[3].panels, #own[4].panels, #rest))
end

local function go(s: any, page: any)
	page.sel, page.top = 1, 1
	table.insert(s.pages, page)
	s.sel[6], s.top[6] = 1, 1
	s.preview_t = 0
end

function Shop.open(s: any)
	gather(s)
	s.pages = {}
	go(s, { id = "home" })
	s.level = 6
end

-- Whether there's a real paint to put back under a cheap respray: until then Rafi doesn't paint over it, as the save keeps the
-- real one and what was bought on top would be gone with the next load.
function Shop.resprayed(s: any): boolean
	return s.old_paint ~= nil and s.base ~= nil and Respray.on(s.base)
end
Shop.OLD_PAINT = { hash = 0, name = "Restore Paint", label = "恢复原漆", place = "Restore Paint", parts = {} } -- stands for it where a slot is asked for

-- Rafi's Services (user, 2026-12-25): the same kind of page, where a row does a job at once (the tracker out, a repair), or opens a
-- place's page with how worn it may look, like new to worn out ("someone might want to make a rust bucket").
function Shop.open_restore(s: any)
	s.pages = {}
	go(s, { id = "restore" })
	s.level = 6
end

-- Whether wear or a cheap respray that was paid for, or will be, still waits its turn.
function Shop.restoring(s: any): boolean
	for _, slot in s.by_group[Restore.GROUP] or {} do if Parts.ordered(s, slot) then return true end end
	return Parts.ordered(s, Shop.OLD_PAINT)
end

local function restore_rows(s: any): ({ any }, string, string?)
	local rows: { any } = {}
	local todo, total = {}, 0
	for _, slot in s.by_group[Restore.GROUP] or {} do
		local level, word = Restore.level(slot.original)
		if (level or 1) > 1 then table.insert(todo, { slot = slot, item = slot.parts[1] }); total += Prices.price_of(s, slot, 1) end
		local place_zh = Restore.place_label(slot.place)
		table.insert(rows, { text = place_zh, right = if Parts.ordered(s, slot) then "..." else (word or "原厂状态"), open = { id = "wear", slots = { slot }, where = place_zh } })
	end
	local all = s.by_group[Restore.GROUP] or {}
	if #all > 1 then table.insert(rows, 1, { text = "全车外观", open = { id = "wear", slots = all, where = "全车外观" } }) end
	local respray = Shop.resprayed(s)
	if respray then
		local price = Prices.price_of(s, Shop.OLD_PAINT, 1)
		total += price
		table.insert(rows, 1, { text = "恢复原漆", right = if Parts.ordered(s, Shop.OLD_PAINT) then "..." else Prices.tag(price), wear = {}, old_paint = true })
	end
	if #todo + (if respray then 1 else 0) > 1 then table.insert(rows, 1, { text = "全部翻新", right = Prices.tag(total), wear = todo, old_paint = respray }) end
	-- (the menu does these two itself)
	if s.damaged then table.insert(rows, 1, { text = "维修载具", right = Prices.tag(Prices.repair_price(s)), service = "repair" }) end
	if s.tracker then table.insert(rows, 1, { text = "拆除追踪器", right = Prices.tag(Prices.tracker_price(s)), service = "tracker" }) end
	if s.factory then
		local spent = Prices.book_get(s.book_key).spent
		table.insert(rows, { text = "恢复出厂外观", right = if spent > 0 then "+" .. Prices.money(spent) else "免费", service = "factory" })
	end
	if #rows == 0 then table.insert(rows, { text = "暂无可办项目", right = "" }) end
	return rows, Names.group_label(Restore.GROUP), if respray then "拉菲：谁给你喷成这样的？我帮你把原厂车漆还原回来。"
		elseif s.base and Respray.on(s.base) then (if s.keeps then "拉菲：看不出这层廉价漆底下原本是什么了，重挑一个颜色吧。" else "拉菲：谁给你喷的找谁洗掉去。")
		elseif #todo == 0 then "拉菲：这车看着挺新的。要是你喜欢战损风，我也能给你做旧。" else "拉菲：翻新如初还是改成破铜烂铁，你说了算。不影响车速。"
end

-- How worn one place looks, or all of them at once: a row for each level, 0 to 5.
local function wear_rows(s: any, page: any): ({ any }, string, string?)
	local rows: { any } = {}
	for level = 0, Restore.WORST do
		local todo, total, waits = {}, 0, false
		for _, slot in page.slots do
			waits = waits or Parts.ordered(s, slot)
			if Restore.level(slot.original) ~= level then
				table.insert(todo, { slot = slot, item = slot.parts[level + 1] })
				total += Prices.price_of(s, slot, 1)
			end
		end
		table.insert(rows, { text = Restore.WORDS[level], tick = #todo == 0, wear = todo, level = level,
			right = if waits then "..." elseif #todo == 0 then "已启用" else Prices.tag(total) })
	end
	return rows, Names.group_label(Restore.GROUP) .. "  >  " .. page.where, if #page.slots > 1 then "同时应用到全车各部位。选择单个部位可实时预览。" else "仅改变外观，不影响驾驶性能。"
end

-- One page back; false: that was the first.
function Shop.back(s: any): boolean
	table.remove(s.pages)
	local page = s.pages[#s.pages]
	if not page then return false end
	s.sel[6], s.top[6] = page.sel, page.top
	return true
end

local function name_of(slot: any): string
	return if not slot or slot.original == 0 then "混合" else Names.part_name(slot.original)
end

-- (the wheels' own look when it's none the shop sells: how the car came, or a preset's)
local function wheel_name(slot: any): string
	return if slot.original == 0 then "当前装配" else Names.part_name(slot.original)
end

local function on_count(panels: { any }): number
	local n = 0
	for _, p in panels do if p.slot.original == p.on then n += 1 end end
	return n
end

-- The panels that aren't in the body's paint, whichever they're in.
local function elsewhere(s: any): { any }
	local out = {}
	for n = 2, 4 do for _, p in s.paint.own[n].panels do if p.slot.original == p.on then table.insert(out, p) end end end
	return out
end

-- What a panel had before it was put in one of these paints: a window trim comes in black plastic. Only known for this visit;
-- after that, the body's paint.
function Shop.remember(s: any, slot: any)
	for n = 2, 4 do for _, p in s.paint.own[n].panels do if p.slot == slot and slot.original == p.on then return end end end
	slot.before = slot.original
end
function Shop.before(p: any): number
	local was = p.slot.before
	return if was and was ~= 0 and table.find(p.slot.parts, was) then was else p.off
end

-- The other paint a panel is in: "In Accent".
local function other_place(s: any, slot: any, paint: number): string?
	for n = 2, 4 do
		if n ~= paint then for _, p in s.paint.own[n].panels do if p.slot == slot and slot.original == p.on then return "已设为" .. PLACES[n] end end end
	end
	return nil
end

local function look_of(own: any): string
	return name_of(own.color) .. (if own.finish and own.finish.original ~= 0 then "，" .. name_of(own.finish) else "")
end

-- The rows of the page it's on, its heading, and the line under it. A row says where it goes: open (another page here), list
-- (a slot's parts, only: some of them), rest (the plain list of what's left), or panel (switched on and off right here).
function Shop.rows(s: any): ({ any }, string, string?)
	local page = s.pages[#s.pages]
	local rows: { any } = {}
	if page.id == "restore" then return restore_rows(s) end
	if page.id == "wear" then return wear_rows(s, page) end
	local P = s.paint
	if page.id == "home" then
		if P.whole.color or P.whole.finish then
			table.insert(rows, { text = "全车喷漆", right = if P.whole.color then name_of(P.whole.color) else nil, open = { id = "paint", n = 0 } })
		end
		for n, own in P.own do
			if own.color and (n < 4 or #own.panels > 0) then
				local on = on_count(own.panels)
				table.insert(rows, { text = PLACES[n], right = if #own.panels == 0 then look_of(own) elseif on == 0 then "未应用于面板" else string.format("%s，%d 处面板", name_of(own.color), on), open = { id = "paint", n = n } })
			end
		end
		local w = P.wheels
		local first = w.color or w.finish or w.layout or w.caliper
		if first then table.insert(rows, { text = "轮毂配色", right = wheel_name(first), open = { id = "wheels" } }) end
		local rest = s.by_group[Shop.REST]
		if rest then table.insert(rows, { text = Names.group_label(Shop.REST), right = tostring(#rest), rest = true }) end
		return rows, "喷漆车间", "全车喷漆覆盖除轮毂外的所有部位。双色拼色与点缀配色仅作用于选定面板。"
	elseif page.id == "wheels" then
		local w = P.wheels
		if w.color then table.insert(rows, { text = "颜色", right = wheel_name(w.color), open = { id = "colors", slot = w.color, where = "轮毂配色" } }) end
		for _, e in { { "漆面质感", w.finish }, { "配色布局", w.layout }, { "刹车卡钳", w.caliper } } :: { { any } } do
			if e[2] then table.insert(rows, { text = e[1], right = wheel_name(e[2]), list = e[2], crumb = "轮毂配色  >  " .. e[1] }) end
		end
		return rows, "喷漆车间  >  轮毂配色", if w.layout then "配色布局：决定轮毂哪些区域应用所选颜色。" else nil
	elseif page.id == "paint" then
		local own = if page.n == 0 then P.whole else P.own[page.n]
		local where = if page.n == 0 then "全车喷漆" else PLACES[page.n]
		if own.color then table.insert(rows, { text = "颜色", right = name_of(own.color), open = { id = "colors", slot = own.color, where = where } }) end
		if own.finish then table.insert(rows, { text = "漆面质感", right = name_of(own.finish), list = own.finish, crumb = where .. "  >  漆面质感" }) end
		if own.shift and Paint.shifts(page.n, s.base or {}) then
			table.insert(rows, { text = "珠光变色", right = name_of(own.shift), open = { id = "colors", slot = own.shift, where = where } })
		end
		for _, p in own.panels or {} do
			local on = p.slot.original == p.on
			table.insert(rows, { text = p.name, tick = on, panel = p,
				right = if Parts.ordered(s, p.slot) then "..." elseif on then "已启用" elseif Slots.won_t_fit[p.on] then "不适用" else other_place(s, p.slot, page.n) or Prices.tag(Prices.price_of(s, p.slot, table.find(p.slot.parts, p.on) or 1)) })
		end
		local note = nil
		local away = if page.n < 2 then elsewhere(s) else {}
		if #away > 0 then
			table.insert(rows, { text = "恢复面板原色", right = "免费", all_back = away })
			note = string.format("有 %d 处面板当前使用了双色拼色或点缀配色。", #away)
		end
		if page.n > 1 and #own.panels > 0 then
			note = if on_count(own.panels) == 0 then "先选择要应用的面板，再挑选颜色与漆面质感。" else "选择面板应用此漆（" .. Prices.tag(Prices.price_of(s, own.panels[1].slot, 2)) .. "）；再次点击已启用面板可免费取消。"
		end
		return rows, "喷漆车间  >  " .. where, note
	end
	-- the families of a slot's colors
	for i, f in Paint.families() do
		local list = Paint.family_list(page.slot.hash, i)
		if #list > 0 then
			table.insert(rows, { text = f, right = tostring(#list), tick = table.find(list, page.slot.original) ~= nil, list = page.slot, only = list, crumb = page.where .. "  >  " .. f })
		end
	end
	table.insert(rows, { text = "全部颜色", right = tostring(#page.slot.parts), list = page.slot, crumb = page.where .. "  >  全部颜色" })
	local shift = page.slot.paint and page.slot.paint.kind == "shift"
	return rows, page.where .. "  >  " .. (if shift then "珠光变色" else "颜色"),
		if shift then "光线照射下呈现的变色效果，以对应主色命名。" else "按从浅到深排列。"
end

-- The panel under the highlight, to show it as it would be.
function Shop.aim(s: any): (Parts.Slot?, number)
	local row = (Shop.rows(s))[s.sel[6]]
	if row and row.panel then return row.panel.slot, row.panel.on end
	local page = s.pages[#s.pages]
	if row and page.id == "wear" and #page.slots == 1 then
		local todo = row.wear[1]
		if todo then return todo.slot, todo.item end
		return page.slots[1], page.slots[1].original
	end
	return nil, 0
end

-- A picked row: opens a page here, or is handed back for the menu to do (a list, the rest, a panel).
function Shop.pick(s: any): any
	local page = s.pages[#s.pages]
	local row = (Shop.rows(s))[s.sel[6]]
	page.sel, page.top = s.sel[6], s.top[6]
	if row and row.open then
		go(s, row.open)
		if row.open.id == "colors" then
			-- start on the family it's in
			for i, r in (Shop.rows(s)) do if r.tick then s.sel[6], s.top[6] = i, math.max(1, i - 2); break end end
		end
		if row.open.id == "wear" then
			-- start on how it is now; came without: on Good, what most vehicles come with
			if #row.open.slots == 1 and row.open.slots[1].original == 0 then s.sel[6] = 2 end
			for i, r in (Shop.rows(s)) do if r.tick then s.sel[6] = i end end
		end
		return nil
	end
	return row
end

return Shop
