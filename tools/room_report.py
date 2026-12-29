"""Reads what the dev tool real_garages_roomlab measured ([room] in vise.log): which size of vehicle each space has room for.

  python tools/room_report.py VISE_LOG [LOT]

For each space and size: "fits" as it is, how far it would have to move sideways or lengthways to fit, or "no".
Vehicles beside it aren't in it: only walls, trees, posts and roofs. L and R are as the parked driver sees it.
"""
import re
import sys

DIGITS = '0123456789abcdefghijklmnopqrstuv'
GAP = 0.25  # to spare on every side
# length, width, height in metres
SIZES = {'standard': (7.1, 3.0, 2.5), 'large': (10, 3.6, 4.0), 'Marshall': (7.0, 4.0, 3.6), 'bus': (13.2, 3.3, 3.5), 'Dump': (11.2, 7.3, 5.6)}
HEIGHTS = (0.6, 1.2, 2.0, 3.0, 4.2)


def value(c, step):
    return -1 if c == '?' else 99 if c == 'v' else DIGITS.index(c) * step


def clear(s, ahead, side, size):
    """Whether a vehicle stands free with its middle moved this far ahead and to the right."""
    long, wide, high = size
    for h in HEIGHTS:
        if h > high + GAP or h not in s:
            continue
        f, b, sides = s[h]
        if f < 14.9 and f < ahead + long / 2 + GAP or b < 14.9 and b < long / 2 - ahead + GAP:
            return False
        for k in range(31):
            m = (k - 15) * 0.5
            if abs(m - ahead) <= long / 2 + GAP:
                if sides[2 * k] < wide / 2 - side + GAP or sides[2 * k + 1] < wide / 2 + side + GAP:
                    return False
    for across, up in s['up'].items():
        if abs(across - side) <= wide / 2:
            for k in range(31):
                if abs((k - 15) * 0.5 - ahead) <= long / 2 and up[k] + 1 < high + GAP:
                    return False
    return True


def main():
    spaces = {}
    for line in open(sys.argv[1], encoding='utf-8', errors='replace'):
        m = re.search(r'\[room\] (\w+) (\d+) h([\d.]+) f(-?[\d.]+) b(-?[\d.]+) (\S+)', line)
        if m:
            s = spaces.setdefault((m[1], int(m[2])), {'up': {}})
            s[float(m[3])] = (float(m[4]), float(m[5]), [value(c, 0.25) for c in m[6]])
        m = re.search(r'\[room\] (\w+) (\d+) u(-?[\d.]+) (\S+)', line)
        if m:
            spaces.setdefault((m[1], int(m[2])), {'up': {}})['up'][float(m[3])] = [value(c, 0.5) for c in m[4]]
    moves = sorted(((a * 0.25, t * 0.25) for a in range(-12, 13) for t in range(-12, 13)), key=lambda p: p[0] ** 2 + p[1] ** 2)
    for (lot, i), s in sorted(spaces.items()):
        if len(sys.argv) > 2 and lot != sys.argv[2]:
            continue
        said = []
        for name, size in SIZES.items():
            at = next((p for p in moves if clear(s, *p, size)), None)
            said.append(f'{name}: ' + ('no' if at is None else 'fits' if at == (0, 0) else
                                       f'move {abs(at[0]):.2f} {"ahead" if at[0] > 0 else "back"}, {abs(at[1]):.2f} {"R" if at[1] > 0 else "L"}'))
        print(f'{lot} {i}  ' + ' | '.join(said))


main()
