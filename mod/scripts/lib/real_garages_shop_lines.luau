-- Real Garages VI: what Rafi says as you pull in, by place and time of day. No game calls.
-- He works at Euroform Automotive and does this on the side: his supervisor mustn't know (never Marv, it isn't his place). By day he's at
-- work in town, so at Wild Hog Point in those hours he took the day off (user, 2026-12-27).

local Lang = require("real_garages_lang")

local Lines = {}

local WORK_FROM, WORK_TO = 8, 18 -- his hours at Euroform
local AGAIN_S = 180 -- the same place says nothing new for this long

Lines.SAYS = {
	town_day = {
		"Pull her in. Supervisor's at lunch.",
		"Quick, before my supervisor's back.",
		"If anyone asks, you're here for an oil change.",
		"You again? Good. Beats doing my actual job.",
		"Keep it down. I'm supposed to be doing inventory.",
	},
	town_night = {
		"You're lucky I'm still here.",
		"After hours. Nobody signs anything.",
		"Supervisor's gone home. Shop's ours.",
		"I told them I'm working late. Technically true.",
	},
	hog_day = {
		"Took the day off. Don't tell my supervisor.",
		"If Euroform calls, I'm sick.",
		"Best sick day I've had all week.",
		"No supervisor, no time clock. Love it out here.",
	},
	hog_night = {
		"Could've called first. I live here, you know.",
		"Watch your step, half the lights are out.",
		"I was about to turn in. Come on, let's see it.",
		"No neighbors out here. Make all the noise you want.",
	},
	-- now and then instead, at Wild Hog Point, by what you bring
	boat = { "Tie her up. I'll get my tools.", "Try not to hit my pontoon." },
	plane = { "Engines off, please. I like my hat.", "Never did wings before this job. Don't worry about it." },
	heli = { "Wait for the blades. I'm serious.", "You blew my lunch into the ocean." },
	land = { "No Euroform cut out here. Twenty percent off.", "Home prices. Twenty percent less than in town." }, -- (Data.workshop.spots, rate)
} :: { [string]: { string } }

local last: { [string]: number } = {} -- which line each list said last
local when: { [string]: number } = {} -- when each place last said one

-- What he says now, or nil when he said something here a moment ago. hog: at Wild Hog Point; kind: boat, plane, heli, land or nil; now: seconds,
-- any clock that only goes up; roll(n): 1 to n.
function Lines.greet(hog: boolean, hour: number, kind: string?, now: number, roll: (n: number) -> number): string?
	local place = if hog then "hog" else "town"
	if when[place] and now - when[place] < AGAIN_S then return nil end
	when[place] = now
	local list = place .. (if hour >= WORK_FROM and hour < WORK_TO then "_day" else "_night")
	if hog and kind and Lines.SAYS[kind] and roll(3) == 1 then list = kind :: string end
	local says = Lines.SAYS[list]
	local i = roll(#says)
	if i == last[list] then i = i % #says + 1 end
	last[list] = i
	return "Rafi: " .. Lang.t(says[i])
end

return Lines
