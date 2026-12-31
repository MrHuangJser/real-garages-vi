# Trunks

The Loadout in every Sunshine vehicle, and the loot that stays in it.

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

## What's in the trunks (2026-12-28)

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
