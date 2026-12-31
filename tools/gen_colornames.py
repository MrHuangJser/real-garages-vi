"""Writes tools/part_names_colors.tsv and mod/scripts/lib/real_garages_colorparts.luau: names for the parts that are only a color, a tint or a
material and that nobody named ("Tail Light Tint 11" is Orange Tint).

The game keeps a part's color as a key, and the same key sits under parts that do have a name: docs/research/mod-parts.md, "Color keys".
Run it before gen_partnames.py and gen_kitparts.py. A name here never replaces a real one, only a missing or a numbered one.

META_XML: the game's part records read with vicerpf (see tools/gen_versions.py); PARTS_TSV: from tools/gen_partlookup.py.
usage: python tools/gen_colornames.py META_XML PARTS_TSV KERO_PARTS_TXT"""
import colorsys, glob, os, re, sys
from collections import Counter, defaultdict
from multiprocessing import Pool
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from gen_paints import read, family_of  # noqa: E402

OUT = HERE / 'part_names_colors.tsv'
LUAU = HERE.parent / 'mod/scripts/lib/real_garages_colorparts.luau'
TINT, SHADE, MATERIAL, BUNDLES = '_0xEC982B65', '_0xC328E66E', '_0xB94308F5', ('_0xF5E9D7DF', '_0x51AAB7C1')
TABLE = '_0xF1379639'  # the game's color table

# the shops' own words for the colors a named part shows (Anodized Red, Red); the table has only an index for most
WORDS = {'4010D266': 'Red', '2CB33535': 'Orange', '27ED23A0': 'Lime', '28FDC2B4': 'Green', '6EE08AB6': 'Purple', 'BF747E13': 'Pink', '840C9CB8': 'Yellow',
         '5CCCB5BF': 'Blue', '68BEF743': 'White', '315EC5DF': 'Gray', 'CAFC226F': 'Black', 'B849AA9D': 'Black', '26400A11': 'Black', '9D1F8D25': 'Black',
         '2A13D29A': 'Shiny Black', '42725904': 'Chrome', 'A1D46C55': 'Copper', 'E2A99479': 'Brass', '2F6AC83A': 'Aluminum', 'E5194973': 'Stainless Steel',
         'A4D2644F': 'Stainless Steel', 'EA0BF306': 'Plain Steel', 'C274C82D': 'Galvanized Black', 'AF9CA27D': 'Galvanized', 'BEA78320': '12K Gold',
         'EB51D41D': '18K Gold', '57EE27A5': '22K Gold', '289BDDA0': '24K Gold', 'AA05EACB': '18K Rose Gold', '69CDFC68': 'Titanium', 'B4B5B799': 'Black'}
METALS = {'Chrome', 'Copper', 'Brass', 'Aluminum', 'Stainless Steel', 'Plain Steel', 'Galvanized Black', 'Galvanized', 'Titanium'}
ANODIZED, BRUSHED, SATIN, BLACK_METAL, SATIN_CHROME = 'FEB1E8A5', '4D406C50', 'DECF3BE0', 'E864952F', '8D7ED7F6'
ROUGH = {'B66AF745', '83697767'}  # laid over a paint in the engine bay
CARBON = '73796693'
USES = '_0x501FF112'  # what a part puts where; one with priority 1 brings another place's paint instead of a color of its own
FOLLOWS = {'7ED76B9F': 'Body Color', '4C440679': 'Two-Tone Color', 'A16130B6': 'Accent Color', '7589180F': 'Rim Color'}  # as Rafi's paint pages call them; the game names two
BLAND = {'Black', 'Onyx', 'Gunmetal'}
# a set of colors is named after the first of these places, and after the next one where two would have the same name
SETS = {'A657751C': ['58EBCB76', '562E47CD', '610A5726', 'F49F3C7D'], 'E03DFE17': ['73CEB82F', 'D76A707F'], '129C95B7': ['58EBCB76', '924525B6', 'F0C79F47'],
        'D2D6ADDC': ['2D2757FB', '18EC47FB', '0C11AE5A', '0D18AAB9', '35C7E31D'], 'FEE28844': ['41D16C7E', 'F9391309', '2A8F6816']}
TINTS = {'7876BDA2': 'No Tint', '35A93780': '5% Black', '677A9E76': '10% Black', '6E6E3011': '20% Black', 'BCFA9D11': '30% Black', '375F1114': '40% Black',
         'B88A1B7C': '50% Black', '05DEB4C4': '60% Black', '6C46772A': '70% Black', 'F3BD0535': '80% Black', 'EE140223': '90% Black', 'F8B328A6': '100% Black',
         'BBDC8145': 'Red', 'F58CFC72': 'Red', '4B7D1F52': 'Orange', '6894A44D': 'Orange', 'C0691DBF': 'Yellow', '3707688C': 'Yellow', '7BC22831': 'Green',
         'D713BDC4': 'Green', '0D6F9D22': 'Pink', 'EB5CA4A8': 'Pink', '5D408DEA': 'Purple', '560D5B0B': 'Purple', '3655F204': '50% Blue', '3CBF43BF': 'Blue',
         '1EA22591': 'Cyan', 'C59F9CFC': 'Cyan'}  # (80% and 100% have no name anywhere: told from their place in the row, between 70% and 90% and after it)
LAMPS = ('95786AEB', 'D0FABDA3')  # tail lights, turn signals: "Red Tint", as the headlights have it
GLASS = {'A008B82C': 0, '8ECA95B0': 1, 'A6C3459D': 2}  # windscreen, front, rear in the sets the game names ("Front 10% Back 40%")
GLASS_SETS = ('84FC20A8', '8FA5BFC6')
SEAT, SEAT_ZONES = '07E6C5F6', ('5C667635', '4B9516FD', 'FAD87EE4')
CLOTH_KINDS = {'B4A12A90': 'Leather', '36676C18': 'Leather', '3A7CEB09': 'Suede', 'CFDF6412': 'Cloth', '56DC6CB3': 'Cloth', '05D5F06C': 'Velvet',
               '7C0F145F': 'Dimpled Leather', '58B03980': 'Dimpled Leather', '6B7E7461': 'Mock Crocodile Leather', '7DC15D29': 'Mock Crocodile Leather'}
PATTERNS = {'BDA404E5': 'Checkered', '2BD06140': 'Grid', '126DAE7B': 'Heritage', 'EABE7C57': 'Houndstooth', '22174DCE': 'Tartan', 'CC51CE9E': 'Dazzle Print',
            'FB953BA2': 'Hunter Print', '7EB63368': 'Retro Print',
            # these have no name in the game: told from their pictures (2026-12-30)
            '10A03668': 'Giraffe', '3AEA80E2': 'Wavy Zebra', '738457F9': 'Fade', '761D03D8': 'Checkerboard', '97EA739A': 'Jaguar', '982C4D91': 'Leopard',
            '999362AB': 'Zebra', 'CBA85A54': 'Cheetah', 'E108CD20': 'Tiger', 'F4C09059': 'Monogram'}
INTERIOR = '7E462AEC'
SINGLE = ['924525B6', 'F0C79F47', '58EBCB76', 'A4148D12', '977B3A4E', 'D76A707F', '1713BFAF', '2D2757FB', '0C11AE5A', '18EC47FB', '315DDFC7', '25A87527', 'C3D5DE34']
# which of the set's three tints a piece of glass takes, by the place the tint goes to
WHOSE = {'A1EEF4F7': "Windscreen's Tint", 'B43D1993': "Front Windows' Tint", 'B883221F': "Rear Windows' Tint"}
PANES = ['1466F110', '75139CD6', '312AAB15', '40C38113']
SAME_IN = SINGLE + [SEAT, INTERIOR, *SETS]
PALETTE = HERE / 'paint_palette.tsv'  # the colors behind an index (docs/research/mod-parts.md, "Color keys")
CLOTH, HEADLIGHTS, TIRE_SIDE = '1966440B', '1EAD7C99', '5247AAE2'
STENCILS = {'f8955e8b57885a62': 'Band', '9a58ce64db954b69': 'Arcs', 'ebe02882be127bed': 'Slashes', 'bd50393d086b232d': 'Tread', 'af2d128dc9aab811': 'Zigzag'}  # our words for the five pictures
SIDES = {'DCDCDC': 'White', 'E92323': 'Red', '921D1D': 'Dark Red', 'E6BD21': 'Yellow', 'FA6F0D': 'Orange', '4087F2': 'Blue', '204197': 'Dark Blue', '77DD52': 'Light Green',
         '3C8411': 'Green', '20E7AA': 'Turquoise', 'F228E6': 'Pink', '7F2EE7': 'Purple'}


def table(path):
    out = {}
    for body in re.findall(r'<Item type="%s">(.*?)</Item>' % TABLE, Path(path).read_text(encoding='utf8', errors='replace'), re.S):
        name = re.search(r'<name>0x(\w+)', body)
        if name:
            abgr = int(re.search(r'<_0x5BDC13E3>(\d+)', body).group(1))
            index, sheet = (int(re.search(r'<%s>(-?\d+)' % k, body).group(1)) for k in ('_0x9BDD4C51', '_0x09714F5C'))
            out[name.group(1)] = (index if sheet == 0 or index < 0 else 999, (abgr & 255, abgr >> 8 & 255, abgr >> 16 & 255))
    return out


def both(path):
    text = Path(path).read_text(encoding='utf8', errors='replace')
    tints = {m[1]: m[0] for m in re.finditer(r'<Item type="_0x40F4FA58">\s*<name>0x(\w+).*?</Item>', text, re.S)}
    return read(path), table(path), tints


def plain_word(rgb):
    """a color in one or two plain words, for one without a name"""
    h, s, v = colorsys.rgb_to_hsv(*(c / 255 for c in rgb))
    f = family_of(rgb)
    word = {'Whites & Creams': 'Cream' if s > 0.08 else 'White', 'Grays': 'Gray', 'Blacks': 'Black', 'Reds': 'Red', 'Pinks': 'Pink',
            'Oranges & Coppers': 'Orange', 'Browns & Tans': 'Tan' if v > 0.62 else 'Brown', 'Yellows & Golds': 'Yellow', 'Greens': 'Green',
            'Teals': 'Teal', 'Blues': 'Blue', 'Purples': 'Purple'}[f]
    if word in ('White', 'Cream', 'Black', 'Tan'):
        return word
    return ('Dark ' if v < 0.36 else 'Light ' if v > 0.78 and s < 0.5 or word == 'Gray' and v > 0.62 else '') + word


def main(meta, tsv, kero):
    parts, effects, colors, effects_of_tint = {}, {}, {}, {}
    files = sorted(glob.glob(os.path.join(meta, '**', '*.xml'), recursive=True))
    with Pool(6) as pool:
        for (p, e), t, glows in pool.imap(both, files, chunksize=8):
            for new, old in (p, parts), (e, effects), (t, colors), (glows, effects_of_tint):
                for k, v in new.items():
                    old.setdefault(k, v)
    names = {}
    for row in Path(kero).read_text(encoding='utf-8').splitlines():
        c = row.split('|')
        if len(c) > 2 and c[0] == 'P':
            names['%08X' % int(c[1], 16)] = ' '.join(re.sub(r'~\w+~', '', c[2]).split())
    for row in (HERE / 'part_names_own.tsv').read_text(encoding='utf-8').splitlines():
        if row[:1] != '#':
            p, n = row.split('\t')
            names[p] = n
    for row in Path(tsv).read_text(encoding='utf-8').splitlines()[1:]:
        c = row.split('\t')
        if c[2] in ('game', 'ours'):
            names[c[0]] = c[1]
    named = lambda p: names.get(p) and not re.search(r' \d+$', names[p])
    by_slot = defaultdict(list)
    for p in sorted(parts):
        by_slot[parts[p][0]].append(p)
    field = lambda body, k: (re.findall(r'<%s>0x(\w+)' % k, body) or [None])[0]

    def fx(p, kind):
        return [effects[e][1] for e in parts[p][1] if effects.get(e, ('',))[0] == kind]

    def kids(p):
        return [k for kind in BUNDLES for b in fx(p, kind) for k in re.findall(r'0x(\w{8})', b.split('</name>', 1)[1]) if k in parts and k != p]

    def looks(p, deep=0):  # all it does, without the records' own names
        own = sorted(re.sub(r'<name>.*?</name>|\s', '', effects[e][1]) for e in parts[p][1] if e in effects and effects[e][0] not in BUNDLES)
        return str((parts[p][0] if deep else '', own, sorted(looks(k, deep + 1) for k in kids(p)) if deep < 4 else ''))

    # the paints by the key of their color, and by the interior's: a swatch there spells out the paint it's made of
    paint = {}
    painted = set()  # the soft top colors the paint shop lists as one of the 250 paints: they keep the paint's name
    lines = (LUAU.parent / 'real_garages_paints.luau').read_text(encoding='utf-8').splitlines()
    for line in lines[:next(i for i, l in enumerate(lines) if l.strip().startswith('families'))]:
        m = re.match(r'\s*\{ "([^"]+)", (0x.*) \},', line)
        if m:
            key = field(fx(m[2].split(', ')[4][2:], SHADE)[0], '_0xC8D27281')
            paint[key] = m[1]
    for line in lines:
        painted.update(re.findall(r'^\s*\{ 0x(\w{8}), [1-9]\d* \}', line))
    votes = defaultdict(Counter)
    for p in parts:
        for b in fx(p, SHADE):
            if '<_0xC8D27281>0x00000000' in b:
                votes[field(b, '_0x2C89A8D2')].update(paint[k] for k in re.findall(r'<_0xC8D27281>0x(\w+)', b)[1:] if k in paint)
    palette = {}
    if PALETTE.is_file():
        for row in PALETTE.read_text().splitlines()[1:]:
            i, c = row.split('\t')
            palette[int(i)] = tuple(bytes.fromhex(c))

    def rgb_of(key):
        i, rgb = colors.get(key, (None, None))
        return None if i is None else rgb if i < 0 else palette.get(i)

    def color(key):
        if key in WORDS:
            return WORDS[key]
        if key in paint:
            return paint[key]
        if votes[key]:
            return votes[key].most_common(1)[0][0]
        return plain_word(rgb_of(key)) if rgb_of(key) else None

    # carbon and plastic, by the parts that have a name
    exact = defaultdict(Counter)
    for p in parts:
        if named(p) and not kids(p) and parts[p][0] not in ('5FBD8E4D', 'CD3C05E8') and re.search('Carbon|Plastic', names[p]):
            ids = {tuple(field(b, k) or 'Default' for k in ('_0x7A84E7BF', '_0x2C89A8D2', '_0xA8167B82')) for b in fx(p, MATERIAL)}
            if len(ids) == 1:
                exact[ids.pop()][names[p]] += 1
    exact = {k: c.most_common(1)[0][0] for k, c in exact.items()}

    def material(b):
        kind, key, over = field(b, '_0x7A84E7BF'), field(b, '_0x2C89A8D2'), field(b, '_0xA8167B82') or 'Default'
        word = color(key)
        if (kind, key, over) in exact:
            return exact[kind, key, over]
        if not word or key == CARBON:
            return None
        if kind == BLACK_METAL and word == 'Black':
            return 'Black Metal'
        if kind == SATIN_CHROME and word == 'Chrome':
            return 'Satin Chrome'
        if word in METALS:
            return word
        if kind == BRUSHED:
            return word.replace(' Gold', ' Brushed Gold')
        if over in ROUGH:
            return 'Textured ' + word
        return ('Anodized ' if kind == ANODIZED else 'Satin ' if kind == SATIN else '') + word

    def tint(p):
        b = fx(p, TINT)
        return TINTS.get(field(b[0], '_0x1D74B72B')) if b else None

    def glass(p):
        got = {}
        for k in kids(p):
            if parts[k][0] in GLASS:
                got[GLASS[parts[k][0]]] = tint(k)
            elif parts[k][0] == GLASS_SETS[0]:
                got.update(glass(k))
        return got

    def glass_name(p):
        g = glass(p)
        if len(g) < 3 or not all(g.values()):
            return None
        if g[1] == g[2]:
            return g[1] + ', Clear Windscreen' if g[0] == 'No Tint' != g[1] else g[1]
        return f"Front {g[1].split(' ')[0]} Back {g[2].split(' ')[0]}"

    def seat(p):
        z = {parts[k][0]: k for k in kids(p)}
        if set(z) != set(SEAT_ZONES):
            return None
        kinds = [{field(b, '_0x7A84E7BF') for b in fx(z[s], MATERIAL)} for s in SEAT_ZONES]
        word = [next((t[k] for t in (CLOTH_KINDS, PATTERNS) for k in sorted(ks) if k in t), None) for ks in kinds]
        if not all(word):
            return None
        a, b, c = word
        if a in PATTERNS.values():
            return 'Full ' + a if a == b == c else f'{a} {b}'
        return 'Full ' + a if a == b else f'{a} & {b}'

    def interior(p):
        l = [color(field(b, '_0x2C89A8D2')) for k in sorted(kids(p), key=lambda k: parts[k][0]) for b in fx(k, SHADE)]
        if len(l) < 4 or not all(l):
            return None
        l = sorted((c for c, _ in Counter(l).most_common()), key=lambda c: c in BLAND)
        return ' & '.join(l[:2])  # (three or four never fit in a row)

    def pane(p):
        return next((WHOSE[g] for b in fx(p, USES) if (g := field(b, '_0x178CC382')) in WHOSE), None)

    def palette_place(p):  # the game's order of the fabrics: by hue
        b = fx(p, SHADE)
        return colors.get(field(b[0], '_0x2C89A8D2'), (0,))[0] if b else 0

    def fabric(p):  # by the paint's own name first: the shop's list of paints does the same
        b = fx(p, SHADE)
        return b and paint.get(field(b[0], '_0xC8D27281')) or single(p)

    def single(p):
        m, s = fx(p, MATERIAL), fx(p, SHADE)
        follow = {FOLLOWS.get(field(b, '_0x178CC382')) for b in fx(p, USES) if '<Priority>1<' in b} - {None}
        if len(follow) == 1:
            satin = m and all(field(b, '_0x7A84E7BF') == SATIN for b in m)
            return ('Satin ' if satin else '') + follow.pop()
        got = {material(b) for b in m}
        if len(got) == 1:
            return got.pop()
        if s:
            key = field(s[0], '_0xC8D27281')
            return color(key if key != '00000000' else field(s[0], '_0x2C89A8D2'))

    def set_name(p):
        got = {parts[k][0]: names[k] if named(k) else single(k) for k in kids(p)}
        return [n for n in dict.fromkeys(got.get(z) for z in SETS[parts[p][0]]) if n]

    # a number only where one vehicle's page would have the name twice
    models, groups, kits = defaultdict(set), {}, []
    for row in Path(tsv[:-4] + '.kits.tsv').read_text(encoding='utf-8').splitlines()[1:]:
        c = row.split('\t')
        if c[0] == 'group':
            groups[c[1]] = c[3].split()
        else:
            kits.append((c[1], c[3].split() + c[4].split(), c[4].split()))
    for kit, own, gs in kits:
        for p in own + [p for g in gs for p in groups.get(g, ())]:
            models[p].add(kit)

    sides = {}
    for row in (HERE / 'tire_sides.tsv').read_text(encoding='utf-8').splitlines()[1:]:
        p, c, picture = row.split('\t')
        sides[p] = (f'{SIDES[c]} {STENCILS[picture]}', tuple(bytes.fromhex(c)))

    def swatch(p):  # what a row's square shows: the part's one color, or the first of an interior's
        slot = parts[p][0]
        if slot == TIRE_SIDE:
            return sides[p][1]
        if slot in LAMPS + (HEADLIGHTS,):
            t = names.get(p, '') if named(p) else tint(p) or ''
            b = fx(p, TINT)
            if not b or 'Black' in t or 'No Tint' in t:
                return None
            v = int(re.search(r'<_0x46405B99>(\d+)', effects_of_tint[field(b[0], '_0x1D74B72B')]).group(1)) if field(b[0], '_0x1D74B72B') in effects_of_tint else None
            return v and (v & 255, v >> 8 & 255, v >> 16 & 255)
        own = [field(b, '_0xC8D27281') if field(b, '_0xC8D27281') not in (None, '00000000') else field(b, '_0x2C89A8D2')
               for k in ([p] if slot != INTERIOR else sorted(kids(p), key=lambda k: parts[k][0])) for b in fx(k, SHADE) + fx(k, MATERIAL)]
        if slot == INTERIOR:
            own.sort(key=lambda k: color(k) in BLAND)
        elif len(set(own)) != 1 or any('<Priority>1<' in b and FOLLOWS.get(field(b, '_0x178CC382')) for b in fx(p, USES)):
            return None
        return own and rgb_of(own[0]) or None

    out, same = {}, []
    how = {**{s: tint for s in GLASS}, **{s: (lambda p: (lambda t: t and (t if t == 'No Tint' else t + ' Tint'))(tint(p))) for s in LAMPS},
           **{s: glass_name for s in GLASS_SETS}, SEAT: seat, INTERIOR: interior, **{s: single for s in SINGLE}, **{s: set_name for s in SETS}, **{s: pane for s in PANES}, CLOTH: fabric, TIRE_SIDE: lambda p: sides[p][0]}
    for slot in dict.fromkeys([*how, *SAME_IN]):
        first = {}
        for p in sorted(by_slot[slot], key=lambda p: (not named(p), names.get(p, '~'), p)) if slot in SAME_IN else ():
            l = looks(p)
            if l in first and not named(p):
                same.append(p)
            first.setdefault(l, p)
        if slot not in how:
            continue
        holders = defaultdict(set)  # name -> the kits that have it already
        for p in by_slot[slot]:
            if named(p):
                holders[names[p]] |= models[p]
        left = 0
        for p in sorted(by_slot[slot], key=lambda p: (p not in painted, palette_place(p))) if slot == CLOTH else by_slot[slot]:
            if named(p) and slot not in PANES:
                continue
            n = how[slot](p)
            if not n:
                left += 1
                continue
            if isinstance(n, list):
                n = next((x for x in [n[0]] + [f'{n[0]} & {m}' for m in n[1:]] if not holders[x] & models[p]), n[0])
            base, i = n, 1
            while p not in same and holders[n] & models[p]:
                i += 1
                n = f'{base} {i}'
            if p not in same:
                holders[n] |= models[p]
            out[p] = n
        print(slot, 'named', sum(1 for p in by_slot[slot] if p in out), 'left', left, 'twice', sum(1 for p in by_slot[slot] if p in same))
    # the light bulbs: their color isn't in the part records
    bulbs = [r.split('\t') for r in (HERE / 'light_bulbs.tsv').read_text(encoding='utf-8').splitlines()[1:]]
    out.update((p, n) for p, n, _ in bulbs if n)
    OUT.write_text('# Generated by tools/gen_colornames.py: PART<tab>NAME for the parts that are only a color, a tint or a material. Do not edit by hand.\n'
                   + ''.join(f'{p}\t{n}\n' for p, n in sorted(out.items())), encoding='utf-8', newline='\n')
    seen = {p: c for slot in (*SINGLE, INTERIOR, CLOTH, TIRE_SIDE, HEADLIGHTS, *LAMPS) for p in by_slot[slot] if (c := swatch(p))}
    # the wraps (tools/gen_wraps.py), all but the fades and patterns
    for row in (HERE / 'wraps.tsv').read_text(encoding='utf-8').splitlines():
        w = row.split('\t')
        if row[:1] != '#' and w[0] != 'finish' and w[5]:
            seen[w[2]] = tuple(int(w[5][i:i + 2], 16) for i in (0, 2, 4))
    seen.update((p, tuple(bytes.fromhex(c))) for p, _, c in bulbs)
    LUAU.write_text('-- Generated by tools/gen_colornames.py from the game files. Do not edit by hand.\n'
                    '-- same: parts that do exactly what another one on their page does. seen: what a part looks like (RGB)\n'
                    'return {\n\tsame = {\n' + ''.join('\t\t%s\n' % ' '.join(f'[0x{p}] = true,' for p in sorted(same)[i:i + 6]) for i in range(0, len(same), 6))
                    + '\t},\n\tseen = {\n' + ''.join('\t\t%s\n' % ' '.join('[0x%s] = 0x%02X%02X%02X,' % (p, *seen[p]) for p in sorted(seen)[i:i + 6]) for i in range(0, len(seen), 6))
                    + '\t},\n}\n', encoding='utf-8', newline='\n')
    print(len(out), 'names,', len(same), 'parts twice,', len(seen), 'with a swatch')


if __name__ == '__main__':
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    main(*sys.argv[1:])
