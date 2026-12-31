-- Real Garages VI: the order of a page at Rafi's, and what a part that only has a size is called. No game calls: the tests load it.

local SIZES: { parts: { [number]: { any } }, hide: { [number]: boolean }, air: { [number]: boolean }, nothing: { [number]: boolean } } = { parts = {}, hide = {}, air = {}, nothing = {} } -- real_garages_sizes, given by load()

local Order = {}

function Order.load(sizes: any) SIZES = sizes end

-- "Raise 3.1 in", "Rim 70%", "Drag Grip (Rear)"; nil for a part that's neither a size nor a kind.
function Order.size_name(part: number): string?
	local e = SIZES.parts[part]
	return if e then e[2] else nil
end

-- Exterior Props' one part most vehicles take: nothing of its own, so all it can do is take off what's there
local TAKES_OFF = 0x5ECA4156

-- Parts that do nothing aren't sold (user, 2026-12-26). on: what's fitted on their page, 0 for nothing.
function Order.does_nothing(part: number, on: number): boolean
	return SIZES.nothing[part] == true or (part == TAKES_OFF and (on == 0 or on == part))
end

-- What of a page is worth selling: its parts, and the kit's lists of more ("<slot><part>...-<part>...", nil when nothing in them is).
function Order.worth_selling(parts: { number }, kit: { string }?, on: number): ({ number }, { string }?)
	local out, idle = parts, false
	for _, x in parts do if SIZES.nothing[x] or x == TAKES_OFF then idle = true; break end end -- (hardly any page has one)
	if idle then
		out = {}
		for _, x in parts do if x == on or not Order.does_nothing(x, on) then table.insert(out, x) end end
	end
	for _, list in kit or {} do
		local at = 9
		while at <= #list do
			if string.sub(list, at, at) == "-" then at += 1; continue end
			if not Order.does_nothing(tonumber(string.sub(list, at, at + 7), 16) or 0, on) then return out, kit end
			at += 8
		end
	end
	if #out == 1 and out[1] == on and Order.does_nothing(on, on) then return {}, nil end -- all that's left is one that's on: it stays on, and isn't sold
	return out, nil
end

-- Does this ride height bring air suspension?
function Order.has_air(part: number): boolean
	return SIZES.air[part] == true
end

-- "Grip 20" -> "Grip ", 20; a name without a number at its end -> itself, 0
local function split(name: string): (string, number)
	local at = #name
	while at > 0 do
		local b = string.byte(name, at)
		if b < 48 or b > 57 then break end
		at -= 1
	end
	if at == #name or #name - at > 9 then return name, 0 end
	return string.sub(name, 1, at), tonumber(string.sub(name, at + 1)) :: number
end

-- Sorts a page in place. By size or kind when its parts have one (then true: such a page has one price), leaving out twins and sizes nobody
-- builds with, unless keep() says it's on the car. Else by name, with 2 before 10; a part fixed() says yes to (one we numbered or named
-- ourselves) keeps its place in the list, and so does everything on a page longer than MOST.
local MOST = 600
function Order.arrange(parts: { number }, name_of: (number) -> string, fixed: (number) -> boolean, keep: ((number) -> boolean)?): boolean
	local sized = false
	for _, p in parts do if SIZES.parts[p] then sized = true; break end end
	if sized then
		for i = #parts, 1, -1 do
			if SIZES.hide[parts[i]] and not (keep and keep(parts[i])) then table.remove(parts, i) end
		end
		local function place(p: number): number
			local e = SIZES.parts[p]
			return if e then e[1] else math.huge
		end
		table.sort(parts, function(a, b)
			local x, y = place(a), place(b)
			if x ~= y then return x < y end
			return a < b
		end)
		return true
	end
	if #parts > MOST then return false end
	local at, list = {}, {}
	for i, p in parts do
		if not fixed(p) then
			local word, n = split(name_of(p))
			table.insert(at, i)
			table.insert(list, { p = p, word = word, n = n, i = i })
		end
	end
	table.sort(list, function(a, b)
		local x, y = string.sub(a.word, 1, 8) == "Damaged ", string.sub(b.word, 1, 8) == "Damaged "
		if x ~= y then return y end -- (dented ones last)
		if a.word ~= b.word then return a.word < b.word end
		if a.n ~= b.n then return a.n < b.n end
		return a.i < b.i
	end)
	for k, e in list do parts[at[k]] = e.p end
	return false
end

-- The shared parts that come in steps, each kind from its first to its last (their prices and sounds in the files go up the same way).
local STEPS = { 0xAA662AF1, 0x71C239AA, 0x63859D31, 0x15420FD1, 0xEB073B5C, 0x30BEC6CA, -- air filter, intake
	0xE80A248A, 0xD8008477, 0x03B0DBD7, 0x003BB86C, 0x12FCDDEE, 0xA543027C } -- turbo, supercharger

-- Weakest first, by what each adds to the engine ("+15", "+35%"); the turbos, which work another way, before those. The same: as they were.
function Order.by_gain(parts: { number }, gain_of: (number) -> string?)
	local list = {}
	for i, p in parts do
		local gain = string.gsub(gain_of(p) or "0", "[+%%]", "")
		list[i] = { p = p, gain = tonumber(gain) or 0, step = table.find(STEPS, p) or 0, i = i }
	end
	table.sort(list, function(a, b)
		if a.gain ~= b.gain then return a.gain < b.gain end
		if a.step ~= b.step then return a.step < b.step end
		return a.i < b.i
	end)
	for i, e in list do parts[i] = e.p end
end

return Order
