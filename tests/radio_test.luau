-- The radio after a teleport, a trip to Rafi's or a fresh car (run by swap_test.py). The game's own radio is made up here.
do
	local function check(what: string, ok: boolean)
		INSIDE_TALLY[if ok then 1 else 2] += 1
		if not ok then print("FAILED radio: " .. what) end
	end
	local function start(on: boolean, station: number)
		local w: any = { car = "A", x = 0, calls = 0, radios = { A = { on = on, st = station }, B = { on = true, st = 77 } } }
		local now: any = { say = function() end }
		local trip: any = { fade = { alpha = 0 } }
		local G: any = { current_vehicle = function() return w.car end, pos = function() return w.x, 0, 0 end, dist = function(a, _, _, d) return math.abs(a - d) end,
			N = function(name: string, _: string, car: string, a: any)
				if w.broken then error("no such native") end
				local r = w.radios[car]
				if name == "AUDIO::_GET_ENTITY_RADIO_IS_ON" then return r.on elseif name == "AUDIO::_GET_ENTITY_RADIO_STATION" then return r.st end
				w.calls += 1
				if name == "AUDIO::_CHANGE_ENTITY_RADIO_STATION" then if not w.no_signal then r.st = a end
				elseif name == "AUDIO::_TURN_ENTITY_RADIO_ON" then r.on = true
				elseif name == "AUDIO::_TURN_ENTITY_RADIO_OFF" then r.on = false
				else error("unknown call " .. name) end
				return true
			end }
		local mods: any = { real_garages_game = G, real_garages_shop_now = now, real_garages_shop_trip = trip }
		w.now, w.trip, w.radio = now, trip, RADIO(function(name) return mods[name] end)
		function w.run(s: number) for _ = 1, math.floor(s * 60) do w.radio.tick(1 / 60) end end
		w.run(1)
		return w
	end

	local w = start(true, 5)
	w.x = 1000; w.radios.A.st = 6
	w.run(2)
	check("another station after a teleport: put back", w.radios.A.st == 5 and w.radios.A.on and w.calls == 1)
	w.radios.A.st = 9
	w.run(2)
	check("one you pick yourself later is left alone", w.radios.A.st == 9 and w.calls == 1)
	w.x += 1000
	w.run(2)
	check("and it's the one kept from then on, without a call when nothing changed", w.radios.A.st == 9 and w.calls == 1)

	w = start(false, 5)
	w.x = 1000; w.radios.A.on = true; w.radios.A.st = 6
	w.run(2)
	check("off stays off", not w.radios.A.on and w.calls == 1)

	w = start(true, 5)
	w.x = 1000; w.radios.A.on = false; w.radios.A.st = 0
	w.run(2)
	check("turned off by the move: on again, on its station", w.radios.A.on and w.radios.A.st == 5)

	w = start(true, 5)
	w.no_signal = true; w.x = 1000; w.radios.A.st = 6
	w.run(5)
	check("a station that won't come back isn't fought", w.calls == 2)

	w = start(true, 5)
	w.car = "B"
	w.run(2)
	check("another car has its own radio", w.radios.B.st == 77 and w.calls == 0)

	w = start(true, 5) -- in at Rafi's, onto a fresh car, and out
	w.trip.fade.alpha = 1; w.x = 300; w.run(1)
	w.now.shop = {}; w.trip.fade.alpha = 0; w.run(3)
	w.trip.fade.alpha = 1; w.now.shop, w.now.swap = nil, {}; w.car = nil; w.run(0.5)
	w.car = "B"; w.run(1)
	w.now.shop, w.now.swap, w.trip.fade.alpha = {}, nil, 0; w.run(3)
	check("a fresh car gets the radio you had", w.radios.B.st == 5 and w.radios.B.on)
	w.radios.B.st = 6; w.run(1)
	w.now.shop = nil; w.x = 0; w.run(2)
	check("and has it still on the way out", w.radios.B.st == 5)

	w = start(true, 5)
	w.broken = true; w.x = 1000; w.run(2); w.broken = false; w.radios.A.st = 6; w.run(2)
	check("a call that isn't there: the radio is left to the game", w.calls == 0)
end
