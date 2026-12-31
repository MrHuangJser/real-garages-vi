# Testing: Vehicles left in the world

How to run these, and what to do when one fails: [TESTING.md](../TESTING.md). Numbers never change; a new step gets the next one overall.

4. **Take it out and leave it.** Drive it somewhere, get out, leave in another car. The app says "Left ... from
   you". Go far enough for the game to clear it; come back to the lot later: it's back on its space.
26. **Vehicles stay where you leave them** (0.15.0). Have a van delivered, put something in its trunk and leave it. Take a
    car, drive over a mile away: the van's marker stays, orange with its kind and name (your last car has the game's own marker
    too). Have the van delivered: `vise.log` says
    "the same car, moved", and the trunk still has it. Leave both, have a third delivered: the view tilts up, the one used
    longest ago is off the map and on its space, and the other hasn't moved. Drive a third off a lot instead: no look at the
    sky, the oldest goes once you're away from it. Leave a motorcycle, a boat, a helicopter and a
    plane out besides two cars: all six stay, one of each, also the ones you used last of their kind. A second boat sends the first home once you've been in the second. Save, load:
    both markers are back, and each vehicle is there about 20 s after you reach it. Never two of one.
28. **The game's copy** (0.15.0). Use a boat, leave it, go a mile off, come back and stay two minutes: one boat, whole,
    all along. The same with a car that has a bag in its trunk (still there) and with a plane. A street car you leave still
    behaves as in the plain game. The log says "clearing it" if a copy came. A minute later your boat can be damaged again.
39. **Nothing moved stays frozen.** Have a car delivered: it stands on its wheels, not in the air, and rolls when another car
    bumps it, before you've been in it. The same for one sent home when one more goes out. A boat delivered to a marina floats
    and stays where it is.
45. **Sending one home** (0.20). Deliver a car with another out: the app says which one goes back to its space. Far away or gone, nothing else happens; close by, it
    goes behind the look at the sky. The app stays open and the phone stays up throughout, also for a repair near you. A Duster registers for its size (about $21,000), no gunship text. The
    delivery sheet says which one pays: cash or BuckMe.
107. **Saved in it.** Sit in a helicopter of yours, save, close the game and start it again: if the game doesn't give it back to you, Sunshine says within half a minute that it's back on its space, and it's there. The same with a car.
108. **Helicopters from afar.** Walk or drive up to a helipad with yours on it: it's there from about 390 ft, not only at 150. Leave until it's put away and come back, twice: still one, never two.
