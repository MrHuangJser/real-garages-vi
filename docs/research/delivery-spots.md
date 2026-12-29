# Where the game leaves a delivered vehicle

Read on 2026-12-29 in the game's scripts (vicerpf) and the exe (Ghidra), build 1.0.2.1. Scooter Bros, the game's own delivery app, leaves
vehicles in parking lots and other places our curb search never looked at. This is how, and `real_garages_spots.luau` does the same.

## Where it is
- The app's delivery is in program `d2601e252151e04b` of `story000_script.rpf`: a machine of 12 states, set up in +0x393786. The one that asks for a place is +0x38d84,
  the one that takes it +0x22c91d, the one that checks it +0x22ca00; "Sorry, we couldn't deliver your vehicle" is said by +0x3a127, when it ends without one.
- The finder itself is in program `973ba46b8bfc304b`: +0x65a488 (start), +0x65aad8 (each frame), +0x161794 (the engine's settings), +0x65a6bd (which results count), +0x161d7b (their score).

## The engine's search
`PATH::_CREATE_ROAD_SPAWN_SEARCH(settings*) -> u32 id` (0x1415A8D30), `_IS_ROAD_SPAWN_SEARCH_COMPLETE(id)`, `_GET_ROAD_SPAWN_SEARCH_RESULTS(id, array*)`,
`_CLEAR_ROAD_SPAWN_SEARCH(id)`. It runs in the background; there are 32 at once at most, and a finished one nobody clears is dropped after 30 s. 20 script programs use it.
In Luau: `buf` for both pointers (VISE now aligns them to 16 bytes; that it didn't is why the road natives were once ruled out).

Settings (offsets in bytes; the scripts' starting values, set by `e8bbb61c255327b4` +0xee3b, and what the finder changes):

| At | What | Start | Finder |
| --- | --- | --- | --- |
| 0x00 | ? | -1 | |
| 0x10 | position | | you |
| 0x20 | kinds, one bit each (0-3) | 0 | one search per kind |
| 0x24 | radius | 100 | the try's |
| 0x28 | results at most | 100 | |
| 0x2C | ? bits | 0 | |
| 0x30, 0x34, 0x38, 0x3C | ? | -1, 10, 100, 5 | 0x34: half the length + 1, at least 2; 0x38: 100, or 100 + speed when you drive fast |
| 0x40, 0x44 | ?, a cone in degrees | 0, 180 | |
| 0x50 | direction | 0 | yours when you drive fast |
| 0x60, 0x68 | arrays of volumes to stay out of | null | the spots that were no good |
| 0x70, 0x78-0x7B | flags | 0; 1, 0, 0, 0 | 1; 0, 0, 0, 0 |
| 0x74 | how far by road at most | -1 | the try's radius |
| 0x7C | node types, bits | all but 13 | also not 7, 8, 11, 12 |
| 0x88, 0x90 | 51 node flags: wanted, not wanted | 0; 3, 4, 6, 19, 34 | not: 3, 4, 6, 13, 18, 19, 21, 24, 32, 34, 35, 38, 39, 44, 47, 50 |
| 0x98, 0x9C | 11 link flags: wanted, not | 0 | |
| 0xA0, 0xA4 | 25 road flags: wanted, not | 0; 8, 9, 10 | not: 7, 8, 9, 10, 12, 21 |
| 0xA8 | the model (u64) | 0 | the vehicle's |
| 0xB0 | half its width | 0 | the vehicle's |
| 0xB4, 0xB5 | flags | 1, 1 | 0, 1 |

A result is 80 bytes: position +0x00, the road's direction there +0x10, metres by road +0x30. The array is a script array: count +0x08, item size +0x10, items from +0x28.

What the flags are called isn't known. The kinds: **0 is a point on a road**, the only one moved to the road's edge afterwards. **2 is a parking space** (2026-12-29, in game: 100 found in a parking lot, and the one used was
"perfect"); it may not be 3.5 m or more above you and is the only one checked for objects. 1 is used where it is (seen once, in town; what it is isn't known). 3 hasn't been seen in game.

## How it chooses
- **Ten tries at most**, the first five set one by one: radius 100, 125, 175, 250, 500 m; at most 6, 6, 6, 10 m above or below you, then any. The first must be where you can't see it
  (`WOULD_ENTITY_BE_OCCLUDED`); the later ones may be in sight.
- **Worth:** kind 3 and 2: 1.0, kind 1: 0.8, a road (0): 0.1 in the first try, 0.4 in the second, then 0.6. Times how near it is, (radius - distance) / radius, by road when that's known. Times
  0.8 to 1 up to 10 m above or below, down to 0.1 at 30 m.
- **A road spot** goes to the edge: `_GET_POSITION_BY_SIDE_OF_ROAD_USING_HEADING` (heading in as radians, out as **degrees**), then half the width + 0.5 m back in.
- **Free:** no person or vehicle in a box round it: 1.35 m on each side and, at a road, 10 m ahead (kind 1: 5 m).
- **Reachable:** `NAVMESH_REQUEST_PATH` finds a way there on foot, no longer than the try's radius.
- **Driving over 15 m/s (34 mph):** where you'll be in 5 s (10 s in the next try, and so on), 120 m round it, only kinds 0 and 1, in your direction.
- A few homes and hotels have spots of their own, written in the script.

## What ours does differently
Five tries, not ten. While you drive, never nearer than you go in 2 s. Never on a space of a Sunshine lot, not in water. The length of the way on foot isn't checked. A search or a way that gets no answer is given up after 5 and 3 s. The fixed spots at homes aren't used.
If it finds nothing, the old search for a curb and then a track is next.

## Seen in game (2026-12-29)
Six deliveries: a parking lot (kind 2, 17 m, first try), in town (kind 1, 21 m), beside the airstrip (kind 0, 31 m), and a dirt lot with dirt bikes, twice (kind 0, 76 and 100 m). User: all good but the dirt lot, which is
odd. There the engine found 42 parking spaces, and all were ruled out as too far or too high by the game's own limits, so Scooter Bros should pass them over too (not compared). Once 12 spots in a row had no way to walk there, and the
curb search took over.
Until then ours kept 15 m from you; Scooter Bros left a Manana about 5 m away, so that rule went (user, same day). The game only wants nobody in the box.
After that change: in a parking lot 10 m away (kind 2, first try), at the roadside 9 m away (kind 0, second try; 78 refusals of parking spaces there were for being above you). Two orders in the middle of Vice City International Airport got no spots of any kind in
all five tries, and the track search left them 35 m away. User: fine, and reasonable if Scooter Bros fails there; ours still delivers. Where it lands while you drive fast is an edge case not worth more work.

## How to read more of it
`vicerpf refs-native` and `script` as in `trunk-stash.md`. The engine's search as it runs is a state machine at 0x14A02E380 (32 of 0x140 bytes); its steps weren't read.
