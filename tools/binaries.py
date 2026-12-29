"""The release's plugins and phone host: built once, then the same files in every release until their source changes.

  python tools/binaries.py plan --repo <owner/name>   # before building: takes over what an earlier release has, says what's left to build
  python tools/binaries.py record                     # after building: puts those back and writes plugin/build/BUILDS.json

GitHub runs both (.github/workflows/release.yml). BUILDS.json goes in the zip: each file's SHA-256, what it was built from, and the
commit and run that built it. A file is only taken over if GitHub's attestation says that workflow built it.
"""
import argparse
import hashlib
import json
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile
import zipfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
WORKFLOW = ".github/workflows/release.yml"
LOOK_BACK = 10  # releases

COMMON = ["plugin/build.cmd", "plugin/toolchain.txt"]
# file: (its place in the zip, build.cmd's target, its own source)
BINARIES = {
    "rgvi-jammer.asi": ("plugins/rgvi-jammer.asi", "plugins", ["plugin/rgvi_jammer.cpp"]),
    "rgvi-loadout.asi": ("plugins/rgvi-loadout.asi", "plugins", ["plugin/rgvi_loadout.cpp"]),
    "rgvi-perf.asi": ("plugins/rgvi-perf.asi", "plugins", ["plugin/rgvi_perf.cpp"]),
    "rgvi-pictures.asi": ("plugins/rgvi-pictures.asi", "plugins", ["plugin/rgvi_pictures.cpp", "plugin/ttpf.cpp", "plugin/ttpf.h"]),
    "rgvi-phone.asi": ("plugins/rgvi-phone.asi", "plugins", ["plugin/rgvi_phone.c"]),
    "rgvi-phone-host.exe": ("plugins/rgvi-phone/rgvi-phone-host.exe", "host", ["phone/host"]),
}


def run(*args, cwd=None):
    return subprocess.run(args, cwd=cwd, check=True, capture_output=True, text=True, encoding="utf-8").stdout.strip()


def sha256(path):
    return hashlib.sha256(pathlib.Path(path).read_bytes()).hexdigest()


def inputs(root, name):
    """One hash over git's own ids of everything the file is built from: line endings and dates don't matter."""
    ids = [f"{p} {run('git', 'rev-parse', f'HEAD:{p}', cwd=root)}" for p in COMMON + BINARIES[name][2]]
    return hashlib.sha256("\n".join(ids).encode()).hexdigest()


def take_over(wanted, zips, verify, into):
    """wanted: {name: inputs}. zips: earlier releases, newest first. Returns {name: its BUILDS.json entry}."""
    taken = {}
    for path in zips:
        if len(taken) == len(wanted):
            break
        with zipfile.ZipFile(path) as z:
            if "BUILDS.json" not in z.namelist():
                continue
            builds = json.loads(z.read("BUILDS.json"))
            for name, want in wanted.items():
                entry = builds.get(name)
                if name in taken or not entry or entry["inputs"] != want:
                    continue
                data = z.read(BINARIES[name][0])
                if hashlib.sha256(data).hexdigest() != entry["sha256"]:
                    raise SystemExit(f"{name} in {path} isn't the file its BUILDS.json names")
                into.mkdir(parents=True, exist_ok=True)
                (into / name).write_bytes(data)
                verify(into / name)  # stops everything if it fails: a released file nobody can vouch for needs a person
                taken[name] = entry
    return taken


def earlier_releases(repo, folder):
    """Downloads one at a time, so a match in the newest needs no more."""
    listed = json.loads(run("gh", "release", "list", "--repo", repo, "--exclude-drafts", "--limit", str(LOOK_BACK), "--json", "tagName"))
    for tag in (r["tagName"] for r in listed):
        to = folder / tag
        run("gh", "release", "download", tag, "--repo", repo, "--pattern", "real-garages-vi-*.zip", "--dir", str(to))
        yield from to.glob("*.zip")


def plan(root, repo):
    build = root / "plugin" / "build"
    reused = build / "reused"
    if reused.exists():
        shutil.rmtree(reused)
    build.mkdir(parents=True, exist_ok=True)

    def verify(path):
        run("gh", "attestation", "verify", str(path), "--repo", repo, "--signer-workflow", f"{repo}/{WORKFLOW}")

    with tempfile.TemporaryDirectory() as tmp:
        taken = take_over({n: inputs(root, n) for n in BINARIES}, earlier_releases(repo, pathlib.Path(tmp)), verify, reused)
    (build / "reused.json").write_text(json.dumps(taken), encoding="utf-8")
    for name in BINARIES:
        print(f"{name}: {'taken over from ' + taken[name]['commit'][:7] if name in taken else 'to build'}")
    lines = [f"{t}={str(any(BINARIES[n][1] == t and n not in taken for n in BINARIES)).lower()}" for t in ("plugins", "host")]
    if os.environ.get("GITHUB_OUTPUT"):
        with open(os.environ["GITHUB_OUTPUT"], "a", encoding="utf-8") as f:
            f.write("\n".join(lines) + "\n")
    print(*lines)


def record(root, commit, run_url):
    """Files taken over replace what the build made (build.cmd makes all four plugins at once). New ones are copied to build/new."""
    build = root / "plugin" / "build"
    taken = json.loads((build / "reused.json").read_text(encoding="utf-8"))
    new = build / "new"
    if new.exists():
        shutil.rmtree(new)
    new.mkdir()
    builds = {}
    for name in BINARIES:
        if name in taken:
            shutil.copyfile(build / "reused" / name, build / name)
            builds[name] = taken[name]
        else:
            shutil.copyfile(build / name, new / name)
            builds[name] = {"sha256": sha256(build / name), "inputs": inputs(root, name), "commit": commit, "run": run_url}
        if sha256(build / name) != builds[name]["sha256"]:
            raise SystemExit(f"{name} isn't the file that was taken over")
    (build / "BUILDS.json").write_text(json.dumps(builds, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(builds, indent=2))


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("what", choices=["plan", "record"])
    p.add_argument("--repo", default=os.environ.get("GITHUB_REPOSITORY"))
    a = p.parse_args()
    try:
        if a.what == "plan":
            plan(ROOT, a.repo)
        else:
            e = os.environ
            record(ROOT, e["GITHUB_SHA"], f"{e['GITHUB_SERVER_URL']}/{e['GITHUB_REPOSITORY']}/actions/runs/{e['GITHUB_RUN_ID']}")
    except subprocess.CalledProcessError as err:
        sys.exit(f"{' '.join(err.cmd)} failed:\n{err.stderr}")
