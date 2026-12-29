# The trunk stash (2026-12-17, 1.0.2.1, VISE 0.6.0)

**Answer (solved 2026-12-20, shipped in 0.12.0):** the game offers its Loadout at a trunk when three bits are set in the
car's CVehicleLockComponent. Nothing else about the car matters: not its registration, item link or owner. The
`rgvi-loadout` plugin sets them on Sunshine cars; see "Labs 20-24" at the end. The labs before it are the road there, and
two of their readings were wrong: the stash isn't tied to a "current personal vehicle" (lab 12), and inventory
0xC0000002 is Lucia's, 0xC0000003 Jason's (labs 12 and 17 have them swapped).

A vehicle registered the game's way opens the player's **stash** at its trunk: wardrobe clothes and Ammu-Nation
guns put "in your trunk", the same stash from any registered car. It's a big part of owning a car over stealing one.
Every other car's trunk is a **loot** trunk (random junk, a gun, a life vest; "clear it"). Sunshine cars, copies
made by us and the real car alike, get the loot trunk.

## Lab 1: read-only comparison (Field Tools, Inspect car)

Two cheap Blistas of the same model, A registered the game's way (trunk = stash), B registered with Sunshine
(trunk = loot), plus a street Vivanite. In the driver's seat, then on foot:

| | A (game) | B (Sunshine) | street |
|---|---|---|---|
| population type | 8 | 8 | 8 |
| mission entity, this-thread-owns | 1, 1 | 1, 1 | 1, 1 |
| stolen | 0 | 0 | 1 |
| door lock | 1 | 1 | 1 |
| `_GET_INVENTORY_HASH_FROM_ENTITY` | 0x039094F0 | 0x039094F0 | 0x039094F0 |
| `_GET_LINKED_INTERACTION_HASH_OF_ENTITY` | 0 | 0 | 0 |
| `_GET_ENTITY_INTERACTION_ENABLED/ACTIVE` 0-15 | all 0 | all 0 | all 0 |

Nothing tells A from B. The trunk isn't one of the entity interaction slots (or not at these indexes), and the
inventory hash is the same for every car (a type, not this car's stash). On foot the nearest-car search (from the
player's position) picked the Vivanite twice: aim the on-foot round at one car at a time.

## Lab 2: owned by the player

`VEHICLE::SET_VEHICLE_HAS_BEEN_OWNED_BY_PLAYER(B, true)` ("h,b->"): accepted, no change; B's trunk stayed loot.

## So far

The stash trunk is most likely tied to the game's own registration record, which lives in the save (the game's
vehicle list; the scanner also still calls Sunshine cars unregistered). Writing that record is out (save safety).

Next: Lab 3, register a car both ways (game + Sunshine), let the game clear the real car, and open the trunk of
the copy Sunshine makes. If it's the stash, the game knows the car by something we copy (look, plate); if loot,
the stash is tied to the one original car. After that: the native tracer (compare the game's calls opening A's and
B's trunks), or a known limit.

## Lab 3: register both ways (2026-12-17)

A game-registered Blista also registered with Sunshine, parked, left: Sunshine deleted the original ("put away").
Back at the lot, Sunshine's copy had a loot trunk (empty). The stash is tied to the game's own car, not to anything
we copy. Note: Sunshine deleting a game-registered original throws away the one car whose trunk opens the stash.

## Lab 4: trace of the game summoning a registered car (2026-12-18, tools/tracer)

Four traces: idle, summon, open the stash, open a loot trunk. Calls only in the summon, on the car:
`_BAKE_VEHICLE_SETUP_FROM_DATA(0xFAAB6459,0,0)` then `_EQUIP_VEHICLE_SETUP_FORCED(car, 0xFAAB6459, baked, ?)`,
`DECOR_SET_BOOL(car, 0x05C88851, true)`, `_SET_ENTITY_OWNER(car, ptr)`, `_SET_VEHICLE_NEEDS_KEYS(car,0)`,
`_SET_VEHICLE_PARKED(car,1)`, `_CLEAR_CARGO_FROM_VEHICLE(car,1)`, `_LOG_VEHICLE_MANAGEMENT(ptr)`. (The event ring
keeps 4096 calls, so the summon's order was lost; only the summary.) Opening the stash ran inventory and weapon UI
calls; the loot trunk ran none of them.

- **Decorator 0x05C88851** reads true on the game-registered car, absent on Sunshine's. Setting it on a Sunshine car
  doesn't switch the trunk. It is a readable way to tell a game-registered car (`DECOR_EXIST_ON`, "h,i32->b").
  It's asked of the car alone: neither the owner nor the driver is part of the question. Seen on cars registered at a mod shop and
  on summoned ones, and on both characters' cars with either of them driving (user, 2026-12-23); absent on a street car.
  A preset Rafi put on such a car (a Manana, parts only, no fresh car) looked the same after a save and load: the game saves it (user, 2026-12-23).
  Parts bought one by one stay too (user, 2026-12-26, a Caracara 4x4): Wheelsize 5, Track 15 and Suspension 33 had the same ids at Rafi's after a save and load;
  Width 27, Rim Industrial 10 and Hawx Mud Tires looked the same. A player's changed rims on such a car (GitHub issue 5, 0.17.1) weren't reproduced.
  So do Bulletproof Tires, Bulletproof Glass and Body Armor, and its trunk still opens the stash.
  No native answers "registered": the hash is nowhere in the exe, so only scripts set and clear it, and what happens when a registration ends is in one. A second
  check if ever needed: `ENTITY::_GET_INFO_FOR_ITEM_ON_ENTITY` (0x143E85C80, try `h,buf,buf->`) reads the car's own link to an inventory item (lab 11).
- **The vehicle setup is the registered car's saved state.** Equipping 0xFAAB6459 on Sunshine's copy (signature
  "h,i32,i32,b->b"; "u8" isn't a VISE type) set its fuel to the original's. The trunk stayed loot, both 4th-argument
  values. Each bake returns a new id.

So the stash isn't the flag or the setup; most likely the game links the entity to its save record at summon time
(`_SET_ENTITY_OWNER` with a pointer, vehicle management), which a script can't make for a car the save doesn't have.

## Lab 5: the owner record (2026-12-18)

`_GET_ENTITY_MOST_RECENT_OWNER_DATA` ("h,buf->b") fills 49 bytes, the same on the game-registered Blista and on
Sunshine's: bytes 8-23 the player ped's handle, 32-35 the character id (0x072B3FF4, also the stash screen's
`_GET_PERSCHAR_NAME` argument), a counter at 48. It's the last driver, not a registration; copying it onto
Sunshine's car (`_SET_ENTITY_OWNER`, "h,buf->") changed nothing.

Next: approach B, open the stash screen ourselves (its own prompt at Sunshine cars): tracer 0.2.0 keeps each
distinct call once a second in the ordered events, to catch the call that opens the screen.

## Lab 6: the stash opening, in order (2026-12-18, tracer 0.2.0)

Walking up to the game-registered car's trunk and to Sunshine's: no script calls differ (only nearby pickups and
collectible stats). The engine picks the trunk's prompt, not a script. Pressing the stash prompt: a game script
asks `PLAYER::_GET_STORED_INTERACTION_ENTITY` (the car), plays a postfx (0x9BE663D3), slows time to 0.1,
`ACTIVATE_GOAL_CONTEXT(0xAA5954EE)`, `_ANNOUNCE_ACTIVITY_START(1, 0x800DBA41)`, checks the inventories, and opens
UI app 0x2C790E9C (`_UIAPP_GET_HANDLE_BY_HASH`, `_REGISTER_PAGE_CALLBACK`); closing undoes them in reverse.
`SCRIPT_THREAD_ITERATOR_*` lists only one thread from a Luau script, so tracer 0.3.0 reads the thread table
itself (Ctrl+F11) to name the script that opens the stash.

## Lab 7: which script opens the stash (2026-12-18, tracer 0.3.1)

No script thread starts or ends while the stash opens or closes (markers from Sunshine's lab button). The work
runs in a script that's already running, or in the newer script-instance system (the loot trunk's trace shows
`_DESTROY_SCRIPT_INSTANCE`, `_INVOKE_SCRIPT_THREAD_METHOD`), which the thread table doesn't list. The table read
also looks partial: 3 threads in free roam, and every start carries the same hash 0x71BD9CF7, so the offsets may
not fully match this build.

Lead for a loadout screen of our own: the stash's inventory calls use pathset **0x4EDDCF4E** on the player's
inventory 0xC0000003 (`_INVENTORY_GET_ITEM_QUANTITY_IN_PATHSET(0xC0000003, item, 0x4EDDCF4E)`,
`_GET_ALL_INVENTORY_ITEMS_FOR_SLOT(0xC0000003, ..., 0x4EDDCF4E, 1)`), likely where trunk items live.

## Re-reading the saved traces (2026-12-18, the game folder's traces\opening-run, summon-run)

- Pathset 0x4EDDCF4E is not the trunk: the game also looks it up for a nearby pickup's item and for the held gun's
  ammo (`_ITEMDATABASE_GET_ITEM_PATHSET(item, 0xE4DF46D5)` returns it). It's a "carried items" category.
- Once the stash screen is open (UI app 0x2C790E9C) scripts make almost no inventory calls: the engine's UI reads
  the stash. menyoo-dx12 (v4.3.1, src/hook.rs ~29660) reads and writes the stash as the player inventory's *linked*
  inventory through a raw engine function (`inv_get_linked_inv`), not a native.
- Before building the screen the stash script reads int decorator 0x45EEBD7D on the car. The summon also sets int
  0x8966D371 (0xC88C943D), reads 0xE1F42F54, removes 0x46AC052A, creates the car with
  `VEHICLE::_CREATE_VEHICLE_FROM_SETUP_ASYNC` (14 arguments) and registers `PLAYER::_REGISTER_STANDALONE_INTERACTION(0x05FA5BA2, ...)`
  plus `_REGISTER_INTERACTION_GROUP`. VISE's tracer keeps only 4 arguments a call, and the events ring lost these.

## Lab 8: decorators and the trunk inventory (2026-12-18)

Inspect, sitting in each car:

| | game-registered Blista | Sunshine Blista (old) | fresh Sunshine copy | street Dorado (untouched) |
|---|---|---|---|---|
| 0x05C88851 | true | absent | absent | absent |
| 0x45EEBD7D | 0x99ACBA41 | 0x9B770AEB | 0x8489849A | absent |
| 0x8966D371 | 0xC88C943D | 0 | 0 | absent |
| `_INVENTORY_GET_INVENTORY_ID_FROM_VEHICLE` | **0xFFFFFFFF** | 0xA2000090 | 0xA2000280 | 0xA20002F1 |
| owner of that id (`_WORLD_GET_ENTITY_FROM_INVENTORY_ID`) | none | this car | this car | this car |

`_INVENTORY_CAN_VEHICLE_HAVE_INVENTORY` is 1 for all. The player's inventory is 0xC0000003.

- Copying every decorator from the game's car onto a Sunshine car (set 05C88851, 45EEBD7D, 8966D371; remove the
  rest): all accepted, trunk still loot (empty).
- `_CLEAR_CARGO_FROM_VEHICLE(car, true)`: accepted, trunk inventory unchanged (0xA2000090), trunk still loot.
- Cars get their loot inventory when they're **created** (a fresh copy and an untouched street car already have
  one; opening the trunk doesn't change the id). **The game's registered car has no trunk inventory; the stash is
  most likely what a trunk without one opens.**

Next: how the game creates its car without one. VISE's `_CREATE_VEHICLE` uses the same create queue as
`_CREATE_VEHICLE_FROM_SETUP_ASYNC` but sends a plain request (VISE `vehicle_create.hpp`: no variation/setup, two
flag bytes set). Dumping the game's own 0xC0-byte request (and its setup) at the queue would show the difference.

## Lab 9: how the game makes its cars (2026-12-18, tracer 0.4/0.5)

- Tracer 0.4.0 logs every request to the game's vehicle create queue (VISE's `_CREATE_VEHICLE` path) in full
  (traces\creates.log). Summoning a stored car (Furia, Blista: fresh creates) and street traffic never use it.
- A summon bakes the stored setup and creates from it: `_BAKE_VEHICLE_SETUP_FROM_DATA(slot)` ->
  `_CREATE_VEHICLE_FROM_SETUP_ASYNC(baked, ...)` (14 cells; handler game+0x4A80260 copies them to game+0x4AB82C0)
  -> `_GET_PREDEFINED_VEHICLE_HASH(car) == baked` -> decorators (0x45EEBD7D, 0x7DCDF36D removed, 0x05C88851) ->
  `_EQUIP_VEHICLE_SETUP_FORCED` -> `_SET_ITEM_FOR_ENTITY(0xC0000003, car, item)`. The old car is unlinked
  (`_SET_ITEM_FOR_ENTITY` with an empty item) and deleted.
- Setups come only from the save's vehicle list: `_BAKE_VEHICLE_SETUP_FROM_STORED_STATE` and
  `_GET_STORED_VEHICLE_STATE_DETAILED` take one int (an entry). No route to a setup for a car the save lacks.

## Lab 10: registering a street car at a mod shop (2026-12-18)

The user's idea. An APOC from the street: before and after, same car (0x45EEBD7D kept its value) and **the same loot
inventory 0xA20002CC**, yet afterwards its trunk opens the stash. So the missing inventory of summoned cars was a
side effect, not the switch. The registration, in order: `DECOR_SET_BOOL(car, 0x05C88851)`, the vehicle item added
to the player's inventory (`_INVENTORY_COMMIT_ITEM_CHANGE`, `_INVENTORY_SET_TRANSACTION_INFO`),
`_SET_ITEM_FOR_ENTITY(0xC0000003, car, item)`, `_REGISTER_VEHICLE_AI_FLAG(car, 0)`, `_CLEAR_CARGO_FROM_VEHICLE(car, 1)`,
`_SET_ENTITY_OWNER(car, ptr)`, `_INVENTORY_MOVE_INVENTORY_ITEM`, `_REGISTER_SCRIPT_AREA_EVENT_TRIGGER_FOR_ENTITY(0x17D51BF1, car, f, i, f, f, f)`.

## Lab 11: the car-to-item link (2026-12-18, tracer 0.5.0 item-link watch)

- `_SET_ITEM_FOR_ENTITY(inv, car, item*)` -> game+0x3E96110: the item is 16 bytes (`00000080 00000000 <u64 id>`),
  looked up in that inventory; the link is kept on the entity (+0x1030 inventory, +0x1038 item). Tracer 0.5.0
  hooks game+0x3E96110 and logs every link (traces\links.log).
- Linking a Sunshine Vitello to the mod-shop Manana's item: accepted (the hook saw it), trunk still loot. Plus
  `DECOR_SET_BOOL 0x05C88851`, `_CLEAR_CARGO(1)` and the Manana's owner record (`_SET_ENTITY_OWNER`): still loot.
- Unlinking the Manana (empty item, as the summon does) and relinking the Vitello: the Manana **keeps** the stash,
  the Vitello stays loot. The entity's item link is not what the trunk checks.

Left from the registration: `_SET_ENTITY_OWNER`'s real record (lab 5 copied `_GET_ENTITY_MOST_RECENT_OWNER_DATA`,
maybe a different thing), the area trigger 0x17D51BF1, and what the inventory transaction itself records
(`_INVENTORY_SET_TRANSACTION_INFO` / `_INVENTORY_MOVE_INVENTORY_ITEM` structs). If the car is tied to the stash
through the inventory transaction, only a real registration (a save write) gives a car the stash.

## Lab 12: the rest of the registration, in full (2026-12-18, tracer 0.6.0 native watch)

Tracer 0.6.0 hooks six native handlers at entry and logs every argument cell plus 0x80 bytes behind pointers
(traces\natives.log). Registering a Stanier G2 at a mod shop:

- `_SET_ENTITY_OWNER(car, rec)`: rec = { ptr, the player ped's handle, 1, 2 }, **the same in every routine call**
  (getting into any car). Not the switch. `_REGISTER_VEHICLE_AI_FLAG` and the area trigger 0x17D51BF1
  (hash, car, 0, 0x756F180A, -1.0, -1.0, 0) are routine too.
- `_INVENTORY_COMMIT_ITEM_CHANGE`, `_INVENTORY_SET_TRANSACTION_INFO`, `_INVENTORY_MOVE_INVENTORY_ITEM` on 0xC0000003:
  the move carries item `0x80000000 / 0xD2F4FAE90858A93B`, **the same vehicle item the Manana was linked to**.
  There's one "current personal vehicle" item per character, moved onto the newly registered car.

## So: the stash is the character's current personal vehicle

Each protagonist has one current personal vehicle (Jason's inventory 0xC0000002, Lucia's 0xC0000003; at load the
game links one car to each). That car's trunk opens that character's stash; registering or summoning another car
makes it the current one and puts the previous one away. The user confirms two cars with two stashes out at once:
one Jason's, one Lucia's. Everything a script can copy onto a car (decorators, setup, owner record, item link, cargo)
leaves the trunk loot; the game keeps the current vehicle in its own state, set by the inventory transaction, which
the save keeps.

A Sunshine car can only open the stash natively by becoming the character's current personal vehicle: a real
registration (writes the save's inventory) and at most one car per character. Otherwise: Sunshine's own loadout.

## Lab 13: B1, opening the game's stash screen ourselves (2026-12-18)

- Interaction definition 0x05FA5BA2 (registered on every summoned car) registered and granted on a Sunshine car
  (`_REGISTER_STANDALONE_INTERACTION`, helper defaults, id 118554): no prompt anywhere, nothing at the trunk. The
  mod-shop APOC got its stash without that registration, so it's likely something else.
- The stash UI app hash 0x2C790E9C appears in 7 places in the executable (game_scarlett_master.exe .text 0x12AC2D,
  0x31F9C8, 0x1176450/71/AC, 0x20E6368, 0x27E4D3C): "is the stash app open" checks and its input/page handling,
  no opener taking a car. The script's own hashes (postfx 0x9BE663D3, goal context 0xAA5954EE, activity
  0x800DBA41) aren't in the executable. The opening is data-driven: the engine offers the trunk interaction and the
  game script fills the screen from `_GET_STORED_INTERACTION_ENTITY`.
- `_SUBMIT_SCRIPT_EVENT` / `GET_EVENT_DATA` before the opening are routine (every trace). The interaction check
  0xE7298C29 is generic (21 code places, 0 outside the stash).

So the stash screen follows the engine's choice of trunk interaction, which follows the current personal vehicle.
B1 would need the engine code that picks the trunk interaction (loot vs stash) found and steered: open-ended
reverse engineering. B2 (our own screen over the stash, as menyoo-dx12 reaches it) is bounded.

## Labs 14-19: the engine dive (2026-12-21, Ghidra project + REA, game 1.0.2.1)

Tools: a small Ghidra headless script (decompile / xrefs / callers / scalar / byte search against a saved project), dev plugin `tools/trunklab` (rgvi-trunklab.asi 0.1.0: hooks with caller
counts), and read-only Python memory readers (vehicle pool list + entity/component dump, value scans of all game memory).
Sunshine Field Tools labs added: Trunk objects, Move trunk objects here, Copy trunk objects here, Prop sets.

- **Lab 14, the vehicle-management "current" check.** `PLAYER::_HAS_PLAYER_STORED_CURRENT_VEHICLE` compares a stored
  id at player comp +0x1088 -> +0x130 (written by the stored-vehicle request, likely the police "seen vehicle", not
  the stash). Fn 0x1428668D0 is "is this car the manager's current vehicle" (manager game+0xA4B9C50; record type
  0x9060820D, record +0x19B == mgr +0x104, record +0x194 == mgr +0x105), record lookup fn 0x140E942D0. trunklab
  hooked both: **neither runs at all** while walking up to the game car's Loadout trunk. Ruled out.
- **Lab 15, the trunk objects (the user's find).** A game-registered car's trunk holds a crate (model
  0x9661ABB0D1E935DC) and a small tarp (0xD894EBBE88FE6908), attached at about (0.22/-0.10, 1.40, 0.17) on a Comet
  (1988), no inventory of their own; Sunshine cars have neither. Neither hash is in the exe (data or script placed).
  **Moving the game car's crate and tarp onto a Sunshine car: the crate moves, Loadout stays on the game car.** The
  crate is dressing. `VISE::_CREATE_OBJECT` refuses (0) for our script every time (no object task token), so
  spawning copies doesn't work from Sunshine today.
- **Lab 16, memory diff of two Comets** (game-registered vs Sunshine, same model, entity + all 51 ECS components):
  apart from noise, only ours has vehicle components 0x18 (0x18 bytes: class game+0x65449C0, entity, -1.0) and 0x28
  (prop-set component, 0x4B0 bytes). Ours has 8 prop-set slots, **all empty** (`PROPSET::_GET_VEHICLE_PROP_SET`):
  nothing to delete; trunk unchanged. Component 0x28 is a container, not "loot".
- **Lab 17, the item link.** `_SET_ITEM_FOR_ENTITY` (fn 0x143E96110) writes the cross-domain component global id 0x21
  (vehicle local 0x24, stride 0x13A0) at +0x1030 (inventory) and +0x1038 (16-byte item). Game Comet: inventory
  0xC0000002 (Jason), item {0x8000000000000000, 0xBF535DE44DCF9271}; ours: none. The lab 12 item
  (0xD2F4FAE90858A93B) no longer exists: the item id changes with registrations.
- **Lab 18, value scans** (whole game memory, ~3-7 min each) for each car's pointer, ECS handle and 16-byte script
  handle: nothing on the game side refers to the game car but not to ours (the only game-only hits were thread
  stacks and our own Luau heap). The item's records (inventory lists, item object at 0x26F514E40) don't hold the
  car's pointer/handle within 0x300 bytes.
- The stash UI app 0x2C790E9C code (fn 0x1411763C0 etc.) is input/page plumbing, not the choice.

Still standing: lab 11's reading fits everything if the trunk asks "does the character's current vehicle item point
at this car?" (item -> car), set by the registration's inventory transaction, but where the engine keeps that
reference wasn't found by scanning. Next concrete step: a hardware read watch (the tracer has the write-watch code,
0.10.x) on the game car's link component +0x1030..+0x1048 while walking up to its trunk, to catch the code that reads
it at the Loadout prompt and see what it compares.

## Labs 20-24: native Loadout on a Sunshine car WORKS (2026-12-20, trunklab 0.3.0-0.6.0)

- **The trunk menu** (fn 0x140D21400) walks a fixed list of interaction ids; each passes a data-driven condition
  (fn 0x140D229F0 -> tree in table mgr(game+0xAB7F650)+0x298, AND/OR/NOT over leaf tests). Ids: 0x3491773F open
  trunk, 0xD84800EA loot storage (the "~BLIP_CASH_BAG~ (n/m)" prompt), **0xE7298C29 "(LB) Loadout"**,
  0xE516B758 the trunk's own inventory (Sunshine cars), 0x28CD1AB0, 0x021BBFDF.
- Forcing 0xE7298C29's condition true (trunklab loadout.force) gives the prompt and the clothing side works, but the
  weapon swap never starts (no grab animation, no change).
- **The item link** (`_SET_ITEM_FOR_ENTITY(inv, car, item)`): the native reads the 16-byte item as four u32 words
  `{hi(q0), lo(q0), hi(q1), lo(q1)}` (fn 0x1410FF7B0), i.e. for item {0x8000000000000000, 0xBF535DE44DCF9271} the
  buffer is `00000080 00000000 E45D53BF 7192CF4D`. Lab 11's bytes had the halves the other way, so the link was
  refused (component +0x1030 stayed 0xFFFFFFFF). 0xC0000002 = Lucia's inventory, 0xC0000003 = Jason's. Linked
  properly: the Sunshine trunk gets the loot storage (0xD84800EA) and the tarp, not Loadout or the crate.
- **The Loadout condition** fails on one leaf: fn 0x142045760 (vtable game+0x64FA9D0) tests bit 0x20000 of word +0x14
  of the car's CVehicleLockComponent (global component 0x3F, fn 0x144EB3780); its OR partner (fn 0x14503F490) is a
  stub returning 0. Game Comet: words +0x10..+0x1C = 00040000 00830800 00002008 00000000; Sunshine: 00000000
  00800000 00000000 00000000.
- Setting only 0x20000 (memory write, lab): Loadout prompt appears on its own, swap still dead, no crate.
- **Copying the game car's bits (+0x10 |= 0x40000, +0x14 |= 0x10800 | 0x20000, +0x18 |= 0x2008) onto the linked
  Sunshine Comet: the crate spawns, Loadout shows, gun and clothing swaps work with the grab animation.** Native.
- Not found yet: which of those bits does what, and what game code/native sets them (no direct `or [reg+0x14],
  0x20000` in the exe; a read/write watch is flooded by readers).
- **Narrowed (lab 25, same session, memory writes on the Sunshine Comet):** the item link is NOT needed (unlinked:
  own trunk storage back, Loadout still works). Needed CVehicleLockComponent bits, nothing else:
  `+0x14 |= 0x20000` (Loadout prompt; the condition leaf), `+0x18 |= 0x2000` (weapon swap + grab animation, works
  even without the crate), `+0x18 |= 0x8` (the crate spawns). Not needed: +0x10 0x40000, +0x14 0x10000 / 0x800.
  The car had 0x00800000 in +0x14 already. With all three: crate, prompt, animation, gun and clothing swaps.
- **Shipped as rgvi-loadout 1.0.0 (plugin/rgvi_loadout.cpp, 2026-12-20).** The script sends the plugin its live
  vehicles every 2 s (event rgvi.loadout, cars and bikes); the plugin sets the bits through the game's own entity
  lookup (fn 0x1407BA630) and lock-component lookup (fn 0x144EB3780), both checked byte for byte at load. Tested in
  game: a Sunshine Thrax (crate, gun and clothing swaps) and a Sunshine motorcycle (Loadout, gun swaps only).
  Left: clothing swaps on bikes (the game's own registered bikes don't offer them either).

## Lab 26: vehicles with no trunk at all, the Stockade (2026-12-22)

The Loadout bits were on a Sunshine Stockade, yet its back doors offered nothing. Read from the running game (read-only
except where said), against every vehicle loaded nearby:

- **The trunk menu's gate** (fn 0x140D22F60, called by 0x1440FA440 and the menu 0x140D21400) wants bone 0x6BDEFB0C and an
  entry of type 9 in the vehicle's layout (info +0xF8, +8; list at layout +0x40, stride 0x28; type at definition +0x34).
  The Stockade has both: its back doors, the same definition as the Shifter's and Youga's. Not locked either.
- **CVehicleLockComponent +0x18 bit 0x20 = "no trunk storage"**. The menu, the trunk filler and the storage prompt all
  test it. The Stockade had it. Cleared on its own, the game sets it again within a second.
- **Who sets it:** the trunk filler, fn 0x14411A230 (through 0x14411AAE0), when the model has no **trunk layout**: u32 at
  model info **+0x36C** is 0. (Also when a trunk door has flag 0x80000 at door +0x58.) A vehicle's setup can ask for it too
  (tag bit 0x10 -> settings +0xE, fn 0x1419B7340 / 0x1419B87D0); the Stockade's doesn't, so it isn't the preset.
- **Trunk layouts seen**, by body type: vans and Bison 16E0A2E5; sedans 92FF53C0; E4918E3F, 471A534F, 69B801AA, FFE444E4,
  E65FA8C1, 3DADF083 for the rest. 0 on big trucks (Mule, Benson, Biff, Packer), the Stockade, a few SUVs (Cavalcade,
  Gresley, Guardian), boats, aircraft and bikes.
- **Lending it one works in memory:** model info +0x36C = 16E0A2E5 and bit 0x20 cleared, on the Stockade: the bit stays
  off and the game puts 2 items in its trunk within a second (cargo component, looked up by fn 0x140D23460: count +0xC4). It's per
  model, so street Stockades get it too, and it's gone after a restart.
- **In game:** the gear crate and the tarp appear in the Stockade, but there's no prompt.
- **The Loadout rule** (tree of 0xE7298C29, 8 conditions ANDed) also has fn 0x140BB45A0: false when the model's flags at
  info **+0x419** have 0x80 or 0x40. 0x80 is on the Stockade, Mule, Boxville, Tiptruck and Packer, not on the vans. The
  "open trunk" tree (0x3491773F) doesn't test it. The flag was cleared in memory on the Stockade and stays cleared, and
  **Loadout then works there: guns and clothes** (user, 2026-12-22); its storage has 10 spaces, like the Shifter's. For the plugin, answering true from 0x140BB45A0 for our vehicles is safer than
  changing the flag: its other uses aren't known (callers: 0x140BB4570, 0x141758F10, 0x144ABC0C0, 0x145C37AE0).
- **All 327 vehicles** (model records: one block, 0x430 apart, model hash at +0x60). No trunk layout but a trunk door:
  Benson, Biff, D7700, Guardian TX2, Iota, MB2-10, Mule, Rubble, Stockade, Wastelander (big); Blast, Carbonizzare,
  Cavalcade XL, Gresley XT, Patriot, Shuttle. The Boxville has a layout but the big flag, so storage without Loadout.
  The doors of models not loaded at the time (ambulances, Brigade, Police Riot, Taco Van, Slamvan and others) weren't read.
- **Capacity: a storage class at model info +0x138**, not the trunk layout (the Caracara and Shifter share a layout and
  hold 6 and 10). Fn 0x143706F50 turns it into an inventory definition (map at [0x149DF78E0]+0xC80, 0x68 a record,
  definition at +8, slots u16 at +0x20; spaces = slots - 1): 5A35C197 -> 37055C7C, **2**; EFFB6D24 or 0 -> 53511513,
  **4**; A53B57A1 -> D9F82267, **6**; 141D3563 -> 151E18AE, **8** (no vehicle has it); F8C87D86 -> C6986959, **10**. An
  inventory that exists keeps its own definition: setting the class once the vehicle was out left a Mule at 4 (2.1.0), so
  2.1.1 sets it ahead of time, through the model lookup fn 0x1400BF810(hash, 0, 0).
- **rgvi-loadout 2.1.0** lends the layout per model, fills in the storage class of box trucks that have none (`kTenSpaces`; a size the game set is never replaced: user, 2026-12-22), and answers fn 0x140BB45A0 for Sunshine vehicles only. In
  game (2026-12-22): Mule 10 with 2.1.1; things put in a Patriot's trunk were gone after a save and load.

## Why motorcycles get no clothes in the Loadout (2026-12-28; read from an old trace and the code, not tried in game)

- **Most likely a game script leaves them out, by asking whether the model is a motorcycle.** Trace `opening-run` 3 (a car's Loadout opening): `_GET_STORED_INTERACTION_ENTITY`
  (the vehicle), `IS_ENTITY_A_VEHICLE`, `IS_THIS_MODEL_A_BIKE` (0 for the car), then within 25 ms the slow motion and goal context of the wheel. It's the only question about the
  kind of vehicle in that opening. **Not proven:** no trace of a motorcycle's Loadout exists, so what the script does on a yes isn't seen.
- The screen itself is the weapon wheel, `hud_quick_select` (0x2C790E9C), opened from the trunk.
- Unlikely to be the lock bits: a car with only the prompt forced had working clothes without a crate (labs 20-24). Ours leave the crate bit (+0x18 0x8) off motorcycles.
- The check: native 0xDEDA33888CCE42E0, handler 0x144A89780 (its only caller) -> 0x14213BE40(model hash): model type 5 and model info +0x1DC 7 or 8. Hooking 0x14213BE40 reaches scripts only,
  not the engine. But other scripts ask it too (getting in, the mod shop, the garages), so a "no" may only be given right after `_GET_STORED_INTERACTION_ENTITY` returned one of our motorcycles.
- **Proven in the script itself** (2026-12-29, decompiled with vicerpf; no trace needed): program `947d998bd81f7ac1` of `story000_script.rpf`, function +0x84B0. It takes the vehicle from `_GET_STORED_INTERACTION_ENTITY`
  and makes a kind of it: 1 a vehicle, 2 a model that `IS_THIS_MODEL_A_BIKE`, 3 nothing there. The kind picks the wheel's set-up: `02364F35` for 1, `2680E77B` for 2 (+0x2FD1, +0x2249C0, +0x26BA88), and flags as it opens (+0x26D862).
  Which of those leaves the clothes out wasn't followed to the end. That call is the only one of its native in all the game's scripts, and nothing comes between it and the question about the model but three checks.
- **rgvi-loadout 2.11.0** hooks both (fn 0x144501F40, the native's handler, and fn 0x14213BE40): after the first answers one of our motorcycles, the next question, for that model, gets a no. **Works in game** (user, 2026-12-29): clothes at a
  Sunshine motorcycle's rear.
- How to read a script: `vicerpf refs-native <game folder> <native>` lists every call, `vicerpf script <program>` decompiles. `VICERPF_NATIVES` wants `{"natives": {NAME: {"id", "namespace"}}}`, not VISE's list; natives come out as `native_<rva>`.

## The trunk's own storage: can its contents be kept? (read in the code, 2026-12-28; nothing tried in game)

**Guns aren't part of this** (user): they belong to the character, and every Loadout wheel, on a registered car or a Sunshine one, reaches all of them.
What's left is the storage beside it: bags, loot, cash, junk.

- **Reading**, plain natives, layout checked twice: `_INVENTORY_GET_INVENTORY_ID_FROM_VEHICLE` (`h->i32`); `_INVENTORY_FIND_GUID_AT_SLOT` (`i32,i32,buf->b`:
  inventory, root 0 to 12, never negative; 16 bytes out); `INVENTORY_GET_INVENTORY_ITEM` (`i32,buf,buf,b->b`); `_INVENTORY_GET_INVENTORY_ITEM_CHILD` (`i32,buf,i32,buf->b`: inventory, parent guid,
  index, record out). The record is 0x40 bytes: +0 guid, +0x10 item hash, +0x14 parent guid (zero the buffer first), +0x24 slot, +0x30 quantity (i64), +0x38 number of children.
- The container is the root's child in slot 0x23C538BE. A vehicle linked to an inventory item uses the container under that item first (fn 0x1416A46C0).
- What's counted as in the trunk (fn 0x1416A4210) is that container plus the vehicle's list of carriable objects, so an entry can be an item, an object, or both.
- `VEHICLE::_GET_INVENTORY_ITEMS_OF_VEHICLE` lists mod parts, not the trunk. `_INVENTORY_CREATE_ITEM_COLLECTION_BY_SLOT` opens a transaction: not for reading.
- **Moving** between two vehicles that both exist: `_INVENTORY_TRANSFER_ITEM` (`i32,i32,buf,u64,buf,i32,buf->b`: from, to, item, quantity, parent, slot, 16 bytes out), children too. It finishes later: a car deleted
  meanwhile could lose or double the item.
- **Making an item again from saved data** needs a plugin: fn 0x141B111B0 with a request from fn 0x142EB9B40. The natives for it want a typed script object, not a buffer.
- `_CLEAR_CARGO_FROM_VEHICLE(car, true)` also takes off the part in slot 0xF225A922, a boat's or pickup's load: don't.
- The inventory goes with the vehicle (component cleanup, fn 0x14098F230). Nothing was found that ties it to letting the vehicle go; not traced.
- `_ITEMDATABASE_IS_KEY_VALID` (`u32,i32->b`) says whether the game knows an item. It can't tell a known bag with another mod's contents.

### A bag, in game (2026-12-28, cargolab, larp-more-better 0.9.1; the reading calls above work from Luau)

A bag with $12,000 in marked bills, its bar about 60% full (485 of 814 pixels in a screenshot), on Jason or Lucia (inventory 0xC0000002), into a trunk and back:

| | Item | Slot | Quantity | Under |
|---|---|---|---|---|
| The bag, on you | 7B719277 | 2A0DE6F6 | 1 | ADD53A2D |
| The bag, in the trunk | 7B719277 | **4161789E** | 1 | the trunk's container (D9F82267 on that car, 6 spaces) in slot 23C538BE |
| The bills in it, either way | 0E75D177 | E2F17C38 | 12 | the bag |

- So a bag is an ordinary item with its loot as children, and putting it in the trunk moves both. Nothing else changed in either inventory.
- Both hashes are known to the game's item database. 12 for $12,000 is $1,000 each, and 12 at 60% would be 20 to a full bag: one sample, so neither is sure.
- The bag you carry is also an object (0xCC8B2EC5037E818D) with an inventory of its own, which was empty. Two objects at the trunk (0xA70F82B690CCE9C2, 0xB7EDFA4BA861EB50) came when it was opened and stayed after the bag was out.
- That Patriot (1992), just delivered by Sunshine, had **no inventory until the bag went in**: -1 before (others beside it had theirs at once, lab 8 too), then two fixed entries (7A2BBA25 in slot 5FF915FB, and the container).
- **Everything the game lets into a bag: 30 items**, those with slot E2F17C38 in its catalog (`catalog_sp.zmt`, 51,262 entries; names from Kerosene, MIT). The number is the most of one the catalog allows there.
  - Marked bills and cash (class CF6CFB06, 99): Marked Bills 0E75D177, 20B875FC, 38AA25DF, 4D394EFD, FAEF2A6A; Cash CD1039BD, Cash Stacks 661B9048, Cash Cassette 700874C8, Gold B6FB86ED (198).
  - Jewelry (AFE0B0D0): Jewelry 961EDE90 (2500) and C7E59BAC (198), Imitation 8F07F1C7 (2500), Precious F0C21B48 (2500), Necklace C79E8AFA (198).
  - Narcotics (F7F74450, 99): Acid 1447376B, Purple Drank 2344AD8C, Crystal 446B2FFD, Shrooms 849EFA14, Pills 8F9D8CFA, Cannabis Vape Oil B09043FB, Anabolics B86E6A13, Weed BEFB879F, Half Brick Cocaine C4068DE5,
    Skimmed Brick D298FD10, Cocaine E60D02F5, Ecstasy ED5FEE9F, Molly F7E34C21, one without a name E9B7B1C7.
  - Two without a name (7AE7E35F): 9E86B6B5, A7F4187B.
- *In game (user, 2026-12-28):* a save and load loses the cargo, proven. The game keeps a vehicle with loot in it around for longer than the last one you drove; how many isn't known.
- *Not looked at:* the item's extra data (`_INVENTORY_GET_ITEM_DATA_WITH_GUID`), what a unit of each is worth and how much room it takes, two bags, other kinds of bag.

### Putting a bag in a trunk (2026-12-28, from the code; tools/baglab 0.1.2 was the test, **works in game**; 0.2.0 goes through VISE)

One request adds the bag with its loot, x64 fastcall, build 1.0.2.1:

- **Request, 0x1E8 bytes**, made by fn 0x145A76220 and freed by 0x140BFE920 (as the ADD native's inner fn 0x143EAE9C0 does): +0x10 reason (9E01FDAB, the game's transfer), +0x18 i64 quantity, +0x20 new guid
  (0x1450E1440(p, 1)), +0x30 item, +0x48 loot {u32 capacity, u32 count, pointer}, +0x1C0 extra data. Parent 0x142ED9CF0 (the guid at item +0x20 as it lies there), slot 0x142EDA0D0, item 0x142EB9FB0, in that order,
  the item last: with no loot in it yet that one adds the item's default kit (0x141477250).
- **Loot, 0x58 bytes each**, room made by 0x1409EF630 (the game's memory, uninitialised): +0 item, +4 slot, +8 i64 quantity, +0x10 0, +0x18 extra data by 0x141477510(p, 0, 0), then **0x141477560(loot)**, which makes the item's
  own data at +0x30; +0x38 guid and +0x48 its own loot stay zero. As fn 0x1414773B0 fills it.
- Add: 0x141B111B0(inventory, &transaction, request, 0), which copies the request and queues it. The transaction equal to the u32 at 0x14AB3CD80: not taken. Find it with 0x140C38280(*(inventory + 0x10), &transaction):
  +0xEC state (6 failed), +0xC8 result; null once it's gone.
- Where: container = 0x1416A45B0(vehicle, &inventory id), its count of items at +0x10 (u16) and slot at +0x40; the inventory by id is 0x140B44D50(*0x14A922BD8, id). 0x1416A46C0 not null: the vehicle uses another inventory's
  container. A free slot for an item: 0x142EE3D80(container, &slot, item, inventory +0x178, inventory +0x180).
- No inventory yet: `_INVENTORY_CAN_VEHICLE_HAVE_INVENTORY` makes it (0x145DC38B0), so it isn't read-only.
- **Each space of a trunk is a slot of its own that takes one thing** (the containers' classes in `catalog_sp.zmt`, places -1 = any number): 2 spaces (class 57BD8300) are 334BDC73 and 4161789E; 6 (5DB00EED) add 487186BE, 56FC23D3,
  69D54985 and 7A26EA28; both have 1D2757A5 for any number, which bags don't fit. A bag (class 5E6761A0) fits all of the spaces. 0x142EE3D80 gives the first that's free.
- First try in game (2026-12-28): refused by the lab itself, nothing added. It wanted 4161789E from 0x142EE3D80, but in an empty trunk that gives another. A car the game registered was refused as its trunk is its owner's (0x1416A46C0).
- **Second try: it works** (Sunshine's Gold Rush Tempesta, 2 spaces, its inventory just made): done (state 5, result 0) one tick later and out of the queue after three. In the trunk it reads the same as a real one, the player's inventory
  didn't change, and the user could take it out and put it back ("feels like a real bag"). So a bag needs no object of ours. Its value on the bag screen: with the next one.
- **The bag screen of one we made** (5 marked bills 0E75D177, 3 cocaine E60D02F5, 100 jewelry 961EDE90): marked bills $5,000, narcotics $4,800, jewelry $10,000, capacity full. So $1,000, $1,600 and $100 each: the game works the value out from
  item and quantity, and we save neither value nor how full it is. (The user has seen the same quantity be worth different money: other kinds of the same loot, probably.) The game takes more than fits: nothing stops us overfilling a bag.
  You can carry two bags. Sold to a buyer who pays little for $13,400, as expected (user): made loot sells like any other.
- Every native holds the lock 0x14AAD44E0 (in 0x140004B40, out 0x144D9DAB0; the same thread may take it again). In game with larp-more-better 0.9.1 the first starts
  with a 5-byte jump (its "waiting hooks"), so a check of its bytes has to allow that.
- **Through VISE instead (tools/baglab 0.2.0, **works in game** 2026-12-28, larp-more-better 0.9.1):** two bags with three kinds of loot each, in the two spaces of one trunk, each item there 3 or 4 ticks after it was asked for. a plugin can call the game's own `INVENTORY::_INVENTORY_ADD_ITEM_BY_GUID` (`i32,u64->i32`, 0x143EAE9C0) with the host's `invoke_native`: no addresses of ours, the native takes
  the lock itself. Its second value is the address of a 0x50-byte object (the wrapper 0x143E89270 hands it on; the rest of it zero): +0 pointer to a type block whose +0x10 is D21B3990DF027728, +8 reason, +0x24 item, +0x28 i32 quantity, +0x2C parent guid (as natives give it),
  +0x3C slot. It refuses a list of reasons (0x142EB5F20, 0 among them); 9E01FDAB isn't on it. One item a call: the bag, then each kind of loot under the bag's guid once it's there. It can't choose the guid, so a second bag in the same slot would only raise the first one's quantity: give each its own space. The
  bag's default kit, if it has one, would come with it. Not from Luau alone: a script can't get the address of its own buffer.

## A carried bag over a load (user, 2026-12-28)

Bags on the player when the game is saved aren't on the player after the load: the game puts them in the trunk of the character's own registered car (Lucia's
Jugular had them, seen with bags we had made, two carried). So a bag that seems gone after a load is there, and nothing in a Sunshine vehicle's trunk needs to answer for it.
It also shows that the game saves bags made through `_INVENTORY_ADD_ITEM_BY_GUID` as its own.

## A wreck that won't delete, and the game's loot icon (2026-12-28)

Loot isn't why: an empty wreck (a Comet, same day) stayed after the first delete too, and went by the plugin's.

A wreck of ours with two bags in it stayed after `DELETE_VEHICLE` (a script-made car, marked as a mission entity first): still there 1.5 s later, bags and all. `SET_ENTITY_AS_NO_LONGER_NEEDED` and then `rgvi.delete` took it at once ("nobody held it"), as with the old car in Rafi's swap,
which had bags too. **That delete leaves the game's marker behind:** after a swap at Rafi's the game's marker for
a car with loot (a car in a turquoise ring, the distance below it) stayed in the air 40 m up, where the old car had been lifted and deleted; no vehicle within 150 m was there (user, 2026-12-28). A wreck's inventory still lists its bags; the player can't get at them (user: lost in a car of the game's).
A repair and respray at a Pay 'n' Spray keeps the bags in the car.

## Emptying a trunk, and the marker that stays (Ghidra, 2026-12-28; none of it tried in game but the scan)

- `_INVENTORY_TRANSFER_ITEM` `i32,i32,buf,u64,buf,i32,buf->b` (from, to, the item's guid, quantity, parent guid, slot, 16 bytes out; handler 0x143E8B650 -> 0x143EA55F0 -> 0x142EDF3B0): moves an item
  with what's in it from one inventory to another, plain buffers, so callable from Luau. True only says it was queued. Out: from, to, and two transaction numbers.
- `_REMOVE_INVENTORY_ITEM_BY_GUID` (`i32,buf->i32`, 0x144A8BFA0) and `_REMOVE_INVENTORY_ITEMS_BY_GUID` (0x144A8C000) don't delete: they change the item's +0x58 (likely "equipped"). The real removal is an inner function,
  0x14114A4C0. `_INVENTORY_SPEND_ITEM`, `_SELL_ITEM` and `_CONSUME_ITEM_REQUEST` want an object with a type, as adding does.
- Markers: an id is `index << 8 | generation` (0 to 127); `DOES_BLIP_EXIST` and `GET_BLIP_COORDS` (`i32->v3`) take any id, so they can be gone through from Luau. `REMOVE_BLIP` takes only the running script's own, `_CLEAR_BLIP` only drops
  the sprite, `_GET_RADAR_BLIPS_BY_CATEGORY` fills arrays a script can't give it. `GET_BLIP_FROM_ENTITY`'s second argument is a slot's key, not a style: 0 always finds nothing.
- *Scan in game:* 26 markers in all, highest index 1307; near the floating one only three, all on the ground. The marker was still up (user), so it isn't in this list.
- Who makes the marker of a car with loot wasn't found.
- *In game (user, 2026-12-28):* the icon goes on a car when the player puts a bag in it. One whose bags were added by us has none until a bag is taken out and put back. The icon left in the air didn't move or go when another car was driven,
  and was gone after a save and load.
