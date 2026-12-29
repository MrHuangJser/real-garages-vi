-- The dev tools app's switches. Installed only by tools/install.ps1 -Dev, never part of a release: without this file no
-- dev call is answered. Turn on what a session needs and install again; the app shows only what's on.
return { tools = {
	mark = true, -- Mark this spot: logs where you stand and face, for a new lot or any fixed spot
	near = true, -- Vehicles near me: logs every vehicle around you and whose it is
	trespass = true, -- Trespass check, on or off: shows whether the game counts you as trespassing (real_garages_trespasslab)
	worst = true, -- Worst case: your land vehicles become the biggest each space takes. Back up the save first
	hide = true, -- Hide vehicles on the lots, on or off, whoever's they are: for pictures of the lots
	room = true, -- Measure spaces, on or off, and Measure this gap: how much room there is (real_garages_roomlab)
	loot = true, -- Add loot to trunk: a bag with three kinds of loot in the vehicle beside you (real_garages_lootlab)
	lang = true, -- Accented letters, on or off: test lines in French, Spanish and Chinese in Rafi's fonts (real_garages_langlab)
	slots = false, -- Place slot here / Reset slots: spaces on the lot you're at, kept in the mod's storage
	bay = true, -- Put Rafi's bay here / back to default
	messages = false, -- Replay Marv's messages: they all arrive again
	driver = false, -- Let the driver go: Marv offers him again
} }
