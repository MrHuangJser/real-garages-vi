# Testing: Delivery, GPS, damage and repairs

How to run these, and what to do when one fails: [TESTING.md](../TESTING.md). Numbers never change; a new step gets the next one overall.

5. **Damage.** Bang a car up, park it, leave and come back: it isn't on fire and you can get in. Its page shows the
   condition.
6. **Deliver.** From far away, Deliver to me: the price is $20 + $30 a mile plus repairs, the car arrives at a curb
   facing with traffic, fixed, with a map marker. With Rafi: a free run, and the count goes down.
7. **Call off.** Ask for a delivery somewhere it can't come (or with the cops on you): you get refunded, and
   Spending shows the refund.
12. **Getting around** (0.8.0). On a vehicle's page, Deliver to me is first: it's there in about 4 s. From a dirt
    track off the road network, it still comes (the log says "brought beside a track"). Set GPS on a parked car routes
    to its space; on a boat at Peacock Bay, to the pier gate, where a notice says the slips are at the far end. A lot
    for sale opens its own page with Buy and Set GPS. In-game notices fit on one line.
24. **Repair, replace, deliver** (0.15.0). Beside an undamaged car: no button. Damage it: Repair, with a price; the
    phone stays up, the view tilts up at the sky and back, and the car is whole. Sitting in it works too, moving doesn't.
    Blow it up: Wrecked, and Replace: same shot, and a new one stands there with its paint, parts and armor, the wreck gone,
    one car and not two. Leave a damaged or wrecked one over 500 ft away: Deliver to me, and it comes repaired.
27. **Rebuild an aircraft** (0.15.0). Blow up a plane or helicopter that's out, go over 500 ft away: its page says Wrecked
    and Rebuild. Press it: Parked, and one whole aircraft on its space with its paint and parts, no wreck left behind.
51. **A bought part that came off** (0.20). On a Sunshine car with a bumper or spoiler from Rafi's, take another part off at Rafi's (a light bar, say), then knock the bumper off. Repair near you: bumper
    back, light bar not, paint and wheels as before, still the same car with its things in the trunk. The same with Deliver to me, and Repair Vehicle at Rafi's. The log says "body parts fitted again".
58. **A delivery with the game paused** (0.20). With many vehicles and messages, ask for a delivery with Sunshine open, pause at once, wait a minute, go back: the car comes, the app is up to date, and
    lots and vehicles still work. The same without a pause, going in and out of pages quickly. `vise.log` never says "execution budget exceeded".
59. **Loading next to your vehicles** (0.20). Save at a lot with several vehicles, then load that save five times: no freeze, every vehicle there once, and `vise.log` never says "vehicle search failed" or
    "trampoline faulted". Then a delivery, a boat at its pier, an aircraft on its pad, and a street car parked on a free space of yours (it goes once you look away).
85. **A paid delivery and a load.** Without a free run left (or without the driver). Note your cash, order a delivery and save at once, within 4 s; load that save: "Order lost. Money back.", your cash is what it was, Spending shows the payment and the refund.
    Order again: it comes, once, and nothing is paid back. Save, load: still nothing.
115. **Delivered where the game would leave it.** Request a car in a big parking lot, on a runway, in a street downtown, on a highway's shoulder, on a dirt road, in a parking garage and while driving fast. It stands in a parking space or at the side,
    level, touching nothing, the right way round, and you can walk to it. Order one from Scooter Bros at the same places: ours is about as good. The log says "left on a spot of kind", or "looking for a curb" where the game's search found nothing.
