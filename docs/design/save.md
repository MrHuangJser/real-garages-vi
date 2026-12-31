# The save

What a story save keeps of Sunshine, and what uninstalling leaves.

## Data model

Lots are in `lib/real_garages_data.luau` (VISE Luau has no file reading, so data is a Luau table; editing it is still
an edit, not a build): id, name, price, kinds, radius (how close you must be to register there), slots as
`{ x, y, z, heading }` (radians). The dev tools app (`dev/scripts`, 2026-12-22, before that in
Sunshine's About page) marks spots and places slots in game and logs the lines to paste. It has its own tile, shows only the
tools switched on in `real_garages_dev.luau`, and sits outside `mod/`, so a release can't include it.

**Every save has all of its own records (2026-12-23, user: no master file), packed as small as they go (2026-12-24, user: one final format, one conversion).**
VISE keeps named blobs of 4096 bytes in each story save, 16 names for all mods together. So everything goes in one blob for as long as it fits:

| Blob | What | Room |
|---|---|---|
| `Real Garages VI` | LLC, lots, vehicles, their looks, Rafi's receipts, Marv's messages, spending | about 37 vehicles with everything; 964 bytes at worst without the vehicles |
| `Real Garages VI 2`, `3`... | looks only, when the first is full | 40 or more looks each |

All 72 spaces of today, each at its longest, take six names at most; 100 vehicles at their longest fit. The next name is asked for before it's needed (one first asked
for late can be refused until the next load). `tests/save_test.luau` measures all of this. The format is at the top of `_records`:

- The first blob is a mark, a check, and numbered parts (company, vehicles, looks, mail, spending, receipts for other cars, license plate texts, an order under way, which of Marv's texts are wanted, what's in the trunks), each written in bits.
- **What a part says never changes. Something new gets a new part, with the next number.** A version that doesn't know a part writes it back as it was. A number of 128 or more means the save makes no
  sense without it: an older version then says so and leaves the save alone. So no later version needs code for the ones between.
- Words, models and vehicle parts are written as their place in a list (`_codes`, `_partcodes_*`). Those lists are only added to, at the end. What isn't in them is saved in full.

**Looks.** Parts that go on the same vehicles stand side by side in the list of 53,827 (`tools/gen_partcodes.py`; since 0.30.0 every part we know of, sold or not, so that a page added within 0.30.x never needs a new place), and a look is the set of its parts' places, the middle one first, then each half the same way
(binary interpolative coding). Real builds of about 140 parts take 85 bytes on average and 155 at most; four bytes a part would be 565. A look goes by its id, a hash of its parts: what comes back is right, or it isn't used.
A look that can't be used right now (its blob wasn't read, or a newer version wrote it) stays in the save as it is, and the car made without it never replaces it. If a look is gone for good,
the car is made with the preset it was last given, for free, and without a tracker. Back to Factory Look still pays back the parts.
A look has one part a slot (2026-12-25). The game's list can name two for one slot (a Venturas BLVD Elegy fresh from its preset: two in its engine bay), and put back on they took turns for 5 s. Saving keeps the one that shows (checked against the preset's own record: right in all nine slots seen); a look saved before that settles on one, maybe the wrong one, and buying the preset again puts it right (`Looks.one_a_slot`).

**The game can save between two of our writes.** The first blob is written in one go, so it's always whole. Looks go in the others before the first one names them, and leave only once it doesn't.
A blob VISE couldn't read (`not_read`) is never written over: if it's the first, Sunshine stays closed until the next load.

**No names left** (other mods have all 16): Sunshine is closed and says why. When only a further one can't be had, what fits still saves. Sunshine writes first and charges after, so a change
that doesn't fit costs nothing. Rafi's book and the car's new look are written after the payment, so he
asks first whether the biggest look there is would still fit (`Records.room`, 460 bytes), and doesn't take the money otherwise.
When every blob is full the oldest payments in the Spending list go first, then Marv's oldest texts; totals, vehicles and receipts never do.

**Saves from older versions** (0.2 to 0.20.0-beta.2): the ledger was text in the same blob, looks were in one file for all playthroughs and Rafi's receipts in another (`scripts\.data`). Loading such a save brings
everything over, a few looks a frame because VISE limits a script's steps; it's in the new format from the next save the player makes. The old files are only read, and stay, so other old saves can still be loaded.
What was bought at Rafi's was listed there too; only the totals come over, as nothing ever showed the list. **Going back to an older version:** it says the records can't be read, and leaves them alone. That goes for the 0.20 betas too, once a save names a lot they don't know (Marv's listing is enough; seen with beta.4, 2026-12-26).

**Release lines** (2026-12-26): every version from 0.20.0 to 0.29.x can go back to any other of them, down to 0.20.0; 0.30.0 starts the next line, and so on. A save from a newer line may not open in an older one. So within a line nothing is added
to the lists a save writes as numbers (`_codes`, `_partcodes_*`), and no lot is added: those wait for the first version of the next line, whose notes say to back up saves first. New save parts (numbers under 128) are fine at any time: an older version keeps them as they are.
`tests/release_line.py` holds every release to this: the lists are compared with the line's first full release, and made-up and real saves have to read the same in that release's own code and come back whole.
From 1.0.0 on, a line is everything with the same first number. The first version of a line has `tools/rollback_notice.md` on top of its release notes.
The formats tried on `refactor` on 2026-12-23 were never released or installed, and aren't read.

**Many saves** (checked against VISE's `save_blob.cpp`, with a model of its rules in `tests/save_test.luau`): every slot holds a whole copy, so loading any, saving over any, and copying or swapping save
folders with the game closed all give back what that slot was saved with. The game keeps blobs it doesn't know: a slot saved over with the mod off still has the Sunshine records it had before. Another
playthrough's are known by the story's id and cleared; an older ledger without that id isn't.

What's left outside the saves (`vise.storage`) isn't records: where out vehicles were last seen, for a script reload (one playthrough's, thrown away for another), whether Rafi's was open, and the dev tools' marks.

`said` remembers which of Marv's texts have been sent. The words are never in the save. A text keeps only what it names (a model's name or a standout's preset hash, a lot's id), so it still reads right when
the vehicle is gone. The newest 8 are kept.

**Rafi's receipts** (what was spent on a car, and how much of it in cash) are kept by Sunshine's car id and model (`ss:22:mule`; `game:<model>` for a car only the game registered). His script asks the main one for them
(`real_garages.receipt`, `receipt_set`), which holds the save. They go when the vehicle is taken off the books. Up to 0.20.0-beta.2 one file of his script had every playthrough's (`1a2b3c4d:ss:22:mule`): a save's own come over at its first visit.
An entry from up to 0.14.0 has no playthrough id. It
doesn't say whose it is and is worth a refund, so it's carried over only when something in its log is on the car, and stays
unused otherwise.

- **A new game starts empty** (2026-12-23). It loads no save, so the ledger of the story before stayed loaded and went into the new one's saves. The game has a random id per story,
  kept in its saves (research/m0-money-values-saves.md): `rgvi-loadout` 2.5.0 reads it (`rgvi.story.ask`, `rgvi.story`), the ledger keeps it (`story`, folded to 8 hex digits), and another
  id four answers in a row (about 8 s, world loaded) means a new game (`Session.check_story`). A ledger without an id takes the current one. Nothing else is touched: the older
  story's saves have their own records. Without the plugin there's no check.

## Save safety: zero footprint

Uninstalling the mod must leave every save exactly as playable as if the mod had never been there.

- **Mod state lives in the story save, in VISE's save blobs** (`vise.gameui.save_set`, ours alone, ignored and kept by the game;
  see research/m0-money-values-saves.md), so it goes back with the save. Nothing in the game's own data, and nothing about a playthrough in files of ours.
- **The mod never touches save files directly.**
- **Money is final, like the game's own purchases.** Check everything first, charge last, refund at once if the last
  step fails. A quit without saving puts back both the money (the game) and our ledger (the save blob).
- **Uninstalling (decided 2026-12-17):** (1) now: say plainly that registered vehicles live in the mod; their records
  stay in the save, unread, and reinstalling brings them back as they were. (2) later: a "close the business" flow in
  the app that hands the vehicles out one by one so the player can put them in the game's own garages. (3) maybe,
  someday: hand them to the game's own garage system (needs research, touches the game's data).
- **Unsaved progress must match the game.** If the player pays a fee and quits without saving, the cash comes back
  in their save, so the mod's record of that purchase must roll back too. The mod keeps committed state (matches the
  last game save) apart from pending state (since then), and promotes pending only when the game saves. Vice Life
  has exactly this gap (its ownership is per game folder and survives a quit without saving): we must not.

Settled in M0 (research/m0-money-values-saves.md): the game's own phone texts stay in the save for good, so Marv never
uses them (his conversation in Messages is VISE's, in memory). The save blob reverts with the save and is kept, unread, when the mod or VISE is gone.
