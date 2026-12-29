"""The real phone host outside the game: buttons, opening and closing, and its browser killed at bad moments.

  python tests/host_test.py <rgvi-phone-host.exe> [--debug <debug build>] [--only <case>]

Needs Windows with WebView2, and Pillow and psutil. Each case gets a host, a browser profile and a scripts folder of its
own in a temp folder; only processes that the case started are killed. The debug build (cargo build) can make the stream
fail on purpose (RGVI_FAULT). Not in check.ps1: it's for changes to phone/host. About a minute.
"""
import argparse
import concurrent.futures
import io
import json
import os
import pathlib
import queue
import shutil
import statistics
import subprocess
import sys
import tempfile
import threading
import time

import psutil
from PIL import Image

root = pathlib.Path(__file__).resolve().parent.parent
# A turns the page from red to blue and back; nothing else changes it.
PROBE = """<!doctype html><body style="margin:0;background:#f00"><button style="opacity:0">x</button><script>
let n = 0;
phone.on('pad', (b) => { if (b === 'a') document.body.style.background = ++n % 2 ? '#00f' : '#f00'; });
</script></body>"""


class Host:
    def __init__(self, exe, fault=None):
        self.dir = pathlib.Path(tempfile.mkdtemp(prefix="rgvi-host-"))
        self.scripts = self.dir / "vise" / "scripts"
        shutil.copytree(root / "mod/scripts/real_garages_phone", self.scripts / "real_garages_phone")
        probe = self.scripts / "real_garages_phone/apps/probe"
        probe.mkdir()
        (probe / "app.json").write_text('{"label": "Probe"}')
        (probe / "index.html").write_text(PROBE)
        env = dict(os.environ, LOCALAPPDATA=str(self.dir / "local"))
        env.pop("RGVI_FAULT", None)
        if fault:
            env["RGVI_FAULT"] = fault
        self.err = open(self.dir / "log.txt", "wb")
        self.p = subprocess.Popen([str(pathlib.Path(exe).resolve()), "--vise", str(self.dir / "vise"), "--pid", str(os.getpid())], env=env,
                                  stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=self.err)
        self.ps = psutil.Process(self.p.pid)
        self.q = queue.Queue()
        threading.Thread(target=self.read, daemon=True).start()
        self.wait("apps")

    def read(self):
        for line in self.p.stdout:
            m = json.loads(line)
            m["at"] = time.perf_counter()
            if m["t"] == "frame":  # read at once: the host uses eight files in turn
                try:
                    data = (self.scripts / m["path"]).read_bytes()
                    m["color"], m["size"] = color(data), Image.open(io.BytesIO(data)).size
                except OSError:
                    m["color"] = "unread"
            self.q.put(m)

    def say(self, t, **v):
        self.raw(json.dumps({"t": t, **v}))

    def raw(self, line):
        self.p.stdin.write((line + "\n").encode())
        self.p.stdin.flush()

    def wait(self, t, seconds=10, color=None):
        until = time.perf_counter() + seconds
        while (left := until - time.perf_counter()) > 0:
            try:
                m = self.q.get(timeout=left)
            except queue.Empty:
                break
            if m["t"] == t and (color is None or m["color"] == color):
                return m
        raise AssertionError(f"no {t} {color or ''} in {seconds} s")

    def drain(self, seconds):
        time.sleep(seconds)
        out = []
        while not self.q.empty():
            out.append(self.q.get())
        return out

    def browser(self, kind):
        """The browser's own process ("browser"), or the one of a type ("renderer", "gpu-process")."""
        found = []
        for c in self.ps.children(recursive=True):
            try:
                line = " ".join(c.cmdline())
            except psutil.Error:
                continue
            if (f"--type={kind}" in line) if kind != "browser" else ("--type=" not in line and "webview" in c.name().lower()):
                found.append(c)
        return found

    def kill(self, kind):
        found = self.browser(kind)
        assert found, f"no {kind} process to kill"
        for c in found:
            try:
                c.kill()
            except psutil.NoSuchProcess:
                pass

    def works(self, seconds=10):
        """Opens the probe and presses: red, then blue."""
        self.say("open", app="probe")
        self.wait("frame", seconds, "red")
        time.sleep(0.1)
        self.say("pad", b="a")
        self.wait("frame", 5, "blue")

    def log(self):
        return (self.dir / "log.txt").read_text(errors="replace")

    def end(self):
        try:
            kids = self.ps.children(recursive=True)
        except psutil.Error:
            kids = []
        try:
            self.p.stdin.close()
        except OSError:
            pass
        try:
            self.p.wait(5)
            quit_ok = True
        except subprocess.TimeoutExpired:
            quit_ok = False
            self.p.kill()
        # The browser takes about 6 s to go by itself; in the game the plugin's job object ends it at once.
        left = psutil.wait_procs(kids, timeout=20)[1]
        for c in left:
            c.kill()
        self.err.close()
        shutil.rmtree(self.dir, ignore_errors=True)
        return quit_ok, len(left)


def color(data):
    r, g, b = Image.open(io.BytesIO(data)).convert("RGB").resize((1, 1)).getpixel((0, 0))
    return "red" if r > 180 and b < 80 else "blue" if b > 180 and r < 80 else "white" if min(r, g, b) > 200 else "black" if max(r, g, b) < 40 else "other"


# ---- the cases: each returns a word on what it saw ------------------------------------------
def opening(h):
    t = time.perf_counter()
    h.say("open", app="probe")
    seen = []
    while not seen or seen[-1] != "red":
        m = h.wait("frame")
        seen.append(m["color"])
    cold = m["at"] - t
    h.say("close")
    h.drain(0.5)
    t = time.perf_counter()
    h.say("open", app="probe")
    again = h.wait("frame", color="red")["at"] - t
    assert set(seen[:-1]) <= {"black"}, f"pictures before the app's: {seen[:-1]}"  # (the phone's screen is black then)
    assert again < 0.8, f"opening again took {again * 1000:.0f} ms"
    return f"cold {cold * 1000:.0f} ms, again {again * 1000:.0f} ms"


def warm(h):
    h.say("warm")
    time.sleep(3)
    t = time.perf_counter()
    h.say("open", app="probe")
    took = (h.wait("frame", color="red")["at"] - t) * 1000
    assert took < 800, f"opening took {took:.0f} ms with the browser ready"  # about 40; the others run beside it
    return f"open {took:.0f} ms"


def buttons(h):
    h.say("open", app="probe")
    h.wait("frame", color="red")
    time.sleep(0.5)
    times = []
    for i in range(40):
        t = time.perf_counter()
        h.say("pad", b="a")
        times.append((h.wait("frame", 5, "red" if i % 2 else "blue")["at"] - t) * 1000)
        time.sleep(0.05 + i % 7 / 100)
    return f"button to picture: median {statistics.median(times):.0f} ms, most {max(times):.0f}"


def hammered(h):
    h.say("open", app="probe")
    h.wait("frame", color="red")
    for i in range(201):
        h.say("pad", b="a")
        time.sleep(0.004)
    pics = [m for m in h.drain(3) if m["t"] == "frame"]
    assert pics and pics[-1]["color"] == "blue", f"ends on {pics[-1]['color'] if pics else 'nothing'}"
    return f"201 presses, {len(pics)} pictures, the last one right"


def sizes(h):
    """No picture has the size of any of the 164 before it, says its size, and is the page up to 690 x 1206 (GitHub issue 14)."""
    h.say("open", app="probe")
    h.wait("frame", color="red")
    pics = []
    for i in range(180):
        h.say("pad", b="a")
        pics.append(h.wait("frame", 5, "red" if i % 2 else "blue"))
    sizes = [(m["w"], m["h"]) for m in pics]
    assert all(m["size"] == s and 690 <= s[0] <= 704 and 1206 <= s[1] <= 1216 for m, s in zip(pics, sizes)), [(s, m["size"]) for m, s in zip(pics, sizes)]
    assert all(s not in sizes[max(0, i - 164):i] for i, s in enumerate(sizes)), sizes
    return f"{len(set(sizes))} sizes in turn"


def open_and_close(h):
    for i in range(25):
        h.say("open", app="probe")
        time.sleep(i % 5 * 0.03)
        h.say("close")
        time.sleep(i % 3 * 0.02)
    h.drain(1)
    h.works()


def still(h):
    h.say("open", app="probe")
    h.wait("frame", color="red")
    h.drain(1)
    procs = [h.ps] + h.ps.children(recursive=True)
    before = sum(sum(p.cpu_times()[:2]) for p in procs)
    pics = [m for m in h.drain(8) if m["t"] == "frame"]
    cpu = (sum(sum(p.cpu_times()[:2]) for p in procs) - before) / 8 * 100
    mb = sum(p.memory_info().private for p in procs) / 2**20
    assert len(pics) <= 1, f"{len(pics)} pictures of a still page"
    h.say("pad", b="a")
    h.wait("frame", 5, "blue")
    return f"{len(pics)} pictures in 8 s, {cpu:.1f}% of a core, {mb:.0f} MB private"


def killed(kind, when):
    def case(h):
        if when == "starting":
            h.say("warm")
            until = time.perf_counter() + 5
            while not h.browser(kind) and time.perf_counter() < until:
                time.sleep(0.01)
            h.kill(kind)
        elif when == "warm":
            h.say("warm")
            time.sleep(3)
            h.kill(kind)
        else:
            h.works()
            h.kill(kind)
            if kind != "gpu-process":
                h.wait("exit", 5)
                h.say("close")  # as the phone script does
        time.sleep(1)
        h.works(15)
    return case


def killed_often(h):
    for _ in range(4):
        h.works(15)
        h.kill("browser")
        h.wait("exit", 5)
        h.say("close")
    h.works(15)


def nonsense(h):
    for line in ["", "{", "[]", "null", '"x"', "{}", '{"t":5}', '{"t":"open"}', '{"t":"open","app":"../x"}', '{"t":"open","app":"nope"}',
                 '{"t":"pad"}', '{"t":"reply"}', '{"t":"' + "x" * 300000 + '"}', '{"t":"close"}', '{"t":"warm"}', '{"t":"warm"}']:
        h.raw(line)
    h.works()


def sunshine(h):
    h.say("open", app="sunshine")
    h.wait("frame")
    for b in ["down", "a", "up", "b"]:
        h.say("pad", b=b)
        time.sleep(0.1)
    assert h.p.poll() is None and "error:" not in h.log(), h.log()


def went_back(h):
    """B four times faster than the page goes back, from a lot for sale, after another app: never the browser's empty page."""
    page = h.scripts / "real_garages_phone/apps/sunshine/index.html"
    page.write_text(page.read_text(encoding="utf-8").replace("</body>", """<script>
      setTimeout(() => document.getElementById('to-market').click(), 1200);
      setTimeout(() => document.querySelector('#listings .listing').click(), 1500);
    </script></body>"""), encoding="utf-8")
    status = {"open": True, "version": "0", "llc": True, "llc_fee": 1, "bank": 5, "cash": 5, "cars": [], "car_fields": [], "notes": [], "messages": [],
              "spending": {}, "sends": {}, "unread": 0, "texts": "all", "driver": {"name": "Rafi", "hired": True, "price": 1, "per_day": 5, "left": 5},
              "lots": [{"id": "a", "name": "A", "price": 1, "owned": True, "slots": 1, "used": 0}, {"id": "b", "name": "B", "price": 1, "owned": False, "slots": 1, "used": 0}]}
    h.say("open", app="probe"); h.wait("frame"); time.sleep(0.5); h.say("close"); time.sleep(0.5); h.drain(0)
    h.say("open", app="sunshine")
    end, pressed, colors = time.perf_counter() + 5, False, []
    while time.perf_counter() < end:
        try:
            m = h.q.get(timeout=0.05)
        except queue.Empty:
            m = {"t": None}
        if m["t"] == "call":
            h.say("reply", id=m["id"], ok=True, v=status if m["fn"] == "ssr.status" else None)
        elif m["t"] == "frame":
            colors.append(m)
        elif m["t"] == "exit":
            assert pressed, "it left the app"
            return
        if not pressed and time.perf_counter() > end - 2.5:
            pressed = True
            for _ in range(4):
                h.say("pad", b="b")
    last = max((h.scripts / "real_garages_phone/frames").glob("*.jpg"), key=lambda p: p.stat().st_mtime)
    assert colors and len(Image.open(last).convert("RGB").resize((60, 100)).getcolors(6000)) > 20, "an empty page"


def fault(says):
    def case(h):
        h.works()
        for i in range(8):  # past the third picture, with every press shown in the end
            h.say("pad", b="a")
            h.wait("frame", 5, "blue" if i % 2 else "red")
        assert ("capturing the page instead" in h.log()) == says, h.log()
    return case


def quits(h):
    h.works()
    h.say("quit")
    h.p.wait(5)


CASES = {
    "opening": opening, "warm": warm, "hammered": hammered, "sizes": sizes, "open and close": open_and_close, "a still page": still,
    "page killed": killed("renderer", "open"), "browser killed": killed("browser", "open"),
    "graphics killed": killed("gpu-process", "open"), "browser killed, warm": killed("browser", "warm"),
    "browser killed, starting": killed("browser", "starting"), "browser killed often": killed_often,
    "nonsense": nonsense, "sunshine": sunshine, "back, fast": went_back, "quit": quits,
}
FAULTS = {"no picture ever": ("never", fault(True)), "the stream stops": ("stall", fault(True)), "the stream hiccups": ("hiccup", fault(False))}


def run(exe, name, case, what=None):
    h = None
    try:
        h = Host(exe, what)
        said, bad = case(h) or "", None
    except Exception as e:  # a case that fails any way at all
        said, bad = "", f"{type(e).__name__}: {e}"
        if h:
            bad += "\n        log: " + " | ".join(h.log().splitlines()[-6:])[:900]
    if h:
        quit_ok, left = h.end()
        if not quit_ok:
            bad = (bad or "") + " (it didn't quit when the game's end of the pipe closed)"
        if left:
            bad = (bad or "") + f" ({left} browser processes left behind)"
    print(f"{'FAILED' if bad else 'ok    '} {name}: {bad or said}", flush=True)
    return not bad


if __name__ == "__main__":
    a = argparse.ArgumentParser()
    a.add_argument("exe")
    a.add_argument("--debug")
    a.add_argument("--only")
    a = a.parse_args()
    jobs = [(a.exe, n, c) for n, c in CASES.items()] + ([(a.debug, n, c, f) for n, (f, c) in FAULTS.items()] if a.debug else [])
    jobs = [j for j in jobs if not a.only or a.only == j[1]]
    good = []
    if not a.only or a.only == "buttons":
        good.append(run(a.exe, "buttons", buttons))  # alone: it's timed
    with concurrent.futures.ThreadPoolExecutor(6) as pool:
        good += pool.map(lambda j: run(*j), jobs)
    print(f"{sum(good)} passed, {len(good) - sum(good)} failed")
    sys.exit(not all(good))
