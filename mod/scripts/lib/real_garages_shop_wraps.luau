-- Real Garages VI: how Rafi's liveries are sorted: the wraps every vehicle takes by finish and color, and a vehicle's own designs by family,
-- each with its styles (user, 2026-12-30; docs/research/mod-parts.md, "Customizable liveries"). No game calls: the offline tests load it.

local DATA: { finishes: { { any } }, families: { [number]: string } } = require("real_garages_wraps")

local Wraps = {}

Wraps.SLOT, Wraps.LAYER = 0x805D8F10, 0x46268FEE -- a wrap is the color; the design goes in the layer it opens
-- every vehicle has these three on the layer: no design of its own
Wraps.PLAIN = { [0xFEB98E92] = true, [0x35755AB6] = true, [0x4FC940E1] = true } :: { [number]: boolean }
local OWN, CURATED = "Made for This Vehicle", "Curated"
local OTHER, ALL = "Other Designs", "All"
local STYLES = { " Shaded", " Outlined", " Outline", " Inverted" }

export type Kind = { name: string, parts: { number }, has: { [number]: boolean }, sub: { any }?, wrap: boolean? }

local price: { [number]: number }? = nil
-- What the game's shops ask for a wrap of this finish; nil for a finished livery.
function Wraps.price(item: number): number?
	if not price then
		local map = {}
		for _, f in DATA.finishes do
			if f[1] ~= CURATED then for _, g in f[3] do for _, p in g[2] do map[p] = f[2] end end end
		end
		price = map
	end
	return (price :: any)[item]
end

-- The menus of Livery / Wrap: what's made for this vehicle, then the wraps by finish (a color finish by color inside), then the shops' finished ones.
function Wraps.kinds(parts: { number }): { Kind }
	local there: { [number]: boolean }, out: { Kind } = {}, {}
	for _, p in parts do there[p] = true end
	for _, f in DATA.finishes do
		local wrap = f[1] ~= CURATED
		local kind: Kind, subs = { name = f[1], parts = {}, has = {}, wrap = wrap }, {}
		for _, g in f[3] do
			local sub: Kind = { name = g[1], parts = {}, has = {}, wrap = wrap }
			for _, p in g[2] do
				if there[p] then
					there[p] = nil
					table.insert(sub.parts, p); table.insert(kind.parts, p)
					sub.has[p], kind.has[p] = true, true
				end
			end
			if #sub.parts > 0 then table.insert(subs, sub) end
		end
		if #subs > 1 then
			table.insert(subs, { name = ALL, parts = kind.parts, has = {}, wrap = wrap })
			kind.sub = subs
		end
		if #kind.parts > 0 then table.insert(out, kind) end
	end
	local own: Kind = { name = OWN, parts = {}, has = {}, wrap = false }
	for _, p in parts do if there[p] then table.insert(own.parts, p); own.has[p] = true end end
	if #own.parts > 0 then table.insert(out, 1, own) end
	return out
end

export type Tab = { name: string, parts: { number }, has: { [number]: boolean }, groups: { { name: string, from: number, to: number } } }
-- The categories of colors a design can have: every wrap by finish, each with where its shades begin. (A finished livery takes no design.)
function Wraps.tabs(kinds: { Kind }): { Tab }
	local out: { Tab } = {}
	for _, k in kinds do
		if not k.wrap then continue end
		local tab: Tab, at = { name = k.name, parts = k.parts, has = k.has, groups = {} }, 1
		for _, g in k.sub or {} do
			if g.name == ALL then continue end
			table.insert(tab.groups, { name = g.name, from = at, to = at + #g.parts - 1 })
			at += #g.parts
		end
		if #tab.groups == 0 then tab.groups[1] = { name = "", from = 1, to = #k.parts } end
		table.insert(out, tab)
	end
	return out
end
function Wraps.group_at(tab: Tab, at: number): number
	for i, g in tab.groups do if at <= g.to then return i end end
	return 1
end
-- The same color in another finish: the one with its name among the same shades, or the one in its place there. nil: that one has no such shades.
function Wraps.same(from: Tab, at: number, to: Tab, name_of: (number) -> string): number?
	local g = from.groups[Wraps.group_at(from, at)]
	if g.name == "" then return nil end
	for _, h in to.groups do
		if h.name == g.name then
			local name = name_of(from.parts[at])
			for i = h.from, h.to do if name_of(to.parts[i]) == name then return i end end
			return math.min(h.from + at - g.from, h.to)
		end
	end
	return nil
end

-- "Twin Stripe Shaded" and "Twin Stripe" are one family; so are "Bison Deluxe 1" to 3. One without a name is with the others.
function Wraps.family(item: number, name: string): string
	if Wraps.PLAIN[item] or string.sub(name, 1, 6) == "Livery" then return OTHER end
	if DATA.families[item] then return DATA.families[item] end
	for _, s in STYLES do
		if #name > #s and string.sub(name, -#s) == s then name = string.sub(name, 1, -#s - 1); break end
	end
	local at = #name
	while at > 0 and string.find("0123456789", string.sub(name, at, at), 1, true) do at -= 1 end
	if at > 1 and at < #name and string.sub(name, at, at) == " " then name = string.sub(name, 1, at - 1) end
	return name
end

-- The designs of a vehicle's layer by family, A to Z, those without a name last; each family's plain style first. Empty: it has none of its own.
function Wraps.designs(parts: { number }, name_of: (number) -> string): { { name: string, styles: { number } } }
	local by, out, names, own = {}, {}, {}, 0
	for _, p in parts do
		names[p] = name_of(p)
		local f = Wraps.family(p, names[p])
		if not Wraps.PLAIN[p] then own += 1 end
		if not by[f] then by[f] = { name = f, styles = {} }; table.insert(out, by[f]) end
		table.insert(by[f].styles, p)
	end
	if own == 0 then return {} end
	table.sort(out, function(a, b)
		if (a.name == OTHER) ~= (b.name == OTHER) then return b.name == OTHER end
		return a.name < b.name
	end)
	for _, f in out do
		table.sort(f.styles, function(a, b)
			if Wraps.PLAIN[a] ~= Wraps.PLAIN[b] then return Wraps.PLAIN[b] == true end
			local x, y = names[a], names[b]
			return if #x ~= #y then #x < #y elseif x ~= y then x < y else a < b
		end)
	end
	return out
end

return Wraps
