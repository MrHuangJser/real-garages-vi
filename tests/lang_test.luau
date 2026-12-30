-- The languages (mod/scripts/lib/real_garages_lang and its tables): luau tests/lang_test.luau. Must end "N passed, 0 failed".
-- What the tables say is checked by tools/gen_lang.py --check, and whole sessions in them by tests/sim/run.py --lang.
local Lang = require("../mod/scripts/lib/real_garages_lang")
local FR = require("../mod/scripts/lib/real_garages_lang_fr")
local ES = require("../mod/scripts/lib/real_garages_lang_es")

local passed, failed = 0, 0
local function check(ok: any, what: string)
	if ok then passed += 1 else failed += 1; print("FAILED: " .. what) end
end
local function is(got: any, want: any, what: string) check(got == want, what .. ": " .. tostring(got) .. ", not " .. tostring(want)) end

local T = Lang.t
Lang.load({ fr = FR, es = ES })
is(T("Your {car} is here.", { car = "Banshee" }), "Your Banshee is here.", "English fills in")
is(Lang.name("Whatever 12"), "Whatever 12", "English names")
is(Lang.upper("Paint Shop"), "PAINT SHOP", "English capitals")
is(Lang.set("en"), false, "English to English is no change")
is(Lang.set("zz"), false, "a language there isn't is English")

is(Lang.set("fr"), true, "French")
is(T("Your {car} is here.", { car = "Banshee" }), "Votre Banshee est là.", "French fills in")
is(T("Not a line there is {n}", { n = 3 }), "Not a line there is 3", "what isn't translated stays English, filled in")
is(T("{lot} is full.", { lot = "{lot}" }), "{lot} est complet.", "a name with braces in it doesn't go round for ever")
is(Lang.name("Lower 2.5 in"), "Abaisser 2.5 po", "a number inside a name")
is(Lang.name("Livery 12"), "Livrée 12", "a number at the end")
is(Lang.name("Doors (Rear)"), "Portes (arrière)", "a side at the end")
local n, found = Lang.name("Zorrusso")
check(n == "Zorrusso" and found == false, "a name that isn't ours is said not to be")
is(select(2, Lang.name("Zorrusso")), false, "and the second time")
is(Lang.upper("Préréglages à côté"), "PREREGLAGES A COTE", "French capitals have no accents")
is(Lang.letters("élève"), 5, "letters, not bytes")
is(Lang.chop("abcé"), "abc", "the last letter goes whole")
is(Lang.chop("a"), "", "the only letter goes")

is(Lang.set("es"), true, "Spanish")
is(Lang.name("Doors (Rear)"), "Puertas (tras.)", "no names left over from the other language")
is(Lang.upper("Diseño"), "DISEÑO", "Spanish keeps its Ñ")

for code, hash in { fr = 0xAA176149, es = 0xC15B10C4, en = 0x08659ED8 } do is(Lang.of_game(hash), code, "the game in " .. code) end
is(Lang.of_game(0xFD3F6CF4), nil, "the game in Chinese")
is(Lang.of_game(nil), nil, "no answer from the game")
is(Lang.pick("auto", "fr"), "fr", "as the game")
is(Lang.pick("auto", nil), "en", "the game's isn't ours")
is(Lang.pick("es", nil), "es", "picked, with the game in another")
is(Lang.pick("en", "fr"), "en", "English picked, with the game in French")
is(Lang.pick("xx", "fr"), "fr", "a choice that isn't one")

print(passed .. " passed, " .. failed .. " failed")
if failed > 0 then error("failed") end
