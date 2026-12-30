# Design

How Real Garages VI works now, and why. Decisions carry their date and who made them ("user" is the mod's author).

- **The idea:** Names, Feel, Goal, Rules, Units
- **How it's built:** Layers, Data model, Save safety, Phone app, Settings, Languages
- **What it does:** Marv and the LLC, Money and fees, Properties, Lots in the world, Delivery and GPS, Repairs and the driver, Rafi's Garage, Trunk Loadout
- **The rest:** Open questions, History, Prior art

## Names
- **Real Garages VI**: the mod's name (repo, release zip, mod sites such as PortWatch). Descriptive, easy to find.
  Official downloads are PortWatch and the GitHub releases only; the README says so at the top, since other sites carry copies (2026-12-27).
- **Sunshine Storage & Registry**: the in-game brand. The phone app, Marv's messages, the game notices and the lot
  markers all carry it. Inside the game the mod never says "mod"; it's a business you deal with.

## Feel
Feeling like GTA matters most. Every feature should look like something the game could have shipped: the game's own
phone, texts, notifications, prompts, blips and money; in-world characters and paperwork instead of menus; prices and
fees in line with the game's economy.

## Goal
A garage system that feels like part of the game:
- Buy lots (empty parking lots or unused land) from a phone app.
- At a lot you own, register a vehicle from the phone app for a fee, separate from the game's own registration.
  One the game has registered is refused (user, 2026-12-23): the game keeps and brings it itself, and Sunshine putting it away lost
  the one car whose trunk opens the stash. The delete calls in `_game` never touch such a car, also one on both books from before.
- Pick which lot a registered vehicle is kept at.
- Lot vehicles are physically parked there: walk up and drive one away, or ask the phone to deliver it
  (like the game's own vehicle delivery).
- Marinas for boats (0.7.0), an airfield for planes and helicopters (0.9.0).
- A mod shop of Sunshine's own, Rafi's Garage, for the cars the game's shops turn away (0.10.0).

## Rules
1. **As close to vanilla as possible.** The game's own phone, prompts, notices, blips and money. No overlay where the
   game has a way to show it.
2. **Data over code.** Lots, slots, NPCs and fees are data files. A new lot or a price fix is an edit, not a rebuild.
3. **One core, many front ends.** The phone app, Rafi's Garage and the dev tools go through the same core actions, as
   would an NPC if one is ever added (see "no attendant" below).
4. **A vehicle is always in exactly one state:** `parked` (at a lot) or `out` (in the world). No duplicates, ever.
   **What's out stays out** (2026-12-22, user: a van stashed, a getaway car or helicopter waiting): up to `keep_out` vehicles
   of each kind (2 cars, 1 motorcycle, 1 boat, 1 helicopter, 1 plane) stay where you leave them, however far you go, with our
   marker on the map. The game's own marker on your last car shows too, and is left alone (user: clear enough, and nothing of
   the game's can get stuck).
   Who keeps it: with `rgvi-loadout.asi` 2.3.0 Sunshine holds every one. The plugin refuses the game's store of a Sunshine
   vehicle's state, which the game builds copies from (2026-12-22, tried with a boat, a car, a jet and a helicopter). Without it: the last one you used
   **of each kind** is the game's own to keep. It takes it away when you go far and puts it
   back when you return, so Sunshine neither holds it nor moves it home (held, the game put a second one in the same spot and
   both blew up; moved, it left a second one behind). Once you've used another of the kind, Sunshine holds the older one as a
   mission car. While you drive one it's an ordinary game car.
   The game still puts a copy of the last one beside it on some returns. Ours is the real one, with its trunk: it can't be
   damaged from when you're 100 m off until 45 s after you're back, and a copy that turned up while you were away (same model,
   paint and parts, within 30 m, not there before) is deleted.
   Parked on a space, the same rule: the one of its kind you used last isn't taken away when you leave, or the game puts it back
   beside the one Sunshine makes (user, 2026-12-23). It goes once you've used another of its kind.
   One more of its kind out and the one you've gone longest without using goes back to its space, never the one you're in or
   the game's last: after a delivery behind the look at the sky, else (driving, wanted, taken off a lot, or it was the last
   one until now) once it's off screen and 50 m away, or 400 m away.
   The real car is always moved, never deleted (the game refuses to delete a car you've driven, research/m0-lot.md). So
   delivering one that's still out brings that very car, with whatever is in its trunk, and sends nothing home.
   After a load, one left out is there about 3 s after the loading screen goes (with `rgvi-loadout`; 20 s more without it, in case the
   game brings it back itself). Boats and aircraft take 3 s longer (0.20).
   Bringing your last one near you after a load was considered and dropped (user, 2026-12-26): it's already where you left it.
   The save keeps the order of use and where each stands (`out` records). If the game loses one anyway, or after a load, it's
   made again on its spot when you come within 100 m, from its look: without its trunk's contents.
   One you sit in has no spot in the save. Saved like that and quit, and not in the world 20 s after the load, it goes back to its space
   (user, 2026-12-28: a Buzzard was out for good, and aircraft aren't delivered). Without `rgvi-loadout` only once you've used another vehicle.
   Not brought back where it was last seen: that note isn't in the save, so it may be of a later moment, or in the air.
5. **Vehicle kinds from day one:** `land`, `water`, `air`. A lot lists the kinds it takes; each slot has a kind.

## Units
Everything the player sees uses the game's units: feet and miles (the map's), dollars. Code works in metres.

## Layers
VISE Luau scripts plus a web page on the phone (decided in M1), and since 0.11.0 two small C++ plugins for the few things no
native can do. The rest of the mod works without the plugins. `mod/scripts/` is laid out like the game's `scripts/` folder;
`tools/install.ps1 -Scripts <game>\scripts` copies it there (a running game reloads it), and the built plugins into the
`plugins` folder beside it (the game must be closed).

| File (under `mod/scripts/`) | Job |
| --- | --- |
| `real_garages.luau` | The entry: what runs every frame and in what order, and the clean-up. The work is in the modules below it, down to `_loadout`. |
| `lib/real_garages_live.luau` | What's going on right now (the loaded ledger, the handles, the delivery, the settings), shared by those modules. |
| `lib/real_garages_session.luau` | Which save is loaded, and letting go of the world when it changes. |
| `lib/real_garages_books.luau` | Writing the ledger to the save, looks, health, paying. |
| `lib/real_garages_facts.luau` | What a vehicle is: name, kind, size, preset, price. |
| `lib/real_garages_lots.luau` | The lots in the world: spaces, map markers, street parking, entrance notes. |
| `lib/real_garages_parked.luau`, `_out`, `_marks` | Vehicles on their spaces; vehicles out in the world and the game's copies of them; their map markers. |
| `lib/real_garages_delivery.luau`, `_spots`, `_sky` | Delivery, repairs, replacements; where a delivered vehicle is left; the look at the sky that hides them. |
| `lib/real_garages_move.luau` | Moving a parked vehicle to another space or lot, from the app. |
| `lib/real_garages_app.luau`, `_screen` | The app's `ssr.*` calls; the right stick and the missing-host notice. |
| `lib/real_garages_mail.luau`, `_notices` | When Marv's messages arrive; the game's notices with our pictures. |
| `lib/real_garages_rafi.luau`, `_loadout` | What Rafi's script asks; what `rgvi-loadout.asi` is told and tells. |
| `lib/real_garages_workshop.luau` | Rafi's places at Wild Hog Point: the dock's platform, and boats tied up at it. |
| `real_garages_garage.luau` | Rafi's Garage: what runs every frame. Its own script, so that work has its own step budget. The rest is in `lib/real_garages_shop_*`. |
| `lib/real_garages_shop_now.luau` | What's going on at Rafi's right now, shared by the modules below. |
| `lib/real_garages_shop_visit.luau`, `_door`, `_trip`, `_lines` | Opening and closing the shop, and what Rafi says then; the back door; the black screen and moving the car. |
| `lib/real_garages_shop_menu.luau`, `_draw` | The menu's pages, buttons and buying; drawing them. |
| `lib/real_garages_shop_slots.luau`, `_paint`, `_paintshop`, `_restore`, `_parts`, `_presets`, `_swap` | What can be sold for a car; paint and its shop's pages; putting parts on; presets; the fresh car for a preset of another kit. |
| `lib/real_garages_shop_prices.luau`, `_names` | Prices and each car's book; what a part is called. |
| `lib/real_garages_shop_camera.luau`, `_light` | The camera and revving; clock, lamps, HUD, blocked controls. |
| `lib/real_garages_shop_sunshine.luau`, `_jammer` | What it asks the main script; the jammer's zone. |
| `lib/real_garages_core.luau` | The ledger and its rules (slots, fees, spending). No game calls; `tests/core_test.luau`. |
| `lib/real_garages_records.luau` | How a save's records are packed into its blobs: the format, loading, saving. No game calls; `tests/save_test.luau`. |
| `lib/real_garages_bits.luau`, `_lookcodes` | Writing numbers in as few bits as they take; a vehicle's look as places in the list of parts. No game calls. |
| `lib/real_garages_codes.luau`, `_partcodes_*` | The numbers a save uses for words, models and parts. **Their order is part of every save: only added to at the end.** |
| `lib/real_garages_oldsaves.luau` | Reading what versions up to 0.20.0-beta.2 left: the only code there is for older saves. No game calls. |
| `lib/real_garages_looks.luau` | A look's id. No game calls. |
| `lib/real_garages_messages.luau` | Marv's messages and when each arrives. No game calls. |
| `lib/real_garages_marv.luau` | Which of Marv's texts fits what you just did. No game calls. |
| `lib/real_garages_marvtexts.luau` | Their words. Only added to at the end: the save remembers them by place. |
| `lib/real_garages_chat.luau` | Marv in the phone's own Messages and Contacts (VISE 0.9.8+). |
| `lib/real_garages_versionlist.luau` | Reads a model's presets and standouts out of `_versions`. No game calls. |
| `lib/real_garages_game.luau` | Thin wrappers over game natives (vehicles, looks, money). |
| `lib/real_garages_data.luau` | Everything to tune: fees, refusals, lots and their slots, Rafi's prices. |
| `lib/real_garages_boats.luau`, `_aircraft` | Lengths measured in game, for prices by length. |
| `lib/real_garages_fees.luau`, `_models`, `_modelparts_*`, `_partnames_*`, `_presets`, `_versions`, `_extras`, `_bodyparts`, `_partfx`, `_paints`, `_wear`, `_setups`, `_kitparts_*` | Generated by `tools/gen_*.py` (Kerosene's data, MIT; part names from the game's own text first; the game's own preset records). |
| `lib/real_garages_slots.luau` | Every mod slot (from Kerosene, MIT). |
| `real_garages_phone/apps/sunshine/` | The phone app. |
| `real_garages_phone.luau`, `lib/real_garages_buttons.luau`, `lib/real_garages_input.luau` | The phone runtime (tile, handset screen); what a press is; where buttons are read. |

| Plugin (`plugin/`) | Job |
| --- | --- |
| `rgvi_jammer.cpp` | Rafi's tracker jammer: answers the game's "is this car in a jam zone" check for his place (research/tracker-jammer.md). |
| `rgvi_loadout.cpp` | The game's trunk Loadout on Sunshine cars (research/trunk-stash.md); cars built from a preset, and removing them (research/standouts.md). |
| `rgvi_perf.cpp` | The game's own performance test on the car at Rafi's, for the panel (research/controls.md, "stats panel"). Only reads. |
| `rgvi_pictures.cpp` | The game's own pictures of your vehicles, for the app ("Phone app"). Hooks nothing: it reads the game's file of pictures on a thread of its own. |

The plugins talk to the scripts over VISE's event bus; the events are listed at the top of each source file. Each checks the
game code it touches byte for byte and does nothing if it doesn't match. Nothing they set goes into the save.

## Data model
Lots are in `lib/real_garages_data.luau` (VISE Luau has no file reading, so data is a Luau table; editing it is still
an edit, not a build): id, name, price, kinds, radius (how close you must be to register there), slots as
`{ x, y, z, heading }` (radians). The dev tools app (`dev/scripts`, 2026-12-22, before that in
Sunshine's About page) marks spots and places slots in game and logs the lines to paste. It has its own tile, shows only the
tools switched on in `real_garages_dev.luau`, and sits outside `mod/`, so a release can't include it.

**Every save has all of its own records (2026-12-23, user: no master file), packed as small as they go (2026-12-24, user: one final format, one conversion).**
VISE keeps named blobs of 4096 bytes in each story save, 16 names for all mods together. So everything goes in one blob for as long as it fits:

| Blob | What | Room |
|---|---|---|
| `Real Garages VI` | LLC, lots, vehicles, their looks, Rafi's receipts, Marv's messages, spending | about 37 vehicles with everything; 964 bytes at worst without the vehicles |
| `Real Garages VI 2`, `3`... | looks only, when the first is full | 40 or more looks each |

All 72 spaces of today, each at its longest, take six names at most; 100 vehicles at their longest fit. The next name is asked for before it's needed (one first asked
for late can be refused until the next load). `tests/save_test.luau` measures all of this. The format is at the top of `_records`:

- The first blob is a mark, a check, and numbered parts (company, vehicles, looks, mail, spending, receipts for other cars, license plate texts, an order under way, which of Marv's texts are wanted, what's in the trunks), each written in bits.
- **What a part says never changes. Something new gets a new part, with the next number.** A version that doesn't know a part writes it back as it was. A number of 128 or more means the save makes no
  sense without it: an older version then says so and leaves the save alone. So no later version needs code for the ones between.
- Words, models and vehicle parts are written as their place in a list (`_codes`, `_partcodes_*`). Those lists are only added to, at the end. What isn't in them is saved in full.

**Looks.** Parts that go on the same vehicles stand side by side in the list of 53,827 (`tools/gen_partcodes.py`; since 0.30.0 every part we know of, sold or not, so that a page added within 0.30.x never needs a new place), and a look is the set of its parts' places, the middle one first, then each half the same way
(binary interpolative coding). Real builds of about 140 parts take 85 bytes on average and 155 at most; four bytes a part would be 565. A look goes by its id, a hash of its parts: what comes back is right, or it isn't used.
A look that can't be used right now (its blob wasn't read, or a newer version wrote it) stays in the save as it is, and the car made without it never replaces it. If a look is gone for good,
the car is made with the preset it was last given, for free, and without a tracker. Back to Factory Look still pays back the parts.
A look has one part a slot (2026-12-25). The game's list can name two for one slot (a Venturas BLVD Elegy fresh from its preset: two in its engine bay), and put back on they took turns for 5 s. Saving keeps the one that shows (checked against the preset's own record: right in all nine slots seen); a look saved before that settles on one, maybe the wrong one, and buying the preset again puts it right (`Looks.one_a_slot`).

**The game can save between two of our writes.** The first blob is written in one go, so it's always whole. Looks go in the others before the first one names them, and leave only once it doesn't.
A blob VISE couldn't read (`not_read`) is never written over: if it's the first, Sunshine stays closed until the next load.

**No names left** (other mods have all 16): Sunshine is closed and says why. When only a further one can't be had, what fits still saves. Sunshine writes first and charges after, so a change
that doesn't fit costs nothing. Rafi's book and the car's new look are written after the payment, so he
asks first whether the biggest look there is would still fit (`Records.room`, 460 bytes), and doesn't take the money otherwise.
When every blob is full the oldest payments in the Spending list go first, then Marv's oldest texts; totals, vehicles and receipts never do.

**Saves from older versions** (0.2 to 0.20.0-beta.2): the ledger was text in the same blob, looks were in one file for all playthroughs and Rafi's receipts in another (`scripts\.data`). Loading such a save brings
everything over, a few looks a frame because VISE limits a script's steps; it's in the new format from the next save the player makes. The old files are only read, and stay, so other old saves can still be loaded.
What was bought at Rafi's was listed there too; only the totals come over, as nothing ever showed the list. **Going back to an older version:** it says the records can't be read, and leaves them alone. That goes for the 0.20 betas too, once a save names a lot they don't know (Marv's listing is enough; seen with beta.4, 2026-12-26).

**Release lines** (2026-12-26): every version from 0.20.0 to 0.29.x can go back to any other of them, down to 0.20.0; 0.30.0 starts the next line, and so on. A save from a newer line may not open in an older one. So within a line nothing is added
to the lists a save writes as numbers (`_codes`, `_partcodes_*`), and no lot is added: those wait for the first version of the next line, whose notes say to back up saves first. New save parts (numbers under 128) are fine at any time: an older version keeps them as they are.
`tests/release_line.py` holds every release to this: the lists are compared with the line's first full release, and made-up and real saves have to read the same in that release's own code and come back whole.
From 1.0.0 on, a line is everything with the same first number. The first version of a line has `tools/rollback_notice.md` on top of its release notes.
The formats tried on `refactor` on 2026-12-23 were never released or installed, and aren't read.

**Many saves** (checked against VISE's `save_blob.cpp`, with a model of its rules in `tests/save_test.luau`): every slot holds a whole copy, so loading any, saving over any, and copying or swapping save
folders with the game closed all give back what that slot was saved with. The game keeps blobs it doesn't know: a slot saved over with the mod off still has the Sunshine records it had before. Another
playthrough's are known by the story's id and cleared; an older ledger without that id isn't.

What's left outside the saves (`vise.storage`) isn't records: where out vehicles were last seen, for a script reload (one playthrough's, thrown away for another), whether Rafi's was open, and the dev tools' marks.

`said` remembers which of Marv's texts have been sent. The words are never in the save. A text keeps only what it names (a model's name or a standout's preset hash, a lot's id), so it still reads right when
the vehicle is gone. The newest 8 are kept.

**Rafi's receipts** (what was spent on a car, and how much of it in cash) are kept by Sunshine's car id and model (`ss:22:mule`; `game:<model>` for a car only the game registered). His script asks the main one for them
(`real_garages.receipt`, `receipt_set`), which holds the save. They go when the vehicle is taken off the books. Up to 0.20.0-beta.2 one file of his script had every playthrough's (`1a2b3c4d:ss:22:mule`): a save's own come over at its first visit.
Up to 0.14.0 the key had no playthrough id, so one save's car could show another's spending (2026-12-22). Such an entry
doesn't say whose it is and is worth a refund, so it's carried over only when something in its log is on the car, and stays
unused otherwise.

- **A new game starts empty** (2026-12-23). It loads no save, so the ledger of the story before stayed loaded and went into the new one's saves. The game has a random id per story,
  kept in its saves (research/m0-money-values-saves.md): `rgvi-loadout` 2.5.0 reads it (`rgvi.story.ask`, `rgvi.story`), the ledger keeps it (`story`, folded to 8 hex digits), and another
  id four answers in a row (about 8 s, world loaded) means a new game (`Session.check_story`). A ledger without an id takes the current one. Nothing else is touched: the older
  story's saves have their own records. Without the plugin there's no check.

**What's in the trunks (2026-12-28, user: loot in a car of yours is never lost, over a load too, as in a car the game registered).** A Sunshine vehicle is made anew after a load, when you come back to its lot, by a
delivery of a wreck and in Rafi's shop, and a new one's trunk is empty. So the books keep its bags of loot: which of the game's 30 kinds, and how many (what they're worth is the game's to work out). `_loot` has the rules, without game calls;
`_trunk` reads and asks the game; `rgvi-loadout` 2.10.0 adds the items with the game's own command, called through VISE, so it holds no address of the game's.
- A vehicle that's new to us is filled first, one item at a time, each seen in the trunk before the next is asked for, and only then watched. Within 20 m of you its trunk is looked at many times a second, and a change is on the books at the second look that
  shows it: between taking a bag out and a save there's no time for it to be in both.
- A trunk that can't be read is never taken for an empty one. What the game refuses (not there 5 seconds after it was asked for, a pause not counted) stays owed: on the books beside what is in the trunk, for the next time the vehicle is made.
- A vehicle of ours that turns up empty while the books have loot is one the game made in its place (a mod shop's repair does that), and is filled too. One that turns up with bags in it is only watched.
- A bag with anything outside the 30 in it is another mod's, and isn't kept or touched. Guns aren't in it: they're on every Loadout wheel.
- A wrecked vehicle's loot is gone, as in the game (user, tried 2026-12-28 on a car of the game's). A vehicle the game registered has its trunk in its owner's inventory, which the game saves: left alone.
- Without the plugin nothing is read, kept or put back; what the books have stays. The same with an older version: a vehicle made by it is empty, so nothing can be taken out of it twice.
- A vehicle on its space with loot in it has a marker on the map, as one that's out has, named "(loot in the trunk)" (user, 2026-12-28). It goes when the trunk is empty.
- A bag you carry when you save isn't ours: after the load the game has put it in the trunk of the character's own registered car (user, 2026-12-28).
- At most 600 bytes of the first blob, about 40 vehicles with two full bags; past that the last vehicles' aren't kept.

## Save safety: zero footprint
Uninstalling the mod must leave every save exactly as playable as if the mod had never been there.

- **Mod state lives in the story save, in VISE's save blobs** (`vise.gameui.save_set`, ours alone, ignored and kept by the game;
  see research/m0-money-values-saves.md), so it goes back with the save. Nothing in the game's own data, and nothing about a playthrough in files of ours.
- **The mod never touches save files directly.**
- **Money is final, like the game's own purchases.** Check everything first, charge last, refund at once if the last
  step fails. A quit without saving puts back both the money (the game) and our ledger (the save blob).
- **Uninstalling (decided 2026-12-17):** (1) now: say plainly that registered vehicles live in the mod; their records
  stay in the save, unread, and reinstalling brings them back as they were. (2) later: a "close the business" flow in
  the app that hands the vehicles out one by one so the player can put them in the game's own garages. (3) maybe,
  someday: hand them to the game's own garage system (needs research, touches the game's data).
- **Unsaved progress must match the game.** If the player pays a fee and quits without saving, the cash comes back
  in their save, so the mod's record of that purchase must roll back too. The mod keeps committed state (matches the
  last game save) apart from pending state (since then), and promotes pending only when the game saves. Vice Life
  has exactly this gap (its ownership is per game folder and survives a quit without saving): we must not.

Settled in M0 (research/m0-money-values-saves.md): the game's own phone texts stay in the save for good, so Marv never
uses them (his conversation in Messages is VISE's, in memory). The save blob reverts with the save and is kept, unread, when the mod or VISE is gone.

## Phone app: our own phone host
The app is a web page (HTML/CSS/JS) drawn on the handset's own screen, with a tile on the iFruit home screen and d-pad focus
navigation. It ran on [phone-kit](https://github.com/dazacode/phone-kit) until 0.16.0. Since then we carry a renamed copy of
phone-kit 0.3.0 (MIT OR Apache-2.0, `third_party/phone-kit`), with our freeze fix (dazacode/phone-kit#2) in.
- **Why our own** (user, 2026-12-22): phone-kit has had no commit since 2026-12-14 and no answer on its pull requests, we
  couldn't fix the freeze or the input, and players had two mods to install. Renamed, because several mods share phone-kit's
  files and the last one installed wins. Rejected: VISE's `phone_app` (drawn over the screen, not on the phone, and needs the
  overlay on); drawing it all in Luau or in a plugin (works, as Palmshift and PumpDump do, but means rewriting the app).
- **The parts,** kept apart so either end can be replaced if VISE learns to draw on the phone:
  `phone/host` (Rust, WebView2: page to JPEG frames) -> `plugin/rgvi_phone.c` (starts it, carries the messages) ->
  `real_garages_phone.luau` (the tile, the handset's screen, the buttons). The page's side is `real_garages_phone/sdk/phone.js`.
- **Beside phone-kit:** nothing is shared. Events are `rgvi_phone.*`, the browser profile is
  `%LOCALAPPDATA%\real-garages-vi\WebView2`, the log `real_garages_phone.log`, pages come from `https://app.rgvi-phone/`.
- The page asks the game through `phone.call(...)`; our own Luau script answers (`rgvi_phone.call` /
  `rgvi_phone.reply`) and pushes updates (`rgvi_phone.to_page`). The one built-in is `notify(text)`.
- **One call a frame** (`App.answer`, 2026-12-24). VISE stops a script for good past 120,000 steps in one frame, and `gsub`, `match` and the like count one for every character they go
  through (a plain `find` counts none). A status cost about 38,000 of those with 14 cars and 18 messages, so a delivery and a status or two in the same frame stopped the main script: no lots, vehicles or deliveries until a reload.
  Now one call is answered a frame, in order; the status calls right behind it get the same answer, the newest four (the page gives up on older ones). Marv's messages and JSON texts are kept once made.
  `tests/sim` fails when a frame goes through more than 40,000 characters.
- **One answer is at most 32 KiB** (2026-12-25): VISE drops a bigger one without an error and the app closes. With all 40 spaces taken a status came near it, so vehicles go as lists of values with the fields' names once (`CAR_FIELDS`), and the lot's
  name and who a delivery sends home are said once. Since Dino Golf (2026-12-29: 64 spaces, 33 KB) the vehicles go ahead of the status in messages of their own (`send_cars`, the page event
  `ssr.cars`), at most 19,000 bytes each; the status says which ones are its own, and the page waits for all of them. `tests/sim` fills every space and fails over 30,000 bytes in either (the status is now about 17,300).
- **VISE can't reach the saves** (GitHub issue 16, 2026-12-29): `save_get` stays "unavailable" on a runner VISE doesn't know, or with its Story Save Blobs setting off. After 30 s of a running story the closed page says that, with one
  notice, instead of "Load a story save".
- **No answer from the host** 45 s into a save: one notice. VISE is out of date (`vise.version()`, `Data.vise_abi_minor`; an old VISE
  refuses the plugins, GitHub issue 5, 2026-12-23), or else files are missing: reinstall the mod.
- **VISE refuses the tile** (`not_supported`, GitHub issue 9, 2026-12-26): it stays refused until the game restarts, so the phone script asks once, sends `rgvi_phone.refused`, and the main script shows one notice: another phone mod may be in
  the way. Other refusals are tried again every 10 s. `tests/phone_test.py`.
- **One press, one message** (GitHub issue 4). In phone-kit the plugin sends keys and the script sends pad buttons, so where
  something plays a pad from the keyboard, a press arrives twice: rows skipped, Buy confirming itself. Reproduced in game
  with phone-kit and VISE's `vise-mnk` on, no controller plugged in (2026-12-22). Here only the script reads buttons: `lib/real_garages_buttons` takes a button as held while the
  keyboard or the pad holds it, and only a change from neither to held is a press. Arrows repeat; A and B don't.
- **Any compatibility layer** (user, 2026-12-22). Each button is read from the game's own menu actions first, as VISE's menus
  do: whatever brings a pad or keyboard into the game ends there, with the player's own bindings, so the app never needs to
  know the layer. Then VISE's pad, then fixed keys (arrows, Enter, Backspace, Esc) in case neither answers. The log says once
  which source each button came through. The actions are blocked while the app is open and no native reads a blocked one, so
  each is allowed, read and blocked again in one go (from phone-kit's PR #7, by Swoy). Tried on one layer so far. The game's own
  on-screen hint for Back showed R whatever was bound; it isn't ours.
  Rafi's menu reads up, down, A and B the same way, through the same file. Not its camera keys, nor G at his door.
- **Pictures as the page changes** (2026-12-27, from FeelFried's pull request 12 on GitHub). The browser sends a JPEG when the page has changed (`stream.rs`, the DevTools protocol's screencast, inside the process: no port is opened);
  before, the host captured the page every 33 ms. Outside the game, from a button to its picture: 7 ms, was 55. The stream starts when the app's page takes the place of the blank one, not when it has loaded: that event can come two seconds after the page shows.
  A still page sends nothing, and neither does a stream that has died, so a quiet one is started again after 2 s (0.4 s after a button), which always brings a picture. If it doesn't, the captures take over until the host ends.
- **165 picture sizes, in turn** (2026-12-28, GitHub issue 14; seen on our own PC on Darner Native 2026.12.27.01 with 0.23.0, never on larp-more-better 0.8.1 or 0.9.1). After a press an older page showed. The game writes a picture's pixels straight
  into texture memory (0x14193DE10, 0x1416F7100) and gives a new picture the memory of one released before. Darner Native keeps such a texture by address and description (`files.rs`, `Files::plain`): an old record of the same size is read again when the
  object is made, most likely before the pixels are in, so it finds the old page. Its later look for changed memory skips records marked as left, so that can stay (read in its source, not proven in game). A size it hasn't had at that address has no record to mix up.
  So the host states a size of 690 to 704 by 1206 to 1216 in the JPEG's header (`stream::enlarge`): those columns and rows are in the file anyway, as padding up to its 16-pixel blocks. The page doesn't change and nothing waits; the script draws the first 690 x 1206.
  The widths alone (15) were not enough: on Darner it was fine at first, and by about 100 pictures the pages no longer matched. Darner forgets a record 600 frames after nothing shows it any more, so 165 should be plenty: 298 pictures in one go showed no old page (user, 2026-12-28).
- **The browser starts when the phone comes out** (`warm`), not with the first app, so its memory is used from then on. It draws without the graphics card, which the game keeps busy. In game the FPS is the same with the app open and closed (user, 2026-12-27);
  the game turns frame generation off by itself while the phone is out, so compare with the phone out both times.
- **Opening took a second or two, one time in three** (2026-12-27, up to 0.21.0): the browser looked up `app.rgvi-phone`, a name that doesn't exist, before it took the page from its folder. `--host-resolver-rules` answers that at once: 13 slow openings of 36 before, none of 36 after.
- **When something dies** (2026-12-27): the browser or the page's process gone closes the app, and the next opening gets a new browser (before, the app stayed dead until the game restarted). The host itself gone with no app open: the script
  asks for it again after 2 s, three times a session at most, and at each press on the tile; the early start is then left out. `tests/host_test.py` kills each of them on purpose.
- While an app is open the script claims the phone's home screen with VISE's `overlay_set`, so other phone mods can tell.
- **0.16.0's app folder in phone-kit's** would give a second, dead Sunshine tile. The zip carries an `app.json` for it without a
  label, which phone-kit skips (user's idea, 2026-12-23; tried on phone-kit 0.3.0's host): updating switches the old app off,
  nothing is deleted, other apps stay. If that file wasn't copied, the mod hears phone-kit's app list and tells the player.
- **Big collections** (user, 2026-12-29). Home lists only the vehicles that aren't parked (with five or fewer, all of them), then the lots side by side, each with its picture. All Vehicles has the rest, by lot, name, type or newest.
  Left and right go along a strip (`data-lane` in `sdk/phone.js`; up and down treat it as one row and come back to where you were in it) or to the next group (`data-group`). They're the game's own menu actions, like
  up and down, so they follow the player's bindings: no key of ours, and none named on screen.
- **Pictures of vehicles** (user, 2026-12-29): the game's studio pictures of its models. We ship none. The status names each vehicle's model, the app's script asks for them (`rgvi.pictures.want`), and `rgvi-pictures.asi` reads them from the
  player's own `data\ttdb\ui\ttdb_ui.ttpf` (`GRID_SML_L_VEH_<MODEL>`) and writes `apps/sunshine/cars/<model>.jpg`, once. It finds the game's folder by the files the game has open, whatever runs it. 279 of our 327 models have one;
  trailers, trains, farm gear and the like keep the drawing of their kind, and so does everything if the file isn't found. They show the model, not your paint and parts: the game has no picture of those.
- Left out of phone-kit's: text fields and typing, raw mode, file access, moving money, the clock.
- Budgets shared with other mods: 32 added tiles (8 before VISE 0.6.0), 16 VISE pictures. Memory measured with phone-kit's
  host (2026-12-22): about 80 MB in use, 200 MB reserved, from the first time an app is opened until the game ends.
- Testable without the game: `rgvi-phone-host.exe --vise <folder>` takes the script's JSON lines on stdin
  (`{"t":"open","app":"sunshine"}`, `pad`, `reply`); `--render <app> --demo --pad "down,a"` writes frames to disk (with captures, not the stream).

## Release files (2026-12-26)

Players should be able to check where the plugins and the phone host come from without taking anyone's word for it, and a file that didn't change should keep its hash.

- **GitHub builds them.** A version tag starts `.github/workflows/release.yml`: it builds from the tag's source, makes the zip and leaves it in a draft release, which the maintainer checks and
  publishes. The zip and each newly built file get GitHub's attestation: signed proof of the commit and the run that made it.
- **Built once.** `tools/binaries.py` hashes what each file is built from: its own source, `plugin/build.cmd` and `plugin/toolchain.txt` (the VISE SDK's commit and the Rust version). The same as in one of the
  last 10 releases: that release's file is taken over, if its attestation holds. A new Visual Studio on GitHub's side alone doesn't rebuild anything. So even a comment in `build.cmd` rebuilds all five.
- `BUILDS.json`, in the zip, lists each file's SHA-256, what it was built from, the commit and the run. 0.20.0 and older have none, so the first release after it builds all five.
- A newly built file comes from another compiler than the one on the maintainer's PC, so it's tried in game from the draft before it's published.
- The build job can't write to the repo or sign; a second job without any of our code does that. Actions are pinned by commit.
- **Announced on Fluxer** (2026-12-28, user): `.github/workflows/announce.yml` posts the notes with a ping to everyone when a release is published, up to 3,500 characters and a link to the rest. A plain message, not an
  embed: Fluxer shows tables only there. Apart from the release itself, so a post that fails never holds one up. The webhook's address is a GitHub secret.

## Where the plugins find their files (2026-12-30)
With `enable_plugin_watch = true` in `vise.ini`, VISE runs plugins from copies in `plugins\.vise-hot`, so a rebuilt one can be swapped in while the game runs. It's off by default, but VIper's mod manager turns it
on for everyone (GitHub issue 18: no Sunshine app, and settings nobody read). A plugin that looks for something beside itself (`rgvi_phone`, `rgvi_loadout`, `rgvi_pictures`) steps out of a folder of that name first. New ones have to do the same.
**A plugin swapped in the running game** (a changed file in `plugins`): VISE stops the old copy, which stays in memory, and takes no message from it any more. So `rgvi_phone` waits for its reader thread before it lets go of VISE (without that the game could crash), and the new copy sends
`{"t":"plugin"}` on `rgvi_phone.host`: the phone script closes an open app, whose host is gone, and it can be opened again at once.

## Settings (2026-12-22)
`plugins/real-garages-vi.ini`, three settings, all normal by default. A file and not a page in the app: they're for players who
don't mind the balance, and everyone else needn't see them (user). VISE scripts can't read files, so `rgvi-loadout.asi` (2.2.0)
reads it, sends them with `rgvi.loadout.ready`, and makes the file when it's missing. Anything but yes, true, on or 1 is off,
and so is everything without the plugin. The release includes the file; it's in the repo as `plugin/real-garages-vi.ini`, and
the plugin holds the same text. Read when the game or the scripts start.
- **`everything_free`:** every price Sunshine, Marv or Rafi asks is 0. One function per script decides (`cost` in
  `_live`, `s.free` in Rafi's), so prices shown and charged can't differ. Free things aren't booked, so nothing free
  is ever refunded; what was paid before still is. Rafi's free runs aren't used up.
- **`price_multiplier`** (2026-12-26, user; plugin 2.9.0): every price times 0 to 10, on the finished price, also over Rafi's cap. `Core.times` rounds to whole dollars, at least $1; 0 is the same as `everything_free`.
  Anything that isn't a number from 0 to 10 counts as 1. A delivery's two fees are rounded each, then added. Refunds give back what was paid. An older settings file isn't touched: the line has to be added by hand.
- **`armored_vehicles`:** see Rafi's Garage.

## Languages (2026-12-29)
English, French and Spanish: the app, the game's notices, Marv's texts, Rafi and his menu. Text only: nothing about it is in the save, and a save goes back and forth between languages.
- **Which one:** the game's own when it's one of ours, else English. Asked every two seconds: it can be changed while playing (user, 2026-12-29: the app stayed English). The app's Settings, Language, can pick another (user: the game in Chinese, Sunshine in Spanish). It's in `vise.storage` (`language`), about the player and not the playthrough, so the same for every save.
- **English is in the code, where it's used, and is the key:** `T("Your {car} is here.", { car = name })`, on the page `t('{n} free', { n })`. A line without a translation shows in English. Whole sentences, never pieces put together: other languages have another order.
  Names double as keys in Rafi's shop and so do the vehicle categories: they stay English in the code and are translated where they're drawn (`Lang.name`, `Names.show`, the page's `t(category)`).
- **The words are in `languages/<code>.txt`,** plain text and never script: the English line, then `= ` and the translation. `tools/gen_lang.py` finds every line in the code, checks the files ({names}, length, missing, no longer used) and writes
  `real_garages_lang_<code>` and the app's `lang/<code>.js`. The same words are in `lang/<code>.json`, flat `"English": "translation"`, with `en.json` for every line of the app: asked for by the Linux port (2026-12-29), which draws the app itself. The app doesn't read them. A changed English line is a new line: its translation has to be done again. `check.ps1` fails when one is missing.
- **Scripts share no state,** so each has its own copy of the words: the main script decides (`_language`) and tells Rafi's and the phone's through exports. So a script never compares a text it got from another one: that may be in the language of a moment ago.
- **Parts:** groups, pages, sizes, finishes, builds and the commonest part names are ours. The other few thousand are in English: the game has no words for them that a script can get (research/languages.md). Color names, places, makers and vehicles stay English, as do feet, miles and dollars.
- **Length:** a notice shows about 40 letters; Rafi's menu may draw 390 pieces a frame and every letter is one. The simulated sessions run in French and Spanish too (`tests/sim/run.py --lang`): the menu has to fit, and what's saved and paid has to be the same as in English.
  On a first page too full for it the notice under the list is left out.
- **Tone:** French says "vous" in the app and with Marv, "tu" with Rafi; Spanish says "tú". Nothing gives the player a gender, and vehicles are "Votre {car}" and "Tu {car}", which fits every name.
- **Corrections** come as a pull request on a language file or an issue. The first versions are Claude's. A new language: `gen_lang.py --new <code>`, then `Lang.LIST`, both entry scripts, `GAME` in `_lang` and the button in Settings.

## Marv and the LLC

1. **First contact** (reworked 2026-12-23: the starter deal, below). Once you're free to roam, Marv texts: a free space at a house in Key Lento, and your
   first registration on him. Before that the app says somebody will be in touch.
2. **The fee.** Forming *Sunshine Storage & Registry LLC* costs a one-time lawyer fee, paid with BuckMe from the app. Marv pitches it once the free registration is used
   and BuckMe holds the fee; his letter is in the app all along.
3. **Established.** A confirmation text ("paperwork's filed, you're in business"), and the app unlocks: lot listings,
   then registration and the fleet at the lots you buy.
4. **Once only per save.** The LLC is part of that save's state, like everything else the mod records.

Decided: Marv is messages only, no calls (he's in Contacts since 0.15.1: the objection was the save, and VISE's contacts
aren't in it), the fee is $25,000, and his first message comes about 10 s into
free roam.

- **The starter deal** (user, 2026-12-23), so a new player can keep a car in chapter 1, with no BuckMe yet: Marv's first text gives one free space (`house`, `starter = true`
  in the data: never listed or sold, one land vehicle) and one free registration (`gift` in the ledger). Any other registration costs what it always did, so it waits for BuckMe. The LLC
  isn't needed for that space, and is for everything else: lots, the driver, listings. Marv pitches it once the free registration is used and BuckMe holds the fee; the app
  offers it on the home screen all along. A company from before 0.20 gets the space with a text of its own, without the free registration.
  - No text of his arrives in a mission, a cutscene, a conversation or while you're on the phone, or within 10 s of one (`G.free_roam`, `Mail.tick_free`): the story opens with a character who has no phone.
  - The Ganado is refused until there's an LLC: it's the player's story car in chapter 1, and the game doesn't mark it as registered.

- **Marv writes about what you do** (0.16.0, user's idea and approved texts, 2026-12-22). Something you register, the most
  particular text first: a named standout, the model, a police or military vehicle, one that's damaged, its model year (76 models state
  one), its type. Standouts and odd vehicles always get one while he has a new one; ordinary cars the first time, then one in
  four. He doesn't repeat himself until he has run out. Also Rafi's first rebuild, tracker, factory look, armor, a wreck brought back, $75,000 on
  one car, a registration canceled, and company milestones, once each. 40 s after the fact, 40 s apart, never in Rafi's bay.
  **He only says what the script knows:** never a livery, cargo or body type (a Boxville can be a mail truck, a Mule a
  flatbed, and liveries are only numbered). Not knowing, and not caring, is the joke.
- **How many texts you want** (2026-12-26, asked for on GitHub, three choices by the user): the app's Settings page, kept in the save (part 9, absent for all), so every save has its own.
  All; Only What Matters (the texts marked `matters` in `_messages`: deliveries, money, lots); None. A text that isn't wanted is still filed at its time, so what it gives or unlocks happens
  (`Messages.filed_as`): one that matters waits in the app as read, any other is never shown. His comments about what you do aren't made at all, and he can still make them once all are wanted again.
  With None he isn't in the phone's Messages or Contacts. Sunshine's own notices (a delivery arrived, money back) stay: they answer something you asked for.
- **Marv's texts** live in our app's inbox and, since 0.15.1 with VISE 0.9.8+, in the phone's own Messages: a bubble when
  one comes in, Up opens his conversation, and he has a row in Contacts. VISE keeps all of it in memory, so it isn't in the
  save and is rebuilt from the ledger after each load. `VISE::_ADD_TEXT_MESSAGE` stays banned: what it writes, the save
  keeps for good. Opening the conversation marks everything read in the app too. Links to a screen exist only in the app.
  With an older VISE: the app's inbox and the game's card notice, as before.

## Money and fees
- **Payments go the game's way** (user, 2026-12-23): $1 to $999 in cash, or with BuckMe when your pocket is short; $1,000 and up only with BuckMe (`Core.in_cash`, `G.pay`).
  Never split. A refund goes back where it was paid from: Rafi's book keeps how much of a car's total was cash. The app's sheet says which one pays.

**Registration matches the game's own fee, 1:1** (decided 2026-12-17): what the game's scanner quotes for that model. Mods don't change it (a stock and a fully modded Zorrusso both
scan at $87,400). The game has no price we can read yet, so a fee comes from, in order:
1. `fees` in `lib/real_garages_data.luau`, confirmed in game by us: Zorrusso $87,400, Cavalcade XL $28,250, XLS $16,000, Animus $8,650.
2. `lib/real_garages_fees.luau`: 125 models matched on a saved copy of gta6bible.com/vehicles (players' in-game readings; `tools/gen_fees.py`; it agrees with all four of ours).
3. An estimate for the category (`category_fees`, the median of the known fees), shown as "estimated" in the app and logged with the model name so it can be added.

| Kind | Fee |
| --- | --- |
| Work vehicles the game won't register (Emergency & Military, Police & Service, Industrial & Utility, no known price) | Off the books: 3x the category's fee |
| Boats (0.7.0): the state doesn't register them, so Marv documents them | $500 a foot, rounded to $50, at least $2,500 |
| Scuba gear, as a boat is registered or later on its page (0.22.0) | $1,500, on the same bill |
| Helicopters (0.9.0) | $1,000 a foot, at least $10,000 |
| Planes (0.9.0) | $750 a foot, at least $10,000 |
| Military aircraft, unarmed | 3x that |
| Armed aircraft, when the one you're in has guns, a searchlight aside (a LAZER always; a passenger Valkyrie goes by size since 2026-12-27, user) | Fighter jet $2,000,000, Valkyrie $1,000,000, anything else $500,000 |
| A preset with guns on an unarmed aircraft | Its own price plus the difference between the two fees (`Prices.build_price`) |
| Trailers and trains | Refused |

- Lengths are the game's own (`GET_MODEL_DIMENSIONS`, measured into `lib/real_garages_boats.luau` and `_aircraft`); a boat missing there is measured when registered.
- **Scuba gear** (user, 2026-12-27; a player asked): the registration prompt offers it, off until picked, for the 19 boats the game has a part for ([boat-gear.md](research/boat-gear.md)). It's an ordinary part, so the boat's look
  keeps it and the save's format doesn't change (`lib/real_garages_gear`). On most boats it takes the place of the loose cargo on board, and the prompt says so. It's in the look before the payment, put on the boat after it; not on after 6 s: the registration is undone and all of it paid back (user), so it can be registered without.
  **Add scuba gear** on a registered boat's page does the same later, for who had the boat already: you have to be within 60 m, and only the gear is paid back if it fails.
  At Rafi's Dock it's one of the choices under Loose Cargo (`Slots.scuba`): called Scuba Gear, at Sunshine's $1,500 (a load is $150). A boat has one load, so another one, Empty, a preset or the factory look can take off gear that Sunshine was paid for and Rafi can't refund:
  he says so on the first press and does it on the second (user, 2026-12-28; `gear_warning` in `_shop_menu`).
- The game says what is a helicopter, plane or boat (`IS_THIS_MODEL_A_*`), since some sit in other categories.
- Research, later and carefully (a wrong call can fault the game): the scanner probably reads the vehicle item's cost from the game's item database
  (`ITEMDATABASE::_ITEMDATABASE_GET_ITEM_SHOP_COST` and the acquire-cost natives; their arguments are only guessed so far). That would give every model's real fee.

## Properties

| Property | Spaces | Price |
| --- | --- | --- |
| Vice Noveltease | 2 | $40,000 |
| Chip's Back Lot | 1 | $30,000 |
| 10th Avenue Lot | 3 | $30,000 |
| Ocean Beach Parking, Level 2 | 6 | $300,000 |
| Peacock Bay, Pier 2 | 2 slips, up to 62 ft | $20,000 |
| Manatee Harbor Marina, Pier 3 | 1 slip, any length | $100,000 |
| Southpoint Airfield | 1 stand up to 72 ft, 1 helipad | $350,000 |
| Gellhorn Raceway Paddock | 22 | $550,000 |
| Old Monarch Warehouse | 5 | $75,000 |
| Kalaga Backwoods Camp | 4 | $60,000 |
| Dino Golf | 11, 1 helipad | $160,000 |
| Caladium Farm | 8: 2 giant, 6 oversize | $180,000 |
| One for after the story | 3 | $300,000 |

Lots are priced by how good the place is, not by size ($10,000 to $100,000 a space). Dino Golf (2026-12-29, user) is far out and run down: $10,000 a space, and $50,000 for the helipad, a patch of old driving range. It mixes cars and a helicopter, each space with its own `slot_info`; the airfield is still the only place for a plane.

## Lots in the world

In since v0.6.0 (passed in game 2026-12-17).

- Lots: Chip's Back Lot (Key Lento, 1 space, behind a working Pay 'n' Spray), 10th Avenue Lot (La Perle, 3 spaces,
  the cheapest per space, across from a gang house: flavour only), Ocean Beach Parking, Level 2 (6 spaces, $300,000,
  a parking garage by the street racers).
- Markers: the game's garage/property styles are short-range (radar and nearby destinations only), so lots use
  styles of our own parented to `BLIP_STYLE_SAFEHOUSE`, which the pause map shows (unfilterable), with the Sunshine
  logo and the lot's name. Parented to the garage style they stay short-range.
- **No marker on Jason's Place while you're in the house** (user, 2026-12-30: the game keeps the marker floating on the screen as you walk around inside). A lot with `hide_inside_m` loses its
  marker while `INTERIOR::GET_INTERIOR_FROM_ENTITY` gives an interior for you and you're that close to its space, so it's off the pause map too until you step out. Only that lot: one in a parking garage may count as indoors. The house is one interior, 140545, in every room (in game, 2026-12-30).
- **Gellhorn Raceway Paddock** (2026-12-25, GitHub issue 8): one straight row of 22 bays, 792 ft long, marked from a parked car and squared up on an even 26 ft step. Passed in game full, no FPS trouble. You register anywhere along it (`radius` from `marker`, its middle).
  Cars come one at a time within 390 ft of you, so from the middle nearly the whole row is there. `tests/sim` fills every space of every lot: a status then goes through about 8,000 characters in a frame.
- **A car sent home is moved, 0.8 m up and frozen,** then let down once the ground there answers (`G.land`, 2026-12-25: they hung in the air). On-ground alone says yes and does nothing: the physics has to be woken, as on Rafi's trip.
  A second later it's looked at: still up, tried again (5 times); fallen through, put back.
- **Old Monarch Warehouse** (id `capri`; 2026-12-26, GitHub issue 8): five side by side on Sweetbay Road, Capri. The listing only says it's said to be haunted: what's in the building is for players to find.
- **Kalaga Backwoods Camp** (2026-12-26): four spots on dirt and slopes, kept as marked, not squared up. Any land vehicle may park there; the listing says what it's for.
- **A lot's own announcement** (`told`, user, 2026-12-26): Marv's words for a new listing instead of the usual ones, in one bubble. The paddock's and the
  warehouse's name the player whose ideas they were. A company formed later gets no listing texts, so the paddock's listing in the app has the name too.
- **A lot for after the story** (`after_story`, 2026-12-26): not in the listings, on the map, in Marv's texts or at registering until the game's own story percentage is complete (`G.story_over`, [story-completion.md](research/story-completion.md)); then Marv texts about it. It only decides about buying: a lot you own stays yours whatever the game answers (`Live.lot_open`). Its name stays out of the docs.
- **A picture of each lot** (2026-12-29, the user's screenshots): on its card and page in the app, `lots/<id>.jpg` in the app's folder, 720 x 405, made by `tools/gen_lotphotos.py`, which has each one's crop. Nothing in the save, loaded as it comes into view; a lot without one shows the drawing.
- Street parking: the game's parked-car generators are off over your lots' spaces (not in the save): one box a lot, but one for each group of spaces in a row over 330 ft, so the rest of the place keeps its cars.
- Cars in the way: game cars of population type 6 or 8 (8 includes a gang hangout's) on a space, or turning up on
  top of one of ours, are cleared once off screen and not right beside you, or 120 m off. A hangout's own car spots
  are best avoided: the 10th Avenue spaces were moved behind them.
- **Sizes for land vehicles** (2026-12-29, user: a crane went on a space for one car): standard up to 7.1 x 3.0 x 2.5 m, large up to 8.6 x 3.6 x 4.0 m, oversize up to 13.5 x 4.6 x 4.8 m (buses, semis, the tank, the Marshall), else giant (the Dump and the CR5013 crane), by the game's own dimensions, a few placed by hand (`Data.vehicle_sizes`). A lot has a `size`, a space can have its own; without one it's standard. A vehicle gets the smallest free space that takes it. The rule counts when you register one or park it on another space: one that's too big for the space it has keeps it.
  Every space was measured in game with rays (`dev/scripts/real_garages_roomlab.luau`, `tools/room_report.py`). Vehicles don't stop those rays (checked). Large: Kalaga, Gellhorn but for five bays with less room (its doors are about 4 m high), Dino Golf but for the seventh. Ocean Beach is standard: nothing large gets out of the building (user).
- **Caladium Farm** (2026-12-29, user: buses fit nowhere): the one lot for oversize vehicles, a truck yard on a private road where the game parks semis and trailers. Two spaces are for the giants, set midway between the props by a map of the yard from above (rays straight down every metre, `MAP` in roomlab: the side rays missed a pole); the rest take anything but those.
  Its street parking is off 8 m round the spaces, not 4. An oversize vehicle's space is cleared by outlines seen from above (`Core.boxes_touch`, `touching` in `_parked`): 2.5 m round the middle missed a truck beside a Dump, which is 7.3 m wide. It isn't made while you stand where it would be.
- What a lot takes: its `kinds` (`{ "land" }`, `{ "water" }`: marinas take boats only), `max_len_m` for a slip's boat, and a space can have its own kinds and length limit (`slot_info`).
- Vehicles near a point are found with `_GET_ENTITIES_NEAR_POINT`, never `GET_CLOSEST_VEHICLE`, which hangs the game on a vehicle still streaming in
  (2026-12-24; research/m0-lot.md, "Finding vehicles"). If it fails, the game's nearby list does, up to about 60 m.
  Helicopters are there from as far off as anything else (user, 2026-12-28: they came so late that the pad looked empty). The 45 m they had to themselves was
  from before this search, when none found one on its pad and they doubled; it's still the rule while the search is out of order.
- Boats are put on the water's surface (`GET_WATER_HEIGHT_NO_WAVES`) and anchored in their
  slips (`SET_BOAT_ANCHOR`), the anchor up when you take one out.
- Never a car made on top of you; wrecks on a space aren't replaced that session.
- Deleting a copy we made often fails after you've driven off, with DELETE_ENTITY and DELETE_VEHICLE alike (no crash). After three
  tries it's let go, and a second later deleted by `rgvi-loadout` (`rgvi.delete`), which only takes a vehicle no script holds
  (2026-12-27: a full paddock, 21 of 21). Without the plugin, or if that fails too, it's handed back to the game and reused when you're back.

### No attendant (2026-12-17)

A lot attendant is out of character for a company that buys old lots
and stays under the radar; everything goes through Marv on the phone, and Rafi does the fixing. Registration
stays in the app. If an NPC is ever added, it's **Rafi at the lots**, interactable (repairs, a word or two). Notes
kept for that: `VISE::_CREATE_PED`, spawned near and removed far like the parked cars, invincible;
`vise.gameui.prompt` / `group` for the game's own button prompt; the game's subtitle bar for his lines; no custom
voice, but generic greetings from the ped's own voice bank play (docs/re-deep/ambient-speech in VISE);
`GET_PLAYER_INTERACTION_TARGET_ENTITY` and the game's greet as an experiment. Risks: shootouts and missions
scaring him off (calm-ped natives to check), prompts belong to the script thread and need rebuilding after a
reload. Anything he does stays a script function the app can call too.

## Delivery and GPS
- **What it costs:** without a driver, a delivery is Marv's sketchy guy: $20 + $30 a mile (from the car to you), plus the repair, since every vehicle comes repaired. If you reach a vehicle before
  its delivery does, or cancel its registration, you're paid back. Aircraft are never delivered; one airfield is enough.
- **An order that never comes is paid back** (2026-12-26). From the payment until it's done, a delivery, repair or replacement is in the records (`due`, part 8). A save made in those seconds, loaded later, or a script reload
  has it and nothing is on its way: `Delivery.tick_lost` pays it back, the way it was paid, or gives the free run back. Not simply refunded when the world is let go: a save from before the payment has its money already.
  A repair the look at the sky gives up on is called off the same way; before, it kept every later order waiting.
- **The car:** the real one is moved when there is one, else it's made new with its look. It waits 4 s (`delivery.eta_s`), and has a map marker of our own, like every vehicle that's
  out (the app's drawing of its kind, `tools/gen_markers.py`, 2026-12-22).
- **The game's own choice first** (2026-12-29, user: Scooter Bros picks better places, parking lots for one): `real_garages_spots` asks the engine's spawn search the way that app does, with its settings, ranking and
  tries (`docs/research/delivery-spots.md`): parking spaces and the like before a road's side, the nearest first, out of your sight if there is one, free, dry, and reachable on foot. Never on a lot's space. By road and by track,
  below, are for when it finds nothing.
- **By road:** left at a curb 35-110 m away (behind you first), facing with traffic. Rings are searched from 35 m out for a road point with a curb (`PATH::IS_POINT_ON_ROAD`: written
  when VISE couldn't give the node natives the aligned out-pointers they want). Without the curb rule the first try landed mid-lane under a bus.
- **By track:** dirt and gravel aren't road to the game, so when no ring has one, the rings are searched again with `PATH::_IS_POINT_NEAR_ROAD` for ground flat for a whole car, dry,
  clear for 7 m, lined up with the track.
- **By water:** open water near you, at least 1.5 m deep (no ground or pier above that), nothing within the boat's length, searched 30-220 m out.
- **Set GPS** (`HUD::_SET_NEW_WAYPOINT_AT_COORD`) goes to a parked vehicle's space, an out one's position or where it was last seen. A lot with an `entrance` (a long pier) or a marina
  is reached from its entrance or marker, since GPS routes by road and finds no way out to a slip. A lot's `entrance_note` is a notice at that entrance, once a session.

### Moving (2026-12-29)
- **Only in the app** (user): a parked vehicle's page has Move. Driving or parking on another lot never changes where a vehicle is kept: in GTA 5 that happened by accident, and it annoyed them.
- It lists your lots with a free space it fits, by size, length and kind as when registering, the nearest first and its own lot last. A full lot isn't listed: nothing is swapped.
- **What it costs:** nothing within a lot. To another one, the delivery rate ($20 + $30 a mile, from space to space) or one of Rafi's free runs.
- **The vehicle:** when it's in the world, the same one is moved, with what's in its trunk (between lots far apart it's put away on the way, as when you leave); otherwise it turns up on its new space when you come near. If you'd see it go or arrive, it happens behind the look at the sky.
- Not while you're wanted, at Rafi's, in it, or another job is on, not for the last vehicle you used while the game holds it, not onto a space with something standing on it, one of your own that's out included, and
  not from a moving car if you'd get the look at the sky. The page sends the price it showed: if that has changed (a free run used meanwhile), nothing is charged and it shows the new one.
- Nothing new in the save: only its lot and space change.

## Repairs and the driver
- **The price:** damage (the worse of engine and body health) x 5% of the vehicle's registration fee. A wreck counts as fully damaged. The save keeps each vehicle's health for this.
- **The driver:** once you own land, Marv offers Rafi, driver & mechanic, for $25,000 (one time): 5 free deliveries (repairs included) per in-game day, counted when the clock passes
  midnight. The offer's text also covers what the mod already does: cars at crime scenes are never impounded.
- **On the spot** (2026-12-22, user; as Scooter Bros does): within `near_m` (150 m) of a vehicle that's out, or at its lot, a damaged one gets Repair and a wrecked one Replace, for the
  repair alone or one of Rafi's free runs; an undamaged one gets nothing. The view tilts up at the sky while it happens: our own camera, copied from the game's view each frame, not the
  game's shot (which natives it uses isn't known).
- **Wrecks** are always replaced by a new vehicle with the same look, also on a delivery: no repair brings back a burnt-out shell. The old one goes under the ground first, since the game
  may refuse to delete a car you've driven: a cleared wreck is looked at again a second later and, still there, goes by the plugin's delete (2026-12-28). A car wrecked in water is delivered instead. A wreck on a space is fully damaged on the books and not replaced that session.
- **Aircraft** can be repaired and replaced; a wrecked one further off gets Rebuild, for the repair alone: back on its space (2026-12-22: a jet blew up on the runway, and only going to
  the wreck, which has no marker, brought it back).
- **A missing part is a job for a garage** (user, 2026-12-29): a car that reads undamaged gets no Repair button because a bought part fell off. A delivery puts it back; Rafi does with Repair Vehicle, which he
  only has when the car reads damaged.
- **Parts that came off:** the game's repair leaves a fitted part (a bought bumper) off, so after a repair the car's body parts are taken off and fitted again
  (`lib/real_garages_refit.luau`, 2026-12-23): near you behind the look at the sky, on a delivery of the same car, and at Rafi's. Only what's on the car then goes back on: a part taken
  off at Rafi's stays off. The look isn't saved until it's done.
- **Health on a car made anew:** body damage comes back (weaker, no dents), set a few seconds after the car appears (58% read back 54%). Engine damage only counts toward the bill: engine
  health below 1.0 wrecks a car we made, and 660 on the old 0-1000 scale is capped at full. Set on a freshly made car, either wrecked it at once, and the wreck handling then made 52
  burnt copies before it was stopped (0.5.0).

## Rafi's Garage (0.10.0)
**Why:** the game's shops refuse some models inside their own script, and no way in was found
(research/mod-shop-door.md). So Sunshine has its own shop, at Euroform Automotive's back door, for any car.

- **The visit:** stop at the door, D-pad right (G), or since 0.13.0 drive up to the roller door, which opens for you. The
  car goes to a car park roof nearby (the game's own shop script grabs a car inside its interior); one over 10 m (8 before 2026-12-22, which left ambulances at the door), a boat or
  an aircraft is worked on where it stands. It comes back facing out of the door; one of 7.2 m or more (Police Riot,
  Stockade, ambulances and up) is lined up along the alley instead, as it couldn't turn there (user, 2026-12-22).
- **Any car can preview, only a registered one** (Sunshine's or the game's) **keeps what's bought.**
- **Prices:** the slot's base price x the car's class, a little more down the list, never over $10,000 a part. The game's
  own part prices can't be read. **Back to Factory Look** is free and refunds everything in the car's book; on a build of another kit, only once the fresh car has taken the old one's place (2026-12-26).
  A part that isn't from the game's own list for the car (`slot.extra`) is sold only once it's been seen to go on (`Parts.try_first`): press A early and he looks first, moving on calls it off.
- **What's fitted is always on its own page** (2026-12-24): a preset can bring a part the shop never lists (a Cheetah's Intake 4), so it's added to that page's list.
- **What a part adds to the engine** (2026-12-24): a line under the list on pages whose parts do ("Engine +20. Fitted now: +15."), from the game's files (`_partfx`, `Names.gain_line`). Only
  shown when the performance panel isn't there.
- **The performance panel** (2026-12-25, `_shop_perf`): bottom right, as the game's own mod shops have it (user's screenshot): speed, acceleration, asphalt and off-road handling, strength, and the two
  ratings, with what the part, preset or Race Prep on the car changes, and a marker for the stock vehicle. The game's own numbers, measured on the car as it stands, over and over while the menu is open:
  no list of what parts do. Compared with the car without what's only being looked at. Drawn in `_shop_chart` with VISE's drawing kit
  only: **nothing new is built for a VISE without the kit** (user, 2026-12-25); the old overlay menu stays as it is. The kit gives the game's font where VISE can read it and its own Roboto where it can't, so text asks
  for a face by its job ("condensed") and gets better by itself. A page shows 5 to 8 rows beside the chart (a group's page names what's fitted on the highlighted row only), whatever fits in 390 pieces with the notice (`rows_that_fit`; without the game's own button pictures the kit builds LT and RT from 16 pieces each, so `_shop_draw` draws those two itself; the simulator fails a page that takes
  more). No `rgvi-perf.asi`: no panel.
- **More than the game's shop lists** (2026-12-22): parts the car's own kit takes but the shop leaves out (871 liveries, most
  of them traffic's; not crash damage panels), and the game's generic engine and transmission upgrades on land vehicles
  whose shop has none. They change the sound too. No gearbox on electrics, nothing on pedal bikes.
- **Rafi sells every part the vehicle's own kit takes** (2026-12-25, user: "anything compatible, not if a mod shop sells it"), not only what the game's shops list: `_kitparts_*`, from the game's files, 1,700 to 4,900 parts a model. The shop's own come first, then those with a
  name, then the rest as "Center Cap 212". A page without parts in any shop is there too (Pistons, Interior Props, Roll Cage). Left out: crash damage, the pieces paints are made of, base bodies, and slots nobody could name (the log says which).
  - They're split up when a page is opened (`Slots.fill`), and a page over 60 parts only has the rows near the highlight made: a livery page has over 1,400, and VISE stops a script that does too much in a frame. Left and right go 10 at a time there.
  - Every page has a name (`MORE_SLOTS`). The kit is the model's first one: a standout on another kit is offered the model's own parts.
- **Back to Factory Look** (2026-12-26) waits, as a repair does, until every job already asked for is done: they're paid one at a time, and would go on over it. So does another wear level: picked halfway, it left the car half one and half the other (user). It takes armor and a load off itself, as the preset may leave them on.
- **Loose Cargo** (2026-12-25, user: a preset left junk in a Bison's bed and nothing could take it out): slot `F225A922`, which no shop lists; cars have it too, in the trunk. Its page, under Body, has every load that fits (user: players should be able to pick), 172 on a Bison, on 200-odd models; $100 times the class, Empty is free. The game's names ("Propset Cargo 43") say nothing, so they're Load 1, Load 2 and so on. A vehicle that takes none has no page, unless a load is in it. A saved look without cargo takes off what a build brings (`G.apply_look`).
- **No Plate Holder and No Mirrors** (2026-12-25) are the game's own parts without a model, which only hide pieces by name: `EAB1EA41` for the mirrors (cars too, and each side alone). The plate holder, on motorcycles (a tail tidy delete: bracket, plate, its light and the rear turn signals): plate position `FE83473C`, no plate or mount, and `91532B00` (`slot.with`).
  No vehicle has that last one; `rgvi-loadout` 2.6.0 gives it the names on a motorcycle's tail while the game runs. Without the plugin the bracket is back and nothing else changes.
- **Custom Plate** (2026-12-25), first on the Plates page (last, the game's own Plate Text was taken for it): 8 characters, letter by letter, $500, the same on any vehicle. Only on Sunshine's vehicles, never one the game registered: the game would write the text in its own records (user).
  The text is in our save by the vehicle's number (part 7). The plugin puts it on (docs/research/custom-plates.md), `_plates` asks again whenever the car is made anew or has been at Rafi's. The newest choice counts: buying one of the game's Plate Texts takes ours off, a preset doesn't, and Back to Factory Look takes it off and pays it back.
- **The car settles after every change** (2026-12-25, user): asleep, it didn't show what tires, ride height or a preset do to how it sits. Whenever its parts change it gets a tiny lift (`Parts.tick_nudge`), not on the paint, light and plate pages.
- **Sizes and kinds** (2026-12-26, user: too many parts were only a number). Parts of the wheel, height, grip, tread, sidewall and brake pages are named and ordered by the game's own numbers (`_sizes`, from `tools/gen_sizes.py`; `_order` sorts).
  Such a page has one price: a price by place would make the biggest the dearest. Twins and odd sizes no factory build has are only listed when fitted. Where a page's name doesn't say what it does, a line under the list does (`Names.ABOUT`); no line claims one grip is better, that isn't known.
- **Performance is for parts that change stats** (user, 2026-12-26). Parts that are about looks and change stats too stay where the game has them, and the page says so: Spoiler and Aero (handling), some Exhausts (power). Tires and ride height stay in Wheels & Tires.
- **Parts that do nothing aren't sold** (user, 2026-12-26: only when that's certain). 47 parts have no model and change no number (research/mod-parts.md, "Parts that do nothing"; `_sizes.nothing`, `Order.worth_selling`), and a page of nothing else is gone. A car that has one keeps it, with its receipt.
  Steering Rack is under Performance, on the two cars that take one that works. Weight has one part left whose effect wasn't found: under Body, and the line says so. The empty Exterior Prop is only listed where it can take another one off.
- **Air suspension** (2026-12-26) isn't a part of its own: the game gives it with a ride height of 2.0 in lower or more, on any car tried. The rear page's parts can bring it alone, so the front and rear pages send players to Ride Height for it (user). Rafi's says so in the line under the list; the rows have no letters left for it beside the chart.
- **"Won't fit"** (2026-12-25) is for a part that brought nothing: if the part isn't listed but what it brings is on the car (a tire's tread, grip and sidewall), it can be bought, and those are what's kept. The page then says stock on the next visit: left that way, it takes a very unusual build (user).
- **Handling Setup** (2026-12-25) is what Kerosene's list calls "Engine Tune": it's all grip and suspension. Its parts are Road, Off-Road, All-Round, Loose (less grip everywhere) or Standard by what the game's files say they do (`_setups`), numbered from mild to strong as the car has them.
  Same price as before, and no revving there.
- **Livery Layer 2 says LOCKED** until the car wears a livery that takes a second layer (2026-12-25); before, every part in it read WON'T FIT. The game is asked (`G.slot_locked`).
- **Armor** (2026-12-22): a group of its own with Body Armor (four levels), Bulletproof Tires and Bulletproof Glass, the
  game's own parts that no shop lists (research/mod-parts.md). Only with `armored_vehicles=yes` (Settings, above): the
  tires and glass can't be shot out and level 4 takes a great many bullets, which is out of balance and nothing the game sells (user). Flat prices, no class and no $10,000 cap: body
  $110,000 / $125,000 / $140,000 / $150,000 (all over BuckMe silver's $100,000 limit, user 2026-12-23), tires and glass $150,000 each. Cars and trucks get all three, motorcycles only
  tires, boats and aircraft none. They're ordinary parts, so they save with the look, and stay on a vehicle when the setting
  goes back to no. Back to Factory Look takes them off itself, before the preset: no kit owns them, so the preset might leave them
  on after the refund.
- **Panels** (user, 2026-12-29; `_shop_panels`, data `_panels` from `tools/gen_panels.py`; research/mod-parts.md, "Panels"): under Body, **Doors** (front and rear on a car with four) and **Fender (Left)** and **(Right)** with Stock and Remove (the front doors one side
  at a time too), and Remove first on the Hood, Trunk, bumper and Grille pages where the kit takes it. $50 whatever the car, putting back is free. Door, Fender, Trunk, Body Shell and Side Skirt Material: carbon and plastic, named like the hood's twins, and the same
  panels in Two-Tone and Accent. On 98 models the game's list of door pieces has only the front ones (user, Caracara 4x4, 2026-12-29): rgvi-loadout 2.12.0 gives it the rear ones too, in memory. Ordinary parts no shop sells, so they save with the look. A model only gets what its kit takes and its chassis has a zone for (198 models). Side Skirt Material says LOCKED until there are skirts. Rear fenders are the body shell: they don't come off.
- **Widebody kits and custom fenders** (user, 2026-12-29; `_shop_panels`): the Elegy (1990) and Comet (1988) have a **Body Kit** page under Body, Stock and Widebody Kit, $6,000 times the class. The part is in the slot of the whole builds (Preset Looks), so two pages share
  a slot: both say what's really in it, the kit is left off the other one, and it's undone like an ordinary part, not like a build. Nine models have fenders of their own in the fender slots, listed after Remove as Fender 1, 2...: no preset or shop names them.
- **Rule: a part that changes a vehicle's looks or how it works is sold** (user, 2026-12-29). So the dented panels the game puts on traffic are on their pages, last ("Damaged Hood 1"; hood, trunk, bumpers, grille, fenders, windows...), and scrapyard doors and fenders in another paint, $100 each whatever the car.
  New pages: tool boxes, foot steps, rust on work machines, trailer mudflaps, bed lights and a few more (`MORE_SLOTS`). Left out as faulty: `99F311ED` and `85579284`, one rear door off, which hide a front window too. Repair refits all of them (`gen_bodyparts.py`). What's still without a page: NEXT.
- **The paint shop** (2026-12-25, `_shop_paintshop`; user: the list of slots was "very confusing to browse", choices hold over other choices): Paint & Wraps opens pages by what you're painting, not the game's slots.
  Whole Car (the game's Factory Paint and Paint Type, all paints at once), Body (the first paint), Two-Tone and Accent (the second and third), Wheels, Livery & Stickers (what's left, as a plain list). Each has Color, Finish and, only when the finish on it
  shows one, Shift Color. Two-Tone and Accent also list the panels that can take them, switched on (at the material's price) and off (free) right there, back to what the panel had when that was this visit, else to the body's paint; a highlighted panel is shown in it. Locked panels are left out. A panel that's in the other paint says so ("In Accent"), and Body can take them all back at once, free. The materials stay on the Body pages too, named
  after their paint ("In the Secondary Paint"); no shop lists them, so they're added for the paints the vehicle has.
  - Wheels (2026-12-25, user: their colors belong here): Color, Finish, Color Layout (the game's Factory Rims: how much of the rim takes the color) and Brake Calipers, taken out of Wheels & Tires. The same 250 names and families as the body. Whole Car leaves the wheels alone. What the car came with has no name of the shop's: "As Fitted".
  - Colors come in 12 families, each from light to dark, or all from A to Z, by the game's names with a swatch. The user is colorblind: the name, the family and the order carry it, the swatch is an extra. All colors cost the same.
  - A color brings its own shift, so a pearl or flip is right after a new color. What's on (OWNED, the tick) is worked out from what a bundle brought, as a bundle is never on the car (`_shop_paint`).
  - **Purchases take turns** (`Parts.order`, every page): what was bought counts as the car's own a moment later, and a second purchase before that undid the first, paid for and gone (user: panels picked quickly). `Parts.tick_bought` does both steps, and waits while a repair has the body parts off (2026-12-25), else they'd no longer count as the car's own. No repair starts while something is still going on.
  - **A quick second A** (2026-12-25) does nothing for 0.6 s on a panel just picked, or when a finished job has left the list and another slid under the highlight (`Buttons.slid`). Moving the highlight ends the wait.
  - A tracker taken off is also taken out of the car's own parts (`Parts.strip_tracker`), or undoing a preview would fit it again. No part pages open, and no leaving, while a bought preset settles; Presets waits for purchases still going on. Back to Factory Look leaves the car's own tracker on: only Remove Tracker takes it.
  - No performance chart here: paint changes no number, and the rows need the room. Data: `_paints`, from `tools/gen_paints.py` and `tools/paint_rgb.tsv` (read from the game once).
- **Rafi's Services** (2026-12-25, `_shop_restore`; user: one menu for restoring, under his services for flavor): Remove Tracker and Repair Vehicle when there's reason to (the first page's row says TRACKER or DAMAGED), Restore Paint, and the seven
  places that wear (Paintwork, Body Panels, Engine, Exhaust, Wheels, Tires, Interior), each saying how worn it is. A place opens a page with all six levels, Like New to Worn Out, shown as they're highlighted: better or worse, as someone might want
  a rust bucket (user, 2026-12-25). Whole Car sets every place at once, not shown first. It's the first row of his menu, and the page shows all its rows at once (up to 13; other pages 8). Flat prices whatever the class, about the game's own (`Data.garage.prices.wear`; user: Rafi's were far too high): paintwork, body panels and Restore Paint $200, engine and exhaust $50, wheels, tires and interior $100, whichever way it goes; what's at that level already isn't charged, and Back to Factory Look pays it back.
  Every place the vehicle's kit has wear for is there, also when it came without (a police car; "AS BUILT", 2026-12-25): its page starts on Good, and Restore Everything leaves it alone.
  Back to Factory Look is at the end of the page: all that restores a car is here (user, 2026-12-25).
  Restore Everything makes what's Used or worse like new. Good is what most cars come with, so it's left out (user: a sound car looked in need of $5,400 of work). The game's own shops restore to Like New too, for $50 to $200 a place on the user's
  test car (Paint, Bodywork, Engine with the exhaust, Wheels, Interior). Its single panels (Restore Hood...) aren't sold: Body Panels does them all.
- **A cheap respray is a disguise, never the car's paint** (2026-12-25, user's idea; `_respray`): the game's shops sell one that lowers the heat, and the game forgets the paint under it with a load. So a car's saved look keeps the paint it had
  (`Books.update_look`): a load or a car made anew brings it back for free, which is fine, as nobody saves while wanted. Rafi's Restore Paint puts it back on the spot, from that look. Until then his Paint & Wraps sends you there, as what's painted
  over it would be gone with the load. A look saved with the respray on, before this, has nothing to give back: then he just paints over it.
- **What the car wears is its look, whoever changed it** (user, 2026-12-26; `Out.tick_out`): twice a second Sunshine glances at the parts of the car you're in, and a change that's still there at the next glance goes in its look. So it's in the
  save about a second after you buy it, paint too, in any of the game's shops, another mod's or a trainer. A part only looked at is taken out the same way once it's put back. It never looks for a shop, a payment or the game's autosave.
  Every 10 seconds, and as you get out, the whole look is read as well. Not at Rafi's: there it's what you bought. Before, a paint had to be driven 25 m first (2026-12-25), and was gone after a load when you saved sooner (user).
  A look still never loses paint it had (`Respray.keep`): the game's shop takes the finishes off for a moment, and Restore Paint once made a Cheetah black.
  Only a missing finish counts as lost (2026-12-26): 152 presets on 52 models have a finish with no color under it, carbon most of all. Judged by the color, they lost their paint to the one from before the preset, at the next load or delivery.
  If the cheap respray comes within 25 m of where another paint first got in the look, what it covers is the paint from before that (2026-12-26, code review): browsing paints and then buying the cheap one lost your own.
  The price: a new paint bought and then sprayed over in the same visit comes back as the one before it.
- **Slots with no Stock row** (paint, colourway, tint, wheels, kits): taking such a part off never redraws the car
  (research/mod-parts.md).
- **Repair** ($300 x class) shows only on a damaged car.
- **Register with Sunshine** (0.11.0) near the top of the menu, under his services, choosing a lot with a free space: register where you mod.

### The menu, the camera and the light

- **Rafi's menu is drawn by the game** (2026-12-23), as script sprites through VISE's `ui_kit_draw`, in the game's font and button icons.
  VISE's overlay, which drew it before, is off when VISE protects frame generation, and the shop then opened with no menu and no way out. The
  overlay is the fallback for a VISE without the kit; with neither, Rafi keeps his door shut and says so. The game draws 400
  script sprites a frame and each letter is one: 8 rows, and nothing but black during a trip. It looks like the game's mod shops
  (sizes from screenshots, `LOOK` in the script): dark left side, grey parent over a white title, the fading white highlight, the bank
  balance with its badge, button hints. The player is held by the game's own script state request, revoked on leaving. Not copied (user): their tabs, tiles and sub-variants on the d-pad; ours stays plain lists.
- **The bank balance at Rafi's has BuckMe's own icon** (2026-12-23), drawn from the player's game files, not a copy or a look-alike of ours.
  It goes away for 6 s when money moves: the game shows its own display in that corner then (0.20, user).
  The digits are in the game's bold menu font: its own money font is out of a script's reach (docs/research/controls.md).
- **Rafi's camera goes to the part you're browsing** (2026-12-23): a side of the car per kind of part (`lib/real_garages_views`, by words in the
  slot's name), placed by the model's own box and wheel bones, so it fits any vehicle. Backing out of a part goes back to the three-quarter
  view. Paint, liveries and anything unknown leave the camera alone. The right stick takes over at any time.
- **Inside the car for what's inside it** (2026-12-25, user; `Camera.Inside`): interior, steering wheel, shifter, radio, door props, seats, speakers and roll cage are seen from the driver's eyes (the seats from between them, looking back, below the mirror).
  Everybody in the car is hidden meanwhile, the right stick looks around and the triggers zoom with the lens. It's a cut, not a glide through the door. The place comes from the driver's head, so it fits any vehicle; motorcycles and a car without a driver keep the view
  from outside. Who was hidden is noted in the store before it's done: a script that goes down shows them again on the next load. Someone another mod already hid is left alone.
- **It's night while you browse Lights at Rafi's** (2026-12-23), with the headlights and roof lights on, and the hazards on Turn Signal Tint, so tints and
  colours show; the rest of the shop stays at noon. **The clock is never set later than the real time**: the game's fitness app took the jump from noon
  to 23:00 for hours gone by ("gains lost"). So night is 01:00, and a visit before noon keeps its own light,
  with lamps round the car before 8:00 (drawn by the game, off on Lights). The clock is stopped the whole visit and the real time comes back on leaving (or on the
  next load, if the script went down). The driver's free runs don't count days while Rafi has the car.
- **B held for 0.9 s leaves Rafi's from any page** (2026-12-23), as in the game's shops; a tap is one page back, and nothing on the first page.
- **You can rev at Rafi's on the engine's pages** (2026-12-23), as in the game's mod shops: the bonnet opens, the camera goes to the
  engine and the right trigger revs. Elsewhere the triggers zoom. The player stays held by the game's own request, which also cuts the
  throttle, so the script passes the trigger on to the car itself (docs/research/controls.md). Exhaust and Exhaust Flames rev too, with the camera on the
  part and the hood shut, and the Cargo page opens the trunk (user, 2026-12-25).
- **What's bought is always in the save** (2026-12-25): Sunshine keeps a list per car of parts only looked at, across visits, and leaves them out of its look. Buying used to clear just the part picked, not what a bundle brought: a paint looked at in one visit and bought in the next was gone after a load (user). As Rafi closes, everything that became the car's own in the visit comes off that list (`Core.visit_parts`).
  A part that did come off is taken from that list 5 seconds after Rafi's, so buying it elsewhere later counts (2026-12-26, code review).
- **What's only looked at comes off again, on every page** (2026-12-25). A part can fit others: a tire its grip, tread and sidewall. The shop used to undo that only for Race Prep and presets, once, and the game applies parts late, so
  some stayed on and the chart took them for the car's own. Now the car is compared with the parts it had, and only what differs is put right.
  **One change at a time**: off, wait until it's off, on, wait until it's on, and only then the next preview. Two in one go lock a paint slot for good (docs/research/mod-parts.md, "Locked slots"), and a Cheetah turned red.
  It tries 4 times, then vise.log says "not all undone" and which slots are locked. What's bought before it was shown waits for the same. After a purchase nothing new is shown for a second, until what was bought is on and noted as the car's own. The chart's own numbers are taken only from a car with exactly its own parts.

### Trackers (0.11.0)
Marv won't register a car that still has a tracker. Rafi takes it out for $1,500, and near his place it's jammed, as at
Randy's. No native makes a jam zone, hence the first plugin. A kit or preset never leaves a tracker on a car that came in
without one, and a saved look never includes one.

### Presets and standouts (0.13.0)
- The Presets page lists every factory version the game has for the model, the named ones (**standouts**) first with a pink
  stripe; the app marks standout cars the same way. $4,000, a standout $6,000, times the car's class, same cap.
- **What counts as a standout** (2026-12-29): a preset on the game's own list of standouts, found by its name part (research/standouts.md), or one whose catalog item has a name. Every one of the 281 in the players' guides is
  there. No name is left out for being a spoiler (user). Characters' own cars (Brian's Caracara 4x4) aren't on that list, but keep their names (user): after the standouts, at an
  ordinary preset's price, no pink stripe. A name the game has on several builds gets "(2)" and on in the list.
- A preset takes bought armor off. Its price stays on the book, so Back to Factory Look pays it back; the Presets page says so.
  Carrying armor over was turned down: too much code, above all for fresh-car builds (user, 2026-12-22).
- What a visit leaves out of the car's look (parts only tried, what Back to Factory Look took off, trackers) is `Core.visit_parts`.
  A preset or factory look bought puts its own parts back in the look, also ones left out before it (2026-12-23: a preset
  bought after the factory look came back from a load without the parts the two share).
- **The car takes the name of the last preset bought**; parts fitted after keep it, Back to Factory Look clears it
  (decided 2026-12-21).
- **A build on another mod kit** (police versions, Valiant Tempesta, Enforcer Coquette, Alpha Bison...) can't go on a car
  that exists: its body disappears. The game builds a **fresh car** from the preset instead, through `rgvi-loadout`, and the
  papers move over; about 4 s of black. The same goes for any preset, or the factory look, on a car already on another kit. If
  a step fails before the papers move, the old car comes back and the money is refunded.
  Whoever rides with you moves over too, each to their own seat, and the old car only goes once nobody is left in it; someone
  who won't sit is set down beside the car (2026-12-23: only the player was moved, and the partner fell to their death).
- Rafi won't swap a car that's on the state's books: the game keeps that one.
- **Police and military builds keep the game's law tag**, so getting in one can bring a wanted level. Left that way on
  purpose (2026-12-21): it's realistic.
- Sunshine makes such a car the same way when it has to make it again (after a load, on its space, a delivery): from the preset, then the
  saved parts on top (2026-12-23: the preset put on a plain Tempesta left a Valiant without a body). Without the plugin, the plain way.
- Which builds need a fresh car comes from the game's data, not a list of models, so a game update sorts itself once the
  version tables are generated again.

### Rafi's Dock, Rafi's Airstrip and Rafi's Workshop (0.23.0)

- **20% less at Rafi's Workshop than in town** (user, 2026-12-28: it's his home): `rate` on its spot in `Data.workshop.spots`, multiplied into the visit's `times`, so parts, paint, presets, armor, repairs, plates and Remove Tracker, on top of `price_multiplier`. Marv's registration fee isn't his to cut. The Dock and the Airstrip are at the normal price: there's nowhere else for boats and aircraft. The receipt holds what was paid, so the factory look never pays back more. The menu's first page says 20% OFF.
- **Rafi's Workshop** (land vehicles): you park on the bare ground beside a military shelter, its rolled-up side to the car, tools inside, work lights round it (`Data.workshop.shed`, tried out with the user 2026-12-27). No concrete base: no piece is big enough, and the ground slopes.
  The parked vehicle stands on no piece of ours, so nothing drops when they're switched off. Set back from the pavement for wings. The pieces are drawn from 500 m, can't break (a carport tried there fell over: `SET_DISABLE_BREAKING`) and aren't made on a vehicle left there. A piece is turned before it's frozen, or a lamp's beam stays the way it was made.
- **Three more places, at Wild Hog Point** (user, 2026-12-27), for boats, for aircraft and for everything on land; Rafi's Garage stays. Each has its own name and map marker (user: one name for all was confusing); his house and he himself come later. The same shop: `Data.workshop.spots` says where you stop, and within 400 m of one `real_garages.garage` answers
  with that one instead of the garage (no door, no roof: a vehicle is worked on where it is). Nothing about it is in the save. Three spots, all marked by the user: beside the platform, by the airstrip for planes and helicopters only, and beside the shelter for land vehicles (`takes`): cars have the workshop. A dirt track runs through the airstrip's: no new traffic within 200 m of you there (`SET_RANDOM_VEHICLE_DENSITY_MULTIPLIER_THIS_FRAME`; `_INSERT_POP_MULTIPLIER_SPHERE` does nothing in this build).
- **On the water** the boat is held with the anchor calls the game's docks use (`G.moor`), since the handbrake doesn't hold one. A model with a build on another kit has no Presets and no Back to Factory Look there: those can need a fresh car, and that's set on the ground, which is the seabed. Other presets are fine on a boat (in game, 2026-12-27).
- **The platform** is made of the game's own pieces (`Data.workshop.platform`), frozen, within 900 m of you, drawn from 1,500 m (`SET_ENTITY_LOD_DIST`: by itself the game shows them only from close by), and taken away past 1,100 m, on another save and as the script stops. The deck comes first; never on top of you; a piece that's destroyed is back after you've been away.
  It's for show and to stand on: the app's Settings turn it and the workshop's pieces off for every save (`vise.storage`, `workshop_platform_off`), and Rafi works there all the same.
- **Planes and helicopters:** at the Airstrip only (the Dock takes none, 2026-12-28: a hovering one's engine would stop, and a fresh one be set on the seabed), once they've landed, and the engine is off while the shop is open (user, 2026-12-27); it starts again as you leave if it was running.
- **Guns** (user, 2026-12-27: a plain Buzzard was armed for the price of a preset, and the price only showed them once a preset was on): which presets have guns is known beforehand (`Data.armed.builds`, from the game's files: 15 of the Buzzard's 23, 7 of the Valkyrie's 10, one Sea Sparrow), so the full price is on the list: the preset's own plus the difference between the two registration fees (`Prices.build_price`).
  Once: never for one that came in armed or whose receipt holds that much. They always go on a fresh one (`Swap.needs_new_car`; the row says NEW, ARMED), as does any change of build, or the factory look, on one that has guns: taken off, guns stay on an aircraft to see ([mod-parts.md](research/mod-parts.md)). So they can't be tried on first. The slots guns sit in aren't sold as loose parts on an aircraft.
  The same for a searchlight, to be safe (2026-12-28; `Data.armed.lit`, 18 presets of six aircraft): a fresh one, at the preset's own price, and no page of its own.
  It goes in Rafi's book, so Back to Factory Look pays it back. One whose papers already cost as much at Sunshine as an armed one's registration never pays it (`Facts.arm_fee`, 2026-12-28): registered armed and stripped since, or a passenger Valkyrie from when every one was $1,000,000.
- **A searchlight isn't a weapon** (2026-12-27): the game says an aircraft with one is armed; `Core.has_guns` looks at the slots. Before, a Police Maverick, Cargobob or Buzzard with only a searchlight registered at $500,000.
- **Rafi's lines** (user, 2026-12-27; `lib/real_garages_shop_lines`): a toast as the shop opens (not at the prompt, which comes up again as you leave), by place and time of day, at most one every three minutes at each place. He works at Euroform Automotive by day (8 to 18) and his supervisor mustn't know (never Marv: it isn't his place); out here in those hours he took the day off.
- **A boat you get out of at the spot is anchored**, and let go as you get in. The game's own Dock prompt comes from the map's data, so posts and cleats we put down can't bring it ([boat-docking.md](research/boat-docking.md)).

## Trunk Loadout (0.12.0)
Every Sunshine car's trunk has the game's own gear crate and Loadout; motorcycles have no crate, but the same Loadout, clothes too
(rgvi-loadout 2.11.0, 2026-12-29; the game's own motorcycles only swap guns): the wheel's script gets a no when it asks whether ours is a motorcycle.
The real thing rather than a screen of ours, and without making the car the game's "registered" one: a real registration
writes the save, and the mod is there to go past the game's short list (decided 2026-12-18). The plugin sets three bits on
the live car, renewed every 2 s, never in the save.

Vehicles the game gives no trunk (0.14.0): the plugin lends the model a van's, SUV's or sports car's trunk layout if
it has a trunk door, and allows Loadout on big Sunshine vehicles. Box trucks and emergency vehicles without a storage size
get 10 spaces, set before any appears; a size the game did set is never replaced (user, 2026-12-22). The change is per model
and in memory only, so street ones have a trunk too while the game runs. Without a working rear door there's no trunk: a
known limit.

What's in the trunk is kept since 0.24.0: "What's in the trunks".

## Open questions
- Rafi at the lots (if ever): which ped model, so no story character appears twice.

## History

- **M0 research:** ~~phone app~~ (done, docs/research/m0-phone.md), whether phone texts/contacts/tiles reach the save (uninstall test), a spawned car that survives leaving and coming back, an attendant
  with a prompt (later dropped), taking money, a vehicle value source, which save is loaded.
- **M1 (done 2026-12-17, passed in game):** the ledger in the save blob, looks in the mod's storage, one lot with 2 slots,
  the LLC fee, buying the lot, registering at the lot, cars parked for real, taking them out and parking them again.
  The phone app is already the way in (the lawyer's letter, Lots, Register, My cars), so M2 shrinks to the texts.
- **App redesign (2026-12-17):** native-style screens after the phone's own apps (Messages, Contacts, BuckMe, the
  property app, My Vehicles): list to detail with B for back, a confirm sheet for money, the right stick scrolls.
- **M2 (done 2026-12-17, passed in game):** Marv Tolliver's messages, in the app (real phone texts are written into
  the save for good). They arrive on events (intro, LLC, first lot, first car, full lot, five cars, new listing) after
  a delay, as card notices with Marv's monogram; `msg` records in the ledger roll back with the save
  (`real_garages_messages.luau` holds the words).
- **M5 (done):** boats (0.7.0 Peacock Bay, Pier 2; 0.8.0 Manatee Harbor) and aircraft (0.9.0 Southpoint Airfield).
- **0.10.0:** Rafi's Garage. **0.11.0:** trackers, the jammer, registering at Rafi's. **0.12.0:** the trunk Loadout.
  **0.13.0** (2026-12-21): presets and standouts, fresh-car builds, the roller door and radio at Rafi's; cars Rafi or a
  delivery brings you are yours to the game (no keys, no hotwiring, not stolen). Since 2026-12-28 getting into them isn't a
  theft to the game either (`G.not_stolen`, research/car-theft.md), except for law enforcement vehicles, which still draw the police.

## Prior art to study
- Kerosene (`research/vehicles/NOTES.md`, Saved Vehicles, `src/trackers.cpp`, `research/cash/NOTES.md`).
- Persistent Cars (affifuddin-hazam/persistent-cars): keeping cars parked across loads.
- Vice Restoration (HailLucifer666/Vice-Restoration): garages, insurance, road-aligned delivery.
- Vice Living (pictoe/vice-living): six phone-kit apps; garages = ~140 house garages no mission uses, park by driving
  up to the door, cars kept with paint and parts, Bring It Here. Its own code has no licence (only its Kerosene parts
  are MIT): study only, never copy. Overlaps our idea; ours differs in lots with cars physically parked, the
  registration desk and the LLC.
- Vice Life (Mishkile/vice-life, GPL-3.0, no phone code): buying places through the game's own prompts, notices and
  map marks; its wallet plugin moves real cash and bank money through the game's own inventory transactions, with a
  journal written before money moves. GPL-3.0: study it, or depend on its wallet as a separate plugin; copying its
  code makes our mod GPL-3.0 too.
- VISE `docs/game-ui-framework.md`, `docs/re-deep/phone-3d-apps-1.0.2.1.md`.
