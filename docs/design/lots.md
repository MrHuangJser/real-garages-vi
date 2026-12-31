# Lots, delivery and repairs

Vehicles in the world: parked, moved, delivered, repaired.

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
- **A lot for after the story** (`after_story`, 2026-12-26): not in the listings, on the map, in Marv's texts or at registering until the game's own story percentage is complete (`G.story_over`, [story-completion.md](../research/story-completion.md)); then Marv texts about it. It only decides about buying: a lot you own stays yours whatever the game answers (`Live.lot_open`). Its name stays out of the docs.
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
  Helicopters are there from as far off as anything else (user, 2026-12-28: they came so late that the pad looked empty). While that search is out of order
  they have 45 m to themselves, or they'd double.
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
  A repair the look at the sky gives up on is called off the same way.
- **The car:** the real one is moved when there is one, else it's made new with its look. It waits 4 s (`delivery.eta_s`), and has a map marker of our own, like every vehicle that's
  out (the app's drawing of its kind, `tools/gen_markers.py`, 2026-12-22).
- **The game's own choice first** (2026-12-29, user: Scooter Bros picks better places, parking lots for one): `real_garages_spots` asks the engine's spawn search the way that app does, with its settings, ranking and
  tries (`docs/research/delivery-spots.md`): parking spaces and the like before a road's side, the nearest first, out of your sight if there is one, free, dry, and reachable on foot. Never on a lot's space. By road and by track,
  below, are for when it finds nothing.
- **By road:** left at a curb 35-110 m away (behind you first), facing with traffic. Rings are searched from 35 m out for a road point with a curb (`PATH::IS_POINT_ON_ROAD`: written
  when VISE couldn't give the node natives the aligned out-pointers they want).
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
- **Aircraft** can be repaired and replaced; a wrecked one further off gets Rebuild, for the repair alone: back on its space (2026-12-22).
- **A missing part is a job for a garage** (user, 2026-12-29): a car that reads undamaged gets no Repair button because a bought part fell off. A delivery puts it back; Rafi does with Repair Vehicle, which he
  only has when the car reads damaged.
- **Parts that came off:** the game's repair leaves a fitted part (a bought bumper) off, so after a repair the car's body parts are taken off and fitted again
  (`lib/real_garages_refit.luau`, 2026-12-23): near you behind the look at the sky, on a delivery of the same car, and at Rafi's. Only what's on the car then goes back on: a part taken
  off at Rafi's stays off. The look isn't saved until it's done.
- **Parts in slots that another part opens go on last** (2026-12-30): after a look is put on a new car (a load, a delivery) and after a repair, `_refit` takes a spoiler's or roof's material and the like off, with what the wing or roof brought, and fits
  only the car's own again: about 1.5 s, in which the look isn't saved. Why: research/mod-parts.md, "A part that brings a look".
- **Health on a car made anew:** body damage comes back (weaker, no dents), set a few seconds after the car appears (58% read back 54%). Engine damage only counts toward the bill: engine
  health below 1.0 wrecks a car we made, and 660 on the old 0-1000 scale is capped at full. Neither is set on a freshly made car: it wrecks it at once.
