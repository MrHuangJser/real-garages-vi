# Has the player finished the story?

Build 1.0.2.1, image base 0x140000000. Read in the code 2026-12-26 and checked against the headers of 17 different saves. Read from a script
in the running game the same day: 2.97, 99 and 100 on saves near the start, just before the ending and after it, right from the load on.

**The answer: the game's own story percentage.** It passes 99.9995 only once the story is over. The save code makes the same test: until then a
save shows the story percentage, afterwards the overall one, which is why the number on a save drops after the ending.

## The two numbers

Float stats. An id is three u32 values in a row (12 bytes), built at startup by `0x1432F00F0`:

| At | Id | What |
|---|---|---|
| `0x148568710` | `D3526971`, `AE6E9C22` (joaat "story"), `5B5EEFFE` (joaat "story000") | story % |
| `0x148568700` | `D3526971`, 0, `5B5EEFFE` | overall % |

- The test: `0x142897000`, more than the float at `0x146162B50` (0x42C7FFBE, about 99.9995). `0x14289C460` picks which number a save shows.
- From a script: `STATS::STAT_ID_GET_FLOAT`, `"buf,buf->b"`: the id, then the float it writes. False and 0 when there's no such stat. The id's third
  value goes through a lookup (`0x140CA3670`): give it "story000". "currentgamemode" (`D609028B`) works too, but not for a moment during a load.
- Give it a pointer, never a hash: the `STAT_ID_*` calls read the id from memory. Kerosene's notes have `STAT_ID_IS_VALID` crashing the game.

## In a save's header

The u32 at +0x18, made by `0x1428BB570` (no arguments, only reads: a plugin could call it if the script way fails):

| Bits | What |
|---|---|
| 0-7 | game mode |
| 8-17 | index of the title |
| 18-24 | story %, times 1.27, at most 126; **127 only when complete** |
| 25-31 | overall %, the same way |

All saves from before the ending had 126 or less, the ones after it 127. All of those come from one playthrough and one ending. Nothing in the code
looks at which ending it was.

## Not good enough

- Overall % and what the player owns: they don't say whether the story is over.
- The save's title (`0x14289E150`, from the stat "lastmissionname"): by its name it changes with the next mission played.
- The active story steps (`vise.story.flow_active_node`): 16 are there only after the ending, but some may be side jobs or one ending's own.
- `_GET_PERSISTENT_HASH_ACTIVE`, `UNLOCK_IS_UNLOCK_FLAG_SET`: lookups by hash, no key for the ending found. `_MARK_GAME_MODE_COMPLETE`: no flag seen.
- `0x1478CCD80`, `0x1478B48A0`, `0x1478B49E0`: only filled while saving.
