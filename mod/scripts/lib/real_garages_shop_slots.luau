-- Real Garages VI: what Rafi can sell for a car: its slots, what fits them, engine and gearbox stages, armor.

local G = require("real_garages_game")
local Data = require("real_garages_data")
local Now = require("real_garages_shop_now")
local Names = require("real_garages_shop_names")
local Order = require("real_garages_order")
local Sunshine = require("real_garages_shop_sunshine")
local Parts = require("real_garages_shop_parts")
local Restore = require("real_garages_shop_restore")
local Wear = require("real_garages_wear")
local Paint = require("real_garages_shop_paint")
Paint.label(Names.preset_label)
Restore.label(Names.preset_label)

local Slots = {}

Slots.HIDE_GROUPS = { Advanced = true } -- rental, taxi ads, wear...: not things a mechanic sells
local GROUP_ORDER = { "Performance", "Presets", "Armor", "Body", "Wheels & Tires", "Paint & Wraps", "Lights", "Windows & Interior",
	"Plates", "Police & Emergency" }

-- "Must pick one" slots: a paint, colourway, tint or wheel look the car came without. Taking a part off doesn't redraw
-- the car (the game's, not ours: Kerosene's shop does the same, 2026-12-19), so once changed there's no going back to
-- the factory look in the shop: no Stock row, and the panel says so. A car put away and brought back looks stock again.
local function looks_only(slot: Parts.Slot): boolean
	if slot.group == "Paint & Wraps" or slot.group == "Wheels & Tires" then return true end
	local n = string.lower(slot.name)
	if Parts.is_kit(slot) then return true end -- a kit (tyres, rim size, suspension, handling): no taking it back off
	return string.find(n, "tint", 1, true) ~= nil or string.find(n, "colo", 1, true) ~= nil
end

-- A part of the car's own whose fitting shows the group's look again, for a page where nothing was on: the main paint, the
-- rims, else anything of the same group.
function Slots.redraw_part(s: any, slot: Parts.Slot): number?
	local any: number? = nil
	for _, other in s.by_group[slot.group] or {} do
		if other ~= slot and other.original ~= 0 and s.base and s.base[other.original] and not Parts.is_kit(other) then
			local n = string.lower(other.name)
			if string.find(n, "primary", 1, true) or n == "rims" or n == "wheels" then return other.original end
			any = any or other.original
		end
	end
	return any
end

-- A slot of the car's own that Kerosene's slot list doesn't name (2026-12-19: a Vitello has 459 slots, 196 named;
-- bumpers, diffusers, skirts and their materials were among the rest): named after its parts ("Front Bumper 02" ->
-- "Front Bumper"), in the group its name points to. nil when it offers nothing.
local BODY_WORDS = { "bumper", "skirt", "diffuser", "spoiler", "wing", "hood", "bonnet", "grille", "grill", "fender",
	"splitter", "roof", "mirror", "exhaust", "intake", "scoop", "vent", "arch", "door", "trunk", "boot", "bar", "rack",
	"bed", "panel", "lip", "canard", "louver", "louvre", "cage", "chassis", "bodywork", "kit",
	"保险杠", "侧裙", "扩散器", "尾翼", "引擎盖", "格栅", "翼子板", "车顶", "后视镜", "排气", "进气", "车门", "后备箱", "防撞", "货斗", "车身", "材质", "漆面" }
local unnamed_cache: { [number]: any } = {}

local function slot_label(name: string): string
	local n = string.gsub(name, "%s*%b()", "")
	n = string.gsub(n, "[%s%d]+$", "")
	return if #n > 0 then n else name
end

-- Slots Kerosene's list doesn't have whose game name we found (joaat of the name; "rims", "window_tints", "plate_base")
-- or whose parts say what they are: { group, name }.
-- Loose Cargo: junk in a pickup's bed or a car's trunk that presets bring and no shop lists, so it couldn't be taken out (user,
-- 2026-12-25: a Bison's "Propset Cargo 43"). Its page has every load the vehicle takes (gen_kitparts) and Empty. The game's
-- names for them say nothing, so they're Load 1, Load 2...
local CARGO = G.CARGO_SLOT
local MORE_SLOTS: { [number]: { string } } = {
	[0xF225A922] = { "Body", "Loose Cargo", "零散货物" }, -- (CARGO; gen_kitparts reads the number)
	[0x5FBD8E4D] = { "Wheels & Tires", "Rims", "轮毂" },
	[0x84FC20A8] = { "Windows & Interior", "Window Tint", "车窗贴膜" },
	[0xE6190438] = { "Plates", "Plate Mount", "车牌支架" },
	-- named in game by the user, or plain from their parts (2026-12-19, a Vitello)
	[0x0796D948] = { "Body", "Hood Catches", "引擎盖锁扣" },
	[0xFEE28844] = { "Windows & Interior", "Interior Trim", "内饰饰条" },
	[0x3997FAD5] = { "Windows & Interior", "Shifter Head", "换挡杆头" },
	[0x07E6C5F6] = { "Windows & Interior", "Seat Material", "座椅材质" },
	[0x2E3ACCE1] = { "Windows & Interior", "Upholstery Coverage", "内饰包覆范围" },
	[0xA239AC32] = { "Plates", "Plate Style", "车牌样式" },
	[0xDBA01671] = { "Lights", "Light Bulbs", "车灯灯泡" },
	-- body panel materials (Painted, Black Plastic, carbon weaves...), named in game by the user
	[0x0C11AE5A] = { "Body", "Front Bumper Material", "前保险杠材质" },
	[0x18EC47FB] = { "Body", "Rear Bumper Material", "后保险杠材质" },
	[0x0D18AAB9] = { "Body", "Mirror Material", "后视镜材质" },
	[0x138DFF3F] = { "Body", "Roof Material", "车顶材质" },
	[0x1B5879F1] = { "Body", "Spoiler Material", "尾翼材质" },
	[0x2D2757FB] = { "Body", "Exterior Trim Material", "外饰条材质" },
	[0xAD04B881] = { "Body", "Hood Material", "引擎盖材质" },
	[0x1713BFAF] = { "Wheels & Tires", "Brake Caliper Color", "刹车卡钳配色" },
	[0x9BBFB64C] = { "Paint & Wraps", "Preset Looks", "预设外观" }, -- the whole-build Presets have their own page (0.13.0)
	-- body parts, named in game by the user
	[0x473DDC0C] = { "Body", "Front Splitter", "前唇分流器" },
	[0x5A4394AB] = { "Body", "Side Skirts", "侧裙" },
	[0x75705483] = { "Windows & Interior", "Roll Cage", "防滚架" },
	[0xA44B452A] = { "Body", "Roof Scoop", "车顶进气口" },
	[0xB32AEA33] = { "Body", "Canards", "风刀" },
	[0xE646752C] = { "Body", "Rear Diffuser", "后扩散器" },
	[0xFF4FB4A6] = { "Body", "Roof Attachments", "车顶配件" },
	-- underglow colours (Blue / Cyan / Gold...), placed by the user; underglow itself isn't switched on from here yet
	[0x15CEB2AA] = { "Lights", "Rear Underglow Color", "后底盘灯配色" },
	[0x52B492A1] = { "Lights", "Front Underglow Color", "前底盘灯配色" },
	[0xD0A6F538] = { "Lights", "Side Underglow Color", "侧底盘灯配色" },
	-- named in game by the user on a Stockade (2026-12-22)
	[0x58EBCB76] = { "Paint & Wraps", "Frame Color", "车架配色" },
	[0xD0FABDA3] = { "Lights", "Turn Signal Tint", "转向灯熏黑" },
	[0xA4148D12] = { "Body", "Exhaust Tip Color", "排气尾嘴配色" }, -- named in game by the user on a Shifter (2026-12-22)
	-- from the names of their parts, for every page the game's shops list (2026-12-25)
	[0x47F5FA25] = { "Body", "Side Steps", "侧踏板" }, [0x86795AFC] = { "Body", "Bed Cage", "货斗防滚架" }, [0x731D1927] = { "Body", "Skid Plate", "底盘护板" },
	[0x2012E970] = { "Body", "Wheelie Bar", "防抬头杆" }, [0x170C3D78] = { "Body", "Mirrors", "后视镜" }, [0x5B2D3E8A] = { "Body", "Handguards", "护手罩" },
	[0xF8B27977] = { "Body", "Front Mudguard", "前挡泥板" }, [0x487B1907] = { "Body", "Rear Mudguard", "后挡泥板" }, [0xF9CD9857] = { "Body", "Sprocket", "链轮" },
	[0x278DD8A3] = { "Body", "Tank Cap", "油箱盖" }, [0xEFB569F5] = { "Plates", "Plate Position", "车牌位置" }, [0x626A2997] = { "Body", "Spare Wheel Mount", "备胎架" },
	[0x11480FE5] = { "Body", "Sump Guard", "油底壳护板" }, [0x0B6BE600] = { "Body", "Forks", "前叉" }, [0x06DEF7CD] = { "Body", "Windshield", "挡风玻璃" },
	[0xF28477CE] = { "Body", "Handlebars", "车把" }, [0x7BD41E6F] = { "Body", "Sissy Bar", "靠背架" }, [0x983BA8FD] = { "Body", "Rear Extras", "尾部配件" },
	[0x11E06EAD] = { "Body", "Drag Chute", "减速伞" }, [0x25A87527] = { "Windows & Interior", "Stitching Color", "缝线配色" },
	[0x1FA08033] = { "Body", "Fork & Handlebar Color", "前叉与车把配色" }, [0x977B3A4E] = { "Body", "Factory Fork Color", "原厂前叉配色" }, [0x2D2F5CAB] = { "Body", "Tow Charm (Front)", "前拖车挂饰" },
	[0x54376A3C] = { "Body", "Rear Fairing", "后整流罩" }, [0x2C78798F] = { "Body", "Front Fairing", "前整流罩" }, [0x050257B2] = { "Body", "Truck Nuts", "车尾挂饰" },
	[0x4E618BCE] = { "Body", "Nerf Bars", "防撞踏杆" }, [0x7570E9F7] = { "Body", "Mast", "桅杆" }, [0x315DDFC7] = { "Body", "Exterior Finish", "外观表面质感" },
	[0xAE729CC4] = { "Wheels & Tires", "Aero Cover Kit", "气动轮罩套件" }, [0x924525B6] = { "Windows & Interior", "Engine Bay Finish", "机舱表面质感" },
	[0xF0C79F47] = { "Windows & Interior", "Engine Finish", "发动机表面质感" },
	-- pages no shop has at all, named after their parts (2026-12-25: Rafi sells whatever a vehicle takes)
	[0x5BF3AA11] = { "Windows & Interior", "Left Front Seat", "左前座椅" }, [0xB05E2751] = { "Windows & Interior", "Right Front Seat", "右前座椅" },
	[0xD628C6AD] = { "Windows & Interior", "Interior Fittings", "内饰配件" }, [0x41842DC9] = { "Windows & Interior", "Center Console", "中控台" },
	[0xBE7E6E4D] = { "Body", "Outboard Motor", "舷外机" }, [0xF7DF3BD4] = { "Body", "Grille", "进气格栅" }, [0x707A6C65] = { "Body", "Utility Rack", "多功能置物架" },
	[0xE07D65E0] = { "Body", "Mudflaps", "挡泥板" }, [0xBA841972] = { "Body", "Other Mudflaps", "其他挡泥板" }, [0x9233BA5E] = { "Body", "Aerial Mount", "天线底座" },
	[0xE8EA14FC] = { "Body", "Truck Bed Fittings", "货斗配件" }, [0x6C83DBDB] = { "Body", "Other Bed Fittings", "其他货斗配件" }, [0x6E5E9918] = { "Body", "Roof Extension", "车顶延伸件" },
	[0x18729F39] = { "Body", "Rear Box", "车尾货箱" }, [0xC62A212A] = { "Body", "Wheel Arches", "轮眉" }, [0x8D0CF489] = { "Body", "Rear Intake", "后进气口" },
	[0x794FFFD3] = { "Wheels & Tires", "Front Aero Cover", "前气动轮罩" }, [0x9E5F49F1] = { "Wheels & Tires", "Rear Aero Cover", "后气动轮罩" },
	[0x428C78D4] = { "Paint & Wraps", "Truck Back Graffiti", "卡车车尾涂鸦" }, [0xF77D2A3E] = { "Police & Emergency", "Turret", "车载炮塔" },
	[0xDAF5042E] = { "Police & Emergency", "Utility Mount", "多功能挂载架" }, [0x3B15E7E2] = { "Police & Emergency", "Siren Bar", "警灯条" },
	[0x85BE39BE] = { "Wheels & Tires", "Tire Look", "轮胎外观" }, [0xC98DBEA6] = { "Wheels & Tires", "Calipers (Rear)", "后刹车卡钳" },
	[0x98B9B49A] = { "Wheels & Tires", "Calipers (Front)", "前刹车卡钳" }, [0xEE557CC2] = { "Wheels & Tires", "Brake Discs (Rear)", "后刹车盘" }, [0xD76A707F] = { "Body", "Shock Reservoir Color", "减震副油壶配色" },
	[0x3932473B] = { "Police & Emergency", "Plate Reader", "车牌识别仪" }, [0xF1EA1F74] = { "Police & Emergency", "Siren Lights", "警灯" },
}

-- Slots never shown: 9BBFB64C is a preset system (27 unnamed parts): each one repaints the car and swaps its suspension
-- kits, and they pile on each other as you browse (user, 2026-12-19).
local HIDE_SLOTS: { [number]: boolean } = {}

local function unnamed_slot(car: string, hash: number, takes: boolean): any
	if HIDE_SLOTS[hash] then return nil end
	local parts = G.slot_parts(car, hash)
	local known = MORE_SLOTS[hash]
	if not parts or (#parts == 0 and not (known and takes)) then return nil end
	if not known then
		-- nothing in it has a name: a list of numbers says nothing to a player (user, 2026-12-25)
		local named = false
		for _, x in parts do if not Names.nameless(x) then named = true; break end end
		if not named then
			if not unnamed_cache[hash] then
				unnamed_cache[hash] = true
				Now.say(string.format("left out: slot %08X, %d parts without a name (%08X)", hash, #parts, parts[1]))
			end
			return nil
		end
	end
	if known then return { group = known[1], name = known[2], label = known[3] or known[2], found = true } end
	local label = string.format("未命名 %04X：", hash // 65536) .. slot_label(Names.part_name(parts[1]))
		.. (if #parts > 1 then " 等" else "")
	if Names.nameless(parts[1]) then label = string.format("未命名槽位 %08X", hash) end
	local low, group = string.lower(label), "More Parts"
	for _, w in BODY_WORDS do
		if string.find(low, w, 1, true) then group = "Body"; break end
	end
	if string.find(low, "material", 1, true) or string.find(low, "finish", 1, true) then group = "Body" end
	local si = { group = group, name = label, label = label, found = true }
	if not unnamed_cache[hash] then
		unnamed_cache[hash] = si
		local some = {}
		for i = 1, math.min(#parts, 6) do table.insert(some, Names.part_name(parts[i])) end
		Now.say(string.format("unnamed slot %08X: %d parts, shown as %s > %s: %s", hash, #parts, group, label,
			table.concat(some, " | ")))
	end
	return si
end

-- The model scan: every part the model's factory looks use across all its kits (Kerosene's data, generated into
-- real_garages_modelparts_0..7), sorted by slot (the game's item->slot native) a batch a frame while the screen is
-- black; build_slots offers them in slots the shop's list call left empty. That call only gives parts with a shop
-- category, so a Mule's Truck Bed came back empty, and the game's kit list and model slot catalog didn't have them
-- either (2026-12-19). Some are another kit's, which the fit call refuses: a preview that doesn't show marks it.
local KIT_PER_TICK = 1500
Slots.scan = nil :: any
Slots.won_t_fit = {} :: { [number]: boolean }

-- The second livery layer stays shut until a livery opens it, and all of it read WON'T FIT (user, 2026-12-25). With something on it
-- it's open, whatever the game says.
local LAYER_2 = 0x46268FEE
function Slots.shut(car: string, slot: Parts.Slot): boolean
	return slot.hash == LAYER_2 and slot.original == 0 and G.slot_locked(car, slot.hash)
end
local model_parts: { [number]: any } = {}

local function model_part_list(name: string): { number }
	local b = 0
	for i = 1, #name do b += string.byte(name, i) end
	b %= 8
	if model_parts[b] == nil then
		local ok, t = pcall(require, "real_garages_modelparts_" .. b)
		model_parts[b] = if ok and type(t) == "table" then t else false
		if not ok then Now.say("model parts " .. b .. " didn't load: " .. tostring(t)) end
	end
	local t = model_parts[b]
	local s = if t then t[name] else nil
	local out = {}
	if type(s) == "string" then
		for h in string.gmatch(s, "%x+") do table.insert(out, tonumber(h, 16) :: number) end
	end
	return out
end

-- What Rafi offers beyond the game's shop lists: every part the vehicle's own kit takes (Slots.fill, below), and the game's
-- generic engine and transmission upgrades for land vehicles whose shop has none (real_garages_extras). The fit call has no kit check
-- (docs/research/mod-parts.md); these engine stages are the ones without an engine family's own sound record.
local ENGINE_SLOT, GEARBOX_SLOT = 0x1324C9DA, 0x03BC4FB4
local ENGINE_STAGES = { 0x13910C13, 0x21D5A89C, 0xEAB2BA57, 0x390A5705 }
local GEARBOX_LEVELS = { 0xFB581211, 0x31CA7EF5, 0x20D4DD0A }
for i, x in ENGINE_STAGES do Names.preset_label[x] = "发动机升级 " .. i .. " 级" end
-- Armor (2026-12-22): the game's own armour parts, which no shop lists; plain parts, so they're saved and refunded like
-- any other. Only with armored_vehicles=yes in the settings file: strong, and not something the game sells. For land vehicles; a motorcycle has no panels or glass to speak of, only tires.
Slots.ARMOR = {
	{ slot = 0x76694229, name = "Body Armor", label = "车身装甲", parts = { 0xCDFB47AB, 0xDB37E224, 0xF9951EE2, 0x06F8B9A9 },
		labels = { "车身装甲 1 级", "车身装甲 2 级", "车身装甲 3 级", "车身装甲 4 级" } },
	{ slot = 0xC496B855, name = "Bulletproof Tires", label = "防弹轮胎", parts = { 0x814A5969 }, labels = { "防弹轮胎" }, bikes = true },
	{ slot = 0xBF7DCC43, name = "Bulletproof Glass", label = "防弹玻璃", parts = { 0xB8F23806 }, labels = { "防弹玻璃" } },
}
Slots.armor_price = {} :: { [number]: number } -- by part: flat prices, whatever the car
do
	local p = Data.garage.prices.armor
	for i, x in Slots.ARMOR[1].parts do Slots.armor_price[x] = p.body[i] end
	Slots.armor_price[Slots.ARMOR[2].parts[1]], Slots.armor_price[Slots.ARMOR[3].parts[1]] = p.tires, p.glass
end
local NO_ARMOR = { ["Boats"] = true, ["Planes"] = true, ["Helicopters"] = true, ["Trailers & Trains"] = true }
local armor_slot: { [number]: any } = {}
for _, a in Slots.ARMOR do
	armor_slot[a.slot] = a
	Names.SLOT_INFO[a.slot] = { group = "Armor", name = a.name, label = a.label }
	for i, x in a.parts do Names.preset_label[x] = a.labels[i] end
end

local function armor_for(class: string?, hash: number): any
	local a = armor_slot[hash]
	if not a or not class or NO_ARMOR[class] or (class == "Motorcycles & Bicycles" and not a.bikes) then return nil end
	return a
end

-- slots whose nameless parts are numbered ("涂装 12") rather than shown by hash
-- A boat's loads with scuba gear you can use: Sunshine sells it too (real_garages_gear), so here it has its name and the same price (user,
-- 2026-12-28: it was a "Load 4" at $150, and any other load took off what was paid for).
Slots.scuba = table.clone(Data.scuba.others) :: { [number]: boolean }
local scuba_own: { [number]: boolean } = {} -- the one of each boat that Sunshine sells
for _, x in Data.scuba.parts do Slots.scuba[x], scuba_own[x] = true, true end
-- on: the parts that are the vehicle's own (a set)
function Slots.has_scuba(on: { [number]: any }?): boolean
	for x in on or {} do if Slots.scuba[x] then return true end end
	return false
end
local NUMBERED: { [number]: string } = { [0x805D8F10] = "涂装", [0x46268FEE] = "涂装", [0xD0FABDA3] = "转向灯熏黑", [CARGO] = "货物" }
-- Of the parts the model's looks use on any of its kits, only those with a name: the others may be another kit's. What its own
-- kit takes is all listed, named or not (Slots.fill).
local function worth_it(hash: number, x: number): boolean
	return NUMBERED[hash] ~= nil or hash == Names.SETUP_SLOT or hash == Parts.PRESET_SLOT or not Names.nameless(x)
end
local extras: any = nil

-- Every part a model's own kit takes that no shop lists (user, 2026-12-25: he sells anything compatible), by slot. A page can have
-- over a thousand, so they're only split up when it's opened (Slots.fill).
local function kit_parts(name: string?): { [number]: { string } }
	local out: { [number]: { string } } = {}
	if not name then return out end
	local ok, models = pcall(require, "real_garages_kitparts_m0")
	local ok2, shared = pcall(require, "real_garages_kitparts_0")
	if not (ok and ok2) then Now.say("kit parts didn't load: " .. tostring(if ok then shared else models)); return out end
	local s = models[name]
	if type(s) ~= "string" then return out end
	local at = 1
	while at <= #s do
		local stop = string.find(s, " ", at, true) or #s + 1
		local word = string.sub(s, at, stop - 1)
		local list = if #word < 8 then shared[tonumber(word)] else word
		if list then
			local slot = tonumber(string.sub(list, 1, 8), 16) :: number
			local l = out[slot]
			if not l then l = {}; out[slot] = l end
			table.insert(l, list)
		end
		at = stop + 1
	end
	return out
end

-- "Center Caps" -> "Center Cap 12", for a part without a name
local function one_of(page: string): string
	return (string.gsub(page, "([^siu])s$", "%1"))
end

-- Puts a page in order as it's opened, once (user, 2026-12-26: the shop's order is random). Not the paints, which have pages of their
-- own, nor pages in an order we gave them: liveries and loads by number, setups from mild to strong, armor by level, the presets.
function Slots.arrange(slot: any)
	if slot.arranged then return end
	slot.arranged = true
	if slot.one_price or slot.paint or NUMBERED[slot.hash] or slot.hash == Names.SETUP_SLOT or slot.hash == Parts.PRESET_SLOT or armor_slot[slot.hash]
		or Paint.is_bundle(slot.hash) then return end
	-- a size doesn't change the price: without this the last on the page would cost the most
	if Order.arrange(slot.parts, Names.part_name, function(x) return Names.preset_label[x] ~= nil end, function(x) return x == slot.original or x == slot.on end) then
		slot.one_price = true
	end
end

-- The rest of a page, when it's opened: what the vehicle takes that no shop lists. on_car: to tell what's fitted among them.
function Slots.fill(slot: any, on_car: { [number]: boolean }?)
	local kit = slot.kit
	if not kit then return end
	slot.kit = nil
	local parts, have = slot.parts, {}
	if slot.hash == CARGO then
		-- what's in goes where it belongs in the list, or every load has another number once one is in
		local own = string.format("%08X", slot.original)
		for _, list in kit do
			for at = 9, #list do
				if string.sub(list, at, at + 7) == own then table.clear(parts); break end
			end
		end
	end
	for _, x in parts do have[x] = true end
	local was, label = #parts, NUMBERED[slot.hash] or one_of(Names.slot_label(slot))
	for pass = 1, 2 do -- those with a name first
		for _, list in kit do
			local dash = string.find(list, "-", 1, true) or #list + 1
			for at = if pass == 1 then 9 else dash + 1, if pass == 1 then dash - 1 else #list, 8 do
				local x = tonumber(string.sub(list, at, at + 7), 16)
				if x and not have[x] and (x == slot.original or (on_car and on_car[x]) or not Order.does_nothing(x, slot.original)) then
					have[x] = true
					table.insert(parts, x)
					if on_car and on_car[x] and slot.original == 0 then slot.original, slot.on, slot.no_stock = x, x, false end
				end
				if x and have[x] and (pass == 2 or slot.hash == CARGO) then
					local i = table.find(parts, x)
					Names.preset_label[x] = if scuba_own[x] then "潜水装备" else label .. " " .. tostring(i) .. (if Slots.scuba[x] then "（含潜水装备）" else "")
				end
			end
		end
	end
	if slot.hash == Names.SETUP_SLOT then slot.parts = Names.sort_setups(parts) end
	Now.say(string.format("%s (%08X): %d parts, %d of them in no shop", slot.name, slot.hash, #parts, #parts - was))
end

-- What a vehicle can do without (user, 2026-12-25): the game's own parts without a model, which only hide pieces by name.
-- Mirrors: cars and motorcycles name theirs the same. The plate holder, on motorcycles (a tail tidy delete): a plate position without
-- a bracket, no plate and no mount, and NO_TAIL, a part no vehicle has: rgvi-loadout 2.6.0 has it hide the bracket and turn signals.
local PLATE_POSITION, PLATE_STYLE, PLATE_MOUNT, MIRRORS = 0xEFB569F5, 0xA239AC32, 0xE6190438, 0x170C3D78
Slots.NO_PLATE, Slots.NO_MOUNT, Slots.NO_MIRRORS = 0xFE83473C, 0x20D7CFAA, 0xEAB1EA41
Slots.NO_TAIL = 0x91532B00
Names.preset_label[Slots.NO_PLATE], Names.preset_label[Slots.NO_MOUNT] = "无车牌支架", "无支架"
Names.preset_label[Slots.NO_MIRRORS] = "无后视镜"
Names.preset_label[0xBCBD9F97], Names.preset_label[0x92514AA7] = "无左后视镜", "无右后视镜"

local function without(slot: any, class: string?)
	if class ~= "Motorcycles & Bicycles" then return end
	local first = if slot.hash == PLATE_POSITION then Slots.NO_PLATE elseif slot.hash == PLATE_MOUNT then Slots.NO_MOUNT
		elseif slot.hash == MIRRORS then Slots.NO_MIRRORS else nil
	if first then
		local i = table.find(slot.parts, first)
		if i then table.remove(slot.parts, i) end
		table.insert(slot.parts, 1, first)
		slot.extra = true
	end
	if slot.hash == PLATE_POSITION then
		slot.with = { item = Slots.NO_PLATE, part = Slots.NO_TAIL, clears = { [PLATE_STYLE] = true, [PLATE_MOUNT] = true } }
	elseif slot.hash == PLATE_STYLE then
		slot.stock = "无车牌"
	end
end

local function extras_for(name: string?): { engine: boolean, gearbox: boolean }
	if extras == nil then
		local ok, t = pcall(require, "real_garages_extras")
		extras = if ok and type(t) == "table" then t else {}
		if not ok then Now.say("extras didn't load: " .. tostring(t)) end
	end
	local out = { engine = false, gearbox = false }
	local s = if name then extras[name] else nil
	if type(s) ~= "string" then return out end
	out.engine, out.gearbox = string.find(s, "E", 1, true) ~= nil, string.find(s, "T", 1, true) ~= nil
	return out
end

function Slots.start_scan(car: string)
	local p = Sunshine.garage(car) or {}
	local items = if p.model_name then model_part_list(p.model_name) else {}
	Slots.scan = { car = car, items = items, i = 1, by_slot = {}, done = false }
	Now.say(string.format("model parts: %d for %s", #items, tostring(p.model_name)))
end

function Slots.tick_scan()
	if not Slots.scan or Slots.scan.done then return end
	local items, by_slot = Slots.scan.items, Slots.scan.by_slot
	local stop = math.min(#items, Slots.scan.i + KIT_PER_TICK - 1)
	for k = Slots.scan.i, stop do
		local x = items[k]
		local sl = G.slot_of_part(x)
		if sl ~= 0 then
			local l = by_slot[sl]
			if not l then l = {}; by_slot[sl] = l end
			table.insert(l, x)
		end
	end
	Slots.scan.i = stop + 1
	if Slots.scan.i > #items then Slots.scan.done = true end
end

-- The paint pages: the game's own named colors, a paint at a time. They stand in for the loose colors the presets are built
-- from, which the shop never sells and which left the shift color of a pearl or flip finish as it was (user, 2026-12-25).
local PAINT_TYPE = 0x1B060A0C
local PAINT_SLOTS: { [number]: boolean } = {}
for own, page in Paint.PAGES do PAINT_SLOTS[own], PAINT_SLOTS[page.hash] = true, true end

local function paint_slot(car: string, hash: number, on_car: { [number]: boolean }, fitted: { [number]: number }): Parts.Slot?
	local page = Paint.PAGES[hash]
	if not page then return nil end
	local list = Paint.list(page)
	local original = Paint.on(page.hash, on_car)
	if original == 0 then
		for _, x in list do if on_car[x] then original = x; break end end
	end
	if original == 0 and on_car[fitted[hash] or 0] then
		original = fitted[hash] -- one the shops don't sell (a build's own): listed all the same
		table.insert(list, original)
	end
	if original == 0 then return nil end -- no such paint on this vehicle
	return { hash = page.hash, name = page.name, label = page.label, group = "Paint & Wraps", parts = list, original = original, on = original,
		no_stock = true, tried = {}, sweeps = {}, extra = true, one_price = page.kind ~= "finish", paint = page }
end

function Slots.build_slots(car: string): ({ string }, { [string]: { Parts.Slot } }, number)
	local groups, by_group, count = {}, {}, 0
	-- what each slot came in with: the game's list of parts on the car (the slot reader often can't answer)
	local fitted = G.fitted(car) or {}
	local on_car: { [number]: boolean } = {}
	local n_on = 0
	for _, x in G.parts_on(car) or {} do on_car[x] = true; n_on += 1 end
	Now.say(string.format("car has %d parts the game lists", n_on))
	local found = 0
	local papers = Sunshine.garage(car) or {}
	local more = extras_for(papers.model_name)
	local takes = kit_parts(papers.model_name)
	local all = G.slots_of(car)
	for _, a in Slots.ARMOR do
		if not table.find(all, a.slot) then table.insert(all, a.slot) end
	end
	if (fitted[CARGO] or takes[CARGO]) and not table.find(all, CARGO) then table.insert(all, CARGO) end
	for own in Paint.PAGES do if not table.find(all, own) then table.insert(all, own) end end
	local kind = G.model_type(G.model(car))
	local flies = kind == "heli" or kind == "plane"
	for _, hash in all do
		if flies and (Data.armed.slots[hash] or hash == Data.armed.light) then continue end -- guns and searchlights come with a whole build, on a fresh one (Swap.needs_new_car)
		local paint_page = paint_slot(car, hash, on_car, fitted)
		if paint_page then
			local list = by_group[paint_page.group]
			if not list then list = {}; by_group[paint_page.group] = list end
			table.insert(list, paint_page)
			count += 1
			continue
		end
		local loaded = hash == CARGO and fitted[hash] ~= nil
		local si = Names.SLOT_INFO[hash] or unnamed_slot(car, hash, takes[hash] ~= nil or loaded)
		if Restore.is_wear(hash) then si = nil end -- under Rafi's Services
		if PAINT_SLOTS[hash] then si = nil end -- its page is the premix's, or there's no such paint on this vehicle
		if si and si.found then found += 1 end
		if si and not Slots.HIDE_GROUPS[si.group] and not (armor_slot[hash] and not papers.armor) and hash ~= G.TRACKER_SLOT then -- a tracker is Rafi's paid job, not a part
			local parts, why = G.slot_parts(car, hash)
			if parts == nil then
				-- the game's list call failed: stop at once (repeated faults can take the game down)
				Now.say(string.format("the parts list failed on slot %08X (%s): giving up on this car", hash, tostring(why)))
				return {}, {}, 0
			end
			local extra = false
			local armor = armor_for(papers.class, hash)
			if armor then
				-- whatever the shop has for the slot, then ours (one that doesn't go on is marked WON'T FIT)
				local list = table.clone(parts)
				for _, x in armor.parts do if not table.find(list, x) then table.insert(list, x) end end
				Now.say(string.format("%s (%08X): %d from the shop, %d with ours", armor.name, hash, #parts, #list))
				parts, extra = list, true
			elseif (hash == ENGINE_SLOT and more.engine) or (hash == GEARBOX_SLOT and more.gearbox) then
				parts = table.clone(if hash == ENGINE_SLOT then ENGINE_STAGES else GEARBOX_LEVELS)
				extra = true
				Now.say(string.format("%s (%08X): the generic upgrades, the shop has none", si.name, hash))
			end
			local kit = takes[hash]
			if kit then extra = true end
			if #parts == 0 and hash ~= CARGO and Slots.scan and Slots.scan.done and Slots.scan.car == car and Slots.scan.by_slot[hash] then
				parts = {}
				for _, x in Slots.scan.by_slot[hash] do
					if not Slots.won_t_fit[x] and worth_it(hash, x) then table.insert(parts, x) end
				end
				table.sort(parts, function(a, b) return Names.part_name(a) < Names.part_name(b) end)
				extra = #parts > 0
				Now.say(string.format("%s (%08X): %d parts from the model's looks", si.name, hash, #parts))
			end
			if #parts > 0 and Paint.add_materials(hash, parts, on_car) > 0 then extra = true end
			parts = Paint.wheel_parts(hash, parts)
			if hash == Names.SETUP_SLOT then parts = Names.sort_setups(parts) end
			parts, kit = Order.worth_selling(parts, kit, fitted[hash] or 0)
			local title, label_zh = si.name, si.label or si.name
			if hash == Names.TOWING_SLOT then
				-- a truck's page has its winch too, and that's at the front
				local winch = false
				for _, x in parts do
					local pn = Names.part_name(x)
					if string.find(pn, "绞盘", 1, true) or string.find(pn, "Winch", 1, true) then winch = true; break end
				end
				if not winch then title, label_zh = "Towing (Rear)", "拖车钩（后）" end
			end
			if #parts > 0 or kit or loaded then
				if hash == Parts.PRESET_SLOT then
					for i, x in parts do
						if Names.nameless(x) then Names.preset_label[x] = "预设外观 " .. i end
					end
				end
				local label = NUMBERED[hash]
				if label then
					for i, x in parts do
						if Names.nameless(x) then Names.preset_label[x] = label .. " " .. i end
					end
				end
				-- (the wheels' colors are sold in the paint shop, and still count as wheels: the camera goes there)
				local under = if Paint.on_wheels(hash) then "Paint & Wraps" else si.group
				local list = by_group[under]
				if not list then list = {}; by_group[under] = list end
				table.insert(list, { hash = hash, name = title, label = label_zh, group = si.group, parts = parts,
					original = fitted[hash] or G.part_in(car, hash), on = 0, no_stock = false, tried = {}, sweeps = {},
					extra = extra, kit = kit })
				-- the slot's own list says best which of the car's parts sits here (the item->slot native's answers
				-- didn't match the shop's slot hashes: Factory Rims read as empty on a Stanier, 2026-12-19)
				for _, x in parts do
					if on_car[x] then list[#list].original = x; break end
				end
				local made = list[#list]
				-- what's fitted is always on its own page: a preset can bring one the shop leaves out (a Cheetah's Intake 4)
				if on_car[made.original] and not table.find(parts, made.original) then
					table.insert(parts, made.original)
					Now.say(string.format("%s (%08X): listed what's fitted, %s (%08X)", si.name, hash, Names.part_name(made.original), made.original))
				end
				if Paint.is_bundle(hash) then
					made.original, made.one_price = Paint.on(hash, on_car), hash ~= PAINT_TYPE and hash ~= Paint.RIM_TYPE and hash ~= Paint.RIM_LAYOUT
					made.extra = not Paint.on_wheels(hash) -- (the game's own list for the wheels: all of it fits)
				end
				if made.original ~= 0 and Names.nameless(made.original) then Names.preset_label[made.original] = "原车自带" end
				without(made, papers.class)
				if hash == CARGO then
					made.stock, made.one_price = "清空", true
					if made.original ~= 0 then Names.preset_label[made.original] = if Slots.scuba[made.original] then "潜水装备" else "已装载" end -- (its number comes as the page opens)
				end
				made.on = made.original
				made.no_stock = Paint.is_bundle(hash) or (made.original == 0 and looks_only(made))
				list[#list].on = list[#list].original
				count += 1
			end
		end
	end
	for _, g in GROUP_ORDER do if by_group[g] then table.insert(groups, g) end end
	for g in by_group do if not table.find(groups, g) then table.insert(groups, g) end end
	for _, list in by_group do table.sort(list, function(a, b) return a.name < b.name end) end
	-- (what's worn is under Rafi's Services, not among the groups)
	local worn = Restore.slots(on_car, Wear[papers.model_name or ""])
	local bare = {}
	for _, slot in worn do if slot.original == 0 then table.insert(bare, slot.place) end end
	if #bare > 0 then Now.say("no wear of its own on: " .. table.concat(bare, ", ")) end
	if #worn > 0 then by_group[Restore.GROUP] = worn; count += #worn end
	return groups, by_group, count
end

return Slots
