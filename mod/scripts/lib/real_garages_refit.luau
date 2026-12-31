-- Real Garages VI: brings back body parts that came off. The game's repair only puts back a model's own pieces: a fitted bumper
-- stays off, though still on the car's list. Taking the body parts off that list and fitting the same ones again does bring it back
-- (in game, 2026-12-23, docs/research/mod-parts.md). Takes about 1.5 s; the car's list is wrong meanwhile, so nobody may save its look.
-- Then the parts in slots that another part opens (HOSTED: a wing opens Spoiler Material) go on once more, by themselves: the wing also brings
-- "Painted" for a free slot, and put on in one go with it the vehicle's carbon was under the paint, or gone (user, 2026-12-30). A look put
-- on a new car ends with the same (Refit.again).
-- No game calls of its own: it's given them (and which parts are body parts), so the offline tests can run it.

export type Game = {
	exists: (string) -> boolean,
	parts_on: (string) -> { number }?,
	add_part: (string, number) -> (),
	drop_part: (string, number) -> (),
	say: (string) -> (),
	slot_of: (number) -> number,
	shown: ((string, number) -> number)?, -- what the slot reader says is in a slot
}
type Job = { all: { number }, body: { number }, host: { number }, slots: { [number]: boolean }, step: string, t: number, tries: number, rounds: number }

local Refit = {}

local REPAIR_S = 0.6 -- the repair before it takes effect a moment after the call
local OFF_S, OFF_MAX_S = 0.3, 3.0
local CHECK_S, TRIES = 0.3, 8
local SETTLE_S, ROUNDS = 0.6, 3 -- what the others brought is on by then

function Refit.new(game: Game, BODY: { [number]: boolean }, HOSTED: { [number]: { number } })
	local self = {}
	local jobs: { [string]: Job } = {}

	local function missing(h: string, want: { number }): { number }
		local on, out = {}, {}
		for _, x in game.parts_on(h) or {} do on[x] = true end
		for _, x in want do if not on[x] then table.insert(out, x) end end
		return out
	end

	-- The parts of a list that are in a slot another part opens, one a slot, and those slots. Of two: the one that shows (as in a look that's
	-- read), else not the one that was brought.
	local function hosted(h: string, list: { number }): ({ number }, { [number]: boolean })
		local by: { [number]: number }, out, slots = {}, {}, {}
		for _, x in list do
			local slot = game.slot_of(x)
			local brought = HOSTED[slot]
			local first = by[slot]
			if brought and not first then
				by[slot] = x
			elseif brought then
				local shows = if game.shown then game.shown(h, slot) else 0
				if shows == x or (shows ~= first and table.find(brought, first)) then by[slot] = x end
			end
		end
		for slot, x in by do table.insert(out, x); slots[slot] = true end
		return out, slots
	end
	-- What's in those slots and isn't the vehicle's own
	local function strangers(h: string, j: Job): { number }
		local out = {}
		for _, x in game.parts_on(h) or {} do
			if j.slots[game.slot_of(x)] and not table.find(j.host, x) then table.insert(out, x) end
		end
		return out
	end
	local function job(h: string, all: { number }, body: { number }, step: string): Job
		local host, slots = hosted(h, all)
		local own = {}
		for _, x in all do if not slots[game.slot_of(x)] or table.find(host, x) then table.insert(own, x) end end
		return { all = own, body = body, host = host, slots = slots, step = step, t = 0, tries = 0, rounds = 0 }
	end

	-- After a repair. Does nothing on a car without such parts, or one already being done.
	function self.start(h: string)
		if jobs[h] then return end
		local all, body, seen = {}, {}, {}
		for _, x in game.parts_on(h) or {} do
			if x ~= 0 and not seen[x] then
				seen[x] = true
				table.insert(all, x)
				if BODY[x] then table.insert(body, x) end
			end
		end
		if #body > 0 then jobs[h] = job(h, all, body, "repair") end
	end

	-- After a look was put on a new car, or an exhaust changed at Rafi's: only the parts in slots that others open.
	function self.again(h: string, look: { number })
		if jobs[h] then return end
		local j = job(h, look, {}, "settle")
		if #j.host > 0 then jobs[h] = j end
	end

	function self.busy(h: string?): boolean return h ~= nil and jobs[h] ~= nil end

	function self.tick(dt: number)
		for h, j in table.clone(jobs) do
			j.t += dt
			if not game.exists(h) then
				jobs[h] = nil
			elseif j.step == "repair" then
				if j.t >= REPAIR_S then
					for _, x in j.body do game.drop_part(h, x) end
					j.step, j.t = "off", 0
				end
			elseif j.step == "off" then
				if j.t >= OFF_S and (#missing(h, j.body) == #j.body or j.t >= OFF_MAX_S) then
					for _, x in j.body do game.add_part(h, x) end
					j.step, j.t = "back", 0
				end
			elseif j.step == "settle" then
				if j.t >= SETTLE_S then
					-- also what's brought and isn't on the list: taking off what isn't there does nothing
					local off = {}
					for _, x in j.host do off[x] = true end
					for _, x in strangers(h, j) do off[x] = true end
					for slot in j.slots do for _, x in HOSTED[slot] do off[x] = true end end
					for x in off do game.drop_part(h, x) end
					j.step, j.t, j.rounds = "clear", 0, j.rounds + 1
				end
			elseif j.step == "clear" then
				if j.t >= OFF_S and (#missing(h, j.host) == #j.host and #strangers(h, j) == 0 or j.t >= OFF_MAX_S) then
					for _, x in j.host do game.add_part(h, x) end
					j.step, j.t, j.tries = "hosted", 0, 0
				end
			elseif j.t >= CHECK_S then
				-- the whole list, not just the body: a part that hangs on one of them goes when it does
				local gone = missing(h, j.all)
				local done = #gone == 0 or j.tries >= TRIES
				if done and #j.host > 0 and (j.step == "back" or (j.rounds < ROUNDS and #strangers(h, j) > 0)) then
					j.step, j.t = "settle", 0
				elseif done then
					jobs[h] = nil
					local ids = {}
					for i = 1, math.min(#gone, 6) do table.insert(ids, string.format("%08X", gone[i])) end
					local did = {}
					if #j.body > 0 then table.insert(did, string.format("%d body parts fitted again after a repair", #j.body)) end
					if #j.host > 0 then table.insert(did, string.format("%d in slots that others open fitted last (%d rounds, %d still doubled)", #j.host, j.rounds, #strangers(h, j))) end
					game.say(string.format("%s%s", table.concat(did, ", "),
						if #gone > 0 then string.format("; %d of the car's parts didn't come back: %s", #gone, table.concat(ids, ", ")) else ""))
				else
					for _, x in gone do game.add_part(h, x) end
					j.t, j.tries = 0, j.tries + 1
				end
			end
		end
	end

	-- The script stops, or the car is let go: everything back on at once.
	function self.flush(only: string?)
		for h, j in table.clone(jobs) do
			if only == nil or h == only then
				jobs[h] = nil
				if j.step ~= "repair" and game.exists(h) then
					local back = missing(h, j.all)
					if j.step == "clear" then -- taken off a moment ago, and maybe still on the list
						for _, x in j.host do if not table.find(back, x) then table.insert(back, x) end end
					end
					for _, x in back do game.add_part(h, x) end
				end
			end
		end
	end

	return self
end

return Refit
