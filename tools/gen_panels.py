"""Writes mod/scripts/lib/real_garages_panels.luau: the materials for the panels no shop sells any for (doors, front fenders, trunk, body
shell, side skirts), and which of them each model takes, with whether its doors and fenders come off (docs/research/mod-parts.md, "Panels").

META_XML: the game's part records read with vicerpf (see tools/gen_versions.py); PARTS_TSV and its .kits.tsv: from tools/gen_partlookup.py.
Which kit is a model's own comes from Kerosene's vehicle_parts.txt (MIT, third_party/LICENSE-Kerosene.txt).

usage: python tools/gen_panels.py META_XML PARTS_TSV KEROSENE_DATA_DIR"""
import collections, csv, glob, os, re, sys
from multiprocessing import Pool
from pathlib import Path

LIB = Path(__file__).resolve().parent.parent / 'mod/scripts/lib'
PART, ZONE, USES, LOOK = '_0x0CAEF606', '_0x6225734F', '_0x501FF112', '_0xB94308F5'
FIRST = '7ED76B9F'
OTHERS = {'4C440679', 'A16130B6', '70DECFAE', '13C5157C'}
# letter, material slot, the zone a chassis has when it has the panel
PANELS = [('D', 'E68E11F7', '87C4912B'), ('F', '6DE8311A', 'EF9F3DC2'), ('T', '8DE64860', 'B55E9119'), ('B', '07FD5385', '7570E9F7'), ('S', '52DB7BF0', 'A0E3AB7F')]
NAMED = {'AD04B881', '138DFF3F', '0C11AE5A', '18EC47FB', '0D18AAB9', '1B5879F1', '2D2757FB'}  # the shops name these slots' materials
OFF = [('d', 'BE3932FB'), ('r', 'D36285C3'), ('f', '41A00147')]  # both front doors, both rear doors, the left front fender
ITEM = re.compile(r'<Item type="(_0x[0-9A-F]+)">\n(.*?)\n    </Item>', re.S)


def read(path):
    out = []
    for kind, body in ITEM.findall(Path(path).read_text(encoding='utf8', errors='replace')):
        name = re.search(r'<name>0x([0-9A-F]+)</name>', body)
        if name and kind in (PART, ZONE, USES, LOOK):
            out.append((kind, name.group(1), body))
    return out


def main(meta, tsv, ker):
    parts, fx = {}, {}
    with Pool(6) as pool:
        for l in pool.imap(read, sorted(glob.glob(os.path.join(meta, '**', '*.xml'), recursive=True)), chunksize=8):
            for kind, name, body in l:
                if kind == PART:
                    e = re.search(r'<_0x61E1E572[^>]*>(.*?)</_0x61E1E572>', body, re.S)
                    slot = re.search(r'<slot>(?:0x)?(\w+)</slot>', body).group(1)
                    parts.setdefault(name, (slot, re.findall(r'0x([0-9A-F]{8})', e.group(1)) if e else []))
                else:
                    fx.setdefault(name, (kind, body))
    names, sold = {}, set()
    for r in csv.DictReader(open(tsv, encoding='utf-8'), delimiter='\t'):
        names[r['part']] = r['name']
        if r['sold']:
            sold.add(r['part'])

    def look(p):  # what a material looks like, whichever panel it's for
        return tuple(sorted({re.sub(r'<(name|Group|_0x2CF998B1|_0x01939583|_0x96D24DDF)\b.*?(</\1>|/>)|\s', '', fx[e][1]) for e in parts[p][1] if fx.get(e, ('',))[0] == LOOK}))

    def paints(p):
        return {m for e in parts[p][1] if fx.get(e, ('',))[0] == USES for m in re.findall(r'_0x178CC382>0x(\w+)', fx[e][1])}

    called = collections.defaultdict(collections.Counter)
    for p, (slot, _) in parts.items():
        if slot in NAMED and p in sold and names.get(p) and names[p] != 'Painted' and look(p):
            called[look(p)][names[p]] += 1
    kits, groups = {}, {}
    for r in csv.DictReader(open(str(tsv)[:-4] + '.kits.tsv', encoding='utf-8'), delimiter='\t'):
        if r['kind'] == 'group':
            groups[r['hash']] = r['parts'].split()
        else:
            kits[r['hash']] = (r['parts'].split(), r['groups'].split())
    takes = {}
    for line in open(Path(ker) / 'vehicle_parts.txt', encoding='utf-8'):
        q = line.rstrip('\n').split('|')
        if q[0] == 'K':
            k = '%08X' % int(q[2], 16)
            if k in kits and q[1].lower() not in takes:
                takes[q[1].lower()] = {*kits[k][0], *(p for g in kits[k][1] for p in groups.get(g, []))}
    rows, first = [], {}
    for letter, slot, _ in PANELS:
        own, rest = None, []
        for p, (s, _) in parts.items():
            if s != slot:
                continue
            to = paints(p)
            if FIRST in to:
                assert own is None, (slot, own, p)
                own = p
            elif not to & OTHERS:  # (those come from real_garages_paints)
                name = called[look(p)].most_common(1)
                assert name, ('a material no shop has a name for', slot, p)
                rest.append((name[0][0], p))
        assert len({n for n, _ in rest}) == len(rest), rest
        first[letter] = own
        rows.append((letter, slot, own, sorted(rest)))
    zones = lambda p: {z for e in parts[p][1] if fx.get(e, ('',))[0] == ZONE for z in re.findall(r'_0x662D9B79>0x(\w+)', fx[e][1])}
    chassis = {p: zones(p) for p, (s, _) in parts.items() if s == 'CHASSIS'}
    models = {}
    for m, ps in takes.items():
        has = set().union(*(chassis[p] for p in ps if p in chassis))
        word = ''.join(l for l, _, z in PANELS if first[l] in ps and z in has) + ''.join(l for l, p in OFF if p in ps)
        if word:
            models[m] = word
    out = ['-- Generated by tools/gen_panels.py from the game files (vicerpf) and Kerosene\'s data (MIT, third_party/LICENSE-Kerosene.txt).',
           '-- Do not edit by hand.',
           '-- materials: letter, material slot, the one in the body\'s paint, then name and part of those with a look of their own',
           '-- models: the letters of what it takes; d: front doors come off, r: rear doors, f: front fenders',
           'return {', '\tmaterials = {']
    for letter, slot, own, rest in rows:
        out.append('\t\t{ "%s", 0x%s, 0x%s, { %s } },' % (letter, slot, own, ', '.join('{ "%s", 0x%s }' % r for r in rest)))
    out += ['\t},', '\tmodels = {'] + ['\t\t["%s"] = "%s",' % (m, models[m]) for m in sorted(models)] + ['\t},', '}', '']
    (LIB / 'real_garages_panels.luau').write_text('\n'.join(out), encoding='utf-8', newline='\n')
    count = collections.Counter(l for w in models.values() for l in w)
    print(len(models), 'models:', dict(count), '; materials', [(r[0], len(r[3])) for r in rows])


if __name__ == '__main__':
    main(*sys.argv[1:])
