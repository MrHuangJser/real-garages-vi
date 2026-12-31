# Testing: Money and settings

How to run these, and what to do when one fails: [TESTING.md](../TESTING.md). Numbers never change; a new step gets the next one overall.

23. **Settings file** (0.15.0). Delete `plugins\real-garages-vi.ini` and start the game: it's back, both settings no, and
    prices are normal. With `everything_free=yes`: lots, Deliver to me, and everything at Rafi's say Free, and the bank
    balance doesn't move. Back to no: the prices are back. Something bought before still refunds what it cost; something had
    for free refunds nothing.
29. **The bank** (0.15.1). Pay for something in the app, then use an ATM and buy something charged to BuckMe: both work. Buy
    three parts at Rafi's quickly one after another: each is charged once. Factory look: the money comes back once. Register
    a car with a tracker there: one charge for both, the tracker gone. Call off a paid delivery: refunded.
47. **Paying at Rafi's** (0.20). Buy a part, then Back to Factory Look: our balance top right goes away while the game shows its own, and is back
    after it, with the new amount.
48. **Cash or BuckMe** (0.20). With cash in your pocket: a delivery under $1,000 comes out of it, and the sheet says Cash with what's left. With too little cash: BuckMe pays.
    At Rafi's, a part under $1,000 takes cash and one from $1,000 BuckMe; Back to Factory Look gives each back where it came from. Something you can't afford isn't sold.
98. **Prices times a number.** `price_multiplier=0.5` in `plugins\real-garages-vi.ini`, restart: lots, the LLC, a registration, Deliver to me, Rafi's parts, presets, repairs and armor all cost half, in the app, on the row and off the bank alike; a price of $1,125 is $563. Buy a part, set it to 2,
    restart, Back to Factory Look: it pays back what was paid. `50%` counts as normal, and `vise.log` says so. A file without the line: normal prices.
