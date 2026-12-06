#!/usr/bin/env python3
"""Draws the narwhal of the dive levels (runs 10b-12b): original art, drawn from scratch by this
script.

    python3 tools/make_narwhal_art.py

Writes godot/assets/narwhal_1..3.png (320x160, shown at 160x80, facing left): tail level, tail up,
tail down. The game plays them as 1, 2, 1, 3 (Enemy.KINDS "narwhal"). Needs Pillow.
"""
import math
import os
import random
from PIL import Image, ImageChops, ImageDraw, ImageFilter

ASSETS = os.path.join(os.path.dirname(__file__), "..", "godot", "assets")
SIZE = (160, 80)       # in-game size
SAVE_SCALE = 2
SS = 8                 # drawn this many times the in-game size
BENDS = [0.0, -15.0, 15.0]  # how far the end of the tail is off level, per frame
OUTLINE = 1.7          # in-game px

INK = (22, 26, 48, 255)
BACK = (124, 132, 168, 255)
BACK_LIGHT = (162, 170, 204, 255)
BELLY = (226, 228, 238, 255)
SPOT = (88, 94, 132, 255)
FIN = (104, 111, 148, 255)
TUSK = (244, 232, 198, 255)
TUSK_SHADE = (196, 174, 130, 255)

# along the body, from the forehead to the root of the tail: (x, half height above, below)
PROFILE = [(42, 3, 5), (44, 10, 10), (48, 15, 14), (55, 20, 17), (66, 22, 20), (78, 21, 21),
           (92, 18, 19), (104, 13, 14), (114, 9, 9), (125, 5.5, 5.5), (135, 3.5, 3.5)]
MIDDLE = 40.0          # the height of the body's axis at the head
BEND_FROM = 84.0       # the tail bends from here on


def spine(x, bend):
    t = max(0.0, (x - BEND_FROM) / (PROFILE[-1][0] - BEND_FROM))
    return MIDDLE + bend * t * t


def at(points):
    return [(x * SS, y * SS) for x, y in points]


def smooth(points, closed=False, steps=6):
    """A rounded line through `points` (Catmull-Rom)."""
    n = len(points)
    out = []
    for i in range(n if closed else n - 1):
        p = [points[(i + k) % n] if closed else points[max(0, min(n - 1, i + k))] for k in (-1, 0, 1, 2)]
        for s in range(steps):
            t = s / steps
            out.append(tuple(0.5 * (2 * p[1][c] + (p[2][c] - p[0][c]) * t + (2 * p[0][c] - 5 * p[1][c] + 4 * p[2][c] - p[3][c]) * t * t
                                    + (3 * p[1][c] - p[0][c] - 3 * p[2][c] + p[3][c]) * t * t * t) for c in (0, 1)))
    return out if closed else out + [points[-1]]


def body_edges(bend):
    top = [(x, spine(x, bend) - up) for x, up, _ in PROFILE]
    bottom = [(x, spine(x, bend) + down) for x, _, down in PROFILE]
    return top, bottom


def fluke(bend):
    """The tail fin, turned the way the end of the body points."""
    end = PROFILE[-1][0]
    angle = math.atan2(2.0 * bend, end - BEND_FROM)
    shape = [(-5, -3), (3, -5), (10, -12), (17, -14), (15, -7), (10, 0), (15, 7), (17, 14), (10, 12), (3, 5), (-5, 3)]
    return [(end + px * math.cos(angle) - py * math.sin(angle), spine(end, bend) + px * math.sin(angle) + py * math.cos(angle))
            for px, py in shape]


def mask_of(shapes):
    mask = Image.new("L", (SIZE[0] * SS, SIZE[1] * SS), 0)
    d = ImageDraw.Draw(mask)
    for shape in shapes:
        d.polygon(at(shape), fill=255)
    return mask


def outlined(canvas, mask, paint):
    """Puts on `canvas` the part under `mask`, painted by `paint(draw)`, inside a dark outline."""
    grown = mask.filter(ImageFilter.MaxFilter(2 * int(OUTLINE * SS) + 1))
    canvas.paste(INK, (0, 0), grown)
    layer = Image.new("RGBA", canvas.size)
    paint(ImageDraw.Draw(layer))
    layer.putalpha(ImageChops.multiply(layer.getchannel("A"), mask))
    canvas.alpha_composite(layer)


def tusk(canvas):
    root, tip = (49.0, 43.0), (3.0, 47.0)
    shape = [(root[0], root[1] - 3.6), (tip[0], tip[1] - 0.6), (tip[0], tip[1] + 0.6), (root[0], root[1] + 3.6)]

    def paint(d):
        d.polygon(at(shape), fill=TUSK)
        for i in range(1, 8):  # the twist of the ivory
            x = tip[0] + i * 6.0
            y = tip[1] + (root[1] - tip[1]) * (x - tip[0]) / (root[0] - tip[0])
            d.line(at([(x - 2.0, y - 4.5), (x + 2.5, y + 4.5)]), fill=TUSK_SHADE, width=int(1.3 * SS))

    outlined(canvas, mask_of([shape]), paint)


def narwhal(bend):
    canvas = Image.new("RGBA", (SIZE[0] * SS, SIZE[1] * SS))
    top, bottom = body_edges(bend)
    tail = smooth(fluke(bend), True)
    body = smooth(top) + smooth(bottom)[::-1]

    def skin(d):
        d.polygon(at(body), fill=BACK)
        d.polygon(at(tail), fill=FIN)
        d.line(at(smooth([(x, y + 4.0) for x, y in top[2:-2]])), fill=BACK_LIGHT, width=int(3.5 * SS), joint="curve")
        rng = random.Random(7)
        for _ in range(30):  # the speckled back
            x = rng.uniform(66, 128)
            y = spine(x, bend) + rng.uniform(-15, 1)
            r = rng.uniform(0.8, 2.4)
            d.ellipse(at([(x - r, y - r * 0.7), (x + r, y + r * 0.7)]), fill=SPOT)
        under = [(x, spine(x, bend) + down * share) for (x, _, down), share in
                 zip(PROFILE, [0.7, 0.62, 0.56, 0.52, 0.45, 0.42, 0.45, 0.5, 0.6, 0.8, 1.0])]
        d.polygon(at(smooth(under) + smooth([(x, y + 3.0) for x, y in bottom])[::-1]), fill=BELLY)

    outlined(canvas, mask_of([body, tail]), skin)
    d = ImageDraw.Draw(canvas)
    d.line(at([(44.0, 49.0), (49.0, 51.0), (56.0, 50.0)]), fill=INK, width=int(1.2 * SS), joint="curve")  # mouth
    d.ellipse(at([(53.0, 33.0), (60.0, 40.0)]), fill=INK)  # eye
    d.ellipse(at([(54.2, 34.2), (56.8, 36.8)]), fill=(255, 255, 255, 255))
    d.line(at([(51.0, 31.0), (56.0, 29.0), (62.0, 31.5)]), fill=INK, width=int(1.3 * SS), joint="curve")  # brow
    d.ellipse(at([(66.0, 19.5), (73.0, 21.5)]), fill=INK)  # blowhole
    tusk(canvas)
    flipper = smooth([(70, 52), (77, 53), (88, 64), (90, 70), (84, 70), (74, 62)], True)
    outlined(canvas, mask_of([flipper]), lambda draw: draw.polygon(at(flipper), fill=FIN))
    return canvas


def main():
    for i, bend in enumerate(BENDS, 1):
        small = (SIZE[0] * SAVE_SCALE, SIZE[1] * SAVE_SCALE)
        art = narwhal(bend).convert("RGBa").resize(small, Image.LANCZOS).convert("RGBA")
        art.save(os.path.join(ASSETS, "narwhal_%d.png" % i))
        print("narwhal_%d.png: %dx%d, drawing %s" % ((i,) + art.size + (art.getbbox(),)))


if __name__ == "__main__":
    main()
