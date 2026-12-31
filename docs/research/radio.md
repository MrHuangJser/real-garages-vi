# The car radio

2026-12-30, build 1.0.2.1. Decompiled, with the meanings read from the code; **little of it has been seen in game**.

**Why it changes on a teleport:** the game retunes a playing radio to the next station when the current one's signal is 0, and forgets the choice. A new car (Rafi's fresh ones, a menu's spawn) has a radio of its own: the station comes with the car, on or off by chance.
Neither our mod nor Kerosene made any radio call. Ours now reads it before and puts back only what differs (`_shop_radio`).

- **The radio** is vehicle component `6E24E5B7`, +0x70: station +0x1C0, on +0x3D7, state +0x38C (1 start, 2 playing, 3 retune, 5 stop).
- **Retune:** 0x144E7D6D0, while playing, asks 0x140300540; if true, the next station (0x142433A50) and state 3. True when the station is locked, or its signal (station +0x644) is 0.0. The signal starts at 1.0 (0x141984410) and audio rules write it (0x1407ABA20). A guess: those follow the place you're in.
- **The hiccup:** 0x144E7D710 is checked while playing; one failure (radio off, no power, a vehicle value at +0x2B4 over a limit) stops the sound and it starts again. The component's teardown and setup (0x1420F9AE0, 0x141905B10) do that too; station and on/off are written down (0x1409C8C20) and read back. Whether a far move sets either off isn't known.
- **A new car:** 0x140224C20 picks on or off. 0x140AD8590 can carry the last station over, if the tunable at 0x14AAF2FB0 is above 0 (0 in the file).

## The clock moves the radio (2026-12-30; read in the code, a changed song heard by the user)
`SET_CLOCK_TIME` skips every station along by the game time that passed, if it is 300 s or more (tunable `E6AD2845`): forward by the difference, **backward by 24 hours less the difference**. So 19:01 to noon and back is 24 hours of radio.
- **To hold it:** native `0x6ECB2086C9366752` (`->`, rage.tools: `_CALL_AUDIO_MANAGER_REQUEST`) right before the jump. It sets radio+0x977, which calls off the next skip, once. Before a smaller jump it stays set and takes the next real one.
- The way: 0x143CDE5E0 -> 0x141AB9B20 -> 0x141AB9C80 -> 0x14243D270 (the flag) -> 0x14243D2D0 adds to each station's +0x3A8, except frozen ones (+0x650).
- `PAUSE_CLOCK` alone skips nothing. The song: `GET_CURRENT_TRACK_SOUND_NAME` (`u32->u32`), `_GET_CURRENT_TRACK_TIME` (`u32->f32`), by station.
- A big jump also calls 0x145827610 and 0x1458275D0 (playing sounds and the score: a guess); the native doesn't hold those.
- **Daylight without the clock: not found.** The sky (0x1454FFCD0) and a light factor (0x140497170) read the clock themselves. `MISC::_SET_SCRIPTED_ENVIRONMENT_TIME_BLEND` moves the real clock, `PED::_SET_POP_CLOCK_TIME_OVERRIDE` is only for time windows.

## Natives (all under `AUDIO::`)

| Native | Handler | Signature |
| --- | --- | --- |
| `_GET_ENTITY_RADIO_STATION` | 0x144BF40D0 | `h->u32` (0: none) |
| `_GET_ENTITY_RADIO_IS_ON` | 0x144BF3FF0 | `h,b->b` (true: the flag itself) |
| `_CHANGE_ENTITY_RADIO_STATION` | 0x144BF27C0 | `h,u32,b,b->b` (the third: unknown, false) |
| `_TURN_ENTITY_RADIO_ON`, `_OFF` | 0x144BFA5C0, 0x144BFA550 | `h,b->b` |
| `IS_RADIO_RETUNING` | 0x144BF66A0 | `->b` |
| `_SET_ENTITY_RADIO_VOLUME` | 0x144BF8A10 | `h,f32,b->b` |

- The last flag stays false: true files it under an owner whose entries can be cleared when the car becomes the player's (0x1406E2F30).
- Turned on without a station, the radio picks one itself: set the station first.
- A station without signal at the new place would be retuned again. Holding it takes a hook on 0x140300540 (starts `56 57 53 48 83 EC 20 48 89 D7 48 89 CB E8 FE 35`); only if the log shows it's needed.
- Ruled out: 0x140605A10 (another sound's radio, not the player's).
