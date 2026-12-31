# Release files and plugins

How the zip is built, and where plugins find their files.

## Release files (2026-12-26)

Players should be able to check where the plugins and the phone host come from without taking anyone's word for it, and a file that didn't change should keep its hash.

- **GitHub builds them.** A version tag starts `.github/workflows/release.yml`: it builds from the tag's source, makes the zip and leaves it in a draft release, which the maintainer checks and
  publishes. The zip and each newly built file get GitHub's attestation: signed proof of the commit and the run that made it.
- **Built once.** `tools/binaries.py` hashes what each file is built from: its own source, `plugin/build.cmd` and `plugin/toolchain.txt` (the VISE SDK's commit and the Rust version). The same as in one of the
  last 10 releases: that release's file is taken over, if its attestation holds. A new Visual Studio on GitHub's side alone doesn't rebuild anything. So even a comment in `build.cmd` rebuilds all five.
- `BUILDS.json`, in the zip, lists each file's SHA-256, what it was built from, the commit and the run. 0.20.0 and older have none, so the first release after it builds all five.
- A newly built file comes from another compiler than the one on the maintainer's PC, so it's tried in game from the draft before it's published.
- The build job can't write to the repo or sign; a second job without any of our code does that. Actions are pinned by commit.
- **Announced on Fluxer** (2026-12-28, user): `.github/workflows/announce.yml` posts the notes with a ping to everyone when a release is published, up to 3,500 characters and a link to the rest. A plain message, not an
  embed: Fluxer shows tables only there. Apart from the release itself, so a post that fails never holds one up. The webhook's address is a GitHub secret.

## Where the plugins find their files (2026-12-30)

With `enable_plugin_watch = true` in `vise.ini`, VISE runs plugins from copies in `plugins\.vise-hot`, so a rebuilt one can be swapped in while the game runs. It's off by default, but VIper's mod manager turns it
on for everyone (GitHub issue 18: no Sunshine app, and settings nobody read). A plugin that looks for something beside itself (`rgvi_phone`, `rgvi_loadout`, `rgvi_pictures`) steps out of a folder of that name first. New ones have to do the same.
**A plugin swapped in the running game** (a changed file in `plugins`): VISE stops the old copy, which stays in memory, and takes no message from it any more. So `rgvi_phone` waits for its reader thread before it lets go of VISE (without that the game could crash), and the new copy sends
`{"t":"plugin"}` on `rgvi_phone.host`: the phone script closes an open app, whose host is gone, and it can be opened again at once.
