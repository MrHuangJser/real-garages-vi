-- Real Garages VI spotter (dev only, never shipped): marks spaces for a new lot with a button, instead of the phone each time.
-- Parked in the space (the car's place and heading count), or on foot in its middle, facing the way the car should: F9, or LB + D-pad left. F10, or LB + D-pad right, takes
-- the last one back. Every mark goes to vise.log ([spot]) and the script's storage, so a reload keeps the count.
local G = require("real_garages_game")
local CLOSE_M, SHOW_S = 1.5, 5.0
local STAND_M = 1.0 -- lots keep the height of someone standing there, about this far above the ground
type Spot = { x: number, y: number, z: number, h: number }

local kept = vise.storage.get("spots")
local spots: { Spot } = if type(kept) == "table" then kept :: any else {}
local text, left = "", 0.0

local function tell(s: string)
	text, left = s, SHOW_S
	vise.log("[spot] " .. s)
end

local function pressed(key: string, pad: string): boolean
	return vise.input.just_pressed(key) or (vise.input.pad_is_down("LB") and vise.input.pad_just_pressed(pad))
end

local function mark()
	local car = G.current_vehicle()
	local me = car or G.me()
	local x, y, z = G.pos(me)
	if car then
		local ground = G.ground_z(x, y, z)
		if not ground then tell("No ground found under the car: not marked."); return end
		z = ground + STAND_M
	end
	for i, s in spots do
		if G.dist(x, y, z, s.x, s.y, s.z) < CLOSE_M then tell(string.format("Too close to space %d: not marked.", i)); return end
	end
	local spot = { x = x, y = y, z = z, h = G.heading(me) }
	table.insert(spots, spot)
	vise.storage.set("spots", spots)
	tell(string.format("Space %d marked%s: { %.2f, %.2f, %.2f, %.2f },", #spots, if car then " from the car" else "", x, y, z, spot.h))
end

vise.on_tick(function(dt: number)
	left = math.max(0, left - dt)
	if pressed("F9", "DPAD_LEFT") then
		mark()
	elseif pressed("F10", "DPAD_RIGHT") then
		if #spots == 0 then tell("Nothing to take back."); return end
		table.remove(spots)
		vise.storage.set("spots", spots)
		tell(string.format("Space %d taken back. %d marked.", #spots + 1, #spots))
	end
end)

vise.ui.on_hud(function()
	if left <= 0 then return end
	local W, H = vise.ui.viewport_size()
	local tw, th = vise.ui.measure_text(text)
	local x, y = (W - tw) / 2, H * 0.12
	vise.ui.draw_rect(x - 14, y - 8, tw + 28, th + 16, 0, 0, 0, 0.75)
	vise.ui.draw_text(x, y, text, 1, 1, 1, 1)
end)
vise.log(string.format("[spot] ready: %d marked so far. F9 or LB + D-pad left marks, F10 or LB + D-pad right takes the last back", #spots))
