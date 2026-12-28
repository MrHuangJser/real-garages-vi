# The game's Dock prompt for boats (2026-12-27, 1.0.2.1)

Question: a pier we spawn gives no "Dock" prompt; can it? **Not from a script.** The prompt comes from volumes placed by hand in the map data. Holding the boat the same way takes three natives.
Read in the exe and the files, **nothing here tried in game**. Checked twice: 0x144301200, the bytes of 0x14193AD60, the labels' hashes, the natives' names.

## What brings it up
- 0x144301200 takes the player's boat, checks its speed (0x143858F50) and asks 0x14193AD60 for a volume round the boat with a component of type 0xB9. No volume, no prompt. No prop, material, scenario or ledge comes into it.
- Each slip in the volume is then tested for size and distance (0x144301990, 0x143858FE0) and with a shape test (0x144302EC0). "Can I dock": 0x143701A00. The limits for speed and distance are filled in at run time (0x149E41D18, 0x149E41D00): not known.
- Prompt classes: Dock vtable 0x1464D7C70, Undock 0x1464D8190. Labels `DOCK_VEHICLE` (B0C4D12B) and `UNDOCK_VEHICLE` (79657E76), set at 0x143702020 and 0x1437024D0; prompt id 705A67CF. Inputs `INPUT_VEH_DOCK` (5E38BAEB), `INPUT_VEH_UNDOCK` (18D32FBE).
- The data: `levels.rpf` / `eb2d6d2681ac8a78.rpf` / `*.zmt`, struct CED9A548, a list of slips B0ED90EE (0x60 bytes): a point +0x10, angle +0x20, side flags +0x24, the edge's two ends +0x30 and +0x40, width +0x50 (usually 5.5). 253 volumes with 2,799 slips
  in 46 files; 11 larger level archives weren't searched, so there may be more. Nearest to Wild Hog Point's cove: 50C3CBE9 at (-6629.4, 3442.4), 6 slips, in `9afde96990ea2433.zmt`.

## What it does
- The task at 0x1446CA840 moves the boat to the slip over a set time, then 0x1446CB520 anchors it (0x141BBACF0) and sets bit 7 of +0x7E8 on its anchor component. Undock shows while that bit is set and the boat is in a slip (0x144301520, 0x142B02130). Stepping off: below.

## "Get Off" onto the pier
Read in the code, not tried in game.
- It's the ordinary exit prompt (class 0x1436FE6D0, prompt 60B5178F) with another label, 78F3CFF1 "Get Off", set at 0x1436FF0A0 when 0x1436FF6D0 says yes: bit 7 of +0x7E8 **and** a slip that holds the boat (0x14193A530), slow, with an entry point of type 0xC on a side the slip allows. So no native brings it away from the game's own docks.
  Being anchored, or something to stand on, has no part in it. `SET_BOAT_IGNORE_LAND_PROBES` (body 0x144AA38F0) sets bit 7, but only in a slip already; the name looks wrong.
- The exit is a task of its own, and doesn't need the slip: the search (0x14158F700) takes the boat's own entry point and probes the world for the ledge (0x1438445E0, 0x1438454D0). The boat has to be in water and the ped not.
- **`TASK::_TASK_CLIMB_OUT_OF_VEHICLE`** (body 0x144BFD0F0, checked twice), `h,h,i32,i32,f32,i32->`: ped, vehicle, timeout in ms (-1: none; 0 does nothing), 0, 2.0 (perhaps the speed), flags. No destination. The game's scripts call it `(ped, boat, 20000, 0, 2.0, 1)`. ViceHook names it `_TASK_DISEMBARK_VEHICLE`.
- `TASK::_TASK_JUMP_TO_COORD` (body 0x1444E34F0), `h,v3,h->`: ped, place, an entity or none.
- `TASK_GO_STRAIGHT_TO_COORD` takes a packed struct of 80 bytes: speed (f32, +0x10) and timeout (i32, +0x14) share one 8-byte cell.
- *Not known:* how far and high the ledge probe reaches, and whether it sees objects a script made. A hook on 0x1436FF6D0 could show the label by a boat of ours; it would change only the prompt.

## The same hold, by natives
As a game script does for a docked boat (`3559c51549c3989d.zscript`, +58B2):
1. `VEHICLE::SET_BOAT_REMAINS_ANCHORED_WHILE_PLAYER_IS_DRIVER(boat, true, false)`, `h,b,b->`
2. `VEHICLE::SET_BOAT_ANCHOR(boat, true)`, `h,b->`
3. `VEHICLE::_SET_ANCHOR_DRIFT_DISTANCE(boat, 0.0)`, `h,f32->`

To let go: anchor false, and the first with false, false. Or `_SET_FIXED_BOAT_POSITION(boat, on)`, `h,b->`: the same function (0x14193A2E0) with its "fixed" flag. `IS_BOAT_ANCHORED` reads bit 0; `_IS_BOAT_FREE_TO_ANCHOR` seems misnamed: it reads bit 7, the one docking sets.

## Ruled out, or not worth it
- The mooring props: the lookup never looks at a model. `VOLUME::_CREATE_VOLUME_BY_HASH` (0x141B9DC40) has nowhere to give slips.
- A changed map file with slips of ours: likely to work, but it ships a game file, and the prompt would stay with the pier switched off.
- A plugin on 0x14193AD60 that answers with a volume of our own: the game keeps references to it (0x145302DC0) and looks it up by id elsewhere (0x144F1F810), so a careless one crashes.
