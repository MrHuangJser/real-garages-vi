-- Real Garages VI: Rafi's Custom Plate page: a text of your own, letter by letter, on one of Sunshine's vehicles. Never on one the
-- game registered: the game would write the text in its own records (user, 2026-12-25).

local G = require("real_garages_game")
local Plates = require("real_garages_plates")
local Now = require("real_garages_shop_now")
local Names = require("real_garages_shop_names")
local Parts = require("real_garages_shop_parts")
local Prices = require("real_garages_shop_prices")
local Sunshine = require("real_garages_shop_sunshine")

local Page = {}

Page.LEVEL = 7
Page.GROUP, Page.NAME = "Plates", "自定义车牌"
Page.HINT = "上下键：切换字符；左右键：切换位置。"
local LOOK = { group = "Plates", name = "Plate Text" } :: any -- where the camera looks
local SHOW_S, ANSWER_S = 0.15, 2.0
local LETTERS = Plates.LETTERS

-- Whether this car can have one: the row is on the Plates page then.
function Page.on(s: any): boolean return s.group == Page.GROUP and s.keeps == true and not s.game end

function Page.row(s: any): any return { text = Page.NAME, right = s.custom or "无" } end

function Page.look(): any return LOOK end

-- The slot a row of a page of parts stands for: Custom Plate is first on the Plates page, and is none (nil). Last on it, it wasn't
-- found: the game's own Plate Text was taken for it (user, 2026-12-25).
function Page.slot_at(s: any, row: number): any
	return s.by_group[s.group][if Page.on(s) then row - 1 else row]
end

-- The Plates page opens: what the plate says, to put back after one of the game's texts was only looked at.
function Page.enter(s: any)
	s.plate_was = nil
	if not Page.on(s) or s.custom then return end
	Plates.read(s.car, "at Rafi's", function(shown: string) s.plate_was = Plates.clean(shown) end)
end

local function fill(p: any, text: string)
	for i = 1, Plates.MOST do p.chars[i] = if i <= #text then string.sub(text, i, i) else " " end
end
local function text_of(p: any): string? return Plates.clean(table.concat(p.chars)) end

function Page.open(s: any)
	s.level, s.sel[Page.LEVEL], s.top[Page.LEVEL] = Page.LEVEL, 1, 1
	local p: any = { chars = {}, at = 1, t = 0, ready = false }
	s.plate = p
	fill(p, "")
	Plates.read(s.car, "at Rafi's", function(shown: string)
		if s.plate ~= p then return end
		p.was = Plates.clean(shown)
		p.none = p.was == nil
		p.ready = not p.none
		fill(p, s.custom or p.was or "")
	end)
end

function Page.rows(s: any): ({ any }, string)
	local p = s.plate
	local out = {}
	for i, c in p.chars do
		local shown = if c == " " then "_" else c
		out[i] = if i == p.at then "[" .. shown .. "]" else " " .. shown .. " "
	end
	local now = text_of(p)
	return { { text = table.concat(out), tick = now ~= nil and now == s.custom,
		right = if now == nil then (if s.custom then "移除" else "") elseif now == s.custom then "已拥有" else Prices.tag(Prices.plate_price(s)) } }, Names.group_label(Page.GROUP) .. "  >  " .. Page.NAME
end

function Page.press(s: any, got: { [string]: boolean })
	local p = s.plate
	if not p.ready then return end
	if got.left or got.right then p.at = (p.at - 1 + (if got.left then -1 else 1)) % Plates.MOST + 1 end
	if got.up or got.down then
		local i = string.find(LETTERS, p.chars[p.at], 1, true) or 1
		i = (i - 1 + (if got.up then 1 else -1)) % #LETTERS + 1
		p.chars[p.at] = string.sub(LETTERS, i, i)
		p.show_t = SHOW_S
	end
end

-- The game's own text on the car, if it's part of what it came in with
local function own_part(s: any): number?
	for x in s.base or {} do if G.slot_of_part(x) == Plates.SLOT then return x end end
	return nil
end

-- What was only looked at comes off again.
function Page.undo(s: any)
	local p = s.plate
	s.plate = nil
	if not p or not p.shown then return end
	Plates.stop(s.car)
	if own_part(s) then Parts.settle(s) else Plates.put(s.car, s.custom or p.was, "at Rafi's") end
end

-- Puts the text of the car's own back on a moment from now: something else was on its plate, or it was built again.
function Page.again(s: any)
	local text = s.custom or (if Page.on(s) and not own_part(s) then s.plate_was else nil)
	if text then s.plate_t, s.plate_text = 0.5, text end
end

-- It isn't his any more: one of the game's texts was bought, or all of it was paid back. blank: with one of the state's on instead
function Page.drop(s: any, blank: boolean?)
	if not s.custom then return end
	if not Sunshine.set_plate(s.car, nil) then return end
	Now.say("custom plate \"" .. s.custom .. "\" taken off")
	s.custom = nil
	s.plate_t, s.plate_text = if blank then 0.5 else nil, if blank then Plates.random() else nil
end

function Page.buy(s: any)
	local p = s.plate
	if not p.ready then return end
	local text = text_of(p)
	if Parts.settling() or s.base_t then
		Now.note("拉菲：稍等一下，上一个改动还在还原。")
	elseif not text then
		if not s.custom then Now.note("拉菲：好歹给几个字母或数字吧。"); return end
		Page.drop(s, true)
		if s.custom then Now.note("操作未能完成。"); return end
		p.was, p.shown, s.plate_was = s.plate_text, false, s.plate_text
		s.bought += 1
		Now.note("拉菲：旧牌拆掉了，州里给你换了副新的。")
	elseif text == s.custom then
		Now.note("已安装此车牌。")
	else
		local price = Prices.plate_price(s)
		local paid, why, cash, how = Prices.pay_for_work(s, price, "拉菲车行：自定义车牌 " .. text)
		if not paid then Now.note(why or "操作未能完成。"); return end
		if not Sunshine.set_plate(s.car, text) then
			if price > 0 then G.refund(price, cash, "拉菲车行：取消自定义车牌") end
			Now.note("阳光车库未能保存车牌，费用已退还。")
			return
		end
		if price > 0 then Prices.book_add(s, "Custom Plate: " .. text, price, cash) end
		s.custom, s.plate_t = text, nil
		-- the game's own text, if it had one, is off for good
		local base = {}
		for x in s.base or {} do if G.slot_of_part(x) ~= Plates.SLOT then base[x] = true end end
		s.base = base
		for _, slot in s.by_group[Page.GROUP] or {} do if slot.hash == Plates.SLOT then slot.original, slot.on = 0, 0 end end
		s.bought += 1
		p.shown, p.show_t = false, nil
		Plates.put(s.car, text, "at Rafi's")
		local src = if how and string.find(how, "银行账户", 1, true) then "（" .. how .. "）" else ""
		Now.note("拉菲：" .. text .. "，专属你的车牌。" .. src)
		Now.say(string.format("custom plate \"%s\" for %s", text, Prices.money(price)))
	end
end

function Page.tick(s: any, dt: number)
	if s.plate_t and not Parts.settling() then
		s.plate_t -= dt
		if s.plate_t <= 0 then s.plate_t = nil; Plates.put(s.car, s.plate_text, "at Rafi's") end
	end
	local p = s.plate
	if not p then return end
	if not p.ready then
		p.t += dt
		if p.none or p.t > ANSWER_S then
			Now.note(if p.none then "拉菲：这车没有车牌位置，没法刻字。" else "拉菲：这辆车没法自定义车牌文字。")
			s.plate, s.level = nil, 2
		end
	elseif p.show_t and not Parts.settling() and Parts.landed() and not s.base_t then
		p.show_t -= dt
		if p.show_t <= 0 then
			p.show_t = nil
			local text = text_of(p)
			if text then p.shown = true; Plates.put(s.car, text, "at Rafi's") end
		end
	end
end

return Page
