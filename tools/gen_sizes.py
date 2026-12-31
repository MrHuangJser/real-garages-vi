"""Writes mod/scripts/lib/real_garages_sizes.luau: what the parts of a page at Rafi's are called when they're a size or a kind ("Raise 3.1 in",
"Rim 70%", "Drag Grip (Rear)"), and their order on it.

PARTS_TSV: tools/gen_partlookup.py. SIZES_TSV: slot, part, effect_type, field@axle, value, unit; every number in the wheel, height and grip
parts' effect records. TYRES: lines "- <slot> <part> <name>: <the shop's tires that use it, by comma>". Where both come from and what is known
or only taken to be so: docs/research/mod-parts.md, "Sizes".

usage: python tools/gen_sizes.py PARTS_TSV SIZES_TSV TYRES"""
import collections
import csv
import re
import sys
from pathlib import Path

LIB = Path(__file__).resolve().parent.parent / 'mod/scripts/lib'
parts = {r['part']: r for r in csv.DictReader(open(sys.argv[1], encoding='utf-8'), delimiter='\t', quoting=csv.QUOTE_NONE)}
of_slot = collections.defaultdict(list)
for r in parts.values():
    of_slot[r['slot']].append(r['part'])
fields = collections.defaultdict(dict)
for r in csv.DictReader(open(sys.argv[2], encoding='utf-8'), delimiter='\t'):
    if r['part'] in parts and r['field'] != '-':
        fields[r['part']][r['field'].split('@')[0]] = r['value']  # (an axle more or less makes no other size)

INCH = 0.0254
name, order, hide, count = {}, {}, set(), {}


def put(slot, rows):
    """rows: (sort key, label, all its numbers, part). The same numbers twice: the second is hidden. The same label: "(2)"."""
    seen, labels = set(), collections.Counter()
    for i, (_, label, numbers, part) in enumerate(sorted(rows), 1):
        order[part] = i
        if numbers in seen:
            hide.add(part)
        else:
            seen.add(numbers)
            labels[label] += 1
        name[part] = label if labels[label] < 2 else f'{label} ({labels[label]})'
    count[slot] = len(rows)


def sized(slots, field, say, absolute=lambda v: False, other=None, turned=1):
    for slot in slots.split():
        rows = []
        for p in of_slot[slot]:
            f = fields[p]
            v = f.get(field, f.get(other))
            if v is None or absolute(float(v)) or float(v) == 0:
                hide.add(p)  # set to a size of its own instead of a change, or no change at all: no factory build has one
                continue
            v = float(v) * turned
            rows.append(((v, float(f.get(other) or 0) if other else 0), say(v), tuple(sorted(f.items())), p))
        put(slot, rows)


def inches(up, down):
    return lambda v: f'{up if v > 0 else down} {abs(v) / INCH:.1f} in'


sized('E6DE018F 5DABD1FE D2BA6A19', '72D22009', inches('Raise', 'Lower'))
sized('70CC453C 011A656D F58F0E57', '50A76E0E', inches('Bigger', 'Smaller'), lambda v: v >= 0.5)
sized('39D5E253 C603838C 8CBB1281', '3D37E0DF', lambda v: f'Rim {v * 100:.0f}%')
sized('AFF34718 5B3D6626 3E67C803', 'width', inches('Wider', 'Narrower'), lambda v: v >= 0.4)
sized('2709D15C 45331854 7C20A488', '534C819F', inches('Out', 'In'), other='161B797E')
sized('8B99C9BC E2CC7268 79259AC6', '534C819F', inches('Out', 'In'))
sized('6132676B 53C722E4 3DB98196', '44028028', inches('Out', 'In'), turned=-1)  # plus is in (seen in game, 2026-12-26)
sized('22102152 F75A745A 96C92330', '9C11C059', lambda v: f"{'Lean in' if v > 0 else 'Lean out'} {abs(v) * 57.29578:.1f} deg")

# The kind of tire a grip part is, by the shop's tires that bring it. How much each grips isn't known.
GRIP = {'0xC187411C': 'Standard', '0x04D7E4C2': 'Sport', '0xDD2D7CF1': 'Race & Drift', '0x94166E2C': 'Drag', '0xCEA40170': 'Rally & Sand',
        '0x0261678A': 'All-Terrain', '0xA26A2C09': 'Off-Road & Mud', 'bison': "The Bison's Own", '0x1E31EF53': 'Motorcycle',
        '0x336F1419': 'Sport Motorcycle', '0xC40C09AA': 'Off-Road Motorcycle', '0x346CA18A': 'Bicycle', '0x042A49BE': 'Bicycle',
        '0x4A31910E': 'Bicycle', '0x0AC48547': 'Unknown'}
axle = {}
for r in csv.DictReader(open(sys.argv[2], encoding='utf-8'), delimiter='\t'):
    if r['slot'] == '40665BB5' and r['field'].startswith('48E2ED21@'):
        axle[r['part']] = (r['value'], r['field'].split('@')[1])
rows = []
for p in of_slot['40665BB5']:
    kind, where = axle[p]
    rows.append(((list(GRIP).index(kind), ['all', 'front', 'rear'].index(where)), GRIP[kind] + ' Grip' + {'all': '', 'front': ' (Front)', 'rear': ' (Rear)'}[where],
                 (kind, where), p))
put('40665BB5', rows)

# Treads and sidewalls are only pictures: called after the shop's tire that has them, the one with the shortest name
tires = {'17937B6A': [], '892F1B11': []}
for m in re.finditer(r'^- (17937B6A|892F1B11) ([0-9A-F]{8}) [^:]*: (.*)$', Path(sys.argv[3]).read_text(encoding='utf-8'), re.M):
    known = [t[:-6] for t in m[3].split(', ') if t.endswith(' Tires')]
    tires[m[1]].append((m[2], min(known, key=lambda t: (len(t), t)) if known else None))
for slot, list_ in tires.items():
    if {p for p, _ in list_} != set(of_slot[slot]):
        sys.exit(f'{slot}: the tires list has other parts')
    n, rows = 0, []
    for p, t in sorted(list_):
        n += t is None
        rows.append(((t is None, t or f'{n:02}'), t or f'Other {n}', p, p))
    put(slot, rows)

# Brake discs, all wheels and rear: by the kind in the names we have, else by the heat record a kind shares (Track has none: those and the
# rest without one are "Other"). Rear calipers and the front one only have a number.
DISC = ['Standard', 'Sport', 'Track', 'Race', 'Other']
HEAT = {'01AC1643': 'Standard', 'ECAA9229': 'Sport', '28E8942D': 'Race'}
for slot in ('814A6407', 'EE557CC2'):
    kinds = collections.defaultdict(list)
    for p in of_slot[slot]:
        m = re.fullmatch(r'Brakedisc (Standard|Sport|Track|Race) (\d)', parts[p]['name'])
        kind = m[1] if m else next((HEAT[e] for e in parts[p]['effects'].split() if e in HEAT), 'Other')
        kinds[kind].append((m[2] if m else '9', p))
    put(slot, [((DISC.index(k), i), f'{k} Disc {i}', p, p) for k, l in kinds.items() for i, (_, p) in enumerate(sorted(l), 1)])
for slot, what in (('C98DBEA6', 'Rear Caliper'), ('98B9B49A', 'Front Caliper')):
    put(slot, [(i, f'{what} {i}', p, p) for i, p in enumerate(sorted(of_slot[slot]), 1)])
rows = []
for p in of_slot['E2F7859B']:
    m = re.fullmatch(r'Caliper (\d)pot (Stock|\d)', parts[p]['name'])
    if m:
        rows.append(((m[1], m[2] != 'Stock', m[2]), f'{m[1]}-Piston {m[2]}', p, p))
put('E2F7859B', rows)

out = ['-- Generated by tools/gen_sizes.py: what a part is called when it is a size or a kind, and its order on its page. Do not edit by hand.',
       '-- { place, name }; hide: twins of another part, and sizes no factory build has: only listed when fitted.', 'return {', '\tparts = {']
for slot in count:
    out.append(f"\t\t-- {slot}, {parts[of_slot[slot][0]]['slot name']}: {count[slot]} of {len(of_slot[slot])}")
    line = [f'[0x{p}] = {{ {order[p]}, "{name[p]}" }},' for p in sorted((p for p in of_slot[slot] if p in order), key=order.get)]
    out += ['\t\t' + ' '.join(line[i:i + 5]) for i in range(0, len(line), 5)]
out += ['\t},', '\thide = {']
line = [f'[0x{p}] = true,' for p in sorted(hide)]
out += ['\t\t' + ' '.join(line[i:i + 9]) for i in range(0, len(line), 9)]
# Air suspension comes with the heights that set this field, from 2.0 in lower (seen in game on a Jugular and a Caracara, all four wheels;
# on the Caracara the rear part alone brings it too; the front parts have the field as well, not tried alone)
air = sorted(p for p in of_slot['E6DE018F'] + of_slot['D2BA6A19'] if '47B8BA84' in fields[p])
out += ['\t},', '\tair = {']
line = [f'[0x{p}] = true,' for p in air]
out += ['\t\t' + ' '.join(line[i:i + 9]) for i in range(0, len(line), 9)]
# Parts that do nothing at all: no model, and the one change they make is none, or by 0 (docs/research/mod-parts.md, "Parts that do nothing").
# Whole pages, then the ones on pages with others that work, or that might (Weight's A3D0BA5D and A0ED5DD8 aren't proven)
NOTHING = [p for s in '3A25339A 473253EA 2B3E2378 3BE36A74 895FE9CB EFF9F698 8A9ADBB6 53964537 6D5207FA 21637767'.split() for p in of_slot[s]]
NOTHING += '0479470C 08912B7B 45FA2638 4D055823 5ACE4FFC DABC7393 E7430CA0 FD4E14F5'.split()
NOTHING += '14D18E6B 33D4605E 7F9363ED A2AFE62A C5B10419 DF13DEDD'.split()
# (user, 2026-12-30) A front bumper, hood, rear bumper and trunk with no model and no change at all; two Badges, one empty, one that hides pieces
# no vehicle has; and two Bodyworks, which put every panel's material back to the car's paint, as it comes
NOTHING += '15CD0335 FA27ABF2 A35D7C2A E672D444 8178A2B9 B7F9CF7E 475CF7F3 8E156D2E'.split()
if len(NOTHING) != 55:
    sys.exit(f'{len(NOTHING)} parts that do nothing, 55 were looked into')
out += ['\t},', '\tnothing = {']
line = [f'[0x{p}] = true,' for p in sorted(NOTHING)]
out += ['\t\t' + ' '.join(line[i:i + 9]) for i in range(0, len(line), 9)]
out += ['\t},', '}', '']
(LIB / 'real_garages_sizes.luau').write_text('\n'.join(out), encoding='utf-8', newline='\n')
print(count, len(hide), 'hidden')
for slot in ('2709D15C', '7C20A488', 'AFF34718', '40665BB5', '892F1B11', '22102152', 'E2F7859B'):
    print(slot, [name[p] for p in sorted((p for p in of_slot[slot] if p in order and p not in hide), key=order.get)][:60])
