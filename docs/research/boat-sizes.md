# How big the boats are, and how deep they sit (2026-12-27, 1.0.2.1)

From each model's box (`GET_MODEL_DIMENSIONS`; nothing was spawned). **Low** is from the boat's own middle down to its lowest point. A floating boat's middle is about
at the water's surface (0.05 to 0.15 m under it for the big ones, calm water), so low is about its draft.

| Boat | Length, m | Width, m | Low, m | Draft, about ft |
| --- | --- | --- | --- | --- |
| cretacean | 24.9 | 9.0 | 2.87 | 9.4 |
| calder | 21.0 | 8.7 | 2.67 | 8.8 |
| flatdeck | 61.1 | 15.9 | 2.61 | 8.6 |
| dibnah | 25.6 | 7.2 | 2.26 | 7.4 |
| fortune | 25.7 | 7.7 | 1.91 | 6.3 |
| yakuruna | 28.0 | 7.7 | 1.83 | 6.0 |
| hemming | 13.2 | 4.9 | 1.78 | 5.8 |
| marquis | 16.6 | 4.5 | 1.35 | 4.4 |
| rhode | 15.6 | 5.0 | 1.35 | 4.4 |
| squalo | 9.8 | 3.6 | 1.29 | 4.2 |
| torlan | 15.8 | 5.1 | 1.1 | 3.6 |
| shasa | 11.9 | 3.7 | 1.05 | 3.4 |
| tao | 7.6 | 3.0 | 0.95 | 3.1 |
| seaenchantress | 17.8 | 5.0 | 0.93 | 3.1 |
| blade500 | 16.5 | 4.2 | 0.85 | 2.8 |
| coastguard | 13.1 | 4.8 | 0.82 | 2.7 |
| speeder700gt | 10.5 | 3.4 | 0.8 | 2.6 |
| dinghy | 8.0 | 3.1 | 0.68 | 2.2 |
| lurepredator | 8.4 | 2.8 | 0.64 | 2.1 |
| clarion | 12.8 | 2.8 | 0.57 | 1.9 |
| inflatabletowring | 1.7 | 1.7 | 0.56 | 1.8 |
| seacab | 10.3 | 3.5 | 0.53 | 1.7 |
| inflatableflamingo | 2.2 | 2.3 | 0.51 | 1.7 |
| nepa | 10.7 | 3.1 | 0.48 | 1.6 |
| airgator | 6.3 | 3.3 | 0.45 | 1.5 |
| skivvy | 6.5 | 2.3 | 0.45 | 1.5 |
| pontoon | 29.9 | 11.4 | 0.44 | 1.4 |
| kayak | 3.2 | 0.9 | 0.3 | 1.0 |
| seashark | 3.7 | 1.4 | 0.28 | 0.9 |
| bombora | 6.0 | 2.4 | 0.26 | 0.9 |
| sedna | 3.7 | 1.5 | 0.23 | 0.8 |
| azure | 3.0 | 1.3 | 0.07 | 0.2 |

- **Don't measure the water where a boat is:** `GET_WATER_HEIGHT_NO_WAVES` gave -1.17 under a Yakuruna, with the surface at about 0. Its depth there came out 1.2 m too small. (Read from the log, not looked into further.)

## Wild Hog Point's water, and pieces that hold you (in game, 2026-12-27)

- The cove by the road, at the runway's north-east end: a flat bottom about 4.3 m down, enough for every boat. { -6984.78, 3326.01 } has only 2.9 m, too shallow for the Cretacean and the Flatdeck; around { -6864.4, 3287.8 } the biggest boat had 1.2 m under it.
  From the north shore it's about 75 m out to 4 m of water. The west beach: 3.5 m deep about 45 m out, near { -7817, 3344 }.
- `prefab_am_pontoon_01` (9.6 x 25.5 x 3.0 m) and `prop_am_barge_01a` (16.1 x 31.2 m) hold you and stop a boat; their decks are 0.48 and 1.86 m over their own middle. The barge has sides you have to jump. Also there: `prop_am_barge_02a` 12.5 x 39.4 m, `prop_am_gangway_01a` 11.9 m long, `_02a` 8.4 m.
- `prefab_am_jetty_metal_frame_*` are 1.6 m bits, `prefab_sea_bridge_*` strips 0.7 to 2 m wide, `prefab_am_bridge_16_hd` a trestle. `sea_oilrig*` and the other jetties (about 460 names) can't be made: pieces of the map. Cargo ship pieces can (`prefab_am_cargo_ship_m_hatch_single_01` is 23.7 x 13.0 x 3.1 m); whether they hold you isn't known.
- `prop_am_pallet_stack_01a` falls apart into pallets that aren't the script's any more: claim them (`SET_ENTITY_AS_MISSION_ENTITY`) before `DELETE_OBJECT`.
- A map saved by IMZ Map Editor has a piece's bottom as its z, not its middle: add the box's lower end before making it by script (a pontoon's box goes from -1.525 to 1.558). A pontoon floats right at z -1.225 in such a file.
- Natives not tried: `VEHICLE::SET_BOAT_REMAINS_ANCHORED_WHILE_PLAYER_IS_DRIVER`, `_SET_FIXED_BOAT_POSITION`, `CAN_ANCHOR_BOAT_HERE`.
