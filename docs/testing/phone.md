# Testing: Phone app and buttons

How to run these, and what to do when one fails: [TESTING.md](../TESTING.md). Numbers never change; a new step gets the next one overall.

9. **Phone.** Open and close Sunshine several times, on foot and driving. Scroll with the d-pad and the right
   stick; Jason's head stays still. Nothing hides under the header. The phone keeps working afterwards.
   Then with the keyboard (arrows, Enter, Backspace): one press moves one row, Buy asks first, Cancel closes the sheet.
33. **The phone host** (0.17.0). On its own, without phone-kit: one Sunshine tile, the app opens, `real_garages_phone.log` has
    no errors. With phone-kit and another app of its: both open one after the other, B leaves each, one Sunshine tile. With the
    app open: crash a car, get out of one, get hit; the app stays or closes, and the phone opens again. Hold Enter on a lot: it
    isn't bought. Backspace, Esc and the key bound to Back (R by default) each go back one screen; a key newly bound to the d-pad or A works too, one step a press.
    The same keys in Rafi's menu, held arrows scrolling. Over 0.16.0's files: with phone-kit in, one tile, lots and vehicles as before.
    With `rgvi-phone.asi` out: about a minute after a save loads, a notice that files are missing; the same without
    `rgvi-phone-host.exe`. With VISE 0.6.0: a notice that VISE is out of date.
91. **Another phone mod in the way** (only with LARP Phone or another mod that blocks VISE's pictures): no Sunshine tile, one notice "No app: another phone mod may be in the way", and `vise.log` has "tile for sunshine refused" once, not every 10 s.
    Without that mod: the tile is there and no notice comes.
101. **The faster app.** Take out the phone, wait two seconds, open Sunshine: it's there at once, without a black flash. Scroll fast through a long list, on a controller and a keyboard: no missed or late row. Leave it open and still for a minute, then press: it answers. Open and close it ten times.
    With the app open, end every `msedgewebview2.exe` under `rgvi-phone-host.exe` (Task Manager, Details): the app closes, and opens again. The same with the phone away. Then end `rgvi-phone-host.exe` itself, with the app open and with the phone away: Sunshine opens again within a few seconds.
    Leave the app: `real_garages_phone.log` says "buttons, from one to its picture" and "(stream)". Compare the FPS with the phone out, before and after.
110. **The app keeps up.** On a native port above all: open Sunshine, go down the list one press at a time, open a page, go back, open another, quickly and slowly. Every press shows the right page at once, never an earlier one for a moment. Keep going for 200 presses or more: the picture sizes repeat after 165. No strip or stretched edge at the right or the bottom.
    The page fills the phone's screen, with nothing cut off or squeezed at its right edge, and its text doesn't shift sideways from one press to the next.
123. **The app with many vehicles.** Home shows only what's out and your lots side by side; with five vehicles or fewer it lists them all. Left and right go along the lots, up and down leave them and come back to the same one. All Vehicles: each order (lot, name,
    type, newest), left and right jump a group, Back returns to where you were. On a pad and on the keyboard, once with the game's menu keys for left and right bound to others. Settings: the line under Built Up is whole.
125. **Pictures of vehicles** (needs `rgvi-pictures.asi`). The first time, they show within seconds of opening the app, on the rows and at the top of a vehicle's page. A trailer keeps its drawing. The log names the game's file and how many were made.
127. **VISE running plugins from copies.** `enable_plugin_watch = true` under `[vise]` in `vise.ini`, `price_multiplier=0.5` in `plugins\real-garages-vi.ini`, the app's `cars` folder renamed; start the game: Sunshine opens, prices are half, vehicles have pictures,
    and `plugins\.vise-hot` has no `real-garages-vi.ini`. Then the same with the setting off. Put all three back.
128. **The phone plugin swapped in the running game.** `enable_plugin_watch = true` in `vise.ini` before the start. Open Sunshine, give `plugins\rgvi-phone.asi` a new date: the app closes, opens again and takes buttons. The same a few times in a row with the phone out. No crash. Take the setting out.
