# The phone app

The page, the host that draws it, the buttons, the pictures.

## Phone app: our own phone host

The app is a web page (HTML/CSS/JS) drawn on the handset's own screen, with a tile on the iFruit home screen and d-pad focus
navigation. It ran on [phone-kit](https://github.com/dazacode/phone-kit) until 0.16.0. Since then we carry a renamed copy of
phone-kit 0.3.0 (MIT OR Apache-2.0, `third_party/phone-kit`), with our freeze fix (dazacode/phone-kit#2) in.
- **Why our own** (user, 2026-12-22): phone-kit has had no commit since 2026-12-14 and no answer on its pull requests, we
  couldn't fix the freeze or the input, and players had two mods to install. Renamed, because several mods share phone-kit's
  files and the last one installed wins. Rejected: VISE's `phone_app` (drawn over the screen, not on the phone, and needs the
  overlay on); drawing it all in Luau or in a plugin (works, as Palmshift and PumpDump do, but means rewriting the app).
- **The parts,** kept apart so either end can be replaced if VISE learns to draw on the phone:
  `phone/host` (Rust, WebView2: page to JPEG frames) -> `plugin/rgvi_phone.c` (starts it, carries the messages) ->
  `real_garages_phone.luau` (the tile, the handset's screen, the buttons). The page's side is `real_garages_phone/sdk/phone.js`.
- **Beside phone-kit:** nothing is shared. Events are `rgvi_phone.*`, the browser profile is
  `%LOCALAPPDATA%\real-garages-vi\WebView2`, the log `real_garages_phone.log`, pages come from `https://app.rgvi-phone/`.
- The page asks the game through `phone.call(...)`; our own Luau script answers (`rgvi_phone.call` /
  `rgvi_phone.reply`) and pushes updates (`rgvi_phone.to_page`). The one built-in is `notify(text)`.
- **One call a frame** (`App.answer`, 2026-12-24). VISE stops a script for good past 120,000 steps in one frame, and `gsub`, `match` and the like count one for every character they go
  through (a plain `find` counts none). A status cost about 38,000 of those with 14 cars and 18 messages, so a delivery and a status or two in the same frame stopped the main script: no lots, vehicles or deliveries until a reload.
  Now one call is answered a frame, in order; the status calls right behind it get the same answer, the newest four (the page gives up on older ones). Marv's messages and JSON texts are kept once made.
  `tests/sim` fails when a frame goes through more than 40,000 characters.
- **One answer is at most 32 KiB** (2026-12-25): VISE drops a bigger one without an error and the app closes. With all 40 spaces taken a status came near it, so vehicles go as lists of values with the fields' names once (`CAR_FIELDS`), and the lot's
  name and who a delivery sends home are said once. Since Dino Golf (2026-12-29: 64 spaces, 33 KB) the vehicles go ahead of the status in messages of their own (`send_cars`, the page event
  `ssr.cars`), at most 19,000 bytes each; the status says which ones are its own, and the page waits for all of them. `tests/sim` fills every space and fails over 30,000 bytes in either (the status is now about 17,300).
- **VISE can't reach the saves** (GitHub issue 16, 2026-12-29): `save_get` stays "unavailable" on a runner VISE doesn't know, or with its Story Save Blobs setting off. After 30 s of a running story the closed page says that, with one
  notice, instead of "Load a story save".
- **No answer from the host** 45 s into a save: one notice. VISE is out of date (`vise.version()`, `Data.vise_abi_minor`; an old VISE
  refuses the plugins, GitHub issue 5, 2026-12-23), or else files are missing: reinstall the mod.
- **VISE refuses the tile** (`not_supported`, GitHub issue 9, 2026-12-26): it stays refused until the game restarts, so the phone script asks once, sends `rgvi_phone.refused`, and the main script shows one notice: another phone mod may be in
  the way. Other refusals are tried again every 10 s. `tests/phone_test.py`.
- **One press, one message** (GitHub issue 4). In phone-kit the plugin sends keys and the script sends pad buttons, so where
  something plays a pad from the keyboard, a press arrives twice: rows skipped, Buy confirming itself. Reproduced in game
  with phone-kit and VISE's `vise-mnk` on, no controller plugged in (2026-12-22). Here only the script reads buttons: `lib/real_garages_buttons` takes a button as held while the
  keyboard or the pad holds it, and only a change from neither to held is a press. Arrows repeat; A and B don't.
- **Any compatibility layer** (user, 2026-12-22). Each button is read from the game's own menu actions first, as VISE's menus
  do: whatever brings a pad or keyboard into the game ends there, with the player's own bindings, so the app never needs to
  know the layer. Then VISE's pad, then fixed keys (arrows, Enter, Backspace, Esc) in case neither answers. The log says once
  which source each button came through. The actions are blocked while the app is open and no native reads a blocked one, so
  each is allowed, read and blocked again in one go (from phone-kit's PR #7, by Swoy). Tried on one layer so far. The game's own
  on-screen hint for Back showed R whatever was bound; it isn't ours.
  Rafi's menu reads up, down, A and B the same way, through the same file. Not its camera keys, nor G at his door.
- **Pictures as the page changes** (2026-12-27, from FeelFried's pull request 12 on GitHub). The browser sends a JPEG when the page has changed (`stream.rs`, the DevTools protocol's screencast, inside the process: no port is opened);
  before, the host captured the page every 33 ms. Outside the game, from a button to its picture: 7 ms, was 55. The stream starts when the app's page takes the place of the blank one, not when it has loaded: that event can come two seconds after the page shows.
  A still page sends nothing, and neither does a stream that has died, so a quiet one is started again after 2 s (0.4 s after a button), which always brings a picture. If it doesn't, the captures take over until the host ends.
- **165 picture sizes, in turn** (2026-12-28, GitHub issue 14; seen on our own PC on Darner Native 2026.12.27.01 with 0.23.0, never on larp-more-better 0.8.1 or 0.9.1). After a press an older page showed. The game writes a picture's pixels straight
  into texture memory (0x14193DE10, 0x1416F7100) and gives a new picture the memory of one released before. Darner Native keeps such a texture by address and description (`files.rs`, `Files::plain`): an old record of the same size is read again when the
  object is made, most likely before the pixels are in, so it finds the old page. Its later look for changed memory skips records marked as left, so that can stay (read in its source, not proven in game). A size it hasn't had at that address has no record to mix up.
  So the host states a size of 690 to 704 by 1206 to 1216 in the JPEG's header (`stream::enlarge`): those columns and rows are in the file anyway, as padding up to its 16-pixel blocks. The page doesn't change and nothing waits; the script draws the first 690 x 1206.
  Darner forgets a record 600 frames after nothing shows it any more, so 165 is plenty; the 15 widths alone weren't.
- **The browser starts when the phone comes out** (`warm`), not with the first app, so its memory is used from then on. It draws without the graphics card, which the game keeps busy. In game the FPS is the same with the app open and closed (user, 2026-12-27);
  the game turns frame generation off by itself while the phone is out, so compare with the phone out both times.
- **No lookup on opening** (2026-12-27): by itself the browser looks up `app.rgvi-phone`, a name that doesn't exist, before it took the page from its folder. `--host-resolver-rules` answers that at once.
- **When something dies** (2026-12-27): the browser or the page's process gone closes the app, and the next opening gets a new browser. The host itself gone with no app open: the script
  asks for it again after 2 s, three times a session at most, and at each press on the tile; the early start is then left out. `tests/host_test.py` kills each of them on purpose.
- While an app is open the script claims the phone's home screen with VISE's `overlay_set`, so other phone mods can tell.
- **0.16.0's app folder in phone-kit's** would give a second, dead Sunshine tile. The zip carries an `app.json` for it without a
  label, which phone-kit skips (user's idea, 2026-12-23; tried on phone-kit 0.3.0's host): updating switches the old app off,
  nothing is deleted, other apps stay. If that file wasn't copied, the mod hears phone-kit's app list and tells the player.
- **Big collections** (user, 2026-12-29). Home lists only the vehicles that aren't parked (with five or fewer, all of them), then the lots side by side, each with its picture. All Vehicles has the rest, by lot, name, type or newest.
  Left and right go along a strip (`data-lane` in `sdk/phone.js`; up and down treat it as one row and come back to where you were in it) or to the next group (`data-group`). They're the game's own menu actions, like
  up and down, so they follow the player's bindings: no key of ours, and none named on screen.
- **Pictures of vehicles** (user, 2026-12-29): the game's studio pictures of its models. We ship none. The status names each vehicle's model, the app's script asks for them (`rgvi.pictures.want`), and `rgvi-pictures.asi` reads them from the
  player's own `data\ttdb\ui\ttdb_ui.ttpf` (`GRID_SML_L_VEH_<MODEL>`) and writes `apps/sunshine/cars/<model>.jpg`, once. It finds the game's folder by the files the game has open, whatever runs it. 279 of our 327 models have one;
  trailers, trains, farm gear and the like keep the drawing of their kind, and so does everything if the file isn't found. They show the model, not your paint and parts: the game has no picture of those.
- Left out of phone-kit's: text fields and typing, raw mode, file access, moving money, the clock.
- Budgets shared with other mods: 32 added tiles (8 before VISE 0.6.0), 16 VISE pictures. Memory measured with phone-kit's
  host (2026-12-22): about 80 MB in use, 200 MB reserved, from the first time an app is opened until the game ends.
- Testable without the game: `rgvi-phone-host.exe --vise <folder>` takes the script's JSON lines on stdin
  (`{"t":"open","app":"sunshine"}`, `pad`, `reply`); `--render <app> --demo --pad "down,a"` writes frames to disk (with captures, not the stream).
