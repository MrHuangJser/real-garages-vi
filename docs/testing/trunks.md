# Testing: Trunks and Loadout

How to run these, and what to do when one fails: [TESTING.md](../TESTING.md). Numbers never change; a new step gets the next one overall.

16. **Trunk Loadout** (0.12.0). At the back of a Sunshine car: the gear crate and Loadout, and swapping a gun and clothes
    works with the animation. On a motorcycle: guns and clothes, no crate. `vise.log` says rgvi-loadout is in.
19. **Trunks for vehicles without one** (0.14.0). `vise.log` says 15 models got 10 spaces. At the back of a Stockade and
    a Mule: crate, Loadout and 10 spaces. A Patriot: the same with 6. A Boxville: Loadout. Contents are gone after a
    load: expected.
114. **The full Loadout on a motorcycle.** Behind a Sunshine motorcycle, Loadout: the wheel has clothes as at a car. Change an outfit and a gun: both are on you after, nobody gets stuck, and you can do it again. The same on a second motorcycle, and after a save and load.
     A car's Loadout is as before. A street motorcycle has no Loadout, and getting on and off motorcycles, helmets, Rafi's and the game's own mod shop are as always.
