-- What Rafi charges for weapons on an aircraft that had none (run by swap_test.py).
do
	local function check(what: string, ok: boolean)
		INSIDE_TALLY[if ok then 1 else 2] += 1
		if not ok then print("FAILED arms: " .. what) end
	end
	local Core = { times = function(n, x) return n * x end }
	local Data = { garage = { prices = { class = {}, slots = {}, cap = 10000 } } }
	local Prices = PRICES_LIB({ exports = {} }, function(name)
		return if name == "real_garages_core" then Core elseif name == "real_garages_data" then Data else {}
	end)
	local s: any = { arm_fee = 462000, armed = false }
	check("a build without guns", Prices.build_price(s, {}) == 4000)
	check("one with: the difference on top", Prices.build_price(s, { armed = true }) == 466000)
	check("the difference isn't capped, nor multiplied again", Prices.build_price({ arm_fee = 462000, times = 2 }, { armed = true }) == 470000)
	s.armed = true
	check("paid for once", Prices.build_price(s, { armed = true }) == 4000)
	check("everything free", Prices.build_price({ free = true, arm_fee = 0 }, { armed = true }) == 0)
	check("a car", Prices.build_price({ arm_fee = 0 }, {}) == 4000)
	check("a car at his workshop: 20% less, on top of the player's own multiplier", Prices.build_price({ arm_fee = 0, times = 0.8 }, {}) == 3200
		and Prices.build_price({ arm_fee = 0, times = 2 * 0.8 }, {}) == 6400)
end
