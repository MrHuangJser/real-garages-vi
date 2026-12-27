"""tools/binaries.py: a release takes over the plugins whose source didn't change, and builds the rest. Offline, in a throwaway repo.

  python tests/binaries_test.py
"""
import json
import pathlib
import subprocess
import sys
import tempfile
import zipfile

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent / "tools"))
import binaries as b

passed = failed = 0


def check(what, ok):
    global passed, failed
    passed, failed = passed + bool(ok), failed + (not ok)
    if not ok:
        print("FAILED:", what)


def git(root, *args):
    subprocess.run(["git", "-c", "user.name=t", "-c", "user.email=t@example.com", "-c", "core.autocrlf=false", *args], cwd=root, check=True, capture_output=True)


def commit(root, files):
    for path, text in files.items():
        (root / path).parent.mkdir(parents=True, exist_ok=True)
        (root / path).write_text(text)
    git(root, "add", "-A")
    git(root, "commit", "-q", "-m", "x")


def release(root, tmp, number, zips, verified):
    """What the workflow does: plan, build, record, zip. A build's bytes differ every time, as real ones do."""
    build = root / "plugin" / "build"
    build.mkdir(exist_ok=True)
    wanted = {n: b.inputs(root, n) for n in b.BINARIES}
    taken = b.take_over(wanted, zips, lambda p: verified.append(p.name), build / "reused")
    (build / "reused.json").write_text(json.dumps(taken))
    for name in b.BINARIES:
        (build / name).write_text(f"{name} built in release {number}")
    b.record(root, f"commit{number}", f"run{number}")
    path = tmp / f"{number}.zip"
    with zipfile.ZipFile(path, "w") as z:
        z.write(build / "BUILDS.json", "BUILDS.json")
        for name, (place, _, _) in b.BINARIES.items():
            z.write(build / name, place)
    return path, json.loads((build / "BUILDS.json").read_text()), sorted(p.name for p in (build / "new").iterdir())


with tempfile.TemporaryDirectory() as t:
    tmp = pathlib.Path(t)
    root = tmp / "repo"
    root.mkdir()
    git(root, "init", "-q")
    source = {p: f"source of {p}" for p in b.COMMON + [s for _, _, own in b.BINARIES.values() for s in own if s != "phone/host"]}
    commit(root, {".gitignore": "build/\n", "mod.luau": "1", "phone/host/src/main.rs": "main", **source})
    everything = sorted(b.BINARIES)
    b.print = lambda *a, **k: None  # record prints its table

    before = tmp / "0.zip"  # a release from before BUILDS.json
    with zipfile.ZipFile(before, "w") as z:
        z.writestr("plugins/rgvi-jammer.asi", "old")
    seen = []
    one, builds1, new = release(root, tmp, 1, [before], seen)
    check("nothing to take over: all are built", new == everything and not seen)

    commit(root, {"mod.luau": "2"})
    two, builds2, new = release(root, tmp, 2, [one, before], seen)
    check("only the scripts changed: nothing is built", new == [])
    check("and the files stay the same, with where they came from", builds2 == builds1)
    check("each was verified", sorted(seen) == everything)

    commit(root, {"plugin/rgvi_loadout.cpp": "changed"})
    three, builds3, new = release(root, tmp, 3, [two, one], [])
    check("one plugin changed: only that one is new", new == ["rgvi-loadout.asi"] and builds3["rgvi-loadout.asi"]["commit"] == "commit3")
    check("the others keep their hash", all(builds3[n] == builds1[n] for n in everything if n != "rgvi-loadout.asi"))

    commit(root, {"phone/host/src/main.rs": "changed"})
    _, _, new = release(root, tmp, 4, [three], [])
    check("the phone host's folder counts as its source", new == ["rgvi-phone-host.exe"])

    commit(root, {"plugin/rgvi_loadout.cpp": source["plugin/rgvi_loadout.cpp"], "phone/host/src/main.rs": "main"})
    _, builds, new = release(root, tmp, 5, [three, two], [])
    check("a change taken back finds the older file", new == [] and builds == builds1)

    commit(root, {"plugin/toolchain.txt": "another compiler"})
    _, _, new = release(root, tmp, 6, [three, two, one], [])
    check("other build tools: all are built", new == everything)
    commit(root, {"plugin/toolchain.txt": source["plugin/toolchain.txt"]})

    bad = tmp / "bad.zip"
    with zipfile.ZipFile(one) as z, zipfile.ZipFile(bad, "w") as w:
        for n in z.namelist():
            w.writestr(n, b"swapped" if n.endswith("jammer.asi") else z.read(n))
    try:
        release(root, tmp, 7, [bad], [])
        check("a swapped file stops the release", False)
    except SystemExit:
        check("a swapped file stops the release", True)

    def refuse(path):
        raise subprocess.CalledProcessError(1, "gh")
    try:
        b.take_over({n: b.inputs(root, n) for n in b.BINARIES}, [one], refuse, tmp / "x")
        check("no attestation stops the release", False)
    except subprocess.CalledProcessError:
        check("no attestation stops the release", True)

print(f"{passed} passed, {failed} failed")
sys.exit(failed > 0)
