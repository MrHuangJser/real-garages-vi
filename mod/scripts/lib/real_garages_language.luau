-- Real Garages VI: which language Sunshine speaks. The game's own when it's one of ours (real_garages_lang), unless one is picked in the
-- app's Settings. Kept in vise.storage: it's about the player, not a playthrough.

local G = require("real_garages_game")
local GameUI = require("game_ui")
local Live = require("real_garages_live")
local Marks = require("real_garages_marks")
local Lang = require("real_garages_lang")

local Language = {}

local KEY = "language"
local choice: string = "auto"
local game: string? = nil -- the game's language, when it's one of ours
local ASK_EVERY_S = 2
local ask_t = 0
local said: string? = nil -- its last answer

local kept = vise.storage.get(KEY)
if Lang.known(kept) then choice = kept :: any end

local function use()
	if not Lang.set(Lang.pick(choice, game)) then return end
	-- the markers on the map have words in them: made again in the new ones
	for id, b in Live.lot_blips do
		if b.ui then pcall(GameUI.remove_blip, b.id) else G.blip_remove(b.id) end
		Live.lot_blips[id] = nil
	end
	Live.lot_blip_t = 0
	for _, r in Live.R do Marks.drop_blip(r) end
end

-- In the first tick (game calls don't work before it), then now and again: the player can change it in the game's settings while playing.
function Language.tick(dt: number)
	ask_t -= dt
	if ask_t > 0 then return end
	ask_t = ASK_EVERY_S
	local ok, hash = pcall(G.N, "LOCALIZATION::GET_CURRENT_LANGUAGE", "->u32")
	local says = if ok and type(hash) == "number" then string.format("%08X", hash) else tostring(hash)
	if says == said then return end
	said = says
	game = if ok then Lang.of_game(hash) else nil
	use()
	Live.say(string.format("language: %s (the game says %s, Settings %s)", Lang.code, says, choice))
end

function Language.choice(): string return choice end
function Language.of_game(): string? return game end

-- From Settings: "auto" (as the game) or one of ours.
function Language.set(want: any): (boolean, string?)
	if want ~= "auto" and not Lang.known(want) then return false, Lang.t("No such choice.") end
	if vise.storage.set(KEY, want) == false then return false, Lang.t("Couldn't save that.") end
	choice = want
	use()
	Live.say("language: " .. Lang.code .. " (picked: " .. choice .. ")")
	return true, nil
end

-- For the phone script, which has a line of its own to show.
pcall(vise.exports.provide, "real_garages.words", function(english: string): string return Lang.t(english) end)

return Language
