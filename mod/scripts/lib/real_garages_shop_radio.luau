-- Real Garages VI: the radio stays as it was when your vehicle is moved in one go (Rafi's back door, a teleport), or when
-- Rafi builds it on a fresh one (user, 2026-12-30). The game can go to the next station after a move, and a new car comes
-- with a radio of its own (docs/research/radio.md). The radio is read while you drive; after a move only what differs is put back.

local G = require("real_garages_game")
local Now = require("real_garages_shop_now")
local Trip = require("real_garages_shop_trip")

local Radio = {}

local EVERY_S = 0.25
local WATCH_S = 1.5 -- how long it's looked after once the picture is back
local MOST_FIXES = 2 -- and no more: a station without reception at the new place would be fought forever
local JUMP_M, JUMP_M_S = 40.0, 150.0 -- further than this in one frame is no driving

type Note = { car: string, on: boolean, station: number }
local note: Note? = nil -- the radio as you had it
local watch: { t: number, fixes: number }? = nil
local look_t = 0
local was_car, was_x, was_y, was_z = nil :: string?, 0, 0, 0
local was_open = false
local failed = false

local function read(car: string): Note
	return { car = car, on = G.N("AUDIO::_GET_ENTITY_RADIO_IS_ON", "h,b->b", car, true) == true,
		station = G.N("AUDIO::_GET_ENTITY_RADIO_STATION", "h->u32", car) }
end

local function put_back(was: Note, w: any)
	local is = read(was.car)
	local other = was.on and was.station ~= 0 and is.station ~= was.station
	if is.on == was.on and not other then return end
	w.fixes += 1
	Now.say(string.format("radio: was %s on %08X, now %s on %08X: put back", if was.on then "on" else "off", was.station, if is.on then "on" else "off", is.station))
	if not was.on then
		G.N("AUDIO::_TURN_ENTITY_RADIO_OFF", "h,b->b", was.car, false)
		return
	end
	-- the station first: turned on without one, it picks one itself
	if other then G.N("AUDIO::_CHANGE_ENTITY_RADIO_STATION", "h,u32,b,b->b", was.car, was.station, false, false) end
	if not is.on then G.N("AUDIO::_TURN_ENTITY_RADIO_ON", "h,b->b", was.car, false) end
end

local function tick(dt: number)
	local car = G.current_vehicle()
	if not car then
		was_car = nil
		if not Now.swap then note, watch = nil, nil end
		return
	end
	local x, y, z = G.pos(car)
	local jumped = was_car == car and G.dist(x, y, z, was_x, was_y, was_z) > JUMP_M + JUMP_M_S * dt
	was_car, was_x, was_y, was_z = car, x, y, z
	if was_open and not Now.shop then jumped = true end -- just out of Rafi's, also from a job at the door
	was_open = Now.shop ~= nil
	if note and note.car ~= car then
		if Now.swap then
			note.car = car -- the fresh one: your radio goes along
			jumped = true
		else
			note, watch = nil, nil -- you got in another one: that one's radio is its own
		end
	end
	if jumped and note then watch, look_t = { t = 0, fixes = 0 }, 0 end
	look_t += dt
	if watch and Trip.fade.alpha == 0 then watch.t += dt end
	if look_t < EVERY_S then return end
	look_t = 0
	if watch and note then
		put_back(note, watch)
		if watch.t >= WATCH_S or watch.fixes >= MOST_FIXES then watch = nil end
	elseif not (Now.shop or Now.swap or Trip.fade.alpha > 0) then
		-- (not at Rafi's: you can't touch the radio there, so what it does is the game's doing)
		note = read(car)
	end
end

function Radio.tick(dt: number)
	if failed then return end
	local ok, err = pcall(tick, dt)
	if ok then return end
	failed = true -- one of the calls isn't there: the radio is left to the game
	Now.say("radio failed: " .. tostring(err))
end

return Radio
