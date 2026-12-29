"""The lots' pictures in the app, from screenshots taken in game (3840 x 2160): cropped to 16:9 and made small.

    python tools/gen_lotphotos.py <folder with the screenshots>      (needs Pillow)

Writes mod/scripts/real_garages_phone/apps/sunshine/lots/<lot id>.jpg. A new lot: a line in SHOTS.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageStat

OUT = Path(__file__).resolve().parent.parent / "mod/scripts/real_garages_phone/apps/sunshine/lots"
SIZE = (720, 405)  # the app's page is 690 wide
# lot id: file, the crop's left, top and width, and our map marker's middle to paint out, with where to take the ground from (dx, dy)
SHOTS = {
    "noveltease": ("vicetease", 250, 0, 2520),
    "chips": ("chips", 600, 350, 3000),
    "tenth": ("10thave", 700, 0, 2740),
    "oceanbeach": ("ocean_beach_new", 0, 150, 3570),
    "peacock2": ("double_pier_spot", 500, 100, 3000),
    "manatee3": ("admiral", 600, 300, 2900),
    "southpoint": ("southpoint", 200, 250, 3300),
    "house": ("jason", 0, 200, 3480),
    "gellhorn": ("paddock", 0, 100, 3660),
    "capri": ("capri", 0, 150, 3500, (1080, 1028), (-75, 6)),
    "kalaga": ("kalaga", 600, 200, 2900),
    "easttower": ("pegassi", 300, 100, 3400),
    "dinogolf": ("dino_golf", 500, 200, 3200, (2126, 1400), (80, 20)),
    "caladium": ("farm", 300, 300, 3300, (3014, 1121), (-80, 0)),
}


def main():
    src = Path(sys.argv[1])
    OUT.mkdir(exist_ok=True)
    for lot, (name, x, y, w, *mark) in SHOTS.items():
        im = Image.open(src / f"{name}.jpg").convert("RGB")
        if mark:
            (mx, my), (dx, dy) = mark
            r = 36
            box = (mx - r, my - r, mx + r, my + r)
            soft = Image.new("L", (2 * r, 2 * r), 0)
            ImageDraw.Draw(soft).rounded_rectangle((5, 5, 2 * r - 6, 2 * r - 6), 12, fill=255)
            im.paste(im.crop((box[0] + dx, box[1] + dy, box[2] + dx, box[3] + dy)), box[:2], soft.filter(ImageFilter.GaussianBlur(2)))
        im = im.crop((x, y, x + w, y + w * 9 // 16)).resize(SIZE, Image.LANCZOS)
        light = ImageStat.Stat(im.convert("L")).mean[0]
        if light < 105:  # the dark ones a little lighter, all about the same on the phone
            g = max(0.7, (light / 105) ** 0.6)
            im = im.point([round(255 * (v / 255) ** g) for v in range(256)] * 3)
        im.save(OUT / f"{lot}.jpg", quality=84, optimize=True, progressive=False)
        print(f"{lot}: {(OUT / f'{lot}.jpg').stat().st_size // 1024} KB, light {light:.0f}")


main()
