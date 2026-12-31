# Rafi: where he works, and his menu

The visit, the menu, the camera, the light, Wild Hog Point. What he sells: [rafi-parts.md](rafi-parts.md).

## The visit

**Why:** the game's shops refuse some models inside their own script, and no way in was found
(research/mod-shop-door.md). So Sunshine has its own shop, at Euroform Automotive's back door, for any car.

- **The visit:** stop at the door, D-pad right (G), or since 0.13.0 drive up to the roller door, which opens for you. The
  car goes to a car park roof nearby (the game's own shop script grabs a car inside its interior); one over 10 m, a boat or
  an aircraft is worked on where it stands. It comes back facing out of the door; one of 7.2 m or more (Police Riot,
  Stockade, ambulances and up) is lined up along the alley instead, as it couldn't turn there (user, 2026-12-22).

## The menu, the camera and the light

- **Rafi's menu is drawn by the game** (2026-12-23), as script sprites through VISE's `ui_kit_draw`, in the game's font and button icons.
  VISE's overlay is off when VISE protects frame generation. The
  overlay is the fallback for a VISE without the kit; with neither, Rafi keeps his door shut and says so. The game draws 400
  script sprites a frame and each letter is one: 8 rows, and nothing but black during a trip. It looks like the game's mod shops
  (sizes from screenshots, `LOOK` in the script): dark left side, grey parent over a white title, the fading white highlight, the bank
  balance with its badge, button hints. The player is held by the game's own script state request, revoked on leaving. Not copied (user): their tabs, tiles and sub-variants on the d-pad; ours stays plain lists.
- **Wheels & Tires is in sections** (user, 2026-12-30, to try before the other groups; `_shop_sections`): Rims, Tires, Size & Stance, Brakes, told by words in the page's name, with the main page of each on top. A page no word knows goes under Extras. A vehicle with 8 pages or fewer keeps one list.
- **Rims are split by the game's own menus** (user, same day), and the rims no shop sells are in menus of ours (Industrial, Truck, Retro, Universal...), after the game's; All, A to Z is last. Rear rims go with their twin. Which rim is where: `_rimkinds`, from `tools/gen_rimkinds.py`; how it's known: research/mod-parts.md, "Rims by menu".
  A rim costs the same in its menu as in the whole list.
- **Tires and Tires (Rear): By Brand or By Style first; Tire Lettering by brand, open on the make of the tires that are on** (user, same day). Told from the English names, the unlabelled under Extras. The make comes from the sidewall, which is what's seen, else from the tire.
- **What goes over another page says so, on the list and on the page** (user, same day): "Overrides" where the files replace the number for all wheels (Rim Size, Rim Offset), "Adds to" where they go on top (Wheel Size, Wheel Width, Track Width, Camber, Wheel Spacing).
- **Missing Wheels is last of all, warns, and asks twice** (user: most people go through the pages one by one). It opens on Stock. A look at it damages the car (sparks), so as with the presets it opens only on a sound car and ends with a free repair, once the wheels are back.
- **The bank balance at Rafi's has BuckMe's own icon** (2026-12-23), drawn from the player's game files, not a copy or a look-alike of ours.
  It goes away for 6 s when money moves: the game shows its own display in that corner then (0.20, user).
  The digits are in the game's bold menu font: its own money font is out of a script's reach (docs/research/controls.md).
- **Rafi's camera goes to the part you're browsing** (2026-12-23): a side of the car per kind of part (`lib/real_garages_views`, by words in the
  slot's name), placed by the model's own box and wheel bones, so it fits any vehicle. Backing out of a part goes back to the three-quarter
  view. Paint, liveries and anything unknown leave the camera alone. The right stick takes over at any time.
- **The radio stays as it was** (2026-12-30, user; `_shop_radio`, not tried in game): station and on or off are read while you drive, and after any move in one go (his back door, any mod's teleport, a fresh car from him) only what differs is put back, twice at most.
  It runs in Rafi's script because the trip and the swap are there. What the game does and the calls: research/radio.md.
- **Inside the car for what's inside it** (2026-12-25, user; `Camera.Inside`): interior, steering wheel, shifter, radio, door props, seats, speakers and roll cage are seen from the driver's eyes (the seats from between them, looking back, below the mirror).
  Everybody in the car is hidden meanwhile, the right stick looks around and the triggers zoom with the lens. It's a cut, not a glide through the door. The place comes from the driver's head, so it fits any vehicle; motorcycles and a car without a driver keep the view
  from outside. Who was hidden is noted in the store before it's done: a script that goes down shows them again on the next load. Someone another mod already hid is left alone.
- **It's night while you browse Lights at Rafi's** (2026-12-23), with the headlights and roof lights on, and the hazards on Turn Signal Tint, so tints and
  colours show; the rest of the shop stays at noon. **The clock is never set later than the real time**: the game's fitness app took the jump from noon
  to 23:00 for hours gone by ("gains lost"). So night is 01:00, and a visit before noon keeps its own light,
  with lamps round the car before 8:00 (drawn by the game, off on Lights). Your song plays on: the radio is held at each jump of the clock (2026-12-30, research/radio.md). The clock is stopped the whole visit and the real time comes back on leaving (or on the
  next load, if the script went down). The driver's free runs don't count days while Rafi has the car.
- **B held for 0.9 s leaves Rafi's from any page** (2026-12-23), as in the game's shops; a tap is one page back, and nothing on the first page.
- **You can rev at Rafi's on the engine's pages** (2026-12-23), as in the game's mod shops: the bonnet opens, the camera goes to the
  engine and the right trigger revs. Elsewhere the triggers zoom. The player stays held by the game's own request, which also cuts the
  throttle, so the script passes the trigger on to the car itself (docs/research/controls.md). Exhaust and Exhaust Flames rev too, with the camera on the
  part and the hood shut, and the Cargo page opens the trunk (user, 2026-12-25).
- **What's bought is always in the save** (2026-12-25): Sunshine keeps a list per car of parts only looked at, across visits, and leaves them out of its look. As Rafi closes, everything that became the car's own in the visit comes off that list (`Core.visit_parts`).
  A part that did come off is taken from that list 5 seconds after Rafi's, so buying it elsewhere later counts (2026-12-26, code review).
- **What's only looked at comes off again, on every page** (2026-12-25). A part can fit others: a tire its grip, tread and sidewall. The game applies parts late, so
  the car is compared with the parts it had, and only what differs is put right.
  **One change at a time**: off, wait until it's off, on, wait until it's on, and only then the next preview. Two in one go lock a paint slot for good (docs/research/mod-parts.md, "Locked slots").
  It tries 4 times, then vise.log says "not all undone" and which slots are locked. What's bought before it was shown waits for the same. After a purchase nothing new is shown for a second, until what was bought is on and noted as the car's own. The chart's own numbers are taken only from a car with exactly its own parts.

## Rafi's Dock, Rafi's Airstrip and Rafi's Workshop (0.23.0)

- **20% less at Rafi's Workshop than in town** (user, 2026-12-28: it's his home): `rate` on its spot in `Data.workshop.spots`, multiplied into the visit's `times`, so parts, paint, presets, armor, repairs, plates and Remove Tracker, on top of `price_multiplier`. Marv's registration fee isn't his to cut. The Dock and the Airstrip are at the normal price: there's nowhere else for boats and aircraft. The receipt holds what was paid, so the factory look never pays back more. The menu's first page says 20% OFF.
- **Rafi's Workshop** (land vehicles): you park on the bare ground beside a military shelter, its rolled-up side to the car, tools inside, work lights round it (`Data.workshop.shed`, tried out with the user 2026-12-27). No concrete base: no piece is big enough, and the ground slopes.
  The parked vehicle stands on no piece of ours, so nothing drops when they're switched off. Set back from the pavement for wings. The pieces are drawn from 500 m, can't break (`SET_DISABLE_BREAKING`) and aren't made on a vehicle left there. A piece is turned before it's frozen, or a lamp's beam stays the way it was made.
- **Three more places, at Wild Hog Point** (user, 2026-12-27), for boats, for aircraft and for everything on land; Rafi's Garage stays. Each has its own name and map marker (user: one name for all was confusing); his house and he himself come later. The same shop: `Data.workshop.spots` says where you stop, and within 400 m of one `real_garages.garage` answers
  with that one instead of the garage (no door, no roof: a vehicle is worked on where it is). Nothing about it is in the save. Three spots, all marked by the user: beside the platform, by the airstrip for planes and helicopters only, and beside the shelter for land vehicles (`takes`): cars have the workshop. A dirt track runs through the airstrip's: no new traffic within 200 m of you there (`SET_RANDOM_VEHICLE_DENSITY_MULTIPLIER_THIS_FRAME`; `_INSERT_POP_MULTIPLIER_SPHERE` does nothing in this build).
- **On the water** the boat is held with the anchor calls the game's docks use (`G.moor`), since the handbrake doesn't hold one. A model with a build on another kit has no Presets and no Back to Factory Look there: those can need a fresh car, and that's set on the ground, which is the seabed. Other presets are fine on a boat (in game, 2026-12-27).
- **The platform** is made of the game's own pieces (`Data.workshop.platform`), frozen, within 900 m of you, drawn from 1,500 m (`SET_ENTITY_LOD_DIST`: by itself the game shows them only from close by), and taken away past 1,100 m, on another save and as the script stops. The deck comes first; never on top of you; a piece that's destroyed is back after you've been away.
  It's for show and to stand on: the app's Settings turn it and the workshop's pieces off for every save (`vise.storage`, `workshop_platform_off`), and Rafi works there all the same.
- **Planes and helicopters:** at the Airstrip only (the Dock takes none, 2026-12-28: a hovering one's engine would stop, and a fresh one be set on the seabed), once they've landed, and the engine is off while the shop is open (user, 2026-12-27); it starts again as you leave if it was running.
- **Guns** (user, 2026-12-27: a plain Buzzard was armed for the price of a preset, and the price only showed them once a preset was on): which presets have guns is known beforehand (`Data.armed.builds`, from the game's files: 15 of the Buzzard's 23, 7 of the Valkyrie's 10, one Sea Sparrow), so the full price is on the list: the preset's own plus the difference between the two registration fees (`Prices.build_price`).
  Once: never for one that came in armed or whose receipt holds that much. They always go on a fresh one (`Swap.needs_new_car`; the row says NEW, ARMED), as does any change of build, or the factory look, on one that has guns: taken off, guns stay on an aircraft to see ([mod-parts.md](../research/mod-parts.md)). So they can't be tried on first. The slots guns sit in aren't sold as loose parts on an aircraft.
  The same for a searchlight, to be safe (2026-12-28; `Data.armed.lit`, 18 presets of six aircraft): a fresh one, at the preset's own price, and no page of its own.
  It goes in Rafi's book, so Back to Factory Look pays it back. One whose papers already cost as much at Sunshine as an armed one's registration never pays it (`Facts.arm_fee`, 2026-12-28): registered armed and stripped since, or a passenger Valkyrie from when every one was $1,000,000.
- **A searchlight isn't a weapon** (2026-12-27): the game says an aircraft with one is armed; `Core.has_guns` looks at the slots.
- **Rafi's lines** (user, 2026-12-27; `lib/real_garages_shop_lines`): a toast as the shop opens (not at the prompt, which comes up again as you leave), by place and time of day, at most one every three minutes at each place. He works at Euroform Automotive by day (8 to 18) and his supervisor mustn't know (never Marv: it isn't his place); out here in those hours he took the day off.
- **A boat you get out of at the spot is anchored**, and let go as you get in. The game's own Dock prompt comes from the map's data, so posts and cleats we put down can't bring it ([boat-docking.md](../research/boat-docking.md)).
