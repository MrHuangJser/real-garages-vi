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
local Panels = require("real_garages_shop_panels")
local Lang = require("real_garages_lang")
local Sections = require("real_garages_shop_sections")
local COLORPARTS: { same: { [number]: boolean }, seen: { [number]: number } } = require("real_garages_colorparts")
local T = Lang.t
Paint.label(Names.preset_label)
Panels.label(Names.preset_label)
Restore.label(Names.preset_label)

local Slots = {}

Slots.HIDE_GROUPS = { Advanced = true } -- rental, taxi ads, wear...: not things a mechanic sells
local GROUP_ORDER = { "Performance", "Presets", "Armor", "Body", "Wheels & Tires", "Paint & Wraps", "Lights", "Windows & Interior",
	"Plates", "Police & Emergency" }

-- "Must pick one" slots: a paint, colourway, tint or wheel look the car came without. Taking a part off doesn't redraw
-- the car (the game's, not ours: Kerosene's shop does the same, 2026-12-19), so once changed there's no going back to
-- the factory look in the shop: no Stock row, and the panel says so. A car put away and brought back looks stock again.
local COMES_OFF: { [number]: boolean } = {} -- pages added in 0.34.0 whose parts can be taken off again
local function looks_only(slot: Parts.Slot): boolean
	if COMES_OFF[slot.hash] then return false end
	if slot.group == "Paint & Wraps" or slot.group == "Wheels & Tires" then return true end
	local n = string.lower(slot.name)
	if Parts.is_kit(slot) then return true end -- a kit (tyres, rim size, suspension, handling): no taking it back off
	return string.find(n, "tint", 1, true) ~= nil or string.find(n, "colo", 1, true) ~= nil
end

Slots.NO_WHEELS = 0x975AC445
-- Wheel pages that get a Stock row all the same (user, 2026-12-30): with the part off, the car's own rims fitted again redraw it.
-- Wheel Size, Wheel Width, Track Width, Rim Offset, Camber and Wheel Spacing (all, front, rear), Ride Height (all, front, rear), Rim Size (front, rear), Tires (Rear).
local REDRAWN: { [number]: boolean } = {}
for _, h in { 0x70CC453C, 0x011A656D, 0xF58F0E57, 0xAFF34718, 0x5B3D6626, 0x3E67C803, 0x2709D15C, 0x45331854, 0x7C20A488, 0x6132676B, 0x53C722E4, 0x3DB98196,
	0x22102152, 0xF75A745A, 0x96C92330, 0x8B99C9BC, 0xE2CC7268, 0x79259AC6, 0xC603838C, 0x8CBB1281, 0xE6DE018F, 0x5DABD1FE, 0xD2BA6A19, 0x113E14BB } do REDRAWN[h] = true end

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

-- A page opens: whether it has a Stock row, now that it's known what would redraw the car.
function Slots.stock_row(s: any, slot: any)
	if REDRAWN[slot.hash] and Slots.redraw_part(s, slot) then slot.no_stock, slot.redraw = false, true end
end

-- A slot of the car's own that Kerosene's slot list doesn't name (2026-12-19: a Vitello has 459 slots, 196 named;
-- bumpers, diffusers, skirts and their materials were among the rest): named after its parts ("Front Bumper 02" ->
-- "Front Bumper"), in the group its name points to. nil when it offers nothing.
local BODY_WORDS = { "bumper", "skirt", "diffuser", "spoiler", "wing", "hood", "bonnet", "grille", "grill", "fender",
	"splitter", "roof", "mirror", "exhaust", "intake", "scoop", "vent", "arch", "door", "trunk", "boot", "bar", "rack",
	"bed", "panel", "lip", "canard", "louver", "louvre", "cage", "chassis", "bodywork", "kit" }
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
local MORE_SLOTS: { [number]: { any } } = {
	[0xF225A922] = { "Body", "Loose Cargo" }, -- (CARGO; gen_kitparts reads the number)
	[0x5FBD8E4D] = { "Wheels & Tires", "Rims" },
	[0x84FC20A8] = { "Windows & Interior", "Window Tint" },
	[0xE6190438] = { "Plates", "Plate Mount" },
	-- named in game by the user, or plain from their parts (2026-12-19, a Vitello)
	[0x0796D948] = { "Body", "Hood Catches" },
	[0xFEE28844] = { "Windows & Interior", "Interior Trim" },
	[0x3997FAD5] = { "Windows & Interior", "Shifter Head" },
	[0x07E6C5F6] = { "Windows & Interior", "Seat Material" },
	[0x2E3ACCE1] = { "Windows & Interior", "Upholstery Coverage" },
	[0xA239AC32] = { "Plates", "Plate Style" },
	[0xDBA01671] = { "Lights", "Light Bulbs" },
	-- body panel materials (Painted, Black Plastic, carbon weaves...), named in game by the user
	[0x0C11AE5A] = { "Body", "Front Bumper Material" },
	[0x18EC47FB] = { "Body", "Rear Bumper Material" },
	[0x0D18AAB9] = { "Body", "Mirror Material" },
	[0x138DFF3F] = { "Body", "Roof Material" },
	[0x1B5879F1] = { "Body", "Spoiler Material" },
	[0x2D2757FB] = { "Body", "Exterior Trim Material" },
	[0xAD04B881] = { "Body", "Hood Material" },
	[0x1713BFAF] = { "Wheels & Tires", "Brake Caliper Color" },
	[0x9BBFB64C] = { "Paint & Wraps", "Preset Looks" }, -- the whole-build Presets have their own page (0.13.0)
	-- body parts, named in game by the user
	[0x473DDC0C] = { "Body", "Front Splitter" },
	[0x5A4394AB] = { "Body", "Side Skirts" },
	[0x75705483] = { "Windows & Interior", "Roll Cage" },
	[0xA44B452A] = { "Body", "Roof Scoop" },
	[0xB32AEA33] = { "Body", "Canards" },
	[0xE646752C] = { "Body", "Rear Diffuser" },
	[0xFF4FB4A6] = { "Body", "Roof Attachments" },
	-- underglow colours (Blue / Cyan / Gold...), placed by the user; underglow itself isn't switched on from here yet
	[0x15CEB2AA] = { "Lights", "Rear Underglow Color" },
	[0x52B492A1] = { "Lights", "Front Underglow Color" },
	[0xD0A6F538] = { "Lights", "Side Underglow Color" },
	-- named in game by the user on a Stockade (2026-12-22)
	[0x58EBCB76] = { "Paint & Wraps", "Frame Color" },
	[0xD0FABDA3] = { "Lights", "Turn Signal Tint" },
	[0xA4148D12] = { "Body", "Exhaust Tip Color" }, -- named in game by the user on a Shifter (2026-12-22)
	-- from the names of their parts, for every page the game's shops list (2026-12-25)
	[0x47F5FA25] = { "Body", "Side Steps" }, [0x86795AFC] = { "Body", "Bed Cage" }, [0x731D1927] = { "Body", "Skid Plate" },
	[0x2012E970] = { "Body", "Wheelie Bar" }, [0x170C3D78] = { "Body", "Mirrors" }, [0x5B2D3E8A] = { "Body", "Handguards" },
	[0xF8B27977] = { "Body", "Front Mudguard" }, [0x487B1907] = { "Body", "Rear Mudguard" }, [0xF9CD9857] = { "Body", "Sprocket" },
	[0x278DD8A3] = { "Body", "Tank Cap" }, [0xEFB569F5] = { "Plates", "Plate Position" }, [0x626A2997] = { "Body", "Spare Wheel Mount" },
	[0x11480FE5] = { "Body", "Sump Guard" }, [0x0B6BE600] = { "Body", "Forks" }, [0x06DEF7CD] = { "Body", "Windshield" },
	[0xF28477CE] = { "Body", "Handlebars" }, [0x7BD41E6F] = { "Body", "Sissy Bar" }, [0x983BA8FD] = { "Body", "Rear Extras" },
	[0x11E06EAD] = { "Body", "Drag Chute" }, [0x25A87527] = { "Windows & Interior", "Stitching Color" },
	[0x1FA08033] = { "Body", "Fork & Handlebar Color" }, [0x977B3A4E] = { "Body", "Factory Fork Color" }, [0x2D2F5CAB] = { "Body", "Tow Charm (Front)" },
	[0x54376A3C] = { "Body", "Rear Fairing" }, [0x2C78798F] = { "Body", "Front Fairing" }, [0x050257B2] = { "Body", "Truck Nuts" },
	[0x4E618BCE] = { "Body", "Nerf Bars" }, [0x7570E9F7] = { "Body", "Mast" }, [0x315DDFC7] = { "Body", "Exterior Finish" },
	[0xAE729CC4] = { "Wheels & Tires", "Aero Cover Kit" }, [0x924525B6] = { "Windows & Interior", "Engine Bay Finish" },
	[0xF0C79F47] = { "Windows & Interior", "Engine Finish" },
	-- pages no shop has at all, named after their parts (2026-12-25: Rafi sells whatever a vehicle takes)
	[0x5BF3AA11] = { "Windows & Interior", "Left Front Seat" }, [0xB05E2751] = { "Windows & Interior", "Right Front Seat" },
	[0xD628C6AD] = { "Windows & Interior", "Interior Fittings" }, [0x41842DC9] = { "Windows & Interior", "Center Console" },
	[0xBE7E6E4D] = { "Body", "Outboard Motor" }, [0xF7DF3BD4] = { "Body", "Grille" }, [0x707A6C65] = { "Body", "Utility Rack" },
	[0xE07D65E0] = { "Body", "Mudflaps" }, [0xBA841972] = { "Body", "Other Mudflaps" }, [0x9233BA5E] = { "Body", "Aerial Mount" },
	[0xE8EA14FC] = { "Body", "Truck Bed Fittings" }, [0x6C83DBDB] = { "Body", "Other Bed Fittings" }, [0x6E5E9918] = { "Body", "Roof Extension" },
	[0x18729F39] = { "Body", "Rear Box" }, [0xC62A212A] = { "Body", "Wheel Arches" }, [0x8D0CF489] = { "Body", "Rear Intake" },
	[0x794FFFD3] = { "Wheels & Tires", "Front Aero Cover" }, [0x9E5F49F1] = { "Wheels & Tires", "Rear Aero Cover" },
	[0x428C78D4] = { "Paint & Wraps", "Truck Back Graffiti" }, [0xF77D2A3E] = { "Police & Emergency", "Turret" },
	[0xDAF5042E] = { "Police & Emergency", "Utility Mount" }, [0x3B15E7E2] = { "Police & Emergency", "Siren Bar" },
	[0x3F347673] = { "Body", "Tool Box (Left)" }, [0xA8C0C98E] = { "Body", "Tool Box (Right)" }, [0x139A5752] = { "Body", "Foot Step (Left)" },
	[0xF3A7176C] = { "Body", "Foot Step (Right)" }, [0x086FAB61] = { "Body", "Rust & Wear" }, [0x70E9B2A7] = { "Body", "Bucket Wear" },
	[0xB99A4692] = { "Body", "Engine Wear" }, [0xD57F5359] = { "Body", "Hydraulics Wear (Left)" }, [0x795A553B] = { "Body", "Hydraulics Wear (Left 2)" },
	[0x00C20479] = { "Body", "Hydraulics Wear (Right)" }, [0x5DCF79C3] = { "Body", "Hydraulics Wear (Right 2)" },
	[0x74AD8E42] = { "Body", "Trailer Mudflaps" }, [0xA90BDA68] = { "Lights", "Truck Bed Lights" }, [0x4F76BD87] = { "Body", "Headlight Case" },
	[0xF6D94904] = { "Body", "Body Shell" }, [0xBE7EF588] = { "Body", "Roof Spoiler" }, [0x075AE741] = { "Body", "Body Trim" },
	[0x5405652C] = { "Body", "Bumper Reflectors" },
	[0x85BE39BE] = { "Wheels & Tires", "Tire Look" }, [0xC98DBEA6] = { "Wheels & Tires", "Calipers (Rear)" },
	[0x98B9B49A] = { "Wheels & Tires", "Calipers (Front)" }, [0xEE557CC2] = { "Wheels & Tires", "Brake Discs (Rear)" }, [0xD76A707F] = { "Body", "Shock Reservoir Color" },
	[0x3932473B] = { "Police & Emergency", "Plate Reader" }, [0xF1EA1F74] = { "Police & Emergency", "Siren Lights" },
	-- what a fabric roof is made of; its color goes with it (Paint.CLOTH). In the paint shop (2026-12-30)
	[0x5EA03F6E] = { "Paint & Wraps", "Soft Top Fabric" }, [0xE6C55472] = { "Paint & Wraps", "Vinyl Roof Fabric" }, [0xAB67274F] = { "Paint & Wraps", "Canopy Fabric" },
	-- what was still left out (user, 2026-12-30), for a look in game: named after the game's own slot names where those are known
	-- (docs/research/mod-parts.md, "Slot names"), else after what they do. true: bought here, it can come off again, so it has a Stock row
	[0xCD3C05E8] = { "Wheels & Tires", "Rims (Rear)", true }, [0xF898A14E] = { "Wheels & Tires", "Rim Stickers", true },
	[0x5461695B] = { "Wheels & Tires", "Spoke Stickers", true }, [0x12B3C14C] = { "Wheels & Tires", "Wheel Rim Stickers", true },
	[0x5247AAE2] = { "Wheels & Tires", "Tire Side Paint", true }, [0xF55A8915] = { "Wheels & Tires", "Wheel Extras", true },
	-- a tire brings these (5 to 20% more tire): the same number as Rim Size, on top of it, so no page of their own (user, 2026-12-30)
	[0xFD903EB7] = { "Advanced", "Taller Tires (Front)" }, [0x142F3ECC] = { "Advanced", "Taller Tires (Rear) 2" }, [0x9FF02482] = { "Advanced", "Taller Tires (Rear)" },
	[0x975AC445] = { "Wheels & Tires", "Missing Wheels", true }, -- (the list has it as a second "Rims": every part in it only hides wheels)
	[0x08D0C216] = { "Performance", "Exhaust Sound 1", true }, [0x7F8A045B] = { "Performance", "Exhaust Pops", true },
	[0x411ED897] = { "Performance", "Exhaust Sound 2", true }, [0x613DC7F2] = { "Performance", "Extra Tune 1", true },
	[0xA4AD2ACA] = { "Performance", "Extra Tune 2", true },
	[0x2BA6699F] = { "Lights", "Rim Lights (Rear)", true }, [0x971DA1A1] = { "Lights", "Neons", true },
	[0x3B8F9DA8] = { "Lights", "Boat Light Set", true }, [0xCD9DE464] = { "Lights", "Hull Lights", true },
	[0x960A3BB8] = { "Lights", "Cabin Ceiling Lights", true }, [0x4BA8C802] = { "Lights", "Boat Light Set 2", true },
	[0xD50A60DF] = { "Lights", "Boat Light Set 3", true }, [0xA9F7760A] = { "Lights", "Boat Light Set 4", true },
	[0x04266861] = { "Lights", "Cabin Accent Lights", true }, [0xE3285A0D] = { "Lights", "Cabin Light Set", true },
	[0xF3B1D1AB] = { "Lights", "Light Set 1", true }, [0xB2B56355] = { "Lights", "Light Set 2", true },
	[0x2964C66A] = { "Lights", "Work & Emergency Lights", true }, [0x82BF5C08] = { "Lights", "Light Set 3", true },
	[0x63C2F84C] = { "Lights", "Light Colors", true }, [0xCCA81837] = { "Lights", "Tail Light Type 1", true },
	[0x4C023413] = { "Lights", "Light Set 4", true }, [0x42E78D49] = { "Lights", "Light Set 5", true },
	[0x04060F02] = { "Lights", "Light Set 6", true }, [0xE2D1FCB7] = { "Lights", "Wheel Lights", true },
	[0xE8EA93AA] = { "Lights", "Tail Light Type 2", true }, [0x35C96218] = { "Lights", "Light Set 7", true },
	[0xF665AA7A] = { "Paint & Wraps", "Body Stickers", true }, [0xE9E16D84] = { "Paint & Wraps", "Rear Bumper Stickers", true },
	[0x511B683B] = { "Paint & Wraps", "Front Bumper Stickers", true }, [0x080C1E2A] = { "Paint & Wraps", "Door Logos", true },
	[0x1C85A733] = { "Paint & Wraps", "Graffiti", true }, [0x166CA9CA] = { "Paint & Wraps", "Tailgate Stickers", true },
	[0x39CB466B] = { "Paint & Wraps", "Mudflap Stickers", true }, [0x8DEEC911] = { "Paint & Wraps", "Truck Back Stickers 2", true },
	[0x24CFF432] = { "Paint & Wraps", "Bullet Holes", true }, [0x0151FE4D] = { "Paint & Wraps", "Small Stickers", true },
	[0x33E73700] = { "Paint & Wraps", "Sticker Pack 2", true }, [0xCC33D788] = { "Paint & Wraps", "Sticker Bomb 1", true },
	[0x1EEFFD13] = { "Paint & Wraps", "Sticker Bomb 2", true }, [0x35C9AA66] = { "Paint & Wraps", "Sticker Bomb 3", true },
	[0x47B41CB8] = { "Paint & Wraps", "Sticker Bomb 4", true }, [0x5DEC4268] = { "Paint & Wraps", "Sticker Bomb 5", true },
	[0x3A46353C] = { "Paint & Wraps", "Sticker Bomb 6", true }, [0xD0B9F88D] = { "Paint & Wraps", "Sticker Bomb 7", true },
	[0x94966A13] = { "Paint & Wraps", "Sticker Bomb 8", true }, [0x9D9B1254] = { "Paint & Wraps", "Sticker Bomb 9", true },
	[0xFF80128E] = { "Paint & Wraps", "Sticker Bomb 10", true }, [0x7192FC0F] = { "Paint & Wraps", "Sticker Bomb 11", true },
	[0x5C58C50C] = { "Paint & Wraps", "Livery (Front Bumper)", true }, [0xF5EF783F] = { "Paint & Wraps", "Livery (Rear Bumper)", true },
	[0x673756C7] = { "Paint & Wraps", "Livery (Roof)", true },
	[0x4ACFF0EB] = { "Windows & Interior", "Loose Seat Items", true }, [0x1ACE9851] = { "Windows & Interior", "Headrest Logos 1", true },
	[0xB93C5532] = { "Windows & Interior", "Headrest Logos 2", true }, [0xD3EB6F9D] = { "Windows & Interior", "Belt Print", true },
	[0xE176C1C8] = { "Windows & Interior", "Seat Back Stickers 1", true }, [0xCCFD18D5] = { "Windows & Interior", "Seat Back Stickers 2", true },
	[0x752C1A7B] = { "Windows & Interior", "Shifter Arm", true }, [0xDE13880B] = { "Windows & Interior", "Trunk Interior 1", true },
	[0x08C08BC7] = { "Windows & Interior", "Trunk Interior 2", true },
	[0x18ACF659] = { "Plates", "Front Plate", true },
	[0xC8027E7E] = { "Police & Emergency", "Siren Lights (Grille)", true },
	[0x1B69FD33] = { "Police & Emergency", "Siren Lights (Front Bumper)", true },
	[0x42A54BA9] = { "Police & Emergency", "Siren Lights (Rear Bumper)", true },
	[0xAACA74E4] = { "Police & Emergency", "Siren Lights (Skirts)", true }, [0x3DAFD9EE] = { "Police & Emergency", "Police Lights", true },
	[0xAC70878E] = { "Police & Emergency", "Emergency Body Part", true },
	[0x31168094] = { "Body", "Signs", true }, [0x93F5716C] = { "Body", "Tow Hook", true }, [0xF301BB67] = { "Body", "Truck Bed Load", true },
	[0xDC1CC282] = { "Body", "Badge Delete", true }, [0x6387AEDF] = { "Body", "Hidden Panels 1", true },
	[0x6D7226E5] = { "Body", "Hidden Panels 2", true }, [0xDCCA0177] = { "Body", "Radar", true }, [0x6DA00764] = { "Body", "Wind Gauge", true },
	[0x3BA81545] = { "Body", "Flag", true }, [0x635872AA] = { "Body", "Bullbar Extras", true },
	[0x05EEA80A] = { "Body", "Front Bumper Extras 1", true }, [0x7029E21B] = { "Body", "Front Bumper Extras 2", true },
	[0x3E34681F] = { "Body", "Horn", true }, [0xC3D5DE34] = { "Body", "Rope Color", true }, [0xC56221AC] = { "Body", "Trunk Spoiler", true },
	[0x6DDF749B] = { "Body", "Extras 1", true }, [0x55D7632D] = { "Body", "Extras 2", true }, [0x6AA21B5A] = { "Body", "Extras 3", true },
	[0x32B9A4E1] = { "Body", "Extras 4", true }, [0x4D2E23EA] = { "Body", "Extras 5", true }, [0x59635323] = { "Body", "Extras 6", true },
	[0x05B54C9B] = { "Body", "Extras 7", true }, [0x0AB3D718] = { "Body", "Extras 8", true }, [0x748CD311] = { "Body", "Extras 9", true },
	[0xD2A05E53] = { "Body", "Extras 10", true }, [0xAC58BF7E] = { "Body", "Extras 11", true },
}
for hash, page in MORE_SLOTS do
	if page[3] then COMES_OFF[hash] = true; Names.SLOT_INFO[hash] = nil end -- (three of them were in the hidden group)
end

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
	if known then return { group = known[1], name = known[2], found = true } end
	local label = string.format("Unnamed %04X: ", hash // 65536) .. slot_label(Names.part_name(parts[1]))
		.. (if #parts > 1 then ", ..." else "")
	if string.sub(Names.part_name(parts[1]), 1, 5) == "Part " then label = string.format("Unnamed slot %08X", hash) end
	local low, group = string.lower(label), "More Parts"
	for _, w in BODY_WORDS do
		if string.find(low, w, 1, true) then group = "Body"; break end
	end
	if string.find(low, "material", 1, true) or string.find(low, "finish", 1, true) then group = "Body" end
	local si = { group = group, name = label, found = true }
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
-- it's open, whatever the game says. The side skirts' material the same, until there are side skirts (2026-12-29).
local LAYER_2 = 0x46268FEE
function Slots.shut(car: string, slot: Parts.Slot): boolean
	return (slot.hash == LAYER_2 or slot.hash == Panels.SKIRTS) and slot.original == 0 and G.slot_locked(car, slot.hash)
end
function Slots.shut_why(slot: Parts.Slot): string
	return T(if slot.hash == Panels.SKIRTS then "Rafi: it needs side skirts first." else "Rafi: needs a livery that takes a second layer. Try another one first.")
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
for i, x in ENGINE_STAGES do Names.preset_label[x] = "Engine Upgrade Stage " .. i end
-- Armor (2026-12-22): the game's own armour parts, which no shop lists; plain parts, so they're saved and refunded like
-- any other. Only with armored_vehicles=yes in the settings file: strong, and not something the game sells. For land vehicles; a motorcycle has no panels or glass to speak of, only tires.
Slots.ARMOR = {
	{ slot = 0x76694229, name = "Body Armor", parts = { 0xCDFB47AB, 0xDB37E224, 0xF9951EE2, 0x06F8B9A9 },
		labels = { "Armor Level 1 (20%)", "Armor Level 2 (40%)", "Armor Level 3 (60%)", "Armor Level 4 (80%)" } }, -- (less damage: research/mod-parts.md, "Body armour")
	{ slot = 0xC496B855, name = "Bulletproof Tires", parts = { 0x814A5969 }, labels = { "Bulletproof Tires" }, bikes = true },
	{ slot = 0xBF7DCC43, name = "Bulletproof Glass", parts = { 0xB8F23806 }, labels = { "Bulletproof Glass" } },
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
	Names.SLOT_INFO[a.slot] = { group = "Armor", name = a.name }
	for i, x in a.parts do Names.preset_label[x] = a.labels[i] end
end

local function armor_for(class: string?, hash: number): any
	local a = armor_slot[hash]
	if not a or not class or NO_ARMOR[class] or (class == "Motorcycles & Bicycles" and not a.bikes) then return nil end
	return a
end

-- slots whose nameless parts are numbered ("Livery 12") rather than shown by hash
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
local NUMBERED: { [number]: string } = { [0x805D8F10] = "Livery", [0x46268FEE] = "Livery", [CARGO] = "Load" }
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
	local ok2, shared = pcall(require, "real_garages_kitparts_0")
	if not ok2 then Now.say("kit parts didn't load: " .. tostring(shared)); return out end
	local s: any = nil
	for i = 0, (shared.model_files or 1) - 1 do -- (more than fits in one file: VISE takes none over 256 KiB)
		local ok, models = pcall(require, "real_garages_kitparts_m" .. i)
		if not ok then Now.say("kit parts didn't load: " .. tostring(models)); return out end
		s = models[name]
		if s then break end
	end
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

-- Pages of colors whose name or parts don't say so: exhaust flames (user, 2026-12-30: "prices should be the same"), springs and shocks, the chassis, light bulbs.
local SAME_PRICE: { [number]: boolean } = { [0x2A1B3FE0] = true, [0xE03DFE17] = true, [0xA657751C] = true, [0xDBA01671] = true }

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
	if SAME_PRICE[slot.hash] then slot.one_price = true end
	-- what's from a scrapyard goes last
	local new, scrap = {}, {}
	for _, x in slot.parts do table.insert(if Panels.scrap(x, "") then scrap else new, x) end
	table.sort(scrap, function(a, b) return Names.part_name(a) < Names.part_name(b) end)
	if #scrap > 0 then table.move(new, 1, #new, 1, slot.parts); table.move(scrap, 1, #scrap, #new + 1, slot.parts) end
	if Sections.POWER[slot.hash] then Order.by_gain(slot.parts, Names.engine_gain) end
	if slot.hash == Sections.FULL_KITS then slot.steps = Sections.arrange_builds(slot.parts, Names.part_name) end
end

-- Two wheel kits are in every kit twice, the same down to the last piece (files, 2026-12-30): the second only shows when it's on.
local TWICE: { [number]: boolean } = { [0xEF17C82C] = true, [0xF936E2E0] = true,
	[0xAB0093C6] = true } -- (and a Badge Delete)
for x in COLORPARTS.same do TWICE[x] = true end -- (colors and seats a page has under another name)

-- What a color looks like, for the square in front of its name (0 to 1 each); nil for anything else.
function Slots.swatch(item: number): { number }?
	local paint = Paint.swatch(item)
	if paint then return paint end
	local rgb = COLORPARTS.seen[item]
	return if rgb then { rgb // 65536 / 255, rgb // 256 % 256 / 255, rgb % 256 / 255 } else nil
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
	local was, label = #parts, NUMBERED[slot.hash] or one_of(slot.name)
	for pass = 1, 2 do -- those with a name first
		for _, list in kit do
			local dash = string.find(list, "-", 1, true) or #list + 1
			for at = if pass == 1 then 9 else dash + 1, if pass == 1 then dash - 1 else #list, 8 do
				local x = tonumber(string.sub(list, at, at + 7), 16)
				if x and (TWICE[x] or Panels.SAME[x]) and x ~= slot.original and not (on_car and on_car[x]) then continue end
				if x and slot.dead and slot.dead[x] and x ~= slot.original and not (on_car and on_car[x]) then continue end
				if x and Panels.KIT[x] and slot.name ~= Panels.BODY_PAGE then continue end -- (on their own page)
				if x and not have[x] and (x == slot.original or (on_car and on_car[x]) or not Order.does_nothing(x, slot.original)) then
					have[x] = true
					table.insert(parts, x)
					if on_car and on_car[x] and slot.original == 0 then slot.original, slot.on, slot.no_stock = x, x, false end
				end
				if x and have[x] and (pass == 2 or slot.hash == CARGO) and not Panels.scrap(x, "") then -- (those are named: Scrapyard 1)
					local i = table.find(parts, x)
					Names.preset_label[x] = if scuba_own[x] then "Scuba Gear" else label .. " " .. tostring(i) .. (if Slots.scuba[x] then ", Scuba Gear" else "")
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
Names.preset_label[Slots.NO_PLATE], Names.preset_label[Slots.NO_MOUNT] = "No Plate Holder", "No Mount"
Names.preset_label[Slots.NO_MIRRORS] = "No Mirrors"
Names.preset_label[0xBCBD9F97], Names.preset_label[0x92514AA7] = "No Left Mirror", "No Right Mirror"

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
		slot.stock = "No Plate"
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
PAINT_SLOTS[0x6B7CD98D], PAINT_SLOTS[0xFCC27E2B] = true, true -- the ready-made fourth and fifth paints: the same colors again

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
	return { hash = page.hash, name = page.name, group = "Paint & Wraps", parts = list, original = original, on = original,
		no_stock = true, tried = {}, sweeps = {}, extra = true, one_price = page.kind ~= "finish", paint = page }
end

-- The color of a fabric roof, on a vehicle whose kit has fabrics for one. Listed whatever is on: the paint shop shows it once the fabric takes it.
local function cloth_slot(takes: { [number]: any }, fitted: { [number]: number }): Parts.Slot?
	local has = false
	for hash in Paint.FABRICS do if takes[hash] then has = true end end
	if not has then return nil end
	local list, now = Paint.cloth_list(), fitted[Paint.CLOTH] or 0
	if now ~= 0 and not table.find(list, now) then table.insert(list, now) end
	return { hash = Paint.CLOTH, name = "Roof Fabric Color", group = "Paint & Wraps", parts = list, original = now, on = now,
		no_stock = true, tried = {}, sweeps = {}, extra = true, one_price = true, arranged = true } :: any
end

-- Has it got this door? A native that fails says yes: a page that does nothing is better than a missing one.
local function has_door(car: string, door: number): boolean
	local ok, has = pcall(G.N, "VEHICLE::_DOES_VEHICLE_HAVE_DOOR", "h,i32->b", car, door)
	return not ok or has == true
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
	for hash in takes do if COMES_OFF[hash] and not table.find(all, hash) then table.insert(all, hash) end end
	for own in Paint.PAGES do if not table.find(all, own) then table.insert(all, own) end end
	for _, own in Panels.SLOTS do if not table.find(all, own) then table.insert(all, own) end end
	for own in Paint.FABRICS do if takes[own] and not table.find(all, own) then table.insert(all, own) end end
	if not table.find(all, Paint.CLOTH) then table.insert(all, Paint.CLOTH) end
	local doors = { front = has_door(car, 0) or has_door(car, 1), rear = has_door(car, 2) or has_door(car, 3) }
	local kind = G.model_type(G.model(car))
	local flies = kind == "heli" or kind == "plane"
	for _, hash in all do
		if flies and (Data.armed.slots[hash] or hash == Data.armed.light) then continue end -- guns and searchlights come with a whole build, on a fresh one (Swap.needs_new_car)
		local paint_page = if hash == Paint.CLOTH then cloth_slot(takes, fitted) else paint_slot(car, hash, on_car, fitted)
		if paint_page then
			local list = by_group[paint_page.group]
			if not list then list = {}; by_group[paint_page.group] = list end
			table.insert(list, paint_page)
			count += 1
			continue
		end
		if hash == Paint.CLOTH then continue end
		local loaded = hash == CARGO and fitted[hash] ~= nil
		local panel = Panels.page(hash, papers.model_name, doors, fitted[hash] or 0, takes[hash] ~= nil)
		if Panels.ours(hash) and not panel then continue end
		if hash == Panels.BADGE_DELETE and not fitted[hash] and not Panels.has_badges(papers.model_name) then continue end
		-- (what the model's looks wear on any of its kits, by a name of Kerosene's: of the new pages only the police ones want that)
		local scanned = Slots.scan and Slots.scan.done and Slots.scan.car == car and Slots.scan.by_slot[hash] ~= nil
		local police = COMES_OFF[hash] and MORE_SLOTS[hash][1] == "Police & Emergency"
		local si = if panel then { group = "Body", name = panel.name } else Names.SLOT_INFO[hash] or unnamed_slot(car, hash, takes[hash] ~= nil or loaded or (police and scanned))
		if Restore.is_wear(hash) then si = nil end -- under Rafi's Services
		if PAINT_SLOTS[hash] then si = nil end -- its page is the premix's, or there's no such paint on this vehicle
		if si and si.found then found += 1 end
		if si and not Slots.HIDE_GROUPS[si.group] and not (armor_slot[hash] and not papers.armor) and hash ~= G.TRACKER_SLOT then -- a tracker is Rafi's paid job, not a part
			local parts, why = nil, nil
			if panel then parts = panel.parts else parts, why = G.slot_parts(car, hash) end
			if parts == nil then
				-- the game's list call failed: stop at once (repeated faults can take the game down)
				Now.say(string.format("the parts list failed on slot %08X (%s): giving up on this car", hash, tostring(why)))
				return {}, {}, 0
			end
			local extra = panel ~= nil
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
			if #parts == 0 and hash ~= CARGO and scanned and (police or not COMES_OFF[hash]) then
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
			if Panels.ALSO[hash] then parts = table.clone(parts); Panels.add_remove(hash, parts, kit, papers.model_name) end
			local about, dead = Panels.on_model(hash, papers.model_name)
			local title = si.name
			if hash == Names.TOWING_SLOT then
				-- a truck's page has its winch too, and that's at the front
				local winch = false
				for _, x in parts do if string.find(Names.part_name(x), "Winch", 1, true) then winch = true; break end end
				if not winch then title = "Towing (Rear)" end
			end
			if #parts > 0 or kit or loaded then
				if hash == Parts.PRESET_SLOT then
					parts = table.clone(parts)
					for i = #parts, 1, -1 do if Panels.KIT[parts[i]] then table.remove(parts, i) end end
					for i, x in parts do
						if string.sub(Names.part_name(x), 1, 5) == "Part " then Names.preset_label[x] = "Preset Look " .. i end
					end
				end
				local label = NUMBERED[hash]
				if label then
					for i, x in parts do
						if string.sub(Names.part_name(x), 1, 5) == "Part " then Names.preset_label[x] = label .. " " .. i end
					end
				end
				-- (the wheels' colors are sold in the paint shop, and still count as wheels: the camera goes there)
				local under = if Paint.on_wheels(hash) then "Paint & Wraps" else si.group
				local list = by_group[under]
				if not list then list = {}; by_group[under] = list end
				table.insert(list, { hash = hash, name = title, group = si.group, parts = parts,
					original = fitted[hash] or G.part_in(car, hash), on = 0, no_stock = false, tried = {}, sweeps = {},
					extra = extra, kit = kit, panel = if panel then panel.panel else nil, about = if panel then panel.about else about, dead = if panel then panel.dead else dead })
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
				if made.original ~= 0 and Names.nameless(made.original) then Names.preset_label[made.original] = "Its own" end
				without(made, papers.class)
				if hash == CARGO then
					made.stock, made.one_price = "Empty", true
					if made.original ~= 0 then Names.preset_label[made.original] = if Slots.scuba[made.original] then "Scuba Gear" else "Loaded" end -- (its number comes as the page opens)
				end
				made.on = made.original
				made.no_stock = Paint.is_bundle(hash) or Paint.FABRICS[hash] ~= nil or (made.original == 0 and looks_only(made))
				list[#list].on = list[#list].original
				count += 1
			end
		end
	end
	-- (the same slot as Preset Looks: both pages say what's really in it, so either one can undo the other)
	local wide = Panels.body_kit(papers.model_name)
	if wide then
		local now = fitted[Parts.PRESET_SLOT] or 0
		local parts = { wide }
		if now ~= 0 and now ~= wide then table.insert(parts, now) end
		local list = by_group["Body"] or {}
		by_group["Body"] = list
		table.insert(list, { hash = Parts.PRESET_SLOT, name = Panels.BODY_PAGE, group = "Body", parts = parts, original = now, on = now,
			no_stock = false, tried = {}, sweeps = {}, extra = true })
		count += 1
	end
	-- What the body's panels are made of is in the paint shop, beside Trim (user, 2026-12-30: both places was confusing). They stay
	-- Body pages in all else: the camera, and what redraws them.
	local shapes, paints = {}, by_group["Paint & Wraps"] or {}
	for _, slot in by_group["Body"] or {} do
		local of = if slot.name == "Exterior Finish" then slot.name else string.match(slot.name, "^(.+) Material$")
		if of then slot.material = slot.panel or of; table.insert(paints, slot) else table.insert(shapes, slot) end
	end
	by_group["Body"] = if #shapes > 0 then shapes else nil
	by_group["Paint & Wraps"] = if #paints > 0 then paints else nil
	for _, g in GROUP_ORDER do if by_group[g] then table.insert(groups, g) end end
	for g in by_group do if not table.find(groups, g) then table.insert(groups, g) end end
	for _, list in by_group do
		table.sort(list, function(a, b)
			local x, y = Sections.KITS[a.hash] or 9, Sections.KITS[b.hash] or 9
			return if x ~= y then x < y else a.name < b.name
		end)
	end
	-- (what's worn is under Rafi's Services, not among the groups)
	local worn = Restore.slots(on_car, Wear[papers.model_name or ""])
	local bare = {}
	for _, slot in worn do if slot.original == 0 then table.insert(bare, slot.place) end end
	if #bare > 0 then Now.say("no wear of its own on: " .. table.concat(bare, ", ")) end
	if #worn > 0 then by_group[Restore.GROUP] = worn; count += #worn end
	return groups, by_group, count
end

return Slots
