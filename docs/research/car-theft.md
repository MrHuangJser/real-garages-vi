# What counts as stealing a car

Read in the code of build 1.0.2.1 (2026-12-28). "Guess" marks what the code didn't show.

## The theft test

Fn 0x144FC0DB0(ped, entity) says whether a ped getting into a vehicle is stealing it. It says no when any of these holds:

- flag **0x4** in the vehicle's theft record (component through fn 0x144FC0920(entity + 0x9C), flags at +0xE0)
- the ped is the last owner in that record, or friendly with that owner (fn 0x144FC0F30)
- the vehicle is in a map zone of type 0x12 or 0x13, or one of a few driver, model and vehicle flags applies (fn 0x144FC10B0)

It reads neither "owned by the player" (0x2) nor "stolen" (0x8). A vehicle a script just made has no owner in its record.

## The calls

| Native | Does |
|---|---|
| `VEHICLE::SET_VEHICLE_IS_WANTED` (h,b; 0x143C1C010) | **false sets 0x4**, true clears it: the only one the theft test reads. Stays set; without a record yet, one is queued |
| `VEHICLE::SET_VEHICLE_IS_STOLEN` (0x144A9CFF0) | 0x8 |
| `VEHICLE::SET_VEHICLE_HAS_BEEN_OWNED_BY_PLAYER` (0x14213B6F0) | 0x2: holds back event 0xD9 below, not 0xF2 |
| `VEHICLE::_SET_VEHICLE_NEEDS_KEYS` (0x145E8B530) | another component; the theft test doesn't read it |
| `VEHICLE::_SET_VEHICLE_CRIME_RESPONSE_DISABLED` (0x144A9E5C0) | dead end: its bit is only seen read by a distance and fade calculation (0x144E75AC0) |
| `VEHICLE::SET_VEHICLE_INFLUENCES_WANTED_LEVEL` (0x14213B5B0) | 0x40: leave it, it turns off witness checks too |

To read: `PED::_IS_PED_STEALING_VEHICLE` (h,h: ped, vehicle; 0x145E8FBF0) is the theft test itself, only while that ped is getting into that vehicle.
`VEHICLE::IS_VEHICLE_STOLEN` is exactly 0x8, and says no without a record too. `ENTITY::_WAS_ENTITY_OWNED_BY_ENTITY` (h,h: vehicle, ped) is the
record's owner list. No native found gives 0x2.

## In game (2026-12-28, theftlab, larp-more-better 0.9.1)

Without 0x4, five of five Sunshine cars taken from a lot: the test said theft while getting in, you were put in the owner list and 0x8 was set 1.4
to 3.3 s after, and the fifth gave a star 14.5 s after, once a bystander had called it in. A car registered the game's way has you in its owner list
from the start, and the test said no.

With 0x4 set by `SET_VEHICLE_IS_WANTED(car, false)` as the car is made: nine of nine taken from the same lot and one delivered (a Comet (1988)) read
no throughout, 0x8 stayed off, nobody reacted and there was no star. You're still put in the owner list a second or three after getting in. A street
car taken right after still read as theft and got 0x8. Hitting someone with that delivered car still gave three stars, so
0x4 doesn't hide that. Not tried: a law enforcement vehicle of yours.

## The stars, and what a script reads

The game's own list (pause menu): Cops Responding, Suspect Unknown, In Pursuit, Visual Lost, Heat, Heat & Suspect Unknown. With three stars and no
description of you (Suspect Unknown), theftlab logged no change in `PLAYER::GET_PLAYER_WANTED_LEVEL`: it stayed 0. A star after a reported theft did
read 1. The other states weren't compared one by one. `G.wanted` uses this native, so Sunshine delivers while the suspect is unknown.

## What it sets off

- Fn 0x143016560 runs the test, sets 0x8 and sends event 0xD9. Its callers (0x144ACA380, the player's 0x141C8D7F0) skip it when 0x2 is set.
- Fn 0x143016C20 sends event 0xF2 and doesn't look at 0x2, only at 0x4, 0x40, the owner and zones. It needs a byte at task +0x139; what sets that wasn't found.
- So a car of yours counted as stolen either had no 0x2 when you got in, or it was event 0xF2 (guess).
- Fn 0x1457E0230 writes all of +0xE0 and the owners from a stored setup (`_EQUIP_VEHICLE_SETUP_FORCED` and `_IF_VALID`, which the mod doesn't call).
  Not checked: whether putting on a preset or parts does.
- Kerosene sets none of these flags on what it spawns; it seats you in the car, so you don't get in through the door.
