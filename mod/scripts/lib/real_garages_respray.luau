-- Real Garages VI: the cheap respray of the game's shops, which lowers the heat. No game calls: tests/core_test.luau tests it.
--
-- It's a disguise, never the car's own paint (user, 2026-12-25): a car's saved look keeps the paint it had before. So a load, or a
-- delivery that makes the car anew, brings the real one back, and Rafi can put it back on (Rafi's Services > Restore Paint). The game
-- remembers it too, for its own Restore Paint, but only until a load.

local Respray = {}

-- by paint: the cheap finish, then the slots of its color, finish and shift
local PAINTS = {
	{ 0xC925E032, { 0xFDB508CB, 0xC22B0BD3, 0xACE68306 } },
	{ 0xC2F7B9F7, { 0x96853611, 0x1FD596CB, 0x7F520968 } },
	{ 0xEF776D46, { 0x5A3D8325, 0xDD9E4400, 0x05271C29 } },
}
local LIVERY = { 0x805D8F10, 0x46268FEE }

-- Whether a car with these parts has it on, on any of its paints.
function Respray.on(set: { [number]: boolean }): boolean
	for _, p in PAINTS do if set[p[1]] then return true end end
	return false
end

local function by_slot(items: { number }, slot_of: (number) -> number): { [number]: number }
	local out = {}
	for _, x in items do out[slot_of(x)] = x end
	return out
end

-- The parts of a look that a respray covers: nil when there are none, or that look has the respray itself.
function Respray.paint_of(look: { number }, slot_of: (number) -> number): { number }?
	local set = {}
	for _, x in look do set[x] = true end
	if Respray.on(set) then return nil end
	local own, out = by_slot(look, slot_of), {}
	for _, p in PAINTS do for _, slot in p[2] do if own[slot] then table.insert(out, own[slot]) end end end
	if #out == 0 then return nil end
	-- a color without its finish isn't a paint: the game takes it off again, and the car stays black (user, 2026-12-25)
	for _, p in PAINTS do if own[p[2][1]] and not own[p[2][2]] then return nil end end
	for _, slot in LIVERY do if own[slot] then table.insert(out, own[slot]) end end
	return out
end

-- A car's parts with its real paint in place of the respray. paint: from paint_of. A paint that has been done again since
-- stays as it is, and so does a livery put on over it.
function Respray.without(items: { number }, paint: { number }, slot_of: (number) -> number): { number }
	local set, now, was, drop = {}, by_slot(items, slot_of), by_slot(paint, slot_of), {}
	for _, x in items do set[x] = true end
	if not Respray.on(set) then return items end
	local out = {}
	for _, p in PAINTS do
		if set[p[1]] then
			for _, slot in p[2] do
				if now[slot] then drop[now[slot]] = true end
				if was[slot] then table.insert(out, was[slot]) end
			end
		end
	end
	for _, slot in LIVERY do if not now[slot] and was[slot] then table.insert(out, was[slot]) end end
	for _, x in items do if not drop[x] then table.insert(out, x) end end
	table.sort(out)
	return out
end

-- What a car's look may say of its paint, given the look it had. In the game's shop the car is without its finishes for a
-- moment while they're changed; a look read then became the car's own paint (user, 2026-12-25). So the paint it had stays
-- when one of its finishes is missing now. Only a finish says so: a carbon one has no color under it (152 of the game's presets),
-- and the paint from before such a preset was kept instead of it (user, 2026-12-26, a Zorrusso's carbon hood).
function Respray.keep(items: { number }, look: { number }?, slot_of: (number) -> number): { number }
	local set = {}
	for _, x in items do set[x] = true end
	if not look then return items end
	if Respray.on(set) then
		local paint = Respray.paint_of(look, slot_of)
		return if paint then Respray.without(items, paint, slot_of) else items
	end
	local now, was, out = by_slot(items, slot_of), by_slot(look, slot_of), {}
	local short, own = false, {}
	for _, p in PAINTS do
		for i, slot in p[2] do
			own[slot] = true
			if was[slot] then
				table.insert(out, was[slot])
				if i == 2 and not now[slot] then short = true end
			end
		end
	end
	if not short then return items end
	for _, x in items do if not own[slot_of(x)] then table.insert(out, x) end end
	table.sort(out)
	return out
end

return Respray
