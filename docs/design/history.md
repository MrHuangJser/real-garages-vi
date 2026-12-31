# History and prior art

How the mod got here, ideas still open, and other mods worth studying. Not needed for daily work.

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
