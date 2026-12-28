# Scuba gear on boats (2026-12-27, 1.0.2.1)

A player asked for scuba gear on boats. **The game has it as a part:** 18 boats take a loose cargo load (slot `F225A922`) with gear you can use, and the Sea Enchantress and the Fortune have one other part each.
Fitting the part puts it on the boat; a look saves it like any other part. **In game only where it says so**, the rest is read in the files or the exe.

## What the gear is
- One model: `prop_am_equipment_diving_01a` (`682CA9380A26A84B`). Tanks (`prop_am_tank_scuba_*`) and fins (`prop_am_wetsuit_fin_*`) have no interaction of their own: only for show.
- **In game** (user): gear from a mission's Sea Enchantress worked. Ped config flag 206 read true and `PED::_GET_PED_UNDERWATER_BREATH_REMAINING` (`h->f32`) went from 68 to 1,200 seconds.
- **In game:** an ordinary Sea Enchantress has none. Of the 12 parts tried on it, only `C0213A93` and `E226E309` made that model, the two the files name.
- **`C0213A93` isn't reliable** (user, the same day): in a second test and when fitted by itself it brought its cooler, first-aid bag, chips and the tanks for show, but no usable gear. Why isn't known. `E226E309` had it in both tests, so that's the one the mod sells.
- **`E226E309` works** (user, the same day): fitted to an ordinary Sea Enchantress in place of its cargo, in free roam: into the scuba gear, a dive, back on board and into their own clothes again. (The lab said "no usable gear on deck" 3 s after fitting it: its check is no proof.)

- **The part being on doesn't mean the gear is there** (user, the same day): the game says the part is on within 0.5 s, but its objects only came while `rgvi.cargo` was still sent every frame. Stopped at 0.5 s: part on, nothing on deck. For 3 s: there.

## Parts that bring it

| Boat | Part, slot `F225A922` unless noted |
| --- | --- |
| bombora | `16D76531` |
| calder | `3970AD1B`, `8BF46C7B`, `EB7DC93A`, `EE44D1E3` |
| clarion | `2E12E63E` |
| dibnah | `14C012BD`, `39D2B51C`, `5D07DE0C` |
| dinghy | `2249F1DB` |
| hemming | `07AE7C46`, `6ED42DF3` |
| lurepredator | `6D08E7FC`, `F6FC814A` (the gear and nothing else) |
| marquis | `8D77E025` |
| nepa | `125B2DAB` |
| rhode | `7B9F883B` |
| seaenchantress | `E226E309`; `C0213A93` (Exterior Props, `232D2B5F`) |
| shasa | `998FBFE4` |
| skivvy | `BD1A39B0` |
| speeder700gt | `92E9EF26` |
| squalo | `27C16F4A`, `663A971A`, `AFEAB9F3` |
| tao | `D5FB47D8` |
| torlan | `151A7914`, `DA58C4A8` |
| yakuruna | `2D626C35`, `4B907B2D`, `E06BA8E3` |
| fortune | `4C62F0A8` (Interior Props, `AC89920D`), two of them |

None: airgator, blade500, cretacean, flatdeck, pontoon, seacab. Most loads bring other things too: beer, ammo, on some a lockbox to rob (`prop_am_rob_lockbox_yacht_*`).

## Where things sit (read in the files, 2026-12-27)
- **Every object has a fixed place in its own load:** right, ahead, up in metres from the boat's middle. Another load or decoration doesn't move the gear (user saw it in another spot: that was another part's gear).
- **Two loads can put things in the same place.** Sea Enchantress: `E226E309`'s gear at (1.63, -3.93, 1.45), the coolers of `C0213A93` at (1.49, -3.74, 1.45) and of `4362B892` at (1.63, -3.66, 1.45). `C0213A93`'s own gear is at (-1.64, -6.21, 1.9).
- **A boat has separate places for parts, which go together:** loose cargo (`F225A922`), Interior Props (`AC89920D`, all 19 boats have some), Exterior Props (`232D2B5F`: Sea Enchantress, Hemming, Lure Predator, Shasa), and on some Roof Attachments, Utility Rack,
  Interior Accessories. The mats, tanks and fins on a Sea Enchantress are Exterior Props, `C0213A93`; the gear and the decoration can be on together.
- In some loads objects share a group with an index and a count: only one of them is there at a time (`E226E309`: wallet, beer or pills). Lockbox and gear have no group.
- The gear of `C0213A93`, dibnah `14C012BD` and `39D2B51C`, yakuruna `2D626C35` and `E06BA8E3` has a condition (`5EB432B3`: true, false) the others' hasn't. `C0213A93`'s isn't always there, so the mod sells none of the five; that the condition is why is a guess
  (its chips have it too, and were there).

## The vape
`prop_am_tobacco_dripvape_01a` has the Driip Vape (item `DBECA8C0`) in its record. Always in calder `8BF46C7B`, cretacean `12A2DA42`, dibnah `5D07DE0C`, flatdeck `658A1A83`, hemming `1267881D`, pontoon `91FCA153`, yakuruna `2D626C35`;
one of two or three choices in blade500 `56F2AD85`, bombora `54A7FD57`, calder `F4ED962B`, dinghy `5DB5E384`, lurepredator `D3377816`, skivvy `FAC1AC07` and `BD1A39B0`, torlan `DA58C4A8` and `151A7914`.
So the boat of ours that kept coming back with one (user) most likely had such a load in its look.

## Where it's read
- A part's effect `8F58F964` names a decor set (`levels.rpf`, `556668319cf984ab.rpf`, models by joaat); `0C66F5EE` names an object set (`data.rpf`, `466d2888d8adac3f.zmt`, models by 64-bit hash). 207 of the 208 loose cargo loads for boats use only the second.
- What an object does goes by its model: `data.rpf`, `a9b703374090dbe0.zmt`. The gear's record names no item, only the label "Scuba Gear" and two interaction slots.
- **Scripts decide what the gear does:** one compares the model with `682CA9380A26A84B` and gives the prompts "Clothes" and "Take Tank". Using it puts on the scuba outfit and fills the breath, on some paths with a speargun; again takes it off. "Take Tank" refills.
- **Flag 206 is the air supply:** 0x1450EA720 tests it and 0x140A78F00 then answers 20 x 60 = 1,200. `PED::SET_ENABLE_SCUBA` (0x144BE3170) only writes bit 29 at +0x238 of a ped component; not needed.
- Presets with the gear: squalo `6B8CD4BA` ("Typhoon Squalo"), seaenchantress `45FA9AE9`, fortune `B91B407B`, torlan `ACED8369`, yakuruna `F8C1C329`, calder `D0249222`, hemming `7E6E910A` `9C1F4ABA` `78828381`,
  lurepredator `7C422A43` `75E76613` `41E1BC3E` `A9093B99` `FE6CE65B` `E4BA05C8` `58EA4C00`.

## Not known
- In game: whether it's there after a delivery. On its slip, made anew after it was removed, it is. **After a load it is** (user, 2026-12-27: a Torlan with `DA58C4A8`, made anew from its look, gear usable).
- Whether the same model in decor sets (airgator `9DBEB9FE`, bombora `B1B7A669`, seaenchantress `EF1F1D28` and `F17621D6`) can be taken.
- How deep you can dive with it.

- Whether the gear works as an object of our own, without a load: the game's script goes by the model (`PLAYER::_ADD_INTERACTION_ENTITY_MODEL`), so `prop_am_equipment_diving_01a` made and attached by us may give the prompts. Then any boat could have it, anywhere on deck.

## Reading objects
- `_GET_ENTITIES_NEAR_POINT` with type 3 lists objects, `MISC::_GET_OBJECT_FROM_INDEXED_ITEM` gives the handle. Their model is the 64-bit hash (`vise.mm3_64` of the name), not joaat.
- `_GET_ENTITIES_FROM_PROP_SET(set, itemset, 0, false, false)` works as `h,i32,u64,b,b->i32`; a vehicle's sets come from `PROPSET::_GET_VEHICLE_PROP_SET` (`h,i32->h`, places 0 to 7).
- Props of a load just taken off can linger: wait until they're gone before counting the next one's.
