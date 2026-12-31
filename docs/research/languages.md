# The game's language, and its own words (build 1.0.2.1)

Read in Ghidra on 2026-12-29 for the mod's languages. "Not tried" = read in the code, not yet seen in the running game. Addresses are absolute (RVA = address - 0x140000000).

## Which language the game is in
- **`LOCALIZATION::GET_CURRENT_LANGUAGE()`** (`0x143E93220`, the work in `0x14195FAC0`) returns the 32-bit joaat of a language code, `0x08659ED8` ("en") when it knows nothing better. Seen in game on 2026-12-29: English, French, and both Spanish settings.
- It takes an override if there is one (`DAT_1471B8C70`, through `0x142217510`), else Windows' `GetUserDefaultLocaleName`, taken apart in `0x142217550`.
- What it gives: `08659ED8` English, `AA176149` French, `C15B10C4` Spanish (Spain), `A39448F0` Spanish (Latin America). It changes at once when the setting does. Which one Chinese gives isn't known yet. The other spellings below were never seen; the mod knows them anyway: the table is `GAME` in `real_garages_lang.luau`. The log has the number: `language: fr (the game says AA176149, Settings auto)`.

| Code | joaat | | Code | joaat |
| --- | --- | --- | --- | --- |
| en | 08659ED8 | | es | C15B10C4 |
| fr | AA176149 | | es-es, es_es | 4500CA9A, 11A1FBA3 |
| fr-fr, fr_fr | BFEAB481, ADC3B73D | | es-mx, es_mx, mx | A39448F0, 5A7F0530, 56C83288 |
| fr-ca, fr_ca | BB542388, 02EBE644 | | es-419, es-la | DD3ECFEF, ADB4DC0D |
| zh | FD3F6CF4 | | zh-cn, zh_cn | 137FA7AC, 5E7ECB4C |
| zh-sg | 306BAA1C | | zh-hans, zh_hans | B45136C5, 6BE3E0F7 |

## The game's own name for a part
**A dead end as called below** (tried 2026-12-29, game in English): empty for all twelve parts asked at Rafi's, among them Diablo `C9E859B2`, Solid Metallic `11682522` and Solid Sunstrip `552E8C3F`. Which of the three steps gave nothing wasn't logged. Taken out of the mod.
1. `VEHICLE::_GET_ITEM_CATEGORY(part)`, `u32->i32` (`0x144A83C50`): the part's key in the item database.
2. `ITEMDATABASE::_ITEMDATABASE_LOCALIZATION_GET_VALUE(key, 0x1E32A1BB, 0, 0)` (`0x143E8E220`, the work in `0x143E9AF60`): its label.
3. `VISE::_GET_TEXT_LABEL(label)`: the text. The text system (`0x1427EBCE0`) looks at `0x1408490D0` first.

## Letters
Seen in game on 2026-12-29 (`langlab` in the dev tools): French, Spanish and Chinese all show. The game's own fonts have only é è à ç ñ ü; VISE adds the others from a Windows font, in one thin weight.
In plain text that's hard to see, in the bold headings and hints it stands out. So capitals are drawn without their accents (`Lang.upper`; Ñ stays, it's a letter of its own).
