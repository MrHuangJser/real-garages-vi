# Real Garages VI

Expanded garages for GTA VI, run in game by **Sunshine Storage & Registry**.

> **Official downloads:** [PortWatch](https://portwatch-vi.xyz/mods/#real-garages-vi) and this project's own
> [GitHub releases](https://github.com/korpsicle/real-garages-vi/releases), which PortWatch follows. Those are the only two this project maintains.
> Copies on any other site weren't put there by us: they may be out of date or changed, and we can't vouch for them.

![Real Garages VI: lots, marinas, an airfield and Rafi's Garage](docs/images/hero-features.jpg)

Form a company with a lawyer, buy property from a phone app, register your cars, boats and aircraft there, and they
stay parked for real: walk up and drive one away, or have it brought to you, fixed up, by Rafi. He also modifies them: cars in town, and
cars, boats, planes and helicopters at Wild Hog Point.

- **Start for free:** a parking space in Key Lento and one free registration, before you've formed a company or have BuckMe.
- **Marv Tolliver**, attorney at law, sets up your LLC and keeps you posted. He texts you about
  what you register, in the Sunshine app and, with VISE 0.9.8 or later, in the phone's own Messages. Nothing goes in your save's messages.
  Too chatty? The app's Settings turn him down, or off.
- **Registration fees match the game's own**, per model. Work vehicles the state won't register go through
  off the books, at three times the price.
- **Your vehicles stay as you left them:** paint, parts and body damage, on their space, through saves and reloads.
- **Repair on the spot:** near a damaged vehicle of yours, Repair fixes it where it stands, and a wrecked one is replaced,
  paint, parts and all. A wrecked plane or helicopter can be rebuilt on its space from anywhere.
- **Leave them anywhere:** your last two cars, and your last motorcycle, boat, helicopter and plane all stay where you left them,
  each marked on the map: stash a van, take a car to the job, have a helicopter waiting. Take out one more of a kind and the
  one you haven't used the longest goes back to its space.
- **Delivery to a parking space or road near you** (or open water, for a boat), repaired on the way: $20 plus $30 a mile, plus
  repairs. Or hire Rafi, driver and mechanic, for five free runs a day.
- **An app made for big collections:** pictures of your lots and vehicles, and everything sorted by lot, name, type or newest.
- **Move a vehicle to another space or lot** from its page in the app: free on the same lot, else the price of a delivery or one of Rafi's free runs.
- **Spending:** what you've spent on fees, deliveries and repairs, in total and per car.
- **In English, French and Spanish:** the app, Marv and Rafi speak the game's language, or the one you pick in the app's Settings.

![Lots](docs/images/header-lots.jpg)

**Ten lots** to buy, from a one-space yard behind a Pay 'n' Spray in Key Lento to the 22-bay paddock at Gellhorn
Raceway and a truck yard for buses and semis, marked on the pause map. Register a car at one of your lots and it gets a space
of its own; it's there whenever you come back. Spaces have sizes: trucks and ambulances need a large one (Gellhorn Raceway, Kalaga
Backwoods Camp or Dino Golf), and buses, semis and anything bigger go to Caladium Farm.

**Your loadout in every trunk:** each Sunshine car's trunk has the game's own gear crate and Loadout, as a car
registered the game's way does: swap guns and clothes there, with the lean-in-and-grab. **Motorcycles** have
the full Loadout too, at the back and without a crate: change clothes there, not only guns. Box trucks, armored trucks and SUVs the game gives no trunk get one too, if they have a
working rear door. **Loot stays in the trunk:** bags you
leave there are kept in your save, and a parked car with loot in it is marked on the map.

![Marinas](docs/images/header-marinas.jpg)

**Marinas for your boats:** two cheap slips at the far end of Peacock Bay's Pier 2, and the Admiral's Berth at
Manatee Harbor on Penmarch Isle, big enough for the largest ship in the game. The state doesn't register boats,
so Marv documents them at $500 a foot. For $1,500 more, 19 kinds of boat carry scuba gear, ready to dive. Your boat waits at anchor in its slip, and Rafi brings it round by water
when you call.

![Airfield](docs/images/header-airfield.jpg)

**An airfield for your aircraft:** Southpoint Airfield in Mariana County, an old government strip nobody visits,
with a stand for a plane up to 72 ft and a helipad for anything with rotors. Marv files aircraft by size, and
armed ones by what they carry: a fighter jet is $2,000,000, and he has opinions about it. Aircraft aren't
delivered: you fly them in and out.

![Rafi's Garage](docs/images/header-rafis-garage.jpg)

**Rafi's Garage:** Rafi works out of Euroform Automotive's back door and can part almost anything, including the
cars the game's own mod shops turn away. It's marked on the map from the start. Stop at the door, press D-pad
right (G on a keyboard), and he takes the car up to the roof of the car park nearby to work on it in good light.
Orbit and zoom the camera, preview any part on any car, and buy parts for a car that's registered (with Sunshine
or the game). Parts are priced by slot and the car's class, never over $10,000 each (armor aside). Rafi keeps a book per car,
and **Back to Factory Look** (in Rafi's Services) gives back everything spent on it, for when a paint or a preset look has made a mess.
Also: a paint shop with two-tone and wheels, how worn the car looks, a chart of what a part does to its performance, repairs, tracker
removal, custom plates, loose cargo for pickup beds and trunks, and the parts the game's shop lists leave out (a Mule's truck beds).
On most cars the doors, front fenders, hood, trunk, bumpers and grille come off too, and go back on for free.

**Settings** are in `real-garages-vi.ini`, in VISE's `plugins` folder, for players who don't mind the balance. As shipped,
everything is normal; change one and restart the game:
- `armored_vehicles`: Rafi also sells body armor in four levels ($110,000 to $150,000), and bulletproof tires and
  bulletproof glass ($150,000 each). Motorcycles only take the tires. No shop in the game sells these, and they're strong.
- `everything_free`: lots, registration, deliveries, repairs and everything at Rafi's cost nothing.
- `price_multiplier`: every price times this number, from 0 to 10, in whole dollars: `0.5` is half price, `2` is double. A settings file from before 0.21.0 doesn't have it: add the line `price_multiplier=0.5` at the end.

The settings need `rgvi-loadout.asi`, and hold for every save. If the file goes missing the mod makes a new one, all normal.

**Presets** are the game's own factory versions of each model, standouts first (the Valiant Tempesta, the Enforcer
Coquette, the Peppermint Stanier...): preview any of them, buy one and the car takes its name. Police and other
builds on a model's second kit can't go on a car that already exists, so for those Rafi swaps in a fresh car
built the way the game builds them, on the same papers, in a few seconds.

![Rafi's Workshop at Wild Hog Point, at night](docs/images/release-0.23-workshop.jpg)

**Rafi at Wild Hog Point:** out here Rafi works on boats and aircraft too. Three places, each on the map:
- **Rafi's Workshop**, for cars, bikes, trucks and buses: everything his garage in town does, for **20% less**, beside a shelter full of tools.
- **Rafi's Dock**, for boats: tie up at the floating platform for paint, liveries, interiors, presets and more. Scuba gear is under Loose Cargo.
- **Rafi's Airstrip**, for planes and helicopters: land and stop at the marker. Presets with guns come on a fresh aircraft, on the same papers, and
  on an unarmed one cost the difference up to the armed registration price.

Prefer Wild Hog Point untouched? The Sunshine app's Settings take the platform and the shelter away; Rafi still works there.

| ![A speedboat at Rafi's Dock](docs/images/release-0.23-dock.jpg) | ![An armed Buzzard at Rafi's Airstrip](docs/images/release-0.23-airstrip.jpg) |
| --- | --- |
| Rafi's Dock | Rafi's Airstrip |

<table>
  <tr>
    <td><img src="docs/images/app-marv-letter.jpg" alt="Marv Tolliver's letter in the Sunshine app" width="160"></td>
    <td><img src="docs/images/app-home.jpg" alt="Home: what's out and your lots, side by side" width="160"></td>
    <td><img src="docs/images/app-vehicles.jpg" alt="All Vehicles: every registered vehicle, sorted by lot" width="160"></td>
    <td><img src="docs/images/app-vehicle.jpg" alt="A vehicle's page: status, lot, condition, delivery" width="160"></td>
    <td><img src="docs/images/app-marv-rafi.jpg" alt="Marv's message offering Rafi, driver and mechanic" width="160"></td>
  </tr>
  <tr>
    <td align="center">Marv's letter</td>
    <td align="center">Home</td>
    <td align="center">All Vehicles</td>
    <td align="center">One vehicle</td>
    <td align="center">Marv offers Rafi</td>
  </tr>
</table>

![The pause map with Sunshine lot markers](docs/images/gallery-map.jpg)

Version 0.30.3. See [the changelog](#changes) and [docs/DESIGN.md](docs/DESIGN.md) for how it works.

## Requirements

- GTA VI **1.0.2.1** on PC. Other builds aren't supported (the game call the mod uses for money is checked for
  this build only).
- [VISE](https://github.com/letilav0/VISE), the scripting runtime. **Get the latest version**, 1.2.1 or later, above all on a native runner:
  see [Which VISE version](#which-vise-version).
- Microsoft Edge WebView2, which draws the Sunshine app. It's part of Windows 11, and almost always there on Windows 10.

You don't need phone-kit any more. If you have it for other phone apps, keep it: they work side by side.

### Which VISE version

| You play on | VISE |
| --- | --- |
| A native runner (Darner Native, larp-more-better, Tequila's native renderer...) | **1.2.1 or later.** Sunshine keeps its records in your story saves, and older versions can't reach the saves on every native runner: Sunshine then stays closed |
| Any other runner | **1.2.1 or later** is best. The mod loads from 0.7.0 on (older ones refuse its plugins), but Marv is only in the phone's Messages from 0.9.8 on |

What we've tried ourselves:

| Runner | VISE | Sunshine |
| --- | --- | --- |
| Darner Native v2026.12.27.01 | 1.2.1 | Works. This is what we test on |
| larp-more-better 0.9.1 | 1.2.0 | Works (last tried with 0.24.0) |
| larp-more-better 0.8.1 | 1.2.0 | Works (last tried with 0.23.1) |
| Tequila 0.8.1, native renderer | 1.2.0 | Stays closed: VISE 1.2.0 can't reach the saves there. VISE 1.2.1 says it can; we haven't tried it yet |

Others may work too: this is only what we've tried. The files here are for Windows; for Linux, see below.

### Linux (PengVIn)

There's an [unofficial port for PengVIn](https://git.gtahub.st/pengvin-community/pengvin-community-mods/src/branch/main/real-garages-vi), made by **[@gw1337x](https://github.com/gw1337x)** and kept up to date with **[@ARLeviss](https://github.com/ARLeviss)**. They rebuilt the
plugins for Linux and redrew the whole Sunshine app without a browser, and they've followed release after release. All credit for Real Garages VI on Linux is theirs.
**We're teaming up with them** to make Linux an official part of the mod.

- Get it from PengVIn's mod catalog. Its page says which version it's at; new features arrive there a little later.
- Something wrong on Linux? Please report it [to the port](https://git.gtahub.st/pengvin-community/pengvin-community-mods/issues), not here.
- A save made with 0.30.0 or later can't open Sunshine in a port older than 0.30.0. Back up your saves if you use both.

## Install

**Updating from before 0.30.0? Back up your saves first.** Once you've saved with 0.30.0, autosaves included, older versions can't open Sunshine in that save.

1. Download `real-garages-vi-<version>.zip` from [PortWatch](https://portwatch-vi.xyz/mods/#real-garages-vi) or the
   [GitHub releases](https://github.com/korpsicle/real-garages-vi/releases), nowhere else.
2. Copy what's in its `scripts` folder into VISE's `scripts` folder, keeping the folders, and replace any files it
   asks about. VISE's `scripts` and `plugins` folders are beside its `vise.log`, in your runner's folder (on Darner Native, its `native` folder).
3. Copy everything in its `plugins` folder into VISE's `plugins` folder (updating? keep your own `real-garages-vi.ini` if you
   changed it):
   - `rgvi-phone.asi` and the `rgvi-phone` folder put the Sunshine app on the phone. Without them there's no app.
   - `rgvi-loadout.asi` puts the game's Loadout in your Sunshine cars' trunks, and builds Rafi's fresh cars for police and
     other second-kit presets. Without it Rafi can't build those and gives your money back, and the game may put a copy
     beside a vehicle you left.
   - `rgvi-jammer.asi` is Rafi's tracker jammer.
   - `rgvi-perf.asi` shows at Rafi's what a part does to the vehicle's performance. Without it there's no performance panel.
   - `rgvi-pictures.asi` puts the game's own pictures of your vehicles in the app. Without it you see icons.
4. Updating from 0.16.0 or older? Step 2 also switches off the old Sunshine app in phone-kit's folder: say yes to replacing
   its `app.json`. Your other phone-kit apps aren't touched.
5. Start the game. Open the phone: Sunshine is on the home screen. Read Marv's letter to begin.

From a copy of this repo instead: `powershell -File tools/install.ps1 -Scripts <game>\scripts`.

## Uninstall

Delete these from the `scripts` folder:

- `real_garages.luau`, `real_garages_garage.luau` and `real_garages_phone.luau`
- `lib\real_garages_*.luau`
- the `real_garages_phone` folder, and `phone_kit\apps\sunshine` (only that folder: the rest of `phone_kit` is phone-kit's)
- `rgvi-jammer.asi`, `rgvi-loadout.asi`, `rgvi-perf.asi`, `rgvi-pictures.asi`, `rgvi-phone.asi`, the `rgvi-phone` folder and `real-garages-vi.ini` from the `plugins` folder
- `.data\real_garages.json` and `.data\real_garages_garage.json` (paint, parts and Rafi's book from before 0.20: your saves
  have their own since), only if you won't reinstall

Two harmless leftovers you can delete too: `real_garages_phone.log`, beside `vise.log`, and the phone app's browser data in
`%LOCALAPPDATA%\real-garages-vi`.

The mod never writes to the game's own data. Your story saves keep a small record of your company, lots and cars
that the game ignores; reinstall, load a save made with the mod, and everything is back as you left it. Without the mod:

- **A new save made without the mod doesn't have that record:** in it, Sunshine starts from nothing after you reinstall. One
  saved over keeps the record it had, but nothing you did since. Keep a save from before you removed the mod.
- **Registered vehicles are on file only with Sunshine.** They aren't on the spaces and can't be delivered.
- **Money already spent stays spent**, as with any purchase in the game. BuckMe's history shows those payments as
  unknown transactions.
- Nothing else changes: no messages, contacts or map markers are left behind.

## Known limits

- **Marv is always last in the phone's Messages and Contacts**, not sorted in with the rest, and his conversation shows as
  unread after you load a save until you open it. VISE can't do either yet.
- **Only the game's own loot is kept in a Sunshine vehicle's trunk.** A bag with something from another mod in it isn't saved.
- **The game's own loot icon can be off.** After a preset at Rafi's that puts you in a new car, it can stay floating where the old
  car was until you load a save. After a load it doesn't show on a car until you take a bag out and put it back. The loot is there either way.
- **Some trucks have no trunk or Loadout,** such as pickups with an open bed: without a rear door that opens, there's
  nothing for the game to use.
- **The minimap and compass stay on screen in Rafi's shop.** We haven't found a way to hide them there.
- **"VISE can't reach your story saves", and Sunshine stays closed.** Update VISE to 1.2.1 or later: older ones don't know every native
  runner. If that doesn't help, check that Story Save Blobs is on in VISE's settings (pause menu, Compatibility), then start the game
  again. Still closed? Please report it with `vise.log` and the name and version of your runner. Before 0.30.0 the app
  asked you to load a story save instead.
- **Rafi won't take you in, and says he can't show his menu.** Update VISE. If that doesn't help, add `frame_gen_compat = off` under
  `[vise]` in `vise.ini` and restart the game; frame generation is then off.
- **No Sunshine app on the phone,** but Marv's notices show: `rgvi-phone.asi` or the `rgvi-phone` folder isn't in VISE's
  `plugins` folder (see Install), or your VISE is older than 0.7.0. A notice about a minute after a save
  loads says whether to update VISE or reinstall the mod. Check that `rgvi-phone-host.exe` is in the `rgvi-phone` folder too:
  launchers only list the `.asi` files. Up to 0.30.1 it's also missing when `vise.ini` has `enable_plugin_watch = true`, as VIper's mod manager sets it:
  change it to `false` and restart the game. If it's all there, please report it with `vise.log` and `real_garages_phone.log`.
  If the notice says another phone mod may be in the way: one that loads before VISE, from your launcher's own `mods` folder, can block the app. LARP Phone (`larp_phone_web.dll`) is known to.
  Take it out of that folder and restart the game.
- **The phone freezing with the app open** is fixed in 0.17.0 as far as we've seen. If it still happens, close and reopen the
  phone, or reload the save, and please report it with `vise.log` and `real_garages_phone.log`.
- **Tried with a keyboard and a standard XInput controller.** The app takes its buttons from the game, so others should work; if one
  doesn't, please report it with `vise.log`, which says how each button reached the app.
- **Engine damage isn't kept on a parked car,** only body damage: setting a car's engine health makes the game set
  it on fire. Engine damage still counts toward the repair bill.
- **Spending isn't in the bank's history.** The game's history is part of your save, so Sunshine keeps its own
  books in the app instead.
- **A car you've left in the world can linger** until the game clears it, after it's back on its space.
- **A car you drove to its space yourself may stay in the world when you leave,** as may the last one you used. Sunshine picks it up again
  when you're back. Nothing is lost or doubled.
- **Gang hangout cars** near the 10th Avenue Lot are the game's own and keep turning up; its spaces are set back
  from them.
- **Size limits:** Peacock Bay's slips take boats up to 62 ft (the big yachts, the pontoon and the barge are turned
  away), and Southpoint's stand takes planes up to 72 ft (the two airliners are). On land, a Dump or a crane only fits Caladium Farm's two biggest spaces.
- **Rafi's Garage, some slots can't go back to stock:** paints, colourways, tints, wheels and kits like Race Prep
  have no Stock row, because taking those parts off never shows on the car. Pick one you like, or use Back to
  Factory Look (which refunds what you spent on that car).
- **Rafi's book** is in each save, like everything else: go back to an older save and it's as it was then. A car only the game registered is booked by model (two of the same model share a book).
- **Some of Rafi's extra parts won't fit:** parts from a model's other factory versions show in slots the shop
  list leaves empty; the game refuses some of them, and those are marked WON'T FIT once previewed (until the
  scripts reload). Some of those slots have rough names, straight from the game's files.
- **Police and military builds are police cars to the police:** the game tags them, so getting in or driving one
  past a cop can bring a wanted level, even on Sunshine's books. Left that way on purpose.
- **Armed aircraft cost far more to register:** a Valkyrie or a Buzzard costs the armed price only if the one
  you're in has weapons. Have Rafi arm a plain one later, and he charges the difference.

## Feedback

Found a bug, know a spot that should be a lot, or have an idea?
[Open an issue](https://github.com/korpsicle/real-garages-vi/issues/new/choose): there's a short form for each.
Lots that make it in are credited in the release notes.

### Languages

The French and Spanish are a first version, translated by Claude. If you speak one of them and a line sounds wrong, you can fix it without any tools:
open [French](languages/fr.txt) or [Spanish](languages/es.txt) on GitHub, press the pencil, change the line after the `=`, and propose the change. Keep every
`{name}` as it is. Or open an issue with the line and how it should read. Whoever helps is credited.

## Credits

- Vehicle models, mod slots, part names, the list of parts saves use, kit presets and factory-look parts: [Kerosene](https://github.com/ACDevkit/Kerosene) (MIT; see
  [third_party/LICENSE-Kerosene.txt](third_party/LICENSE-Kerosene.txt)).
- Registration fees: [gta6bible.com/vehicles](https://gta6bible.com/vehicles/), checked against the game's scanner.
- **The phone app is built on [phone-kit](https://github.com/dazacode/phone-kit) by dazacode** (MIT or Apache-2.0). We ship a changed
  copy of it: [third_party/phone-kit](third_party/phone-kit) says what's from phone-kit and what we changed. To make your own
  phone app, use phone-kit itself.
- **The game's pictures of your vehicles** are read with Kerosene's reader, a port of [bcpack-rs](https://github.com/Ahmet-Dedeler/bcpack-rs) by Ahmet Dedeler (MIT or Apache-2.0) with the rANS tables of Microsoft's
  [silicon-rans](https://github.com/microsoft/silicon-rans) (MIT): [third_party/rgvi-pictures.md](third_party/rgvi-pictures.md). No picture of the game's is in this mod.
- Reading buttons through the game's menu actions follows Swoy's [pull request](https://github.com/dazacode/phone-kit/pull/7) to phone-kit.
  Putting a picture on the handset was worked out by vise-trailer (bagelshootingvertigo) and
  [Palmshift](https://github.com/Piixell/Palmshift) (Piixell).
- The app's faster pictures, and the browser that starts with the phone: [FeelFried](https://github.com/FeelFried)'s [pull request](https://github.com/korpsicle/real-garages-vi/pull/12).
- **Real Garages VI on Linux:** the [PengVIn port](https://git.gtahub.st/pengvin-community/pengvin-community-mods/src/branch/main/real-garages-vi) by **[@gw1337x](https://github.com/gw1337x)** and **[@ARLeviss](https://github.com/ARLeviss)**: the plugins for Linux, the Sunshine app drawn without a browser, and the testing in game.
- Built on [VISE](https://github.com/letilav0/VISE) by letilav0 (MIT; see [third_party/LICENSE-VISE.txt](third_party/LICENSE-VISE.txt)).
- The Rust libraries in the phone host, with their licences: [third_party/phone-host-crates.md](third_party/phone-host-crates.md).

**Pull requests:** this repository is written by our release script, so a pull request we use shows as closed, not merged.
Its author is credited here, in the release notes and as co-author of the commit.

No game files, art or fonts are included. The app's logos are drawn by `tools/gen_icon.ps1`.

## For developers

- Tests: `python tests/sim/run.py <luau>` (the scripts in a pretend game), `luau tests/core_test.luau`, `luau tests/loot_test.luau` and `luau tests/save_test.luau` (the [Luau CLI](https://github.com/luau-lang/luau/releases)), plus an in-game
  run before a release: see [docs/TESTING.md](docs/TESTING.md).
- `tools/install.ps1 -Dev` also installs a dev tools app (`dev/scripts`), for marking spots and placing a lot's spaces. Which tools
  it shows is set in `dev/scripts/lib/real_garages_dev.luau`.
- `plugin/build.cmd` builds the plugins and the phone host (`phone/host`, Rust); `tools/package.ps1` then makes the release zip.
- Releases after 0.20.0 are built by GitHub from the source here (`.github/workflows/release.yml`), and a plugin or the phone host stays the same file until
  its source or build tools change. `BUILDS.json` in the zip has each one's SHA-256 and the commit it was built from. To check a download with the [GitHub CLI](https://cli.github.com):
  `gh attestation verify <file> --repo korpsicle/real-garages-vi`, for the zip, a plugin or `rgvi-phone-host.exe`.

## Changes

- **0.30.3:** a fix for players who installed VISE with VIper's mod manager. (There was no 0.30.2.) Copy the `plugins` folder too: three plugins are new.
  - **The Sunshine app shows up with VIper.** VIper turns on a VISE setting (`enable_plugin_watch`) that kept the mod from finding its phone app, your `real-garages-vi.ini` and the folder for vehicle pictures.
  - Updating the mod while the game runs, as VIper can do, no longer risks a crash or a frozen Sunshine app.
  - The marker on Jason's Place no longer floats on the screen while you're in the house.
- **0.30.1:** Sunshine in French and Spanish. From 0.30.0, copying the `scripts` folder is enough.
  - **French and Spanish.** The app, Marv's texts, Rafi and his garage follow the game's language. The app's Settings has a Language choice if you want another one than the game's.
- **0.30.0:** back up your saves first: once you've saved with it, that save can't go back to 0.2x.
  - **The app is made for big collections.** Home shows what's out and your lots side by side; All Vehicles sorts the rest by lot, name, type or newest.
  - **Pictures of your vehicles** in the app: the game's own, one for each model. Copy the `plugins` folder too: `rgvi-pictures.asi` is new.
  - **Move a vehicle to another space or lot** from its page in the app: free on the same lot, else the price of a delivery or one of Rafi's free runs. Parking it somewhere else never changes its lot.
  - When VISE can't reach your story saves, the app says so and what to do, instead of asking you to load a save.
  - **Dino Golf,** a new lot: an abandoned mini golf course in Frogswater with eleven parking spaces, and a helipad on the old driving range, $160,000.
  - **Caladium Farm,** a new lot in Leonard County for whatever fits nowhere else: eight spaces for buses, semis, the tank and the like, two of them big enough for a Dump or a crane, $180,000.
  - **Spaces have sizes now:** standard, large, oversize or giant. Trucks, ambulances and the like need a large space (Gellhorn, Kalaga or Dino Golf), anything bigger goes to Caladium Farm. What you've already parked keeps its space.
  - **See a lot before you buy it:** every lot has its picture in the app.
  - **Take it apart at Rafi's:** doors, front fenders, hood, trunk, bumpers and grille come off for $50 each, on most cars. Putting them back is free.
  - **Ratted out:** dented hoods, bumpers, trunks and fenders, and mismatched scrapyard doors and fenders, $100 each. Work machines get rust and wear.
  - **Widebody kits:** the Elegy (1990) and the Comet (1988) get theirs on a page of its own under Body. Nine pickups and classics get fenders of their own.
  - **Two-Tone on more panels:** doors, front fenders, trunk, side skirts and the whole body shell, in a second or third paint, or in carbon fiber.
- **0.25.1:** two fixes; update before you give up any vehicles. You can go back to any version from 0.20.0 on, but the older ones still have both bugs.
  - Fixed: with a big collection, giving up vehicles could cost others their saved paint and parts, for good.
  - Fixed: pressing Back quickly in the Sunshine app could leave it blank.
- **0.25.0:** suit up and ride. Copy the `plugins` folder too. You can go back to any version from 0.20.0 on.
  - **The full Loadout on motorcycles.** Change clothes at the back of your Sunshine motorcycle, not only guns.
  - **Every standout has its name at Rafi's.** 85 more, from the Bloodless Jugular to the Holdout Sungrazer, were listed as plain presets. They're at the top of the Presets page now, at a standout's price, and Sunshine knows one when you bring it in.
  - **Characters' own cars have their names too,** below the standouts and at a plain preset's price.
  - **Deliveries come to better places.** Sunshine picks the spot the way the game's own delivery app does: a parking space near you first, the side of the road after that.
- **0.24.0:** what's in the trunk stays in the trunk. Copy the `plugins` folder too. You can go back to any version from 0.20.0 on; older ones don't put loot back, but it's kept in your save.
  - **Loot stays in your trunk.** Bags of cash, jewelry and the rest that you leave in a Sunshine vehicle are still in it after you load the game, and when you come back to its lot. A parked one with loot in it is marked on the map. Blow the vehicle up and the loot is gone.
  - Fixed: a replaced wreck could stay behind, hidden under the ground.
  - Fixed: when a car went back to its space, its marker could stay on the map where it had been, until the next load.
  - Fixed: getting into your own car, on a lot or after a delivery, could be reported as a car theft. Police vehicles still draw the police.
  - Known: the game's own loot icon can stay floating after a preset at Rafi's, until you load a save. Your loot is in the new car.
- **0.23.1:** a fix for the Sunshine app on native ports. Copy the `plugins` folder too: the phone host is new. You can go back to any version from 0.20.0 on.
  - Fixed: on some native ports the Sunshine app could show a page you had already left, or a list that jumped back to the top, as you pressed buttons.
  - Tried on larp-more-better 0.8.1 and 0.9.1 and on Darner Native v2026.12.27.01, with VISE 1.2.0. On Tequila's native renderer Sunshine stays closed until a later VISE release can reach the saves there.
- **0.23.0:** Rafi works on boats, planes and helicopters at Wild Hog Point, and on cars for less. Only the `scripts` folder changed since 0.22.0. You can go back to any version from 0.20.0 on.
  - **Rafi's Dock and Rafi's Airstrip at Wild Hog Point:** bring your boat to the one, your plane or helicopter to the other, and Rafi works on it there: paint, liveries, interiors, presets and more. His garage in town stays.
  - **Rafi's Workshop**, by the same airstrip, does cars, bikes, trucks and buses for 20% less than in town, out in the open: a shelter full of tools, with work lights for the night.
  - The dock has a floating platform to tie up at. Rather have it all as it was? Turn off what's built out there in the Sunshine app's Settings.
  - **Presets with guns** come on a fresh aircraft, at the full price from the start: on an unarmed one that's the difference up to the armed price, paid back with Back to Factory Look.
  - A passenger Valkyrie registers at the price for its size, no longer $1,000,000.
  - Scuba gear at Rafi's Dock: it's under Loose Cargo by name, at Sunshine's price, and Rafi asks before other work takes yours off.
  - Rafi has something to say when you pull in, in town and out there.
  - Your helicopter is on its pad from as far off as your other vehicles, not only once you're right beside it.
  - Fixed: a vehicle you were sitting in when you saved and quit could be out for good, nowhere to be found. Now it's back on its space shortly after you load.
  - Fixed: a helicopter with only a searchlight was registered at the price of an armed one.
  - Fixed: a tracker that came with a jet's preset stayed on, and Rafi couldn't take it out.
- **0.22.0:** scuba gear for your boat, and a faster Sunshine app. Copy the `plugins` folder too: the phone host is new. You can go back to 0.21.0 or 0.20.0 whenever you like.
  - **The app answers at once:** pictures reach the phone as the page changes, and the app is ready when you take the phone out. By FeelFried.
  - Opening Sunshine no longer takes a second or two every now and then.
  - If the hidden browser behind the app stops, Sunshine closes and opens again, instead of staying dead until you restart the game.
  - **Scuba gear for your boat:** add it for $1,500 as you register one of 19 kinds of boat, or later on the boat's page. It's on deck, ready to dive, and stays with the boat.
  - Vehicles on your lots are really put away when you leave. The game could keep them there, which cost performance on a full lot.
- **0.21.0:** Rafi explains himself, and the app has settings. Copy the `plugins` folder too: all the plugins are new, now built by GitHub. You can go back to 0.20.0 whenever you like.
  - When another phone mod keeps Sunshine off the phone, a notice says so, and the mod no longer tries again every few seconds.
  - **Ride height you can read** at Rafi's: "Raise 3.1 in" or "Lower 1.2 in" instead of "Suspension 24", from the lowest to the highest, at one price. Suspension is now called Ride Height and sits beside the front and rear
    ones: it's the same thing for all four wheels.
  - **Settings in the Sunshine app:** choose how much Marv texts you: everything, only what matters (deliveries, money and new lots), or nothing. You keep every offer either way. Each save has its own setting.
  - **Set your own prices:** `price_multiplier` in `real-garages-vi.ini` makes everything cheaper or dearer.
  - **Air suspension** at Rafi's: Ride Height says which heights come with it, from 2.0 in lower. The car drops when it stands still and rises to drive, and the vehicle menu can keep it raised.
  - **Wheel, tire and brake parts say what they are** at Rafi's: wheel size, width and spacing in inches, rim size in percent, camber in degrees, tire grip by kind (Sport, Drag, Rally & Sand), treads and sidewalls by the tire they come from.
    Each runs in order at one price, without the doubles, and a line under the list says what a page does, or that it's only looks.
  - **Performance at Rafi's only has parts that change something.** Brakes, Drivetrain, Pistons, Camshafts, Cylinder Head, Valves, Exhaust Manifold, Fuel System, Ignition and Cooling are gone: in the game's own files those parts do nothing.
    If you bought some, they stay on the car and Back to Factory Look still pays them back.
  - Rafi's pages are in order: by name, and 2 before 10. Tow Charm says it's at the front, Towing at the rear.
- **0.20.0:** The first full release since 0.17.2, with everything from the betas below. Copy the `plugins` folder too: `rgvi-perf.asi` is new since 0.17.2, and `rgvi-loadout.asi` changed.
  Back up your saves first: once you save with it, versions before 0.20.0 can't open Sunshine in that save.
  - **Gellhorn Raceway Paddock,** a new lot: 22 bays in one long row by the track, $550,000. benfairbrother14's idea: thank you!
  - **Old Monarch Warehouse,** a new lot: five spaces outside an empty building on Sweetbay Road in Capri, said to be haunted, $75,000. Also benfairbrother14's idea.
  - **Kalaga Backwoods Camp,** a new lot: four spots on dirt in Mount Kalaga National Park, for trucks and off-roaders, $60,000.
  - **One more lot** that Marv only tells you about once you've finished the story.
  - **Loose Cargo** at Rafi's, under Body: load a pickup's bed or a trunk with junk, up to 178 different loads, or empty it for free. Some presets leave a load you couldn't get rid of before.
  - Fixed at Rafi's: Race Prep and Preset Looks cost what they should again (beta.4 charged a rim color's price). A quick double press no longer pays twice for a preset that comes as a fresh car, takes off
    the panel you just paid for, or buys the next service in the list. A tracker he was paid to remove no longer comes back as you leave.
  - Rafi finishes one job before the next: a repair, wear, Back to Factory Look, his pages and leaving wait until what you bought is on. Rushing him could lose body parts or some of a preset's parts, leave a
    preset you only looked at on the car, or leave the old part on after picking Stock.
  - Rafi only takes your money for a part once he's seen it go on. Buying quickly, you could pay for one that doesn't fit. Back to Factory Look on a build that needs a fresh car pays you back once
    that car is there; if it couldn't be made, you kept both the parts and the money.
  - Fixed: paint and parts bought outside Rafi's could be missing after a load if you saved soon after. They're now in your save a second or two after you buy them, from any shop of the game's or another mod's, also when you had only looked at the same part at Rafi's before.
  - Fixed: vehicles sent back to a lot from far away hung in the air above their space. A delivery you asked for waited for a lot's vehicles to appear first. If you save while a paid delivery or repair is under way and load
    that save, you get your money back; before, both were lost. A new text from Marv showed up twice in his
    conversation in Messages.
  - Fixed: a carbon hood or other carbon paint from a preset was gone after a load or a delivery (since beta.4). Cars that lost it get it back when you buy the preset again.
  - Fixed: the notice under Rafi's list could lose its last letters beside the performance chart.
- **0.20.0-beta.4:** A big one for Rafi's Garage. Copy the `plugins` folder too: `rgvi-perf.asi` is new.
  - **Rafi's Services**, the first row of his menu: removing a tracker, repairs, restoring and Back to Factory Look on one page.
  - **Wear, both ways:** set how worn the paintwork, body panels, engine, exhaust, wheels, tires and interior look, from Like New to Worn Out, one at a time or the whole car, on every place the vehicle has. Restore Everything
    fixes whatever is worn. $50 to $200 a place, about what the game's shops take, for any class of car.
  - **The cheap respray is only a disguise:** your own paint comes back when you load a save, or right away with Rafi's Restore Paint. The game forgets it after a load.
  - **A paint shop** by what you're painting: Whole Car, Body, Two-Tone, Accent, Wheels, and Livery & Stickers. The game's 250 named colors in families from light to dark, with swatches; a finish
    for each paint; a shift color when the finish shows one; and you pick which panels are in the second and third paint.
  - **Wheel colors** are in the paint shop: color, finish, color layout and brake calipers.
  - **A performance chart** with the game's own numbers: speed, acceleration, handling on and off road, and strength, and what the part, preset or Race Prep you're looking at changes.
  - **The camera goes inside the car** for the interior, steering wheel, seats and other parts in there. Look around with the right stick.
  - **Part names from the game's own text:** 3,979 parts that only had a number now have a name, most of them whole builds (Muscle, Off-Road, Lowrider...), and 56 have a better one. 27,277 parts are named in all.
  - **Every part that fits:** Rafi sells everything your vehicle can take, not only what the game's shops have: pistons, camshafts, roll cages, seats, interior props, hundreds of center caps and stickers, and a lot more. Left and right skip 10 rows on a long page.
  - **Pages that make sense:** the last nameless pages have names (Mirrors, Side Steps, Front Mudguard, Forks...). "Engine Tune" is now Handling Setup, with Road, Off-Road, All-Round and Loose setups. Livery Layer 2 says when it needs another livery first.
  - **Take things off:** No Mirrors on cars and motorcycles, and No Plate Holder on motorcycles: bracket, plate and rear turn signals gone, for a clean tail.
  - **Custom plates:** your own text on the license plate, up to 8 letters and digits, for $500. On vehicles registered with Sunshine, not on those registered the game's own way.
  - **The car settles** after every change, so you see how new tires, a ride height or a preset makes it sit.
  - A part a preset brought shows on its own page, also when the game's shop never lists it. You can rev on the Exhaust Flames page, and the camera goes to the wheels and under the hood on the wear pages.
  - Fixed at Rafi's: tires, paints and Race Prep you only looked at stayed on the car. Browsing finishes could lock a car's paint until it lost its color. Paint bought there could be gone after a load. Buying two
    things quickly undid the first. A panel taken out of a second paint goes back to what it had, black plastic included. Parts wrongly marked WON'T FIT. Long notices lost their last letters.
  - Fixed: a car built from a preset could come back with a different part in its engine bay after a load.
  - Fixed: the game could freeze and close right after loading a save. Sunshine could stop working (no lots, vehicles or deliveries) after you asked for a delivery. A paint you only
    looked at in the game's own shop could be saved as your car's.
- **0.20.0-beta.3:** Every save now keeps all of its own records: vehicles with their paint and parts, lots, Marv's messages and Rafi's book. Before, paint and parts were in one
  file for all your playthroughs, and with several of them and many cars some builds could get lost. Your saves come over by themselves when you load them.
  Once you've saved with this version, older ones can't read that save's records: keep a copy of your saves if you may want to go back.
  Fixed: a partner in the car fell when Rafi built a preset on a fresh car. If other mods leave no room in your save, Sunshine says so, and Rafi doesn't take your money.
- **0.20.0-beta.2:** A beta, for finding bugs, and the first one published (beta.1 was only for our own testing). The scripts are reorganized inside.
  New: players without an LLC start with a free parking space in Key Lento and one free registration; the LLC comes later. Payments go the game's way:
  under $1,000 in cash (BuckMe if your pocket is short), from $1,000 with BuckMe. Body armor costs $110,000 to $150,000. The phone and the app stay up
  through a repair or a vehicle going home. Vehicles are back within seconds of loading a save. Marv's texts wait until you're out of missions, cutscenes and
  phone calls. Vehicles already registered with the game are refused, and never deleted.
  Fixed: a repair puts back a bumper or other part from Rafi's that had come off. Starting a new game carried your lots and vehicles over from the last
  one (needs the new `rgvi-loadout.asi`). A second copy of a parked car you'd just used. Parts lost after Back to Factory Look and then a preset; Rafi's
  fresh police builds losing their body after a load, or asking for a key cloner. The stats panel missing from the vehicle menu after Rafi's. A rare freeze on a black screen
  on the way into Rafi's. The Duster charged as an armed plane.
- **0.17.2:** A vehicle that was delivered, sent home or put back is no longer left frozen in place until you get in, and boats are anchored
  again (since 0.15.1). If the app can't start, Sunshine now says why: VISE is out of date, or files are missing.
- **0.17.1:** Rafi's menu always shows. With VISE 0.9.0 or later, frame generation on and no plugin like Kerosene, his shop could open with no
  menu and no way out. The game itself now draws the menu, in its own font and button icons. The shop also works more like the
  game's: the camera goes to the part you're browsing, the hood opens and you can rev on engine and transmission parts (and on exhausts), the trunk opens for cargo, and
  holding B leaves from any page. Browsing lights turns it to night with your lights on, roof lights included. Visits no longer
  move the clock ahead, which could cost you gains in the fitness app, and a visit after midnight no longer brings back the
  driver's free runs.
- **0.17.0:** one download. phone-kit is no longer needed: the mod brings its own phone app host, and the two work side by side if
  you use phone-kit for something else. One press on a keyboard is one step, where some setups got two (rows skipped, a
  purchase confirming itself). The phone recovers when Jason loses it in a crash with the app open. The app and Rafi's menu
  follow the keys you've bound in the game, R for Back included. Updating switches off the old Sunshine app in phone-kit's
  folder. Copy the `plugins` folder too: `rgvi-phone.asi` and the `rgvi-phone` folder are new.
- **0.16.0:** Marv has opinions. He writes about what you register, with 110 new texts: police cars, tanks, work trucks, farm
  machines, boats, aircraft, cars by their year, and many of the game's named one-of-a-kind vehicles. He hears about it when
  Rafi rebuilds a car or takes a tracker out, and he notices when the company grows. Odd vehicles always get a text, ordinary
  ones now and then.
- **0.15.1:** Marv texts you for real. With VISE 0.9.8 or later his messages pop up like any other text, Up opens the
  conversation, and he's in your phone's Messages and Contacts. None of it is written to your save. With an older VISE he
  keeps to the Sunshine app. Payments and refunds now go through BuckMe's own transactions (VISE 0.9.7 or later), which
  keeps ATMs and other BuckMe purchases working after you pay Sunshine. At Rafi's, Remove Tracker & Register is one payment.
- **0.15.0:** leave them anywhere. Your last two cars, and your last motorcycle, boat, helicopter and plane, stay where you
  leave them, trunk and all, each with its own marker, and through saves (the trunk's contents don't survive a load, see
  Known limits). The game no longer builds a second copy of a Sunshine vehicle on top of the real one. Repair or Replace a
  vehicle you're near, on the spot; Rebuild a wrecked plane or helicopter from anywhere. Armor at Rafi's and free
  everything are there for those who want them, both off, in `real-garages-vi.ini`. Rafi's book is kept per playthrough.
  Helicopters no longer pile up on their pad, notices in Rafi's menu show in full, and the Presets page warns that a preset
  takes armor off. Both plugins ship again; only `rgvi-loadout.asi` changed, and it's what stops the copies.
- **0.14.0:** more at Rafi's, and more trunks. Rafi lists the liveries and parts a model takes but the game's shops
  leave out (72 liveries on the Shifter), and engine and transmission upgrades for land vehicles that never had any
  (Stockade, Mule); some nameless slots have names now (Frame Color, Turn Signal Tint). Vehicles the game gives no
  trunk get one with Loadout, if they have a working rear door: Stockade, Mule, Patriot, ambulances, police Riot,
  Taco Van and others; the Boxville gets Loadout. Rafi takes vehicles up to 33 ft to the roof (was 26), and long ones
  come back lined up along the alley. Corrected here: things stored in a Sunshine vehicle's trunk were never saved
  (see Known limits). Both plugins ship again; only `rgvi-loadout.asi` changed.
- **0.13.0:** presets and standouts at Rafi's. A Presets page lists each model's factory versions, standouts
  first with a pink stripe (the Sunshine app marks standout cars the same way); buy one and the car takes its name,
  Back to Factory Look clears it. Police and other builds on a model's second kit (the Valiant Tempesta, Enforcer
  Coquette, Alpha Bison, police Riots, Patriots, Staniers...) come as a fresh car the game builds from the preset,
  whole, with working lights; the old car goes and the papers move over. Back to Factory Look on a car built that
  way (one spawned by another mod too) also comes as a fresh factory car, instead of losing its body. Rafi's back
  roller door opens for you like a Pay 'n' Spray's; the radio works in the shop; Rafi's cars and Sunshine's
  deliveries are yours to the game (no keys, no hotwiring, not reported stolen); a build's tracker comes off. The
  save is smaller (the Spending list keeps lots by id). The plugin `rgvi-loadout.asi` does the building.
- **0.12.0:** the game's own trunk Loadout in Sunshine cars. Every Sunshine car's trunk gets the gear crate and
  "Loadout": swap guns and clothes there, with the lean-in-and-grab animation, as at a car registered the game's
  way. Motorcycles get gun swaps at the back, no crate. Each car has its own trunk storage, and nothing goes into
  your save: it's a small plugin, `rgvi-loadout.asi`, that sets on Sunshine cars the same marks the game sets on
  its own registered car (the game has no script call for them). Boats and aircraft have no trunk.
- **0.11.0:** stolen cars and trackers. Marv won't register a car that still has a tracker; the Sunshine app shows
  it in bold, with the tracker's icon (red for an advanced tracker, yellow for a standard one). Rafi takes it out
  for $1,500 (Remove Tracker, under Rafi's Services). Near Rafi's Garage, a tracker is jammed
  as at Randy's: the icon goes grey and it can't call it in until you pull away. The jammer is a small plugin,
  `rgvi-jammer.asi`, that answers the game's own jam check for Rafi's (the game has no script call for it). You can
  also register a car at Rafi's (Register with Sunshine, at the top of his menu): pick one of your lots with a free
  space and start modding straight away; with a tracker it's one job, Remove Tracker & Register. Also:
  Repair shows only when the car is damaged; Back stops at Rafi's first page (Exit Rafi's Garage leaves); a car's
  saved look never includes a tracker.
- **0.10.3:** fixes cars coming out in random colors (and with the game's random parts, a tracker included) after
  you play another save. Every save shares one store of your cars' paint and parts, and when that store filled up,
  Sunshine dropped the oldest looks that the save you had loaded didn't use, even if another save's cars still needed
  them. Now each save remembers its own looks, and those are dropped last. Saves from before 0.10.3 are covered from
  the first time you load them. A look that was already dropped can't be brought back by the mod.
- **0.10.2:** fixes a crash near marinas (and possibly elsewhere): Sunshine ran the game's boat and aircraft vehicle
  searches at every space it checked, and the game's search can crash on a vehicle that's half made or half gone.
  They now run only at slips, open water and the airfield, and a search that fails is not used again that session.
  Also a crash while browsing kits like Race Prep at Rafi's Garage (each preview refitted every part on the car).
  The uninstall list now includes Rafi's Garage.
- **0.10.1:** Rafi's Garage is marked on the pause map from the start, and Marv tells you about it once you own a
  lot.
- **0.10.0:** Rafi's Garage, a mod shop for any car, at Euroform Automotive's back door: orbit camera, previews
  on any car, purchases for registered ones, prices by slot and class (at most $10,000 a part), a per-car book with
  refunds on Back to Factory Look, repairs, preset looks, kit undo for Race Prep, and parts the shop lists leave
  out. Trackers come off any car Rafi works on.
- **0.9.0:** aircraft. Southpoint Airfield (Mariana County, $350,000): a plane stand up to 72 ft and a helipad.
  Aircraft are priced by length (helicopters $1,000 a foot, planes $750), military ones at three times that;
  armed aircraft by what they carry (fighter jet $2,000,000, attack helicopter $1,000,000, armed helicopter
  $500,000), with a word from Marv the first time. A vehicle counts as a helicopter, plane or boat by what the game
  says it is, so the Cargobob and Police Maverick are aircraft. Spending keeps the last 12 payments (the totals
  are all kept).
- **0.8.0:** a second marina, the Admiral's Berth at Manatee Harbor (one slip, $100,000, fits any boat); Set GPS on
  vehicles and properties, and property pages for lots for sale; delivery in about 4 seconds, and on dirt and
  gravel tracks; a notice at the gate of a long pier; shorter in-game notices that fit; boat icons in the Vehicles
  list; a long boat counts as tied up further from its slip; Sunshine says so when phone-kit's plugin is missing.
- **0.7.0:** a marina, Peacock Bay, Pier 2 (two slips, $20,000), with boats priced by length ($500 a foot) and
  delivered by water; the app loads again with 13 or more vehicles; a vehicle that comes out wrong on its space
  (under another one) isn't billed as wrecked; a car the game registered itself is never taken over; smoother
  frames with many cars.
- **0.6.1:** Ocean Beach spaces 1 and 2 moved off a pillar; issue forms for bugs, lot suggestions and ideas.
- **0.6.0:** four lots with pause-map markers; off-the-books registration for work vehicles; parked game cars kept
  off your spaces; wrecks and damage handled; Spending page; right-stick scrolling.
- **0.5.0:** paid delivery with repairs; Rafi, driver and mechanic.
- **0.2.0 to 0.4.0:** the first lot and parked cars, Marv's messages, delivery to a road near you.

## License

MIT. See [LICENSE](LICENSE).

<!-- portwatch-verify-vewxxshypaxk -->
