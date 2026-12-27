# M0: phone (2026-12-17, VISE 0.6.0, phone-kit 0.3.0 built from source)

Result: **works in game.** An early Sunshine test app (not kept in the public repo) on the real iFruit handset, an end-of-game save:
- `money.get`: Cash $7,760 · Bank $779,670 (the save's real money).
- Own call `ssr.hello`: page -> our Luau script -> page, answered.
- `notify`: the game's notice appeared on screen.

Notes
- VISE Luau has no `print`: use `vise.log`. A script error at load is reported as "Luau reload rejected";
  VISE reloads a changed script by itself, no restart needed.
- App icons: the home screen puts each icon in a round tile with no mask, so a square icon's corners stick out.
  Draw icons as full circles (transparent corners), a solid or gradient colour edge to edge and a simple white
  symbol, like the game's own. Colours in screenshots are unreliable with HDR on: judge them in game.
- phone-kit logs opens, not calls: add our own `vise.log` lines for calls we want to see.

## The phone's own Messages and Contacts, in memory only (read in VISE v0.9.8's source, 2026-12-22; not tried in game)
- `VISE::_SMS_SEND` (contact, text, 0 = incoming, stock hash 0) keeps a thread in VISE's memory and adds it to the list Messages
  shows. With hash 0 nothing is saved, and VISE leaves its save writer unhooked. A thread takes its name and picture from
  `vise.gameui.phone.contact_add`. That contact is in memory too. Proved 2026-12-22: saved with
  Marv in both lists, mod removed, VISE kept: neither list has him, and the game's own rows work.
- Limits: 255 bytes a text, 64 stored a thread (then refused), the newest 16 shown.
- **A 17th text is shown twice** (seen in game 2026-12-26; read in 0.9.10 and 1.0.0, `game_ui_phone_messenger_upsert`): it's written under
  the 16th's label, then the list moves up one, so two rows have that label and the 16th's words are gone. Clear the thread and send it again.
- A cleared thread keeps its place, one of 16, until the player opens Messages (`entry = {}` only in the list's update). With none free,
  the contact is left out of Messages and `_SMS_SEND` still answers with an id. So clear seldom: `Chat` starts over with 10.
- `VISE::_PHONE_NOTIFY` with flag 1 is the bubble; without it VISE puts a Messages badge on it. Not shown while the phone is
  open. Up opens the thread of the same contact id (0.9.8).
- `VISE::_SMS_POLL_REPLY` (contact, -2): 1 once the player opened the thread. An incoming text always marks it unread.
- Custom rows always go last in both lists (seen in game, 2026-12-22; `append_phone_messenger_row` and
  `update_phone_contacts` in VISE's `game_ui.cpp`). The game's Contacts script picks by position in its own list, so they
  can't be sorted in from a script.
- `phone.app_dot` (the tile's unread dot) works only for the script that added the tile: us, since 0.17.0. Not used yet.

## When VISE refuses the tile (read in VISE 0.9.10's source, 2026-12-24)
- `app_add` answers `not_supported` for our tile in two cases: one of VISE's 14 phone functions doesn't have the expected bytes at startup (another mod
  changed it first, or another game build), or our icon is loaded and the picture override isn't ready. Asking again later doesn't help.
- The 14 are the same from 0.7.0 to 0.9.10, so updating VISE shouldn't help the first case.
- In `vise.log`: `game ui surfaces` says `phone=ready (verified 14 of 14)` and `pictures=... override=ready` when all is well. Also look at `matched target image`,
  `loaded plugin`, and whether phone-kit's own tile was refused too.
- **The icon case, seen in a player's log (2026-12-25, VISE 0.9.10):** `phone=ready (verified 14 of 14)`, but `picture asset override not installed: inline hook target prologue does not match
  expected bytes` and `pictures=... override=symbols_ok`. VISE hooks three functions for it: 0x144037A10 (picture lookup), 0x1413B8A20 (loaded test), 0x1415BE960 (size). It checks the start of the last
  two just before, and they passed, so the first is the likely one: something changed it before VISE got there. The log doesn't name it.
- **That player's cause, confirmed by a second log (2026-12-25): LARP Phone** (`larp_phone_web.dll`, in the launcher's `mods\`) changes 0x144037A10 and loads first. Without it the tile is there. VISE 1.0.0 still refuses the icon (read in its source).
  Since 0.21.0 the mod stops asking after `not_supported` (it loaded the icon again every 10 s) and tells the player once.
- VISE does this before it loads `plugins\`, so look for mods loaded earlier, by the game's launcher from its `mods\` folder: they aren't in `vise.log`. Known to use 0x144037A10: ViceHook, custom radio and phone video mods.
- Ruled out by its source: `vi_radio.asi` (Spotify radio) hooks only 0x1413B8A20 and 0x144F66960, and waits for the radio stations first. `attached ViceHook compatibility bridge` is VISE's own bridge, not the ViceHook mod.
- The same `not_supported` also comes from `inline hook could not suspend process threads` (another mod's report, gta6-lastfm issue 6): chance, a restart helps.
- A stock icon's key skips the check in `app_add` (read, not tried), so a tile with one of the game's icons should still be added.
- phone-kit's `app.json: missing field label` is harmless: it's our file that switches 0.16.0's app off (DESIGN.md, "Phone app").
