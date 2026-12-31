# Testing: Loading, saves, more than one playthrough

How to run these, and what to do when one fails: [TESTING.md](../TESTING.md). Numbers never change; a new step gets the next one overall.

1. **Load.** The log says the version loaded and the records loaded (LLC, lots, vehicles). Lot markers show on
   the pause map.
10. **Saves.** Save, register one more car, then load the save: the car you registered after it is gone from the app
    and the money is back. Marv's messages also match the save.
22. **Rafi's book per playthrough** (0.15.0). Buy a part, then load a save from another playthrough: its cars don't show
    that spending at Back to Factory Look. Go back: it's still there.
42. **A fresh-car build after a load** (0.20). A Valiant Tempesta (or Alpha Bison) made at Rafi's: save, load, have it delivered. Whole, with its
    body and police parts. The same on its space: go 200 yards off and come back, one car each time.
46. **After a load** (0.20). Save beside a car you left out, more than 5 m from it, and load: it's there within a few seconds of the
    loading screen going, once, not twice. The same with a parked car and with a boat out, several loads each: no freeze.
50. **A new game** (0.20). Load a save with lots or vehicles, wait 15 s, start a new game: once you're in it the log says "a new game", and the app has nothing from before. No text
    from Marv until the opening mission is over and you're free to roam. Load the older save: everything is there. Die, switch character, replay a mission: nothing is cleared.
54. **Two playthroughs** (0.20). Play one with many cars and change a lot at Rafi's, then load the other and have its cars delivered: each wears what it had. `vise.log` says "parts took" for each,
    never "its saved look is gone from the store". If it does say that: the car has its preset, no tracker, and Back to Factory Look pays its parts back.
55. **An older save comes over** (0.20). Load a save from 0.17.2 or a beta before this one: `vise.log` says "records from an older version brought over", then "records loaded: ..." with no "look(s) lost". Every vehicle,
    lot, message and payment is there, and delivered cars come with their paint and parts. Save, load it again: no "brought over" line this time, and all the same. Load another playthrough: its own lots and cars.
    Then, game closed, move `scripts\.data\real_garages.json` away and load the new save: cars still come whole. (Put the file back.)
56. **Rafi's book in the save** (0.20). At Rafi's, on a car with parts bought before the update: the log says "book: N car(s) brought over into the save", and Back to Factory Look offers what was spent. Buy a part,
    save, buy another, load that save: only the first is on the car and in the refund, and the money matches. Take a car off the books and register it again: nothing to pay back. No "book not saved" line in `vise.log`.
