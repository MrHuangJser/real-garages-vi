"""Release lines: whether players can go back from this version to the first full release of its line (docs/DESIGN.md).

  python tests/release_line.py LUAU --releases REPO     against the line's first full release, found by its tag in REPO
  python tests/release_line.py LUAU --base COMMIT       against any commit of this repo instead
  --saves DIR     real story saves to try as well (any folder above them; may be given more than once)
  --notes FILE --out FILE   the release notes, written to --out: the first version of a line gets tools/rollback_notice.md on top

A line is 0.20.0 to 0.29.x, 0.30.0 to 0.39.x and so on; from 1.0.0 it's the first number. Within a line:
  1. nothing is added to, moved in or taken out of what a save writes as numbers: lots, their spaces, models, words, parts;
  2. a save written by this version reads the same in the first release's own code, and comes back whole when that has saved it.
Exit code 1 if not. Anything that breaks this needs the next line's number.
"""
import argparse
import datetime
import hashlib
import io
import json
import os
import pathlib
import re
import struct
import subprocess
import sys
import tarfile
import tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
NAME = 'Real Garages VI'

COMMON = r'''
local P = require("./pretend_save")
local function unhex(h: string): string return (string.gsub(h, "..", function(x) return string.char(tonumber(x, 16) :: number) end)) end
local function hex(t: string): string return (string.gsub(t, ".", function(c) return string.format("%02x", string.byte(c)) end)) end
local function json(v: any): string
	if type(v) == "table" then
		local o = {}
		for k, x in v do table.insert(o, json(tostring(k)) .. ":" .. json(x)) end
		return "{" .. table.concat(o, ",") .. "}"
	elseif type(v) == "string" then
		return '"' .. string.gsub(v, '[%c"\\\128-\255]', function(c) return string.format("\\u%04x", string.byte(c)) end) .. '"'
	elseif type(v) == "number" then return string.format("%.17g", v) end
	return tostring(v)
end
local function looks(b: any, s: any): any
	local o = {}
	for _, c in s.cars do if c.look then o[c.id] = P.list_of(b.rec.look(c.look)) end end
	return o
end
'''

LISTS = COMMON + r'''
local Codes = require("../mod/scripts/lib/real_garages_codes") :: any
local Data = require("../mod/scripts/lib/real_garages_data") :: any
local lots = {}
for _, l in Data.lots do lots[l.id] = #l.slots end
print(json({ words = Codes.words, models = Codes.models, lots = lots,
	parts = { require("../mod/scripts/lib/real_garages_partcodes_0"), require("../mod/scripts/lib/real_garages_partcodes_1") } }))
'''

# Every lot and space, every kind of thing a save holds, looks that fill more than one blob
MAKE = COMMON + r'''
local Core = require("../mod/scripts/lib/real_garages_core") :: any
local Codes = require("../mod/scripts/lib/real_garages_codes") :: any
local Data = require("../mod/scripts/lib/real_garages_data") :: any
local function write(b: any, s: any)
	assert(b.rec.save(1, s))
	local o = {}
	for n, t in b.has do o[n] = hex(t) end
	print(json(o))
end
write(P.blobs(), Core.new())
for round = 1, 3 do
	local b, s, id = P.blobs(), Core.new(), 0
	s.llc, s.gift, s.driver, s.receipts_in, s.book, s.story, s.day, s.runs = true, true, round > 1, true, "1a2b3c4d", "9F8E7D6C", 40 + round, 2
	for at, lot in Data.lots do
		if (at + round) % 4 ~= 0 then
			s.lots[lot.id] = true
			for slot = 1, #lot.slots do
				id += 1
				local m = Codes.models[(id * 37 * round) % #Codes.models + 1]
				local parts = {}
				for i = 1, 40 + id % 60 do table.insert(parts, P.codec.part_at(1 + (id * 911 * round + i * 53) % 39000)) end
				table.sort(parts)
				table.insert(s.cars, { id = id, model = if id % 11 == 0 then "0x0123456789ABCDEF" else m[1], lot = lot.id, slot = slot, state = "parked",
					look = if id % 5 > 0 then b.rec.hold(parts) else nil, eng = if id % 3 == 0 then 62 else nil, body = if id % 3 == 0 then 91 else nil,
					ver = if id % 7 == 0 then 0x1234ABCD else nil, plate = if id % 4 == 0 then "SUN " .. id else nil })
				s.cost[id] = 25000 + 50 * id
				if id % 6 == 0 then s.receipts["ss:" .. id .. ":" .. m[2]] = { spent = 1200 + id, cash = 200 } end
			end
		else
			table.insert(s.msgs, { id = "listed_" .. lot.id, read = "u", lot = lot.id })
		end
	end
	s.cars[2].state, s.cars[2].pos, s.cars[2].used = "out", { 101.5, -202.3, 7.5, 2 }, 1
	for i = 1, #s.cars, 9 do s.cars[i].trunk = { { { 1 + i % 30, 5 + i }, { 1 + (i + 9) % 30, 100 } }, if i % 2 == 0 then {} else { { 30, 2500 } } } end
	s.next = id + 1
	s.said[1], s.said[40], s.receipts["game:tempesta"] = true, true, { spent = 900, cash = 0 }
	s.texts = ({ "some", "none" })[round]
	s.due = { id = 1, delivery = 55, repair = 200, cash = false, free = false }
	for i, w in { "deliver", "register", "a word nobody has listed" } do table.insert(s.tx, { day = 30 + i, kind = w, amount = 100 * i, what = "Comet " .. i }) end
	write(b, s)
end
'''

READ = COMMON + r'''
for i, s in require("./DATA") :: any do
	local b = P.blobs()
	for n, h in s do b.has[n] = unhex(h) end
	local t, why, lost = b.rec.load(1, b.has[""])
	if not t then print(json({ why = why })) continue end
	local out: any = { state = t, looks = looks(b, t), lost = lost, blobs = {} }
	local text = json(out.state)
	local ok, e = b.rec.save(1, t)
	for n, x in b.has do out.blobs[n] = hex(x) end
	print('{"state":' .. text .. ',"looks":' .. json(out.looks) .. ',"lost":' .. json(lost) .. ',"saved":' .. json(ok == true) .. ',"blobs":' .. json(out.blobs) .. "}")
end
'''


def line_of(version):
    major, minor = (int(x) for x in re.match(r'(\d+)\.(\d+)', version).groups())
    return (major, 0) if major else (0, minor // 10)


def git(repo, *args, text=True):
    return subprocess.run(['git', '-C', str(repo), *args], check=True, capture_output=True, text=text).stdout


def first_release(repo, version):
    """The tag of the first full release (no dash) in this version's line; None when this is the first."""
    full = [t for t in git(repo, 'tag').split() if re.fullmatch(r'v\d+\.\d+\.\d+', t)]
    same = [t for t in full if line_of(t[1:]) == line_of(version)]
    return min(same, key=lambda t: [int(x) for x in t[1:].split('.')], default=None)


def lua(luau, tree, name, text):
    (tree / 'tests' / name).write_text(text, encoding='utf-8')
    p = subprocess.run([luau, f'tests/{name}'], cwd=tree, capture_output=True, text=True, encoding='utf-8', timeout=100)
    if p.returncode:
        sys.exit(f'{name} failed in {tree.name}:\n{p.stdout[-300:]}{p.stderr[-900:]}')
    return [json.loads(x) for x in p.stdout.splitlines()]


def read(luau, tree, saves):
    rows = ['{' + ','.join(f'["{n}"]="{h}"' for n, h in s.items()) + '}' for s in saves]
    (tree / 'tests' / 'DATA.luau').write_text('return {' + ',\n'.join(rows) + '}', encoding='utf-8')
    return lua(luau, tree, 'line_read.luau', READ)


def real_saves(folders):
    """Our blobs in the story saves on disk, each different set once: (its date, blobs as hex)."""
    found = {}
    for top in folders:
        for d, _, files in os.walk(top):
            if 'manifest' not in files:
                continue
            m, names, i = pathlib.Path(d, 'manifest').read_bytes(), [], 0
            while i + 4 <= len(m):
                n = struct.unpack_from('<I', m, i)[0]
                names.append(m[i + 4:i + 4 + n].decode('latin1'))
                i += 4 + n
            blobs, when = {}, '?'
            for k, n in enumerate(names[2:]):
                p = pathlib.Path(d, str(k))
                if n.startswith(NAME) and p.exists():
                    blobs[n[len(NAME):]] = p.read_bytes()
                elif n == 'Save Game Header' and p.exists():
                    when = datetime.datetime.fromtimestamp(struct.unpack_from('<I', p.read_bytes(), 16)[0]).strftime('%m/%d %H:%M')
            if blobs.get('', b'')[:7] == b'RGVI 2\n':
                key = hashlib.sha256(repr(sorted(blobs.items())).encode()).hexdigest()
                found.setdefault(key, (when, {n: b.hex() for n, b in blobs.items()}))
    return sorted(found.values(), key=lambda x: x[0])


def differences(old, new, at='', both=False):
    """What the first release reads otherwise. What only this version knows of is fine, unless both."""
    if isinstance(old, dict) and isinstance(new, dict):
        out = []
        for k in sorted(set(old) | (set(new) if both else set())):
            if at == '' and k == 'extra':
                continue
            if k not in new or k not in old:
                out.append(f'{at}{k}: {"gone" if k not in new else "new"}')
            else:
                out += differences(old[k], new[k], f'{at}{k}.', both)
        return out
    return [] if old == new else [f'{at[:-1]}: {old!r} and {new!r}']


def list_changes(old, new):
    out = []
    for what in ('lots', 'words', 'models', 'parts'):
        a, b = old[what], new[what]
        if a == b:
            continue
        added, gone = [k for k in b if k not in a], [k for k in a if k not in b]
        changed = [k for k in a if k in b and a[k] != b[k]]
        show = (lambda ks: ', '.join(str(b.get(k, a.get(k)) if what == 'words' else k)[:40] for k in ks[:6]) + (' ...' if len(ks) > 6 else ''))
        for how, ks in (('added', added), ('taken out', gone), ('changed', changed)):
            if ks:
                out.append(f'{what} {how}: {show(ks)}')
    return out


def write_notes(notes, out, version, first):
    if not notes or not out:
        return
    text = pathlib.Path(notes).read_text(encoding='utf-8-sig').strip()
    notice = (ROOT / 'tools' / 'rollback_notice.md').read_text(encoding='utf-8').strip().replace('{version}', version)
    if first and not text.startswith(notice):
        text = notice + '\n\n---\n\n' + text
    pathlib.Path(out).write_text(text + '\n', encoding='utf-8', newline='\n')


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('luau')
    ap.add_argument('--releases')
    ap.add_argument('--base')
    ap.add_argument('--saves', action='append', default=[])
    ap.add_argument('--notes')
    ap.add_argument('--out')
    a = ap.parse_args()
    luau = str(pathlib.Path(a.luau).resolve())
    version = (ROOT / 'VERSION').read_text().strip()
    repo, base = (ROOT, a.base) if a.base else (pathlib.Path(a.releases or ROOT), None)
    if not base:
        base = first_release(repo, version)
        if base is None or base == 'v' + version:
            write_notes(a.notes, a.out, version, True)
            print(f'{version} starts a release line: nothing to go back to')
            return
    with tempfile.TemporaryDirectory(prefix='rgvi-line-') as tmp:
        new, old = pathlib.Path(tmp, 'new'), pathlib.Path(tmp, 'old')
        for tree, where, commit in ((new, ROOT, 'HEAD'), (old, repo, base)):
            with tarfile.open(fileobj=io.BytesIO(git(where, 'archive', commit, 'mod', 'tests', text=False))) as t:
                t.extractall(tree, filter='data')
        bad = list_changes(lua(luau, old, 'line_lists.luau', LISTS)[0], lua(luau, new, 'line_lists.luau', LISTS)[0])
        made = [('made up', s) for s in lua(luau, new, 'line_make.luau', MAKE)]
        # a real save is first saved by this version, as a player's would be; one it can't read isn't its own to answer for
        real = real_saves(a.saves)
        real = [(w, r['blobs']) for (w, _), r in zip(real, read(luau, new, [b for _, b in real])) if r.get('saved')] if real else []
        saves = made + real
        here, there = read(luau, new, [b for _, b in saves]), read(luau, old, [b for _, b in saves])
        back = read(luau, new, [r.get('blobs', {}) for r in there])
        for (when, _), n, o, b in zip(saves, here, there, back):
            if 'state' not in n:
                bad.append(f'save {when}: this version can\'t read its own: {n["why"]}')
            elif 'state' not in o:
                bad.append(f'save {when}: {base} refuses it: {o["why"]}')
            elif not o['saved'] or 'state' not in b:
                bad.append(f'save {when}: {base} can\'t save it again')
            else:
                d = differences(o['state'], n['state']) + differences(o['looks'], n['looks'], 'looks.', True)
                d += [f'after {base} saved it, {x}' for x in differences(n['state'], b['state'], '', True) + differences(n['looks'], b['looks'], 'looks.', True)]
                if d:
                    bad.append(f'save {when}: ' + '; '.join(d[:3]) + (f' and {len(d) - 3} more' if len(d) > 3 else ''))
    if bad:
        major, tens = line_of(version)
        print('\n'.join(bad[:12]))
        print(f'{version} can\'t go back to {base}: undo this, or give it the next line\'s number '
              f'({f"{major + 1}.0.0" if major else f"0.{tens + 1}0.0" if tens < 9 else "1.0.0"})')
        sys.exit(1)
    write_notes(a.notes, a.out, version, False)
    print(f'{version} can go back to {base}: the same lists, {len(made)} made up and {len(real)} real saves read the same')


if __name__ == '__main__':
    main()
