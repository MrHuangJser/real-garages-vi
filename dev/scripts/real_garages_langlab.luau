-- Real Garages VI letters check (dev only, never shipped). Can Rafi's menu show French, Spanish and Chinese? "Accented letters on / off" in
-- the dev tools app draws test lines with the drawing kit, in the fonts of Rafi's menu, and sends one of the game's notices with
-- the same letters. Writes to vise.log ([lang]) which letters the game's own font has and which VISE has to add from Windows' fonts.
-- Use it away from Rafi's: his menu and this together could pass the game's 400 sprites a frame.
local kit_ok, Kit: any = pcall(require, "ui_kit_draw")
local Notices = require("real_garages_notices")

local LINES = {
	{ "PEINTURE DÉGÂTS ÇA À LÀ", 24, "condensed" },
	{ "Français: é è ê ë à â ç î ï ô œ ù û ü ÿ É È Ç Œ", 17.6, "plain" },
	{ "Español: á é í ó ú ñ ü ¿Qué? ¡Sí! Ñ Á", 17.6, "plain" },
	{ "Où est garée ma voiture ? « Là-bas »", 14, "plain" },
	{ "RÉPARER AÑADIR", 17, "heavy" },
	{ "中文 车库 停车", 17.6, "plain" },
}
local WAIT_S = 20.0
local on, clock, told_font, told_done = false, 0.0, false, false

local function letters(s: string): { string }
	local list = {}
	for ch in string.gmatch(s, "[\194-\244][\128-\191]+") do table.insert(list, ch) end
	return list
end
-- the letters the kit can't draw yet
local function lacking(): string
	local seen: { [string]: boolean }, list = {}, {}
	for _, l in LINES do
		for _, ch in letters(l[1] :: string) do
			if not seen[ch] and not Kit.text_ready(ch) then table.insert(list, ch) end
			seen[ch] = true
		end
	end
	return if #list == 0 then "none" else table.concat(list, " ")
end

local function draw()
	local x, y = 90, 150
	Kit.rect(x - 24, y - 20, 760, 330, { 0, 0, 0, 0.8 })
	for _, l in LINES do
		local size = Kit.cap_size(l[2], l[3])
		Kit.text(l[1], x, y, { size = size, face = l[3], color = { 255, 255, 255, 1 } })
		y += Kit.line_height(size, l[3]) * 1.35
	end
end

vise.on_tick(function(dt: number)
	if not on then return end
	clock += dt
	local ok, err = pcall(function()
		Kit.begin_frame(dt)
		if Kit.backend() ~= "game" then return end
		if not told_font and Kit.font_source() == "game" then
			told_font = true
			-- before the first line is drawn, so nothing has been added yet
			vise.log("[lang] not in the game's own font: " .. lacking())
		end
		if told_font or clock > WAIT_S then
			draw()
			if not told_done and (Kit.text_ready() or clock > WAIT_S * 2) then
				told_done = true
				vise.log(string.format("[lang] after %.1f s, font %s, still missing: %s; %d pieces drawn", clock, Kit.font_source(), lacking(), Kit.count()))
			end
		end
		Kit.end_frame()
	end)
	if not ok then
		on = false
		vise.log("[lang] stopped: " .. tostring(err))
	end
end)

vise.events.on("rgvi_phone.call", function(c)
	if c.app ~= "ssr-dev" or c.fn ~= "lab.lang" then return end
	if not kit_ok then
		vise.events.emit("rgvi_phone.reply", { id = c.id, ok = false, v = "VISE's drawing kit isn't there." })
		return
	end
	on = not on
	clock, told_font, told_done = 0, false, false
	vise.log("[lang] " .. (if on then "on" else "off"))
	if on then pcall(Notices.sunshine, "Où est ma voiture ? ¿Dónde está? Ñ ç œ É") end
	vise.events.emit("rgvi_phone.reply", { id = c.id, ok = true,
		v = if on then "Test lines are ON, at the top left. Close the phone and look. One notice was sent too." else "Test lines are OFF." })
end)
vise.log("[lang] ready: its button is in the dev tools app")
