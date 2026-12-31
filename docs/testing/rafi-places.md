# Testing: Rafi's Garage: the visit, menu, camera, light

How to run these, and what to do when one fails: [TESTING.md](../TESTING.md). Numbers never change; a new step gets the next one overall.

14. **Rafi's Garage** (0.10.0). Drive a registered car up to Euroform's back door: the roller door opens and takes you in
    (or stop outside and press D-pad right). Preview parts, buy one, back out of another: only the bought one stays, and
    the price came off. A wheel kit previewed and backed out leaves nothing behind. Back to Factory Look refunds the book.
    In an unregistered car you can look but not keep. Leave: you can drive off normally.
20. **Long vehicles at Rafi's** (0.14.0). A Taco Van (9.0 m) goes up to the roof, sits clear of everything there, and
    comes back lined up along the alley, clear of the walls, without the door taking it in again. A car or a Mule still
    comes back facing out of the door.
25. **Notices at Rafi's** (0.15.0). The line under the list shows in full, over several lines, also for a car that isn't
    registered. In a registered car, Presets warns that a preset takes armor off.
34. **Rafi's menu drawn by the game.** With frame generation around, no ViceHook plugin (Kerosene out), no `frame_gen_compat` in
    vise.ini: `vise.log` says "Frame generation safe mode", and Rafi's door opens, the screen goes black for the trip and the
    menu shows in the game's font with button icons. Every row, the long notices (Presets) and the hints at the bottom right are whole, no
    flicker. Pause, press A and the d-pad there, come back: the menu is still there, on
    the same row, nothing picked or bought. With Kerosene in: the same menu, once, not twice.
    With VISE's `ui_kit_draw.luau` taken out: a notice at the door, it stays shut, and you keep control.
35. **Revving at Rafi's.** Performance, Engine: the bonnet opens, the camera goes to the engine, the hint says Rev, and the right trigger
    revs, more the further it's pressed. The car doesn't move and you can't get out. Back: the bonnet shuts, the camera goes back and the
    triggers zoom again. Same on a car with its engine in the back (the boot opens), and on a motorcycle (nothing opens). Pause while revving,
    and leave Rafi's: the engine idles, the car drives as usual, the bonnet is shut.
36. **Rafi's camera and exit.** Bumpers, skirts, spoiler, hood, roof, rims (front and rear), brakes, exhaust, headlights, glass, seats, plates: the
    camera glides to each and nothing hides it; back goes to the three-quarter view. Try a car, a van, a motorcycle and a long truck. Hold B
    on the first page and inside a part: a line fills under the hint, then you're out, with nothing kept that wasn't bought. A tap doesn't leave.
37. **Night for lights, lamps before daylight.** Come at 7:00 and at 3:00: the car is well lit but on Lights, no glare, on wheel and engine pages too. Rafi's, Lights: it turns to night and the headlights come on, and stays so from one light part to the next; Turn Signal
    Tint blinks. A roof light bar lights up, previewed or fitted, is as it was on leaving, and the game's vehicle menu still switches it. Back on the first page it's noon and the lights are as they were. Leave from inside Lights with B held: the real time and
    your own lights are back. After midnight with free runs used up, a visit doesn't bring the runs back.
    No "gains lost" from the fitness app, in the shop or after leaving, visiting in the afternoon, in the morning and at night.
44. **After Rafi's** (0.20). Hold d-pad left while driving: the stats panel is there before a visit and still after one, with no load between.
    On foot after the visit: you can walk, and you can be hurt. While the shop is open, B still doesn't open the door.
52. **To Rafi's with boats registered** (0.20). With boats on the piers, drive into Rafi's back door and out again, five times: no black screen that stays, and no "vehicle search failed" in the log.
    Then go to the pier: every boat there once.
64. **Exhaust and cargo.** On Exhaust and on Exhaust Flames the right trigger revs, with the camera on the exhaust. On Cargo the trunk opens, and shuts when you back out or leave.
83. **Back to Factory Look waits.** A worn, registered pickup: buy a load, then Restore Everything and at once Back to Factory Look: he asks to finish first.
    Once the jobs are done, again: the money comes back once, nothing more is charged, the bed is empty and the car is in its factory look.
84. **Wear, one pick at a time.** Whole Car, Worn Out: he counts, 1 of 7 and on, and says so when all of it is done. Restore Everything, and at once Whole Car, Worn Out: he finishes first, and the car is all like new.
90. **Nothing cut off beside the chart.** Take an unregistered car with a long name to Rafi's: "Not registered: look all you like, Sunshine cars keep parts." is there to the last letter. LT and RT in the hints, bottom right, are light bars with dark letters and the round buttons' dark edge.
    Then Interior Colorway, or another long page with long names: the line under the list is whole. `vise.log` never says "the menu drew" more than 390.
132. **The radio through a teleport.** Pick a station in the car. Drive in at Rafi's back door and out again, then teleport far with the mod menu, a few times: the same station every time. Turn the radio off and do it all again: it stays off. At Rafi's after 12:05, with a song on: the same song plays on as the shop opens, on Lights and off it, and after you leave.
    Buy a preset that comes on a fresh car (a police build): your station, not the car's own. Afterwards the radio wheel still changes station and turns it off. `vise.log` has a "radio: was ... put back" line each time the game had changed it, and never "radio failed". Note whether the short hiccup is still there.
134. **Sections in Wheels & Tires.** A car at Rafi's, Wheels & Tires: Rims, Tires, Size & Stance and Brakes, each with its number of pages. In Rims, open Rims: the menus of the game's shops, then ours (Truck, Industrial, Retro...), and All, A to Z last. It opens on the menu of the rims that are on, which says their name.
    Pick a menu: its first rim shows if yours isn't in it. B goes back one step at a time, and your own rims come back on. Buy one: the price is the same as in All, A to Z. Rims (Rear) has the same menus. A motorcycle has Motorcycle and Bicycle.
135. **Wheels & Tires, second round.** Each as it's named, on one car:
    - Extras, at the bottom: Missing Wheels. It opens on Stock; the line warns. Look at one, back out: your wheels are back and nothing sparks. Look again and hold B to leave from the page: no sparks on the road. Buying asks a second time.
    - Tires: By Brand, By Style, All. Tires (Rear) the same, with real names. Tire Lettering opens on YOUR TIRES.
    - Camber, Ride Height (Front), Rim Offset, Track Width, Wheel Size, Wheel Width: a Stock row. Look at a part, then Stock: the wheels go back. Buy one, then Stock: also after leaving and coming back.
    - Spoke Stickers on Forgbilt Master Rims: does something show there? On plain rims nothing does.
    - Tire Grip is under Performance now. The Taller Tires pages are gone.
136. **Performance, second round.** A Comet S2 at Rafi's, Performance:
    - Wheel Kits and Full Kits are the first two rows, pink with a bar down the edge, and the line says what they replace.
    - Air Intakes and Induction: from Stage 1 up to the Upgrade; the engine bar never goes down as you go down the list (the turbos are a group of their own, before the superchargers).
    - Handling Setup: Road, Off-Road, All-Round, Loose, Standard. Wheel Kits: menus by what they're for. Full Kits: nine kinds with Standard, Advanced and Elite. **Compare a few with a mod shop's own full kits**: do name and look agree?
    - Look at two Full Kits in a row, then back out: the car is as it came in, paint, rims, seats and ratings. Buy one, leave, save and load: it's all still there.
    - Exhaust Sound 1: level 1 against level 3 on two or three very different cars, revving. Exhaust Pops: buy level 4, drive, let off the gas at high revs; then the same with level 1. Any difference?
    - A motorcycle: Full Kits has Classic, Off-Road and Racing, each also on other rims.
    - The line at the bottom is there on each page, and whole. Presets says what a preset is.
