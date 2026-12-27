-- Real Garages VI: Marv Tolliver's messages. No game calls here (tests/core_test.luau runs it outside the game).
--
-- A message arrives when its condition holds on the ledger, after its delay, so it lands like a text a while after
-- what prompted it. What has arrived is kept in the ledger ("msg" records, real_garages_core), so it rolls back with
-- the save like everything else. The phone's own Messages shows them too (real_garages_chat), from memory only: nothing is
-- written to the game's saved messages, and removing the mod leaves the phone as it was. The words are here, not in the save, so they can be reworded at any time.
--
-- Each message: id (one word; per-lot ones end in _<lot id>), delay in seconds, preview (the notice's line and the
-- inbox's preview), text (the whole message), link (a screen of the app: "market", "lot/<lot id>", "car/<id>",
-- "letter", "driver"). {lot}, {car} and {blurb} are filled in from the message's parameter or its lot; {price} is
-- the driver's price (ctx.driver_price). matters: still comes with "Only what matters" picked in Settings.

local Messages = {}

Messages.from = { name = "马夫·托利弗", firm = "托利弗律师事务所" }

-- What a condition can ask about the game, given by the script (or a test).
export type Ctx = {
	lots: { any }, -- the data file's lots
	slots: (lot: any) -> number, -- spaces on a lot
	open: ((lot: any) -> boolean)?, -- whether a lot with after_story is there for this player yet
	title: (model: string) -> string, -- a vehicle's display name
	driver_price: string?, -- "$25,000"
	can_form: (() -> boolean)?, -- whether BuckMe has the LLC's fee
	armed: ((model: string) -> string?)?, -- an aircraft's weapons class (data.armed), or nil
}

type Due = { id: string, delay: number, param: string? }

local function used(s: any, lot: string): number
	local n = 0
	for _, c in s.cars do if c.lot == lot then n += 1 end end
	return n
end

local function starter_owned(s: any, ctx: Ctx): boolean
	for _, l in ctx.lots do if l.starter and s.lots[l.id] then return true end end
	return false
end

-- The first lot you bought (not the free space).
local function first_owned(s: any, ctx: Ctx): any?
	for _, l in ctx.lots do if s.lots[l.id] and not l.starter then return l end end
	return nil
end

-- The messages, in the order a new player meets them.
local FIXED = {
	{
		-- the starter deal (2026-12-23): a free space and one free registration, before any LLC. Arriving gives them (grants).
		id = "house", matters = true, delay = 8,
		when = function(s, ctx) return not s.llc and not starter_owned(s, ctx) end,
		preview = "马夫·托利弗，律师。布莱恩的文书都是我在办。",
		text = "我是律师马夫·托利弗，专门帮布莱恩办文书，这活简直跟全职求救差不多。莱恩托礁那栋房子旁边有个车位没写进任何租约里。免费归你用。开辆车停上去，第一辆我免费帮你建档。布莱恩说你靠得住。虽然他对谁都这么说，但我这人向来乐观。",
		link = "lot/house",
	},
	{
		id = "house_too", matters = true, delay = 30, -- the same space for a company from before the starter deal
		when = function(s, ctx) return s.llc and not starter_owned(s, ctx) end,
		preview = "给你找了个免费车位。",
		text = "给你找了个车位。就在莱恩托礁那栋房子边上，没写进任何租约——我最清楚，布莱恩的文书都是我经手的。现在归公司了，不收钱。但别养成白嫖的习惯。",
		link = "lot/house",
	},
	{
		id = "free_car", delay = 30, -- the free registration, used (instead of first_car: a car gets one of the two)
		when = function(s, ctx)
			local c = s.cars[1]
			return not s.llc and not s.gift and c ~= nil and starter_owned(s, ctx), if c then ctx.title(c.model) else nil
		end,
		preview = "{car} 已建档。",
		text = "{car} 已经建档了。谁要问起来，就说你一直拥有这辆车。这是你这辈子最后一次从律师手里白拿好处，裱起来留作纪念吧。下一辆就得按州里标准收费了，我收 BuckMe。",
	},
	{
		id = "pitch", matters = true, delay = 30, -- the LLC, once the free registration is used and BuckMe can pay for it
		when = function(s, ctx)
			return not s.llc and not s.gift and starter_owned(s, ctx) and ctx.can_form ~= nil and ctx.can_form()
		end,
		preview = "还记得那个免费车位吗？那是交个朋友。",
		text = "还记得那个免费车位吗？那只是交个朋友。现在轮到谈正经律师生意了。布莱恩家那条车道已经装不下你了。我的信放在阳光车库应用里。",
		link = "letter",
	},
	{
		id = "intro", matters = true, delay = 8, -- the first text up to 0.17: only shown in saves that have it
		when = function(_s, _ctx) return false end,
		preview = "有个生意想跟你谈。我的信放在阳光车库应用里了。",
		text = "有个生意想跟你谈。先去阳光车库应用里把我的信看完，然后咱们再聊钱的事。",
		link = "letter",
	},
	{
		id = "llc", matters = true, delay = 20,
		when = function(s, _ctx) return s.llc end,
		preview = "文件已递交。你现在是公司老板了。",
		text = "文件已递交。恭喜，你现在是个公司法人了。公司得有不动产，所以我自作主张帮你看了看：挂牌房源都在应用里。卖家收 BuckMe。大家都收 BuckMe。",
		link = "market",
	},
	{
		id = "first_lot", matters = true, delay = 25, param_lot = true, -- the parameter is the lot's id
		when = function(s, ctx)
			local l = first_owned(s, ctx)
			return l ~= nil, if l then l.id else nil
		end,
		preview = "你有地皮了。停辆车上去吧。",
		text = "你成地主了。开辆像样的车去 {lot} 登记一下。手续上写的是公司名，不是你的名字。这就是妙处所在。",
		link = "lot/{id}",
	},
	{
		id = "first_car", delay = 40,
		when = function(s, ctx)
			local c = s.cars[1]
			for _, m in s.msgs do if m.id == "free_car" then return false, nil end end
			return s.llc and c ~= nil, if c then ctx.title(c.model) else nil
		end,
		preview = "{car} 现在归公司所有了。",
		text = "{car} 现在正式属于公司财产。谁要问起来，这就是经营成本。条子要问起来，你压根没听说过我。",
	},
	{
		id = "driver", matters = true, delay = 45, -- the personal driver & mechanic offer, once you own land
		when = function(s, ctx) return first_owned(s, ctx) ~= nil and not s.driver end,
		preview = "说说一直帮你送车的那个人。",
		text = "说说送车的事。之前一直给你送车那哥们，是某个客户的堂弟。起步 $20 加每英里 $30，现金不够也能走 BuckMe，转账备注还写“披萨”，浑身一股保龄球馆味。你肯出零件钱、不打听零件打哪来的，他也能帮你敲敲凹痕。但你现在是公司了，公司得有正式员工。一次性付 {price}，我把拉菲聘下来当专属顾问：兼职司机和技师，每天五趟免费取送，每辆车开回来都跟展厅里新提的一样。而且万一你的哪辆车停在了案发现场，拉菲会在拖车之前赶到。不扣车，不留公司名下的记录。你就当给有限责任公司买了份保险。",
		link = "driver",
	},
	{
		id = "driver_hired", delay = 10,
		when = function(s, _ctx) return s.driver end,
		preview = "拉菲已入职。",
		text = "拉菲已经在发薪名单上了。每天五趟，路上顺手就给你修好。他话不多，而且什么都没看见。我最喜欢这种员工。",
	},
	{
		id = "rafi_garage", matters = true, delay = 90, -- Rafi's Garage, once you own land (its map marker shows from then too)
		when = function(s, ctx) return first_owned(s, ctx) ~= nil end,
		preview = "拉菲有个副业。我对此一无所知。",
		text = "拉菲有个副业，按职业操守我对此必须一无所知。晚上和周末他会借用欧形汽修的一个工位，带轮子的什么都拆，连正规车行不敢碰的车他也接。开到后门，他会给你挪到楼上光线好的地方。看方案免费，但只有私下登记在册的车他才肯动扳手。而且要是他搞砸了，他会帮你恢复出厂外观，钱也如数退给你。后半句别说是我讲的，坏生意规矩。",
	},
	{
		id = "fleet5", delay = 60,
		when = function(s, _ctx) return #s.cars >= 5 end,
		preview = "五辆车了。税务局管这叫车队。",
		text = "五辆车了。税务局管这叫车队，我管这叫计费工时。继续保持。",
	},
}

-- The first registered aircraft of each weapons class (data.armed): Marv's reaction. The parameter is its name.
local function first_armed(class: string)
	return function(s: any, ctx: Ctx)
		if not ctx.armed then return false, nil end
		for _, c in s.cars do
			if ctx.armed(c.model) == class then return true, ctx.title(c.model) end
		end
		return false, nil
	end
end

local ARMED = {
	{
		id = "armed_fighter", delay = 30, when = first_armed("fighter"),
		preview = "我不打算问你哪来的战斗机。",
		text = "我不打算问你哪来的战斗机，但我会按我知道的价格给你开账单。这架 {car} 我按农用飞机登记的，撒药用，季节性很强。别往法院上空飞，要是穿制服的打电话过来，记住我们公司只出租停车位，别的什么都不干。",
	},
	{
		id = "armed_attack", delay = 30, when = first_armed("attack"),
		preview = "装了火箭弹的直升机不叫直升机，叫外交政策。",
		text = "装了火箭弹的直升机不叫直升机，叫外交政策。这架 {car} 登记为喷洒机。谁要问喷的什么，你压根没听说过我。",
	},
	{
		id = "armed_gunship", delay = 30, when = first_armed("gunship"),
		preview = "车载机枪。装在直升机上。登记在一家停车公司名下。",
		text = "车载机枪，装在直升机上，登记在一家出租停车位的有限责任公司名下。这架 {car} 我按空中安防设备报的，这单搭进去我一个不太想欠的人情。",
	},
}
for _, m in ARMED do table.insert(FIXED, m) end

-- A lot that waits for the end of the story isn't announced, nor taken for known, before that.
local function open(lot: any, ctx: Ctx): boolean
	return not lot.after_story or (ctx.open ~= nil and ctx.open(lot))
end

-- Per lot: a new listing (a lot that came on the market after the LLC was formed) and a full lot.
local function per_lot(lot: any)
	return {
		{
			id = "listed_" .. lot.id, matters = true, delay = 15, lot = lot,
			when = function(s, ctx) return s.llc and not s.lots[lot.id] and open(lot, ctx) end,
			preview = "新房源：{lot}。",
			text = if lot.told then lot.told elseif lot.after_story then "这一处我一直给你留着，就等你准备好了再拿出来：{lot}。黄金车位，就在大门口。已经在应用里挂出来了，我没告诉别人。" -- one bubble
				else "我桌上刚收到一份新挂牌：{lot}。{blurb} 详情在应用里看。",
			link = "market",
		},
		{
			id = "full_" .. lot.id, matters = true, delay = 20, lot = lot,
			when = function(s, ctx)
				local n = ctx.slots(lot)
				return s.lots[lot.id] and n > 0 and used(s, lot.id) >= n
			end,
			preview = "{lot} 已满。",
			text = "{lot} 停满了。我认识个人，他认识个手里还有地的人。去看看挂牌列表。",
			link = "market",
		},
	}
end

local function all(ctx: Ctx): { any }
	local out = table.clone(FIXED)
	for _, l in ctx.lots do
		if not l.starter then for _, m in per_lot(l) do table.insert(out, m) end end
	end
	return out
end

local function find(ctx: Ctx, id: string): any?
	for _, m in all(ctx) do if m.id == id then return m end end
	return nil
end

-- Messages whose condition holds and that haven't arrived yet, in order.
function Messages.due(s: any, ctx: Ctx): { Due }
	local have = {}
	for _, m in s.msgs do have[m.id] = true end
	local out = {}
	for _, m in all(ctx) do
		if not have[m.id] then
			local ok, param = m.when(s, ctx)
			if ok then table.insert(out, { id = m.id, delay = m.delay, param = param }) end
		end
	end
	return out
end

-- Up to 0.17 Marv opened with his business idea (intro). Now he introduces himself first (house), and the LLC comes later
-- (pitch): a save that has both loses the old one. True if it did.
function Messages.tidy(s: any): boolean
	local intro, house = nil, false
	for i, m in s.msgs do if m.id == "intro" then intro = i elseif m.id == "house" then house = true end end
	if not (intro and house) then return false end
	table.remove(s.msgs, intro)
	return true
end

-- The texts that come with the starter space: what they change in the ledger. True if this is one.
function Messages.grants(id: string, s: any, ctx: Ctx): boolean
	if id ~= "house" and id ~= "house_too" then return false end
	for _, l in ctx.lots do if l.starter then s.lots[l.id] = true end end
	if id == "house" then s.gift = true end
	return true
end

-- How a text is filed, by what the player picked on the app's Settings page (State.texts): "u" comes in with a bubble, "r" only
-- waits in the app, "s" is never shown. It's filed either way: what a text gives or unlocks doesn't depend on seeing it.
-- matters: deliveries, money and lots. His comments (real_garages_marv) aren't sent at all unless all are wanted.
function Messages.filed_as(id: string, texts: string?, ctx: Ctx): string
	if not texts then return "u" end
	local m = find(ctx, id)
	if not (m and m.matters) then return "s" end
	return if texts == "none" then "r" else "u"
end

-- What arriving does to the ledger beyond the message itself: forming the LLC settles every listing already on
-- the market, so only lots added later are announced as new.
function Messages.settles(id: string, ctx: Ctx): { string }
	local out = {}
	if id == "llc" then
		for _, l in ctx.lots do if not l.starter and open(l, ctx) then table.insert(out, "listed_" .. l.id) end end
	end
	return out
end

-- gsub costs a step of VISE's 120,000 a frame for every character it goes through, a plain find costs none: look first.
function Messages.put(text: string, what: string, with: string): string
	if not string.find(text, what, 1, true) then return text end
	return (string.gsub(text, what, function() return with end))
end

local function fill(text: string, param: string?, lot: any?, ctx: Ctx?): string
	text = Messages.put(text, "{price}", (ctx and ctx.driver_price) or "手续费")
	text = Messages.put(text, "{lot}", (lot and lot.name) or param or "")
	text = Messages.put(text, "{id}", (lot and lot.id) or "")
	text = Messages.put(text, "{car}", param or "载具")
	text = Messages.put(text, "{blurb}", (lot and lot.blurb) or "")
	if string.find(text, "  ", 1, true) then text = string.gsub(text, "  +", " ") end
	return text
end

-- A message as the app and the notice show it, or nil for an id this version doesn't know.
function Messages.render(rec: { id: string, read: string, param: string? }, ctx: Ctx): any?
	local m = find(ctx, rec.id)
	if not m then return nil end
	local lot = m.lot
	if m.param_lot then
		for _, l in ctx.lots do if l.id == rec.param then lot = l end end
	end
	-- the preview is only the start of it: "..." says there's more to read
	local preview, text = fill(m.preview, rec.param, lot, ctx), fill(m.text, rec.param, lot, ctx)
	if preview ~= text then preview = string.gsub(preview, "%.*$", "") .. "..." end
	return {
		id = rec.id, read = rec.read == "r",
		preview = preview, text = text,
		link = if m.link and (not m.param_lot or lot) then fill(m.link, rec.param, lot) else nil,
	}
end

-- A text as the phone's Messages takes it: pieces of at most max bytes, broken after a sentence, else between words / UTF-8 chars.
local function utf8_safe_cut(s: string, limit: number): number
	if limit >= #s then return #s end
	local at = limit
	while at > 0 do
		local b = string.byte(s, at + 1)
		if not b or b < 0x80 or b >= 0xC0 then break end
		at -= 1
	end
	return at
end

function Messages.bubbles(text: string, max: number): { string }
	local out = {}
	local rest = text
	while #rest > max do
		local safe = utf8_safe_cut(rest, max)
		local cut = nil
		for i = safe, 1, -1 do
			-- a sentence ends here: ASCII mark + space, or CJK full-width sentence mark (3 bytes)
			if string.sub(rest, i + 1, i + 1) == " " and string.find(string.sub(rest, i, i), "[%.%?!]") then cut = i; break end
			if i >= 3 then
				local ch = string.sub(rest, i - 2, i)
				if ch == "。" or ch == "？" or ch == "！" or ch == "；" then cut = i; break end
			end
		end
		if not cut then
			local next_b = string.byte(rest, safe + 1)
			if next_b and next_b < 0x80 and next_b ~= 0x20 then
				for i = safe, math.max(1, safe - 24), -1 do
					if string.sub(rest, i + 1, i + 1) == " " then cut = i; break end
				end
			end
		end
		local at = cut or safe
		if at <= 0 then at = safe end
		table.insert(out, string.sub(rest, 1, at))
		rest = string.gsub(string.sub(rest, at + 1), "^ +", "")
	end
	if rest ~= "" then table.insert(out, rest) end
	return out
end

-- A conversation from its messages, oldest first: the newest that fit in keep bubbles, whole messages only.
function Messages.thread(texts: { string }, max: number, keep: number): { string }
	local groups, n = {}, 0
	for i = #texts, 1, -1 do
		local b = Messages.bubbles(texts[i], max)
		if n + #b > keep then break end
		n += #b
		table.insert(groups, 1, b)
	end
	local out = {}
	for _, b in groups do for _, line in b do table.insert(out, line) end end
	return out
end

return Messages
