# Mod parts and kits (build 1.0.2.1, 2026-12-19 to 12-22)

What Rafi's Garage learned about fitting parts from a script. Presets and second kits are in standouts.md, the game's own
shop in mod-shop-door.md.

## Listing a slot's parts
- `VEHICLE::_GET_MOD_ITEMS_FOR_SLOT(car, slot, filter, out)`: the filter is a list of bit numbers (0-47) that makes an
  **include** mask. An empty one lists nothing; a null one faults, and enough of those crash the game. Pass all 48.
- It only returns parts that have a shop category. Uncategorised ones (a Mule's truck beds) never come back.
  `_GET_MOD_KIT_ITEMS` (39 parts on the Mule) and `_GET_VEHICLE_MODEL_SLOT_ITEMS` (keyed by kit hash or name joaat)
  didn't fill the gap either.
- What works: each model's factory-look parts from Kerosene's data (`real_garages_modelparts_*`), sorted by slot when
  the shop opens and used only for slots the game leaves empty. The Mule went from 36 slots to 64. The game refuses some
  of them, which shows only once they're tried.
- The current-part reader answers with the slot's own hash for "unknown", not for "empty". What the car came with is
  `_GET_MOD_ITEMS_ON_VEHICLE` matched against the slot's list.

## What a kit takes, from the game files (2026-12-22)
`vehicle_metadata.rpf` read with vicerpf; `tools/gen_extras.py` has the record types.
- A mod kit (`0x78814510`) lists its own parts (`0x381BAF1B`) and the **part groups** it takes (`0xAB8E6E7D`). A group
  (`0x63368D27`) carries the shop flags (`0x5F648F4F`) that `_GET_MOD_ITEMS_FOR_SLOT`'s filter is matched against. All
  zero = the shop never lists it, though the kit takes it. That is what "uncategorised" means above.
- **One listed part hid the rest of a slot.** Rafi used the model's own parts only for slots the game left empty. The
  Shifter's kit takes 72 liveries and the shop lists one ("Mystery Paint Job"), so 71 never showed. In all 623 liveries on
  109 models, and some bumpers, hoods and second livery layers. About 480 others are crash damage panels, left out.
- Most of those liveries are what traffic wears: `0xFC1C7000` records (83 for the Shifter) pair one with paint. They have
  no English name; the menu numbers them.
- **Nothing new in Kerosene:** 0.14.5's parts per model are identical to our import (from 0.11.1). It only renamed 45
  "Engine Tune N" parts, which are suspension, brake, engine and armour parts, and named two armour slots.
- **Engine and transmission upgrades are generic.** Ten engine groups of Stage 1-4 share the same four modifiers
  (`91D932A4`, `9CB5D57D`, `41A5E917`, `988FDC2E`) and differ only in a third record, taken to be the sound; group
  `D5472421` (`13910C13 21D5A89C EAB2BA57 390A5705`) has the modifiers alone, yet Stage 4
  with Transmission Level 3 (and a nitrous boost) did change a Stockade's sound (user, 2026-12-22): which one did is open. One transmission group: `FB581211 31CA7EF5
  20D4DD0A`. Of 327 models 145 have both in the shop, 11 only one, 171 neither (mostly boats, aircraft, trailers).
- Armour, sold at Rafi's since 2026-12-22 (tires and glass are bulletproof in game, user, on a Shifter; body: see below):
  body `CDFB47AB DB37E224 F9951EE2 06F8B9A9` (slot 76694229), tyres `814A5969` (C496B855), glass
  `B8F23806` (slot `windows` = BF7DCC43). Kerosene fits them on any car.

- **Body armour runs weakest to strongest** (metadata, 2026-12-22). A part (`0x0CAEF606`) lists effects in `0x61E1E572`: for
  body armour three records of type `0xC65DF69E` holding five multipliers, and one shared by all four levels (`D7EB52C6`:
  veh_body_metal, veh_chassis, veh_engine at 10000). Smaller at every level, so taken to be the damage let through:

  | Level | Part | First record | Second | Third |
  | --- | --- | --- | --- | --- |
  | 1 | `CDFB47AB` | .7 .8 .7 .8 .8 | .5 .5 .5 .2 .5 | .75 .5 .5 .75 .5 |
  | 2 | `DB37E224` | .5 .6 .6 .6 .6 | same as 1 | .5 .4 .4 .5 .4 |
  | 3 | `F9951EE2` | .3 .4 .4 .4 .4 | .2 .1 .1 .1 .2 | .25 .3 .3 .25 .3 |
  | 4 | `06F8B9A9` | 0 .2 .2 .2 .2 | same as 3 | .1 .2 .2 .1 .2 |

  Rafi's menu says 20, 40, 60 and 80% less: the first record, its most common number. Which record is which part of the car, and which column which kind of damage, isn't known. Tires: 0 0 .25 .25 .75. Glass:
  0 0 .25 .25 .3. In game (user, 2026-12-22): one shot from an LMG
  made a stock Shifter smoke, while one with level 4 took a great many before its engine was hurt.

## Parts that only hide something (2026-12-25)
- A part's `elements` are its models: pieces of **the vehicle's own model file**, by number (`0x77F2B89E`, `_0x8DCFF55D`). Its effects hide what they replace: `0x6225734F` by piece number, `0x165ED3CD` by name.
- So a part with no elements only hides. The game names a few: "No Panniers", "Overriders Removal", "Front Mudguard Remove". Without a name: plate position `FE83473C` (a Zombie Bobber preset's; moves the plate off, effect `1AC6CEFB` as all 40 of them have) and plate mount `20D7CFAA` (Avarus).
- **The game's list of a car's parts can name two for one slot** after a preset goes on: first the one it shows, then the one it replaced (Venturas BLVD Elegy, 11 slots, engine bay and interior colors). `_GET_CURRENT_MOD_ITEM_IN_SLOT_ON_VEHICLE` answers with the first. Of 3,879 presets only 4 have two parts for a slot themselves.
- **An element** (`0x77F2B89E`) = what it hangs on (`_0x079BABA7`, a name), a piece number, and the names it replaces (`_0x2B490AB7`). The number is looked up on the vehicle it's on: a Lectro mirror on an SFB 1000 showed the SFB's own piece 75, a mirror, on the handlebar (user).
- Names are joaat: `mirror_l` 5A323121, `mirror_r` 70E8DE62 (+ `_glass`), `plate_r` 567B0A43, `tail_tidy` DCD805B7, `platelight` C2A3B491, `platelight_glass` 51E733C9, `indicator_lr` ED2ACC8F, `indicator_rr` 06B84FD2, `windscreen_r` 40DB2A2F, `taillight_r`, `bumper_r`...
- Mirrors `EAB1EA41` ("Mirror 3", 183 car kits) hides both by name and has no elements; `BCBD9F97` the left, `92514AA7` the right. Same names on motorcycles.
- `EAB1EA41` takes the mirrors off a motorcycle (seen, SFB 1000).
- The plate bracket: an SFB 1000's positions replace plate_r, platelight, tail_tidy and the rear indicators; other motorcycles have a few more names (the list is in `rgvi_loadout.cpp`). `FE83473C` with mount `20D7CFAA` leaves the bracket (user): **no part without a model hides `tail_tidy`**, and those with one bring a low piece number the motorcycle may have. Trucks have parts with piece 9998, which nothing has, only to hide things; none with these names.
- **In memory** (read in the running game, 1.0.2.1): table of parts at `0x14AB83EB8` (count +0x14, sorted u32 offsets +0x18), heap at `0x14AB83EC0`, looked up by `0x143D1E490`. Entry: record +0x10, hash +0x20, links +0x28 (room, count, pointer to pointers), kinds of effect +0x48. Hide-by-name effect record (class RVA 0x63E14A0): hash +0x8, names +0x10 (room), +0x14 (count), +0x18 (pointer).
  So a longer list is two writes. `rgvi-loadout` does it to `91532B00` (Windows, hides `windscreen_r`, in no kit).
- On a motorcycle Plate Style empty = no plate, Plate Mount empty = no frame (user).

## Sizes (2026-12-26)
- **Suspension (`E6DE018F`) and Ride Height front (`5DABD1FE`) and rear (`D2BA6A19`) are the same 60 steps**, on the same fields: `72D22009` from -0.30 to +0.30 by 0.01 without a gap, `4E8CB375` always its opposite. Taken to be metres, minus is lower: to check in game.
  Lowered ones also change `8594ABE3` (3% a step, 12% at most), `4A8380AE` (twice that) and `47B8BA84` (up to +0.05, +0.1 for Suspension's lowest): likely stiffer springs and dampers, a guess. `tools/gen_sizes.py`.
- Three more slots raise a vehicle, in no shop and not at Rafi's: `33F08F0E` and `0CF69C88`, five parts each, +0.01 to +0.05 (153 models), and Allander's `6D90BF73` in `6DDF749B`, -0.10.
- **Tow Charm `2D2F5CAB` hangs on the front bumper, Towing `8D608FF1` is at the back** (user, a Jugular). A truck's Towing also has the winch, which is taken to be at the front.
- **The other wheel pages carry numbers too** (from the files, 2026-12-26; the unit is nowhere stated, taken to be metres; by eye the inches look right in game (user), nothing was measured):

| Page | Field | Values | Meaning |
| --- | --- | --- | --- |
| Wheel Size | `50A76E0E` | -0.1 to +0.1875 by 0.0125 | change from stock; radius or diameter not known |
| Rim Size | `3D37E0DF` | 0.50 to 0.90 | taken to be the rim's share of the whole wheel: three slots the developers call "UNIFIER FOR SIDEWALL HEIGHTS" lower the same field |
| Wheel Width | `width` | -0.18 to +0.30 | change from stock |
| Track Width | `161B797E` ("spacing") and `534C819F` | -0.04 to +0.10; -0.04 to +0.30 | how the two differ isn't known; the names at Rafi's go by the second |
| Wheel Spacing | `534C819F` | -0.05 to +0.30 | |
| Rim Offset | `44028028` | 0.02, 0.04, 0.06 either way | the rim's place across the tire; plus is in (user, in game) |
| Camber | `9C11C059` | -0.3 to +0.3 | taken to be radians; plus leans in, as in the "Cambered Stance" kits (+0.09) |

- Hidden at Rafi's unless fitted: twins with the same numbers, cambers that change nothing, and parts that look like a size of their own instead of a change (Wheel Size 0.6, 0.8, 1.2; Wheel Width 0.4, 0.6, 1; three Rim Sizes on `AF61C6DA`), in no preset.
- **Tire Grip (`40665BB5`) parts only set a tire type**, 15 of them over 32 parts. The shop's ready-made tires that bring each one say the kind (standard, sport, drag, rally...). How much each grips wasn't found, so nothing may rank them.
- **Tread, Sidewall and "Tyres" (`85BE39BE`) are looks only**, as far as the records show. Rafi's calls treads and sidewalls after a ready-made tire that has them.
- `E03DFE17` ("Factory Suspension") is four paint pieces a part, `D76A707F` the shock reservoir's paint.

- **All-wheel and one-end parts add up** for Ride Height and Camber (user, in game): the one end makes it steeper or cancels it out. Not tried for the other sizes.

**Brakes and Drivetrain change nothing** (from the files, 2026-12-26).
- Brake Discs (`814A6407`), Discs rear (`EE557CC2`), Calipers (`E2F7859B`), rear (`C98DBEA6`), front (`98B9B49A`) and Brake Sets (`7280F71F`) carry models, colors and materials, no handling change. In game the braking figure stayed the same with three discs and a set tried on; no caliper was compared.
- Discs also have a record of type `67D46F2F` (750, 1000, 250, 800...), nearly the same for all kinds: heat and glow ("Parts that do nothing", below).
- Performance's Brakes (`3A25339A`): 8 parts, six change a field by 0 and two are empty. Drivetrain (`473253EA`, "Drive Bias" to the developers): one part, empty.
- Seen to move the game's braking figure: ride height, by 1 to 3 points (626 to 629, Jugular). Camber didn't; tire grip and ready-made tires weren't compared.

- Neither has a model, so they aren't hidden visual parts either.

**Engine internals** (from the files, 2026-12-26). None has a model: nothing to see, also not under the hood. 19 kits or so have them.
- Change nothing: Pistons (`2B3E2378`), Camshafts (`3BE36A74`), Cylinder Head (`895FE9CB`) and Valves (`EFF9F698`) add 0%; Exhaust Manifold (`8A9ADBB6`), Fuel System (`53964537`), Ignition (`6D5207FA`) and Cooling (`21637767`) are empty; Weight (`9C0E774C`) is 0% or empty.
- Work: Intake Manifold (`845694EE`, +20 on the engine field), Air Filter (`235E97C9`, +15), and two of the eight Steering Racks (`4C41A65E`: `831D42B5` 0.95, `AE9699A7` 1.31; the steering angle, by the slot's text).
- **Exterior Props `5ECA4156`** is all that 182 models have on that page: no model, no effect. Real ones are for single models.
- **Utility Rack `70086C90`** (21 models, the Jugular too) only names a prop set of the game's; nothing shows on a Jugular (user). Tourist and Retro Luggage are made the same way; what the set holds wasn't found.

**Parts that do nothing** (files and decompiled code, 2026-12-26; not measured in game). 47 parts: all of Brakes, Drivetrain, Pistons, Camshafts, Cylinder Head, Valves, Exhaust Manifold, Fuel System, Ignition and Cooling, eight Weights and six Steering Racks.
- Each has no element or model and one effect, a handling modifier that is empty or adds 0. Every modifier is defined once (`data.rpf/ffa84d3f6db63be3.zmt`); nothing else in the files scanned names or replaces them. The exe holds none of the part, effect or modifier hashes.
- 0x143D3B740 applies modifiers: it passes over an empty one, and one that adds 0 leaves the value as it was (0x140FAE7C0) and has the derived values computed again.
- **They aren't free of side effects:** a car has room for 16 modifiers (0x141E3A2B0 gives 0x140F3FA20 a list of 16) and any more are dropped without a word, empty ones counted. By its pages `stanierg2` could have 17. From the code, not seen in game.
- Not proven: Weight `A3D0BA5D` and `A0ED5DD8` (their effects `87E09FC4`, `6D4BE242` weren't found in any file scanned), Utility Rack `70086C90` (key `D94C289C` of its prop set found nowhere else; in game `_GET_VEHICLE_PROP_SET` and `_GET_ENTITIES_FROM_PROP_SET` would tell),
  Exterior Props `5ECA4156` (nothing of its own, but it should take off what's in its slot).
- Brake discs' `67D46F2F` is heat: 0x144F53A20 heats and cools the wheel, 0x1407B64D0 makes it glow, 0x140959880 starts an effect above a temperature. No braking force found. Not searched: models, textures, animations, `audio.rpf`, `shaders.rpf`.

**Which pages carry handling changes** (from the files, 2026-12-26; parts with one that isn't zero).
- Performance: Air Filter 3 of 3, Air Intakes 211 of 211 (205 have a model too), Engine 45 of 51, Handling Setup 58 of 63, Induction 181 of 183, Intake Manifold 3 of 3, Nitrous 2 of 2, Performance Exhaust 3 of 3, Transmission 3 of 3. Pro Builds and Race Prep bring other parts.
- Elsewhere: Spoiler 387 of 395 (`DD3CD3C9` up by a share, 0.4 on one, likely downforce; `864AAADD` 2%; handling moves mildly in game, user), Aero 3 of 7 (the same fields), Exhaust 8 of 547 (+15 on the engine field), Truck Bed 3 of 133, Steering Rack 2 of 8, Tire Grip 32 of 32, Ride Height all.

**Air suspension comes with ride height** (user, in game, 2026-12-26). A standout, Bloodless Jugular (`81836FD3`), has it: the vehicle menu says "air bag (automatic)", and "raised" stops it lowering when it stands still (user).
- Ruled out: `27796115`. Its slot is "Tow Strap" to the developers, no preset lists it, and a stock Jugular refused it twice. The "Hydraulics" slot `553ABCDC` has no parts.
- All 15 Jugular presets use one kit (`F5CC1166`) and one handling id, so neither tells the Bloodless apart.
- "Air Bag Suspension" is text `9AFC2A54`, found only in the vehicle menu script's action table (`e8bbb61c255327b4.zscript`, 0x14F7CB).
- On the Bloodless: its own `E46BEB24` (-0.09, "Lower 3.5 in") has it; stock and `5AAC579B` (-0.01) don't; `6D067DAF` (-0.10) has it again.
- **The cutoff is -0.05, on a Jugular and a Caracara alike** (user, in game): `F865130E` (-0.04, "Lower 1.6 in") doesn't have it, `2E337EAA` (-0.05, "Lower 2.0 in") does. That is where field `47B8BA84` starts: it's on every part from there down and on none above,
  so that field is very likely what brings it. The front and rear parts have it from -0.05 down too. On the Caracara the rear part alone (-0.06) brings it too. The front part alone wasn't tried: the log shows it was only looked at. It stays through a save and load (user, Caracara).

## Fitting and removing
- **The fit native has no kit check** (read from the game, 2026-12-22): `_ADD_MOD_ITEM_TO_VEHICLE` (`0x144A7E390` ->
  `0x144ABE000`) calls the add by hash `0x143D1E490`, which looks the part up and hands it to `0x143D1E560`: the slot's part
  off, the new one on. Kerosene's notes say it refuses other kits' parts; more likely the slot reader answers "empty" for
  them. `_GET_MOD_ITEMS_ON_VEHICLE` should list them, so that is what we check. Remove: `0x144AA5360` -> `0x143D1E200`.
- A part applies a moment after the call, so read it back later.
- **Removing a part never redraws the car** (Kerosene's shop has the same limit). So paint, colourway, tint, wheels and
  kits have no Stock row.
- **A gun taken off stays on the aircraft** (2026-12-27, a Buzzard, `spikes/redraw`): after its Preset 2 and the factory preset, the gun part is off the list and `DOES_VEHICLE_HAVE_WEAPONS` says no, but the gun is still drawn and `IS_TURRET_SEAT` still says yes for its seat (3).
  One made anew (a save loaded) has neither. Of no use: the factory preset twice, the gun parts off first and the preset after, `SET_VEHICLE_FIXED`, `SET_ENTITY_VISIBLE` off and on. **Taking some 45 of its 56 parts off in one frame crashed the game** (bad read at +0x377A5C9).
  So `IS_TURRET_SEAT` only tells passengers' guns on an aircraft that hasn't had others since it was made: Preset 2 has seat 3, after Preset 3 it was 3 and 4.
- **`DOES_VEHICLE_HAVE_WEAPONS` counts a searchlight** (`4B4B5159`, slot `A3F3538A`; 2026-12-27). Of the Buzzard's 23 presets it said armed for 19: the 15 with a part in `F77D2A3E` or `9A9019BC` and the 4 with only the light. All 23 agree with the presets' part lists in the game's files.
- **The pod under a factory Buzzard's nose isn't the searchlight** (user, 2026-12-28): the factory preset shows it with slot `A3F3538A` empty, and still after a save and load. Whether a searchlight stays to see like a gun was never seen; it's treated as if it does.
- **Race Prep is a kit:** it brings tyres, rim size, camber and suspension with it, and taking it off leaves them. The
  undo removes what came since a snapshot and refits only what the kit knocked off. Refitting every part (156 on a
  Patriot) on each preview crashed the game.
- **A tire is a kit too** (2026-12-25, a Cheetah): fitting one in Tires (`90C4FF07`) changes Tire Grip (`40665BB5`), and with it the off-road numbers; emptying the slot leaves the grip. So any part's undo compares the whole car. One undo isn't
  enough: after two Race Preps in a row the car stayed 22 road points better than it came in, since parts land after the undo has looked.
- The game's own shop swaps a livery by taking the old part off and putting the new one on, and reads each part's linked items (`_GET_MOD_ITEM_LINKED_ITEMS`) (a trace of it).
- **Locked slots** (read from the game, 2026-12-25; what a Cheetah that turned red had). The game counts locks per slot, on the car's mod component (bits at +0x3D0, more than one lock on a slot in a list at +0x458). 328 of 367 kits lock the six
  paint color slots from the start, and a paint's **finish** unlocks two of them: slot C22B0BD3 has FDB508CB and ACE68306, 1FD596CB has 96853611 and 7F520968, DD9E4400 has 5A3D8325 and 05271C29. A Paint Type (`1B060A0C`) is a bundle of three finishes and
  is never on the car itself. A finish coming off locks its slots again, and what's in a locked slot is taken off.
  - **Adds and removes are queued** (+0x288, +0x290) and done later (0x1412A9930, 0x1451D6B50); an add to a locked slot is dropped without a word (0x14031A5D0). "Is the slot filled" looks at what was on before the queue ran, so two adds
    for one slot in one go are both taken: the second unlock is lost (it never goes below none), both removals lock, and one lock stays for good. No add or remove brings it down, nor does a preset. A newly made car starts right.
  - So: one change at a time per slot, and wait until it's on the car (`Parts.settle`, `Parts.landed`).
  - `_GET_VEHICLE_MOD_FLAG(vehicle, slot)` ("h,u32->b") is true when the slot is locked (VISE's notes say "occupied"). Not tried in game yet.
  - A plugin could unlock: `void 0x140468C20(modComp, u32 slot)`, first bytes 56 57 48 8B 05 8F A9 F8 08 48 85 C0 41 0F 94 C0; modComp as `rgvi_loadout.cpp` gets it. Only with the finish on and both queues empty. Not built.
  - Livery Layer 2 (`46268FEE`) is locked too unless the livery unlocks it (1,675 of 4,168 do): why every one of its parts showed WON'T FIT.
  - Linked items are (type, part) pairs: 0 fit too, 1 remove, 2 lock slot, 3 unlock slot, 5 fit if its slot is free. `_GET_VEHICLE_CHILD_MOD_ITEMS` gives a bundle's parts.
- **A part that brings a look** (part records and `vise.log`, 2026-12-30, a Comet S2). A wing opens Spoiler Material (type 3) and brings "Painted" for it if it's free (type 5); a roof, a roof scoop, side skirts, exhausts and more do the same: 88 slots
  (`tools/gen_hosted.py`, `_hosted`). Put on in one go with the vehicle's own carbon, both end up on the game's list ("two for a slot: 138DFF3F: F10E9612 on, 8B1EA617 on"), and the paint shows: a "Painted" material has zone priority 1, a carbon 0.
  The slot reader shows only the carbon, so counting slots finds nothing wrong. The hood's material slot is always open, so its carbon was never hit. So those parts go on last, by themselves (`_refit`).
- **How paint works** (part data, then 61 steps on a Cheetah measured from pictures of the game's window, 2026-12-25). Four things decide what a panel looks like:
  - **Which paint it takes: its Material.** Up to five paints. A part in a material slot (Hood, Roof, Front/Rear Bumper, Mirror, Spoiler, Exterior Trim Material) hands its panel to a paint, or gives it a look of its own (carbon, plastic, gold).
    Record `_0x501FF112`: `_0x662D9B79` = the panel, `_0x178CC382` = the paint (7ED76B9F first, 4C440679 second, A16130B6 third, 70DECFAE fourth, 13C5157C fifth). 28 such parts, listed by no shop but those for the first paint, with useless names in the game ("Factory Paint 11" is the front
    bumper in the second paint). On a stock Cheetah everything painted takes the first, so the second to fourth change nothing until a material says so: then hood, bumpers, mirrors and trim did. Roof and spoiler material were locked there, the fifth paint too.
  - **Wheels have paints of their own** (2026-12-25, read from the files): Rim Colorway E3BFB1AC brings three colors (8AC08784, 5DEA4CAC, 838441F1) and their shifts (4FDCEC19, DD63A61F, 37F76518), Rim Paint Type 69916BD7 three finishes (B4E0AA5F, 815F9AAD, DB0D6047).
    Factory Rims 9377C44B isn't a rim: it brings 18 layout parts (357978A1, 8A2D1486, 88084838...) that say which part of the rim takes which color. The 250 named wheel colors have the body colors' names, and the same shade in every one that was compared. 7 finishes are sold, none a flip.
    The rest (32 colorways, 46 types, 16 layouts) are factory looks and can share parts with the sold ones.
  - **Its color**: FDB508CB, 96853611, 5A3D8325 (which VISE calls PAINT3_COLOUR; not "pearlescent"), E2A9482F, CA4430C4. 250 each, the same 250.
  - **Its finish**: C22B0BD3, 1FD596CB, DD9E4400 for the first three. Each paint can have its own: a chrome body with a flip hood works.
  - **Its shift color** (ACE68306, 7F520968, 05271C29; 420 each): what a pearl or flip turns to. Only 16 of 41 finishes read it (`_0x1F6C6730` with key 5851B8EA Premium Metallic, 812113D4 Pearlescent, 2D3673FC the flips); under Gloss it changes nothing
    (measured). It isn't the color it's named after: with a flip, red's shift turned a black car teal.
- **Panels: paint, materials and taking them off** (2026-12-29, part data by a sub-agent, the parts named here looked up again; the user stepped a Caracara 4x4 through them: all show at once and come back). All of it is ordinary parts that no shop sells.
  - A car's chassis part names its zones (`_0x6225734F`: the zone's name and its regions): `doors` 87C4912B, `wings` (front fenders) EF9F3DC2, `boot` B55E9119, `bodyshell` 7570E9F7, `skirts` A0E3AB7F, `bonnet` 659DA09B. A `_0x501FF112` record on any part gives a
    zone to a paint, so it's not only the seven material slots above: 434 zone names are used. A chassis without the zone should show nothing (Jugular has no `doors`, Patriot 1992 no `wings`).
  - Materials, by panel: slot; second paint; carbon twill gloss, carbon twill matte. Models are those whose chassis has the zone.
    Doors `E68E11F7`: AF1CB339 (third 9DE210C4); 4B6145BC, 2FEBAD47 (181 models). Front fenders `6DE8311A`: 66310C27; 3D38D1A4, 51E65027 (146). Trunk `8DE64860`: 16B673B5 (third C0F7C839); ACBB6693, F8E773C8 (146).
    Body shell `07FD5385`: F1366EDD; 218276AA, 653EFE01 (197). Skirts `52DB7BF0`: 3986E84B (third 0BFD0D38); 5F47DEF9, FB0FCF01 (58). The skirts' slot is shut until a side skirt is fitted, which opens it (seen in game, and in the data). First paint: 0D4B6F95, 547568B0, A86B1720, 86DC1A2A, 2954C7E7.
    Black plastic: fenders 0F7EFFC9, trunk 529CAEE3, skirts 02AFAA9F. The rear fenders are taken to be part of the shell (a guess).
  - **Door handles and badges** (2026-12-30, part data; a player asked): zones `door_handle` 0DD81981 and `door_handle_metal` 4E485081, slot `35C7E31D`, 38 parts, 168 models' kits; `badge` 31F606EB and `badge_metal` 86019556, slot `341C88CA`, 39 parts, 183 models.
    First, second, third paint: handles C59A03AB, 3783677C, 202C38CE; badges 5395730E, 41794ED6, 3616B811. The brushed golds and a few more (5 and 6) are only in the kits of 69 and 76 models.
    The shops sell neither alone: a **Trim** (`D2D6ADDC`, "Paint & Wraps") is a bundle of an Exterior Trim Material (`2D2757FB`), a badge and a handle material, 35 of them sold; a Bike Trim Colorway (`19B52CA7`) brings a badge one. Exterior Trim Material by itself changes only
    the zones 68237995 and B47FB97C. In no sold bundle: badge 9A385600 (the look of the Frame Color Yellow) and handle 39ADFDF0 (a metal, on some presets).
  - Factory two-tones do it this way: the second paint on the doors in 15 presets, on the fenders in 7.
  - **Off**: parts without a model that hide pieces by name (`_0x165ED3CD`). Front doors slot `00137DC6`: both BE3932FB, left 32ECDFD5, right 935E1F04. Rear doors `D318B641`: both D36285C3, left 85579284, right 99F311ED (these two name the front
    window, the game's slip). Fenders: left 41A00147 in `15C4CA9B`, right 7ADFC6D3 in `32418394`. Hood 69B40D18, trunk F71DEC9C, front bumper 946DE78B, rear bumper A695E79F, grille 8CE0D631, in those panels' own slots.
    About 167 models' kits take them, and the game's presets use them (no front doors in 29). They lock slots: no doors Door Props (FC3062EC), no hood its material and catches, no trunk its material, a bumper what hangs on it. No part takes the rear fenders off.
  - One door or fender in a look of its own (scrapyard): left door 08B5E4D1, right 30719D6F, in the front doors' slot; left fender 8F273D6E, right 5537F492.
  - **No material for one fender or one door** in the game's parts (2026-12-30, every part record searched): the 7 fender materials paint the zone `wings`, regions 61 (left) and 62 (right) together, the door ones all the doors. Only the scrapyard parts make a zone of one side (21FF7B4A, 8B6ACE1F), each with a fixed look.
  - **Which region a piece is in is in the model itself** (2026-12-30, all 146 models with fender materials read by re-analyst): the 4th byte of each vertex's first color. **The Comet S2's left front fender is 0, the body shell**, so Fender Material changes only its right one and Body Shell Material the left one, with the shell (both seen in game, user).
    On `buffalo`, `dominator9`, `grouse`, `impaler6` and `meritlx` both fenders are 61, so scrapyard left ones should change both and right ones neither (not tried); `stanier55`'s right one is part 61, part 62. 8 models gave no answer (ambulances, `blast`, `bus2_dmg`, `cometretro`, `declasse500`, `montagne`, `stockade`).
  - **Zones aren't kept**: each repaint reads the car's whole part list anew (0x14082C970 -> 0x14377A4C0; the highest zone priority wins), so a part taken off leaves nothing behind.
  - **One-sided materials by a plugin** (from the code, not built or tried): hook 0x14558DD90 (`41 57 41 56 41 55 41 54 56 57 55 53 48 81 EC 88`), `void(modComp, zones, materials, looks, ...)`, which collects a car's records at each repaint, and add our own: a zone of one region at priority 3 or 4, a material for it (second paint: group 4C440679; carbon: 6EBDB173 with look 16494C37;
    two looks at once need a group of their own). Per vehicle, no shared data touched. It isn't a part, so our save has to keep it, and without the mod the paint is plain. Not possible on the five models above, nor for the Comet S2's left one. Which thread it runs on isn't known.
  - `SET_VEHICLE_DOOR_BROKEN` (0x5E39287F699930DF: vehicle, door 0 to 5, delete) is damage, not a part: our looks wouldn't keep it. No native by name colors one panel. The slots named Doors (87C4912B) and Fenders (EF9F3DC2) hold only aircraft, a train and one-offs.
- **How paint is sold.** A **Factory Paint** (`45080836`) is a bundle of three premixes (6111A819, 0EE0D415, AF7C31EC), one for each of the first three paints; a **premix** is a bundle of the color and its own shift. A **Paint Type** (`1B060A0C`, 18 of 41 sold) is
  a bundle of three finishes. Bundles are never on the car: tell from what they brought. 250 named colors; "Black", "Gray", "Red", "Blue", "Green" are second names that bring a finish too. Flamenco brings another color's third premix (the game's slip).
  Putting on a loose color leaves the old shift: why a pearl at Rafi's looked wrong after a new color. A finish taken off locks its color out, so swap finishes by adding the new one only.
- **Measuring looks**: `PrintWindow` with flag 3 takes the game's window, also when it's in the background, and a script camera made from the gameplay camera's numbers holds the view (the paint lab, `dev/scripts/real_garages_paintlab.luau`, taken out 2026-12-25: in git).
- To try: fitting one of the car's own parts again may redraw a car whose paint or tint page was empty before (`Parts.settle`, `redraw`).
- The factory look is the first preset of the model's own kit (`_APPLY_VEHICLE_PRESET_BY_HASH`).
- Presets are keyed by model **name**: this game's model hashes are 64-bit.
- **Widebody kits** (2026-12-29) are parts in the slot of the whole builds, `9BBFB64C` (body_kit): of its 4,168 only 14 have pieces of their own. `6840FEC1` ("Body Kit Widearch 1", Comet 1988, its last three presets; replaces the bumpers and shuts Towing) and `DD804EE6` (no name, Elegy 1990, one preset);
  the rest are aircraft and boat bodies, `F4649856` (Dubsta, two presets) and `D664E8FD` (Taco, none), not looked at.
- **Fenders of a model's own** in `15C4CA9B` and `32418394`, not the "Damaged" ones: 22 on 9 models ("Style 94" to "Style 115", listed in `_shop_panels`), often on one side only. What they look like: to see in game.
- **Which pieces are "the doors"** (2026-12-29): a chassis brings a paint zone record (`0x6225734F`: zone's name, priority, piece numbers). Zone `87C4912B`, doors: `8AA4EDE8` has 59, 60, 63, 64 (front, rear; 86 models), `AE3016CC` only 59, 60 (98 models, four-door
  ones among them), `EBCEA1D0` 74 as well (digger). Without the zone, 63 and 64 are plain bodywork, so a Caracara 4x4's rear doors keep the body's paint (seen by the user). No part adds a rear door to it without a door of its own.
  In memory (class RVA 0x63E0E60): hash +0x8, zone +0x10, priority +0x14, pieces +0x18 (room), +0x1C (count), +0x20 (pointer, a byte each). All 98 chassis lead to one record. rgvi-loadout 2.12.0 gives it the four.

## What parts do
- **Generic engine Stage 4 + Transmission Level 3 on a Stockade** (`tools/speedlab`, 2026-12-22, two runs each way,
  different places): 0-30 mph 6.54 / 6.35 -> 5.92 / 5.60 s, 200 m 15.39 / 15.27 -> 14.43 / 14.36 s, peak 51 / 47 -> 54 /
  51 mph. Both pairs agree: about 11% off 0-30, 6% off 200 m. Which of the two parts does it isn't measured.
  A Stockade made new after a game restart took all 115 saved parts, these two included: the fit call does take them.
- **The shop's own Stage 4 + Level 3 on a Shifter** (same day, one run each; Street Racing Setup, supercharger, air filter
  and nitrous parts fitted in both): 0-30 mph 2.23 -> 1.84 s, 0-60 7.30 -> 4.60 s, 200 m 9.89 -> 8.72 s, peak 73 -> 85 mph.
  The generic stages carry the same modifier records.
- Engine tune parts only changed the engine's sound in a test drive, not top speed. The handling changes came from the
  Race Prep kits.

## Where the car is worked on
- The game's own shop interiors don't work: the shop's script takes the car into its bay and opens the game's own mod
  screen. Rafi uses a car park roof.

## Parts that fell off, and why a repair leaves them off (2026-12-23, decompiled; in game only where it says so)

- In game: after `VEHICLE::SET_VEHICLE_FIXED` the dents are gone, but a hood, fender, spoiler or bumper that had come off stays off (user). A car made anew has it.
- `SET_VEHICLE_FIXED` (0x144A93300 -> 0x144A9D780 -> 0x141D1B1C0 -> 0x145B65960) queues four jobs; the first (0x145DB04C0) does ask for every broken piece back. Why they stay
  off isn't proven. Two guesses: the fitted parts aren't rebuilt because the car's list hasn't changed, or a later job (0x143D520B0) takes the pieces off again.
- **No other repair found.** `_SET_CLEAR_VEHICLE_DAMAGE` is the same function. `_REPAIR_VEHICLE_PART` and the `_SET_VEHICLE_PART_*DAMAGE*` natives change damage numbers; nothing shows
  them bringing a piece back. The game's own mod shop swaps the car for a new one of the same model (m0-lot.md).
- `VEHICLE::GET_VEHICLE_NUM_OF_BROKEN_OFF_PARTS` (0x144A97CD0, `h->i32`): pieces the model has minus pieces still there (inferred). Not tried: it may not read 0 on a whole,
  modified car.
- Refitting a part that's still on the car's list does nothing (0x143D1E560 checks first). Removing it, waiting until `_GET_MOD_ITEMS_ON_VEHICLE` drops it and adding it does reach
  the rebuild (0x143D435D0); whether that brings a broken piece back is untested.
- **In game (2026-12-23, `rgvi_repair_lab`):** the repair works a moment after the call, not in the same frame. On a stock Ganado it brought every piece back (the broken-off count went
  5 to 0, 6 to 0), also with our healths set in the same frame. On a Comet (1988) with a bought front bumper the count went 2 to 0 as well, but the bumper stayed off, though still on
  the car's list. So the count is right for the model's own pieces and says nothing about bought parts, and a whole car reads 0, modified or not.
- **The game's own shop** (user, same day): it put back a bought front bumper on a Jugular the game owns, but not the one on the Comet, a Sunshine car. Not proven why. A lead: rgvi-loadout
  refuses to let the game store Sunshine's vehicles (it logged such a refusal around then), and a shop that swaps the car by storing and remaking it would need that.
- **What works: taking the body parts off and fitting the same ones again** (user, in game, same day, the Comet above): bumper back, same car. Only the parts in the slot group "Body" isn't
  enough (there just the spoiler and windows): the bumper is among parts named "Bodywork <n>", "Body Kit ..." and so on, so they're picked by name (`tools/gen_bodyparts.py`).
  Which one holds the bumper isn't known. Taking 14 off dropped a 15th that hung on one of them, and refitting the 14 left the list one short (185 to 184): compare the whole list after.

## Restoring worn parts, as the game's shop does (2026-12-23, `rgvi_partlog` in the game's own shop)

Some presets come with worn rims, peeling livery or a dirty engine bay. The game's shop has "Restore" entries, and a "Restore Finish" button while looking at paints.
**Restoring swaps ordinary parts:**

| Restore | Part put on | Slot | What went |
| --- | --- | --- | --- |
| Paint | `0BAF33D1` Restore Bodywork | `FDE34AD2` | `DEC53F71` "Style 19"; also `33F70E84` in `5D86BFB4` |
| Engine bay | `F9C270BB` Restore Engine | `2A69584D` | `613DC7F2` "Engine Tune 5" went in the same go |
| | `2C12F116` Restore Engine Bay | `BA158183` | |
| | `1DFB7DD6` Restore Exhaust | `082BEB2B` | |

- **How worn a car is** (2026-12-25, from the files and the log): seven slots, each with a part whose effect holds a level, 0 (like new) to 5: paint `FDE34AD2`, body panels `75939B79`, engine `2A69584D`, exhaust `082BEB2B`, wheels `369585AA`,
  tires `2C29EA96`, interior `542B6530`. Kerosene's "Style <n>" are those parts. Most cars and presets come with level 1. The "Restore ..." parts are the 0s; the body panels' has no name (`008B11DB`). The effects only name looks, no performance.
  **Level 0 is in use** (2026-12-25, counted over the game's 3,879 presets): paint has level 0 on 297, 1 on 2,015, 2 on 701, 3 on 451, 4 on 197, 5 on 20, none on 198; the other six places are alike (0 on 238 to 375), body panels' unnamed 0
  too (265). Not known: how much of a difference 0 and 1 make to the eye.
  The game's shop takes a used car to Like New, 0 (user, 2026-12-25): Paint and Wheels under Cosmetic, Bodywork $200 for all panels, Engine $50 with the exhaust, Wheels $100, Interior $100.
  The other 11 (Restore Hood, Doors, Roof, Trunk, Trim, Grill, Skirts, Wings, bumpers, Engine Bay) sit in slots of their own and give one panel a wear group that's always 0.
- **Which places can wear is up to the kit, not the preset** (from the files, 2026-12-25; `tools/gen_wear.py` -> `real_garages_wear`): all 367 kits take paint and body wear, 318 engine and interior, 316 wheels and tires, 227 exhaust; by model 198
  take all seven, and kits of one model never differ. A car that comes with no wear part in a place still takes one. No shop lists any of them, so `_GET_MOD_ITEMS_FOR_SLOT` says nothing. Not seen in game: whether taking one off a car that had none shows at once.
- **The cheap paint job** (2026-12-25, a Cheetah in the game's own shop): Paint Type `0AFF3F59`, unsold and unnamed, puts a finish of its own on all three paints (C925E032, C2F7B9F7, EF776D46), then a Factory Paint of your choice
  (Atlantic). 18 parts change, all paint; panel materials stay, so a two-tone panel keeps its place and takes the cheap color too. **Restore Paint** put the old look back (user), with new parts in the wear slots besides (`2A69584D`, `369585AA`, `542B6530`...).
  No part on the car says what the old paint was, so the game keeps that elsewhere. It's gone after a load: a Cheetah made anew kept the cheap paint and the shop's Restore Paint did nothing (user, 2026-12-25).
- Those slots aren't in `real_garages_slots`; Rafi has them on a page of their own (`real_garages_shop_restore`). Kerosene's names have 17 "Restore ..." parts, and "Paint Wear <n>" and "Wear <n>"; the "Wear" slot is `75939B79`.
- A repair just before it took off loose props and cargo.
- Not known: whether losing "Engine Tune 5" costs performance, and the game's prices.

## Loose cargo, slot `F225A922` (2026-12-25, decompiled; in game only where it says so)

2,689 parts, 172 on a Bison, listed by no shop. In game: a load shows at once and comes off; after browsing for a while nothing showed any more, though the game listed every load as fitted (user).
- **A load is a prop set:** separate objects made on the car, not part of its model. The vehicle's prop-set component (0x144F516D0) has 8 places from +0x60, 0x70 apart: definition +0, set hash +0x20, live handle +0x24/+0x28, created +0x33, remove +0x3A,
  part hash +0x40. Fitting (0x14205CF50) takes the first free of 1 to 7; the update (0x145359E60) streams the set in, and 0x14066CA40 -> 0x142C06A80 makes it, object by object (0x141276BB0 -> 0x140343680 -> 0x140BE1DF0).
- **Taking it off** (0x143818960, 0x1459B6280, then 0x14066E510 on a later update) queues every object still in the set for deletion (0x1408AA630, 0x1450DF6C0). A prop that has drifted off the car has left the set and stays (0x1408AA6D0).
- **Why loads stop showing** (2026-12-25, a Bison read in the running game): places 1 and 2 held its door and interior props, 3 to 7 five old loads, every one marked for removal (+0x3A) and none ever removed, so a new load found no place and waited for good.
  Its +0x4A9 was 0xC1. While bit 0x80 is set, the update passes over places whose slot has a key (+0xC; the cargo slot's is 7E75D1FC), for removing as well as making. Bit 0x40 only says a part is waiting for a place.
  **What sets it:** the vehicle keeps a list of what lies loose in its bed (component 0x145406060: count +0x94C, data +0x950, 12 bytes each). When the last thing leaves it alive (falls out, is carried off, left behind), 0x143873B60 -> 0x14387DD80 -> 0x145D97700 sets the bit.
  Things deleted don't (dead handles are dropped without it). Guess: driving into Rafi's with loose props left behind, or props drifting out between loads. Not watched in the game yet.
  **What clears it:** the constructor 0x140FD3450 (0x1900 at +0x4A8), then setup 0x140FD33A0 copies it from flag byte 0x144DB6340(id)+0x5F2; and 0x1457E0230, when a stored vehicle setup whose record has it clear is put on. No native just clears it, and none frees the places while it's set.
  **Fixed with `rgvi-loadout` 2.8.0** (passed in game on the same Bison, 2026-12-25): it clears both every frame a car is at Rafi's. The update sleeps when it has nothing to do and any part change wakes it (0x143FF62D0), so the next one frees the places. The setups live in the
  game's own list, so they're not for us. The other way was to keep 0x145D97700 (`56 57 48 83 EC 28 48 89 CF 8B 89 9C 00 00 00 E8`, rcx = the vehicle) from running; clearing frees a car already stuck too (0x145359E60 -> 0x14066E510 -> 0x140FD36E0).
- Other ways to get nothing, not seen: 0x140BE1DF0 makes no object of this kind when the game's object pool ([0x14AAD4590], capacity +0xC, used +0x10) is over 90% full (871 to 1,297 of 5,750 here); and bit 0x02 at +0x4A9 (0x140D47E00), after which a car gets no props.
- No counter, cooldown or "cargo was lost" flag was found.
- `_CLEAR_CARGO_FROM_VEHICLE(car, true)` (0x144A7F960 -> 0x144ABBA30) empties the trunk's own cargo, takes off the part in this slot and sets a bit; `false` only clears the bit. No more than our own remove does for a load, so not a cure.
- To look: `PROPSET::_GET_VEHICLE_PROP_SET(car, 0..7)` (0x144515FE0), then `_GET_ENTITIES_FROM_PROP_SET(set, itemset, 0, false, false)` (0x144518940). `_GET_NUM_VEHICLE_PROP_SETS` always says 8. Leave `_ADD_PROP_SET_FOR_VEHICLE` (overwrites place 1, lasting flags) and `_DELETE_PROP_SET` alone.

## Parked slots that Rafi already covers

From the part records (2026-12-30), not tried in game. A wheel or tire part has a marker with a priority: 0 on the Rims (`5FBD8E4D`) and Tire Tread (`892F1B11`) pages, 1 on the parked ones, which so go over them; taken to mean the rear wheels.

- **Rear tires:** the parts of Tires (Rear) (`113E14BB`) and a few of Tires bring them: 44 of the 50 rear tires `CDAD26D9`, 48 of the 58 rear treads `FB87B9B9`, 39 of the 50 rear sidewalls `E8CB93ED`. A page of their own would only add the 27 others and free mixing. All 50 tires are models of Tire Look (`85BE39BE`), all 58 treads carry what Tire Tread's do.
- **Ride height:** `33F08F0E` and `0CF69C88` (+0.01 to +0.05) change the same fields as the 60 steps of Suspension and Ride Height. Whether they add up with them isn't known.
- **Not covered:** rear rims `CD3C05E8`: 560 of 563 are a rim of the Rims page, which does all four wheels. Rear center caps `F898A14E`: 24 of 40 come with a rim. Tire lettering `5247AAE2`: its images are on no part of the Tire Lettering page (`1E262ED5`).

## Slot names (2026-12-30)

A slot's hash is the joaat of its name in the game. Recovered by trying some 640 vehicle words in twos and threes, and kept only where the name fits what the parts do; not seen in game.

| Kind | Slots |
| --- | --- |
| Stickers | `F665AA7A` stickers_body_main, `E9E16D84` stickers_bumper_rear, `511B683B` stickers_bumper_front, `080C1E2A` stickers_door_logos, `1C85A733` stickers_graffiti, `166CA9CA` stickers_tailgate, `24CFF432` stickers_damage, `12B3C14C` stickers_wheel_rims, `39CB466B` mudflaps_stickers |
| Wheels | `CD3C05E8` rims_rear, `07BE9004` rims_stickers_centercap, `5461695B` rims_stickers_spokes, `5247AAE2` tyres_tread_sticker, `1E262ED5` tyres_sidewall_sticker, `2BA6699F` lights_rims_rear |
| Sirens | `C8027E7E` sirens_ext_grill, `1B69FD33` sirens_ext_bumper_f, `42A54BA9` sirens_ext_bumper_r, `AACA74E4` sirens_ext_skirts |
| Body, inside | `31168094` sign_mesh, `635872AA` bullbar_extras, `93F5716C` towhook, `18ACF659` plate_front, `4ACFF0EB` propset_interior_seat, `752C1A7B` interior_shifter_arm, `DE13880B` interior_boot, `C3D5DE34` respray_ext_rope |
| Sound and rest | `08D0C216` exhaust_audio, `7F8A045B` exhaust_audio_pop, `5C58C50C` livery_bumper_f, `F5EF783F` livery_bumper_r, `673756C7` livery_roof, `3E34681F` horn, `02C719AD` alarm, `971DA1A1` neons, `981B6345` taxi_ads_doors, `57F3C1F7` vehicle_tags_id |

- **`4ACFF0EB`** has the same kind of record as Loose Cargo (`_0x8F58F964`): 566 loads, 336 of them in presets.
- **`F898A14E`** isn't the rear center caps, as was thought: it draws from the center caps' images, on the same place as the spokes' stickers.
- **`33E73700`** draws where Sticker Pack (`D1588A4A`) does; `CC33D788` and ten more slots have two parts each from the same images.
- **`DC1CC282`** has no pieces and hides `A3A4E94E` and `304295FB`, on 167 models and in 51 presets: "Badges", below.
- **`1ACE9851`, `B93C5532`** are logos on the headrests: seen on a Comet (1988), not on a Yosemite 1500 (user, 2026-12-30). They need a seat made for them: 135 of the game's builds use one, mostly with seats `624F38AE`, `8A0DB19F`, `CEE5ACC6` or `584398FB`; the Comet had `DE17D5D5` and `632EE009`. `E176C1C8` and `CCFD18D5` are stickers for the back of a race seat, `D3EB6F9D` one "Beltup" print (the belts, a guess).
- **`FD903EB7`, `142F3ECC`, `9FF02482`** make the tire's part of the wheel bigger, 5 to 40%: the field Rim Size sets (`_0x3D37E0DF`), below zero. `_0xA12D16C3` says which wheels: 0 front, 1 and 2 rear, 3 all (as Rim Size (Front), (Rear) and Rim Size have it).
- **`975AC445`** ("Rims" in Kerosene's list) only hides wheels, `7AA9E314` all four (user: no wheels or tires).
- **What a part hides** is effect `_0x165ED3CD`, a list of piece names: `bumper_f`, `bumper_r`, `grill`, `bonnet`, `wheel_lf`, `headlight_l_glass`, `mirror_l`... So `6387AEDF` is "No Front Bumper" and the like, and `6D7226E5` takes the face off a classic (grille, headlights and more).
- **Lights** are effect `_0xDA592D57`: a `_0x865400AA` for each kind it adds (`_0x066532DD` the light, such as `mod_blue`, `int_accent_pink`, `led_warm`; `_0x079BABA7` where it hangs, such as `neon_f`, `taillight_l`, `caliper_lf`) and a `_0x0F93517E` for the ones it takes away. Some 60 names of lights are known, the rest not.
- A bundle names what it brings in an effect (`_0x51AAB7C1`, or `_0xF5E9D7DF` for a list), not in its elements.

## Badges, scrapyard panels and paint underneath (2026-12-30, from the files and all 327 `_hi` models; colors not seen in game)
- **Badge Delete** (`DC1CC282`) only works on the **102 models** that have `A3A4E94E` (3 of them only that one) or `304295FB`; the list is in `_shop_panels`, `has_badges`. The Yosemite 1500 and Cheetah have neither. `F925B6C6` and `AB0093C6` are the same.
- **Badges** (`3F7F3587`): real ones on 14 models, each its own: bison, bison1800, blast, burrito, fcr, granger, hermes, picador, rancher, rebel, shifter, sovereign107, stockade, yougaxl. The two in every kit do nothing: `B7F9CF7E` is an empty bundle, `8178A2B9` hides `448070B1`, `A5943E50` and `8AA7D1FC`, which no model has.
- **Scrapyard panels**: a front bumper, hood, rear bumper and trunk have four each, as fenders and doors do: no model, one of two paints (groups `8856FC88`, `797D5ED5`), and each once more with a `_0xD9103C06` record (not known).
  Those two paints have parts of their own that Rafi doesn't sell: `D9E0E552` (28) and `A23F3B0D` (24), Kerosene's "Replacement Part n". Each is a finish and a wear from 1 to 3. 119 of the 143 presets with such a panel have one. In game all four of a front bumper are the same matte one on a Comet S2 (user, 2026-12-30), and the records of the other panels differ the same way, so one of each is sold.
- **The hood of a car with its engine in the back is its rear lid.** On 10 models (cheetah2, comet7, coquette4, furia, infernus2, italirsx, tempesta, thrax, vitello, zorrusso) every part sold as a Hood hangs on `boot` and replaces the piece `9AC186DF`. Hood's Remove (`69B40D18`) doesn't name that piece, Trunk's (`F71DEC9C`) does.
  So on a Comet S2 with a Vented Hood, Hood's Remove only took the hood's material off, and Trunk's the trunk material and the spoiler, while the Vented Hood stayed (user, 2026-12-30). With the stock lid on, Trunk's takes it off, with the spoiler (seen, user). Not tried on the other nine, where Hood's may take a front lid off.
- **Empty panel parts** `15CD0335`, `FA27ABF2`, `A35D7C2A`, `E672D444` (front bumper, hood, rear bumper, trunk): no model, no record. The user saw a numbered bumper take it off; which one isn't known.
- **Chassis** (`A657751C`): a bundle of paint for up to a dozen pieces underneath, named after its Frame Color (`58EBCB76`). Bicycles have others. **Springs and shocks** (`E03DFE17`): four paint pieces, named by the color fields named parts share.
- **Bodywork** (`63E56DDF`): `475CF7F3` and `8E156D2E` bring every panel's material in the car's own paint, as it comes. Bicycles, ambulances and carts have others that do show.
- **Roof** (`BC96A7E5`): every part is one model's own, so "Roof 1" is something else on each. `9FB1A796` on the Comet S2: a hard top in place of its fabric. `F3C96FE5` (Chino) and `135FC545` (Manana) hide `roof`, `1E7ED81E` (Buccaneer) the rear side windows.

## Rims by menu (2026-12-30, from the files)
Every rim (slot `5FBD8E4D`, 588) the shops sell has one shop flag (`0x5F648F4F`), and each flag is one menu. The 113 without a flag are told by their part group. `tools/gen_rimkinds.py` has both lists.

| Flag | Rims | What they are |
| --- | --- | --- |
| `2010..` | 55 | muscle, by their names |
| `0100..` | 62 | donk, by their names |
| `1000..` | 55 | wire wheels: lowrider (the Lowrider tires are `1100..`) |
| `0400..` | 55 | high-end (Forgbilt, Floszen) |
| `0044..` | 55 | tuner (the Drift tires have the same flag) |
| `8000..` | 45 | track (also on the Sport and Race tires) |
| `0800..` | 50 | classics and plain steel rims |
| `4020..`, `..0002 0000` | 29 + 29 | off-road |
| `0002..` | 21 | everyday rims, 90s to 10s |
| `0000 01..` | 19 | motorcycles |

- The menus' words aren't in these records: Tuner, Track, Classic and Standard are told from the rims, not read from the game's shop.
- Groups of the unsold ones: `F4CD7E12` retro, `D39FCE51` and `FC8E9AFC` industrial, `BD32B9C6` truck, `B4228D4E` "Uni" and wheel sets, `09573F3C` quad, `FD99B438` trailers, `08EEAD90` aircraft, `8EB72819` and `099EC075` trains.

## Wheel numbers, rear tires and rim stickers (2026-12-30, from the files)
- **Effect `_0x9A172293`** sets a wheel's numbers: `_0xA12D16C3` which wheels (0 front, 1 and 2 rear, 3 all), `_0x0341FF8F` true = added on top, false = put in its place. `_0x3D37E0DF` rim size, `_0x50A76E0E` wheel size, `width`, `_0x9C11C059` camber, `_0x161B797E` with `_0x534C819F` track width, `_0x44028028` rim offset. Rim size and offset replace, the rest add.
- **Rear tires `113E14BB`** have no names: each brings a look (`CDAD26D9`), a tread (`FB87B9B9`) and a side (`E8CB93ED`) with the same images as a front tire's (`892F1B11`, `17937B6A`). 58 of 73 have an exact twin; the other 15 are named by the list's order, which is the front one's, and the make on the side.
- **Rim and spoke stickers (`F898A14E`, `5461695B`)**: 108 of the 588 rims bring one as part of themselves (Forgbilt, Floszen, SFW, TORQ, Sakiyama...). On others nothing shows (user), most likely as they have no place for it.
- **Tire grip** (`40665BB5`): brought by 84 of the 90 tires and nothing else directly; Race Prep fits it through its tires.
- A Race Prep also brings a Handling Setup (`FB1F80FF`), a ride height and wheel sizes directly.
- `5247AAE2` colors the side of the tire in game (user), whatever its game name (`tyres_tread_sticker`) says.

## The game's own builds, and the steps of intakes and turbos (2026-12-30, from the files)
- **Pro Builds (`46E7A30F`)** are the shops' "Full Kits" (text `E88F7115`; Race Prep, `8A4A3454`, is their "Wheel Kits", `E1351513`), and so they're called at Rafi's: 27 for 167 cars and 18 for 22 motorcycles. No record links a part to its text, but the kits list them in one order: by kind A to Z, each from the plainest to the one with most parts. With their paint, seats, rims and Race Prep that gives the game's
  names "<Kind> Build - Standard / Advanced / Elite": Donk, Luxury, Hot Rod, Lowrider, Muscle, Off-Road, Racing, Retro, Street Racing. Luxury against Racing (both bring the Track Racing Setup) rests on that order and Luxury sitting where "Exotic" or the like would. The motorcycles' are Classic, Off-Road and Racing, by the order alone:
  Classic is the one kind the game has words for that no car uses. Not checked against the game's shop.
- **Shared intakes and induction come in threes** with rising prices, each with a sound record of its own that is empty (`5EFC62BF`, `25D77076`, `03962BF4`); the game only names the third. Filters `AA662AF1`, `71C239AA`, Upgraded Air Filter: all +15. Intakes `15420FD1`, `EB073B5C`, Full Intake Upgrade: all +20. Turbos `E80A248A`, `D8008477`, Turbo Upgrade: other fields
  (`EB41A671` 0.05 / 0.1 / 0.4), not to be compared with the rest. Superchargers `003BB86C`, `12FCDDEE`, Supercharger Upgrade: +10 / 15 / 35%. So within the filters and the intakes only the price differs, as far as the files say. The three Intake Manifolds: +20 each, the same.
- **Performance Exhaust (`3850B474`)**: three parts, +15 each. 530 of 547 exhausts bring one.

## Exhaust sound and pops (2026-12-30, from the code and the sound files; no difference heard in game yet)
- **They do work on a finished car**: effect `_0x0A5F421D` names a sound record (type 0x118: variable, min, max, chance) that's put on the vehicle's sound object as the part goes on (0x144533500 -> 0x14020A7A0, setter 0x144EBEEB0) and again when its sound is set up (0x1450DD6F0).
- **Exhaust Sound 1 (`08D0C216`)** sets `D4AF336B` to 1, 2 or 3. 543 of 547 exhausts bring one of the three. **Exhaust Pops (`7F8A045B`)** sets `492AD5C7` to 0.25, 0.5, 0.75 or 1 and `9D36F59D` to 1; 541 exhausts set the 0.5 one themselves. That it's the pops' strength is a guess; a pop needs something the engine does (0x140837590), so maybe not when revving at a stop.
- The last one put on counts, so pops go on after an exhaust. Taking one off sets its variables to 0, also the exhaust's own, until the car's sound is set up again.
- **An exhaust brings its sound beside one already there** (type 0; `vise.log` 2026-12-30: "08D0C216: 2B5AA90B on, FE29CE9E on", bought level 3 and the exhaust's 2). A look put on in one go ends with the exhaust's, so what was bought was lost at every load and delivery. Both go on last now (`_hosted`, `_shop_parts`).
- Why all sounded the same at Rafi's (user, Comet S2, Yosemite): not known. Two guesses: a level looked at was put on in the same moment as the old one came off, which sets it to 0 (a new one waits now); and revving at a stop has no load on the engine (user: "it sounds way different at speed"). Not every engine's sound may use the variables.
- **Heard while driving** (user, 2026-12-30, switching levels with partnote): "seems to be volume adjustments? can't tell too consistently". So a small difference at most; not proven what it is.
- **Extra Tune 1 (`00ADCC14`, effect `_0x1747ED26`)** goes to the engine (0x1424E64B0): three timers, most likely misfiring, that are off, and a 0.1 that makes some figure of the engine's 10% lower (0x140389930). What that is isn't known.

## Color keys (2026-12-30, from the files; colors in game not compared)
**A part that is only a color holds a key, and the same key sits under parts the game names**, so nearly every numbered one has an exact name. `tools/gen_colornames.py` does it.

| Kind | Record | Key |
| --- | --- | --- |
| Paint | `_0xC328E66E` | `_0xC8D27281`, or `_0x2C89A8D2` if that's 0 |
| Material | `_0xB94308F5` | `_0x7A84E7BF` what it is, `_0x2C89A8D2` its color, `_0xA8167B82` the pattern over it |
| Tint | `_0xEC982B65` | `_0x1D74B72B`, a `_0x40F4FA58`: `_0x46405B99` is the light let through (BGR) |
| Tire side | `_0xED9CF5DF`, by `_0x22C10B34` | `_0x9B5DCD73` (ABGR): 12 colors x 5 stencils, `tools/tire_sides.tsv` |
| Takes another place's paint | `_0x501FF112`, `Priority` 1 | `_0x178CC382`: `7ED76B9F` body, `4C440679` two-tone, `A16130B6` accent, `7589180F` wheels |

- **The color table** is `_0xF1379639`: `_0x5BDC13E3` is the color (ABGR) when `_0x9BDD4C51` is -1; all 250 paints equal what the native says. From 0 up it's a row of the palette: texture `fbc2b8d31c2f4684` in
  `ttdb_vehicles_loose_0_1.ttpf`, slice `_0x09714F5C`. Only slice 0 has plain colors (`tools/paint_palette.tsv`). A row runs from dark to bright; we take its middle, so the hue is sure and how light it is isn't. 14 of 15 named ones match; Anodized Black came out gray.
- **Window tints:** a set is three tints, for the windscreen (`A008B82C`), front (`8ECA95B0`) and rear windows (`A6C3459D`), as "Front 10% Back 40%" proves. `1466F110`, `75139CD6`, `312AAB15` and `40C38113` only say which of the three a piece of glass takes.
  80% and 100% Black have no name anywhere: told from their place among the others.
- **Seat Material** is a pattern, the sides' cloth and a third zone; 35 of 92 numbered ones are exact doubles. Ten patterns were named from their pictures (slices of `ee7b867d853bfca7` in `ttdb_graphics.ttpf`).
- **Light bulbs** (`DBA01671`, 76 parts: 15 colors x 5 lamp layouts; `tools/light_bulbs.tsv`): a part names a light preset (`_0xDA592D57`), its `_0xDD466DFE` a lamp set (`_0x865400AA`), whose lamps have an `Archetype` and `_0x066532DD`: the name of a variant
  (`_0x76402C3C`) inside that archetype (`675E5741`, the headlight), not of a color record. File `levels.rpf/611ed07d4850d4cc.rpf/7a6dfc4212c5aa60.ztyp`; under `_0x10579DF2`, `_0x5BDC13E3` is the color (red, green, blue) and `intensity` how bright.
  It gives the right color for every bulb the game names. `vicerpf refs` doesn't find these keys, a search of the decoded files' bytes does. The two layouts most cars have differ in where the second lamp of each side sits (`_0x079BABA7`): with the first, or in a place of its own.
- Ruled out: working the palette out from the paints' own `_0xC8313558`. It points at other slices.

## Customizable liveries (2026-12-30, from the files; tried on an Aleutian the same day)
**A customizable livery is two parts.** The design with its style is one part in Livery Layer 2 (`46268FEE`), made for one model. The color is one "wrap" in Livery / Wrap (`805D8F10`), the same ones on all 327 models. The wrap opens the
layer (effect `9E97F6F8`; "Locked slots") and takes off the plain layers `FEB98E92` and `35755AB6`. 842 presets pair them so. Paints 2 to 5 play no part. A guess: the wrap shows inside the design, the body's paint around it.
- **In game:** a design comes back on by itself after each new wrap, and both can be bought and taken off (Phat Stripe in Blossom). A finished livery takes no design (Mystery Paint Job `9013821F`, `68D7E38C`, `8D95CFA9`: refused).
- **The game's page** (user, on a comet7): 13 designs, Twin Stripe to Vintage Sports Racer; on a design's page up and down are the styles, left and right the colors, LB and RB the categories (Gloss and Pattern there).
- **Aleutian, Twin Stripe:** `7F131E67` Twin Stripe, `6CF2FC75` Outline, `4791107D` Shaded; Phat Stripe `21D79FC6` is a family of its own. In Licorice: gloss `0F356A32`, matte `3F4A6072`, metallic `2175CFD5`, "Color" `4937D952`, chrome `FE4604E0`.
- **Wraps, 1,625:** 250 colors each in Gloss (400), Matte (550), Metallic (750) and "Color" (1,250), 254 in Chrome (2,000 to 3,000), 23 fades (850), 348 patterns (750 to 1,475): the game's own menus and prices. Its shops sell under a third of the
  finishes' colors. The colors are the paints' (same color keys, same order), which names nearly all of those without a name; `tools/wraps.tsv` marks the 16 told by their place. All open the layer.
  Patterns without a name: 52 have a named one's picture, the other 216 are numbered by picture (`Pattern 7-2`: the second with picture 7).
- 82 more liveries are on every model, finished ones ("Curated" in the game: Rabbit Hole, the artists'). The other 2,466 are one model's own: 362 Retro bundles (a ready pair: `FD8E806B` = `09FB22BA` + `F39F2510`), 168 Mystery Paint Jobs, racing, traffic.
- **Designs:** 205 models have some, 167 with names (3 to 41, middle 11), in 545 families: Twin Stripe on 141 models, Side Stripe 135, Wide Stripe 130. The style is the end of the name (Shaded, Outline, Outlined, Inverted, a number); for 49 the family is
  only in the shop's records (`tools/design_families.tsv`). Every model takes three plain layers: `FEB98E92`, `35755AB6`, `4FC940E1` (223 presets use the last).
- The shop's record: `catalog_shop_sp`, shops `497F3BBE` and `676BDEEC`, Customizable Liveries `D052C96E` > `108F8037` > Style `713DE9A0`; the wraps on a hidden page `D2AC12EE`. A family's name is label type `00DCA6E6`, a style's `1E32A1BB`.
- The bumpers' and roof's liveries (`5C58C50C`, `F5EF783F`, `673756C7`) aren't like this: two parts each, likely on and off.
