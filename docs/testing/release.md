# Testing: After a refactor; before a release

How to run these, and what to do when one fails: [TESTING.md](../TESTING.md). Numbers never change; a new step gets the next one overall.

32. **Uninstall** (before a release only). Remove the mod's files and load the save: the game works, no Marv in
    the phone's Messages or Contacts, no stray markers. Make a new save. Put the mod back: the save from
    before is as it was, and the one made without the mod has no Sunshine company in it.
38. **After code was moved around** (a refactor). `vise.log` has both "loaded" lines and no "failed" or "error" afterwards. Then once
    through everything: register, buy, Spending, Set GPS, the stick scrolling the app; a car on its space, taken out, left
    standing, sent home; a delivery, a repair near you, a wreck replaced; Marv's text; a visit to Rafi's (a part, a preset, a preset that
    needs a fresh car, repair, lights, leaving); save, load, all the same.
