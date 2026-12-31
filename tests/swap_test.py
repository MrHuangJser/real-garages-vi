"""Runs Rafi's fresh-car swap offline with someone riding along (swap_test.luau has the pretend game), and the undoing of
what was only looked at, on a car that takes parts late (undo_test.luau), which paint is on (paint_test.luau), and
the camera inside the car (inside_test.luau). License plate texts too (plates_test.luau), and the workshop's platform (workshop_test.luau),
the panels he takes off or puts in carbon (panels_test.luau), the radio after a move (radio_test.luau), and the
sections of his long lists (sections_test.luau).

  python tests/swap_test.py LUAU [SWAP_FILE]     must end "N passed, 0 failed"
"""
import pathlib
import re
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[1]
swap = pathlib.Path(sys.argv[2]) if len(sys.argv) > 2 else ROOT / 'mod/scripts/lib/real_garages_shop_swap.luau'
def lib(name):
    return (ROOT / f'mod/scripts/lib/{name}.luau').read_text(encoding='utf-8').replace('--!strict\n', '').replace('require("real_garages_lang")', 'LANG')


# the soft top fabrics that are none of the 250 paints have their names with all the other parts' (gen_colornames)
cloth = set(re.findall(r'\{ 0x(\w{8}), 0 \}', lib('real_garages_paints')))
fabrics = {m[1]: m[2] for n in range(4) for m in re.finditer(r'(?m)^(\w{8}) (.+)$', lib(f'real_garages_partnames_{n}')) if m[1] in cloth}

text = ('local FABRICS: { [number]: string } = { ' + ', '.join(f'[0x{p}] = "{n}"' for p, n in fabrics.items()) + ' }\nlocal LANG = (function(): any\n' + lib('real_garages_lang') + '\nend)()\n'
        + 'local INSIDE_TALLY = { 0, 0 }\nlocal VIEWS = (function(): any\n' + lib('real_garages_views') + '\nend)()\n'
        + 'local CAMERA = function(vise: any, require: any): any\n' + lib('real_garages_shop_camera') + '\nend\n'
        + (ROOT / 'tests/inside_test.luau').read_text(encoding='utf-8') + '\n'
        + 'local PAINT = (function(require: any): any\n' + lib('real_garages_shop_paint') + '\nend)(function(_)\n' + lib('real_garages_paints') + '\nend)\n'
        + (ROOT / 'tests/paint_test.luau').read_text(encoding='utf-8') + '\n'
        + 'local RESTORE = (function(): any\n' + lib('real_garages_shop_restore') + '\nend)()\n'
        + 'local RESPRAY = (function(): any\n' + lib('real_garages_respray') + '\nend)()\n'
        + 'local PAINTSHOP = function(require: any): any\n' + lib('real_garages_shop_paintshop') + '\nend\n'
        + (ROOT / 'tests/paintshop_test.luau').read_text(encoding='utf-8') + '\n'
        + 'local RIMKINDS = (function(): any\n' + lib('real_garages_rimkinds') + '\nend)()\nlocal RIMTWINS = (function(): any\n' + lib('real_garages_twins') + '\nend)()\n'
        + 'local SLOT_LIST = (function(): any\n' + lib('real_garages_slots') + '\nend)()\nlocal SECTIONS = (function(require: any): any\n' + lib('real_garages_shop_sections')
        + '\nend)(function(name) return if name == "real_garages_twins" then RIMTWINS else RIMKINDS end)\n'
        + 'local WRAP_DATA = (function(): any\n' + lib('real_garages_wraps') + '\nend)()\nlocal WRAPS = (function(require: any): any\n' + lib('real_garages_shop_wraps') + '\nend)(function(_) return WRAP_DATA end)\n'
        + 'local LIVERY = function(require: any): any\n' + lib('real_garages_shop_livery') + '\nend\n'
        + (ROOT / 'tests/livery_test.luau').read_text(encoding='utf-8') + '\n'
        + 'local ORDER = (function(): any\n' + lib('real_garages_order') + '\nend)()\n'
        + 'local PLATES = function(vise: any, require: any): any\n' + lib('real_garages_plates') + '\nend\n'
        + 'local PLATE_PAGE = function(require: any): any\n' + lib('real_garages_shop_plate') + '\nend\n'
        + (ROOT / 'tests/plates_test.luau').read_text(encoding='utf-8') + '\n'
        + 'local LINES = (function(): any\n' + lib('real_garages_shop_lines') + '\nend)()\n'
        + 'local WORKSHOP = function(vise: any, require: any): any\n' + lib('real_garages_workshop') + '\nend\n'
        + (ROOT / 'tests/workshop_test.luau').read_text(encoding='utf-8') + '\n'
        + 'local PRICES_LIB = function(vise: any, require: any): any\n' + lib('real_garages_shop_prices') + '\nend\n'
        + (ROOT / 'tests/arms_test.luau').read_text(encoding='utf-8') + '\n'
        + 'local PANELS = (function(require: any): any\n' + lib('real_garages_shop_panels') + '\nend)(function(_)\n' + lib('real_garages_panels') + '\nend)\n'
        + (ROOT / 'tests/panels_test.luau').read_text(encoding='utf-8') + '\n'
        + (ROOT / 'tests/sections_test.luau').read_text(encoding='utf-8') + '\n'
        + 'local SWAP = function(vise: any, require: any): any\n' + swap.read_text(encoding='utf-8').replace('require("real_garages_lang")', 'LANG') + '\nend\n'
        + 'local RADIO = function(require: any): any\n' + lib('real_garages_shop_radio') + '\nend\n'
        + (ROOT / 'tests/radio_test.luau').read_text(encoding='utf-8') + '\n'
        + 'local PARTS = function(require: any): any\n' + (ROOT / 'mod/scripts/lib/real_garages_shop_parts.luau').read_text(encoding='utf-8') + '\nend\n'
        + (ROOT / 'tests/undo_test.luau').read_text(encoding='utf-8') + '\n'
        + (ROOT / 'tests/swap_test.luau').read_text(encoding='utf-8'))
with tempfile.TemporaryDirectory(prefix='rgvi-swap-') as d:
    p = pathlib.Path(d) / 'swap.luau'
    p.write_text(text, encoding='utf-8')
    r = subprocess.run([sys.argv[1], str(p)], capture_output=True, text=True, encoding='utf-8', errors='replace')
out = (r.stdout + r.stderr).strip()
print(out)
sys.exit(0 if out.endswith(', 0 failed') else 1)
