#!/usr/bin/env python3
"""Draws the treasure chest of the dive levels (runs 13b-15b): original art, drawn from scratch by
this script (an open wooden chest with silver trim, heaped with golden acorns and a few gems).

    python3 tools/make_treasure_chest_art.py

Writes godot/assets/treasure_chest_full.png and treasure_chest_empty.png (228x192, shown at 76x64,
the chest standing on the bottom edge). The glow and the sparkles are added by the game
(godot/scripts/treasure_chest.gd). Needs Pillow.
"""
import os
from PIL import Image, ImageChops, ImageDraw, ImageFilter

ASSETS = os.path.join(os.path.dirname(__file__), "..", "godot", "assets")
SIZE = (76, 64)        # in-game size
SAVE_SCALE = 3
SS = 9                 # drawn this many times the in-game size
OUTLINE = 1.0          # in-game px

INK = (38, 22, 20, 255)
WOOD = (150, 88, 44, 255)
WOOD_LIGHT = (188, 122, 62, 255)
WOOD_SHADE = (106, 60, 34, 255)
WOOD_DARK = (74, 40, 28, 255)
HOLLOW = (44, 24, 22, 255)
SILVER = (176, 188, 198, 255)
SILVER_LIGHT = (232, 240, 246, 255)
SILVER_SHADE = (116, 128, 144, 255)
GOLD = (246, 188, 44, 255)
GOLD_LIGHT = (255, 232, 128, 255)
GOLD_SHADE = (204, 134, 24, 255)
CAP = (176, 112, 26, 255)
CAP_LIGHT = (226, 166, 52, 255)
RUBY = (232, 64, 84, 255)
SAPPHIRE = (60, 152, 236, 255)
EMERALD = (62, 196, 112, 255)

# the corners of the box: front face, side face on the right, and the back edge of the opening
FRONT = [(4, 35), (53, 39), (53, 63), (6, 58)]
SIDE = [(53, 39), (72, 31), (70, 52), (53, 63)]
BACK_LEFT, BACK_RIGHT = (23, 28), (72, 31)
OPENING = [FRONT[0], FRONT[1], BACK_RIGHT, BACK_LEFT]
# the lid thrown back, seen from inside
LID = [BACK_LEFT, (20, 10), (25, 4), (35, 1.5), (62, 3), (71, 7), (74, 14), BACK_RIGHT]

# the heap, back to front: (x, y, size, tilt in degrees)
ACORNS = [(31, 25, 9, -20), (42, 22, 10, 8), (54, 24, 9, 24), (63, 28, 8, -12), (22, 30, 9, 16), (36, 29, 10, -34),
          (49, 28, 11, -6), (59, 33, 9, 30), (14, 34, 9, -14), (28, 35, 10, 22), (42, 35, 11, 4), (52, 37, 9, -26)]
GEMS = [(20, 34, 4.2, RUBY), (47, 21, 3.6, SAPPHIRE), (35, 37, 4.0, EMERALD), (62, 34, 3.2, RUBY)]


def at(points):
    return [(x * SS, y * SS) for x, y in points]


def mix(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)


def band(face, u0, u1, v0, v1):
    """The part of a four-cornered face (top left, top right, bottom right, bottom left) between the
    shares u0..u1 of its width and v0..v1 of its height."""
    def point(u, v):
        return mix(mix(face[0], face[1], u), mix(face[3], face[2], u), v)
    return [point(u0, v0), point(u1, v0), point(u1, v1), point(u0, v1)]


def part(canvas, shape, colour, detail=None, outline=OUTLINE):
    """One outlined polygon; `detail(draw)` paints inside it."""
    mask = Image.new("L", canvas.size, 0)
    ImageDraw.Draw(mask).polygon(at(shape), fill=255)
    if outline:
        grown = mask.filter(ImageFilter.MaxFilter(2 * int(outline * SS) + 1))
        canvas.paste(INK, (0, 0), grown)
    layer = Image.new("RGBA", canvas.size, colour)
    if detail:
        detail(ImageDraw.Draw(layer))
    layer.putalpha(ImageChops.multiply(layer.getchannel("A"), mask))
    canvas.alpha_composite(layer)


def dot(draw, x, y, r, colour):
    draw.ellipse(at([(x - r, y - r), (x + r, y + r)]), fill=colour)


def acorn(canvas, x, y, size, tilt):
    """A golden acorn `size` tall, centred on (x, y)."""
    w, h = int(size * SS * 1.2), int(size * SS * 1.5)
    stamp = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(stamp)
    cx, cy, u = w / 2.0, h / 2.0, size * SS / 10.0
    edge = 0.9 * SS

    def shape(points, colour):
        d.polygon([(cx + px * u, cy + py * u) for px, py in points], fill=colour, outline=INK, width=int(edge * 0.8))

    shape([(-3.6, -1.4), (3.6, -1.4), (3.4, 1.8), (2.0, 4.0), (0.0, 5.4), (-2.0, 4.0), (-3.4, 1.8)], GOLD)
    d.polygon([(cx + px * u, cy + py * u) for px, py in [(1.2, -0.6), (2.7, -0.6), (2.5, 1.6), (0.8, 3.8)]], fill=GOLD_SHADE)
    d.ellipse([cx - 2.5 * u, cy - 0.4 * u, cx - 1.2 * u, cy + 2.2 * u], fill=GOLD_LIGHT)
    shape([(-4.4, -0.6), (-3.9, -3.0), (-2.0, -4.3), (0.0, -4.6), (2.0, -4.3), (3.9, -3.0), (4.4, -0.6)], CAP)
    for px, py in ((-2.4, -1.9), (-0.2, -2.9), (2.0, -1.9)):
        d.ellipse([cx + (px - 0.6) * u, cy + (py - 0.5) * u, cx + (px + 0.6) * u, cy + (py + 0.5) * u], fill=CAP_LIGHT)
    d.line([(cx, cy - 4.4 * u), (cx + 1.1 * u, cy - 6.0 * u)], fill=INK, width=int(1.1 * u))
    stamp = stamp.rotate(tilt, Image.BICUBIC, expand=True)
    canvas.alpha_composite(stamp, (int(x * SS - stamp.width / 2), int(y * SS - stamp.height / 2)))


def gem(canvas, x, y, r, colour):
    shape = [(x - r, y - r * 0.2), (x - r * 0.45, y - r * 0.8), (x + r * 0.45, y - r * 0.8), (x + r, y - r * 0.2), (x, y + r)]
    light = tuple((c + 255) // 2 for c in colour[:3]) + (255,)
    part(canvas, shape, colour, lambda d: d.polygon(at([shape[0], shape[1], shape[2], (x - r * 0.2, y - r * 0.2)]), fill=light), 0.6)


def lid(canvas, full):
    middle = (47.0, 22.0)
    inner = [mix(p, middle, 0.17) for p in LID]
    part(canvas, LID, SILVER, lambda d: d.line(at(LID[1:6]), fill=SILVER_LIGHT, width=int(2.0 * SS), joint="curve"))

    def boards(d):
        for x in (32, 44, 56, 66):
            d.line(at([(x - 1, 0), (x + 1, 34)]), fill=HOLLOW, width=int(0.9 * SS))
            d.line(at([(x + 0.2, 0), (x + 2.2, 34)]), fill=WOOD, width=int(0.6 * SS))
        if full:  # the treasure lights up the foot of the lid
            glow = Image.new("RGBA", canvas.size)
            ImageDraw.Draw(glow).ellipse(at([(18, 17), (76, 42)]), fill=(255, 196, 70, 170))
            d._image.alpha_composite(glow.filter(ImageFilter.GaussianBlur(4 * SS)))

    part(canvas, inner, WOOD_DARK, boards, 0.8)
    for x, y in (LID[1], LID[3], LID[5], LID[6]):
        p = mix((x, y), middle, 0.08)
        dot(ImageDraw.Draw(canvas), p[0], p[1], 0.9, SILVER_SHADE)


def box(canvas):
    def front(d):
        d.polygon(at(band(FRONT, 0, 1, 0.16, 0.36)), fill=WOOD_LIGHT)
        for v in (0.4, 0.66):
            d.line(at(band(FRONT, 0, 1, v, v)[:2]), fill=WOOD_DARK, width=int(1.0 * SS))

    def side(d):
        for v in (0.4, 0.66):
            d.line(at(band(SIDE, 0, 1, v, v)[:2]), fill=WOOD_DARK, width=int(1.0 * SS))

    part(canvas, FRONT, WOOD, front)
    part(canvas, SIDE, WOOD_SHADE, side)
    # silver: the rim, the foot and the corner straps
    for face, metal, shine in ((FRONT, SILVER, SILVER_LIGHT), (SIDE, SILVER_SHADE, SILVER)):
        for v0, v1 in ((0.0, 0.2), (0.84, 1.0)):
            part(canvas, band(face, 0, 1, v0, v1), metal, lambda d: d.line(at(band(face, 0, 1, v0 + 0.05, v0 + 0.05)[:2]), fill=shine,
                                                                        width=int(1.1 * SS)), 0.7)
    for face, u0, u1, metal in ((FRONT, 0.0, 0.15, SILVER), (FRONT, 0.86, 1.0, SILVER), (SIDE, 0.0, 0.14, SILVER_SHADE),
                                (SIDE, 0.82, 1.0, SILVER_SHADE)):
        part(canvas, band(face, u0, u1, 0, 1), metal, outline=0.7)
        d = ImageDraw.Draw(canvas)
        for v in (0.1, 0.5, 0.92):
            p = band(face, (u0 + u1) / 2, 1, v, v)[0]
            dot(d, p[0], p[1], 1.1, INK)
            dot(d, p[0] - 0.3, p[1] - 0.3, 0.55, SILVER_LIGHT)
    # the lock plate and its keyhole
    c = band(FRONT, 0.5, 1, 0.42, 1)[0]
    plate = [(c[0] - 6.5, c[1] - 6.5), (c[0] + 6.5, c[1] - 5.8), (c[0] + 6.0, c[1] + 2.5), (c[0], c[1] + 8.0), (c[0] - 6.0, c[1] + 2.0)]
    part(canvas, plate, SILVER, lambda d: d.polygon(at([plate[0], plate[1], (c[0], c[1] - 2.5)]), fill=SILVER_LIGHT), 0.8)
    d = ImageDraw.Draw(canvas)
    dot(d, c[0], c[1] - 1.2, 2.0, INK)
    d.polygon(at([(c[0] - 0.8, c[1] - 0.6), (c[0] + 0.8, c[1] - 0.6), (c[0] + 1.5, c[1] + 4.2), (c[0] - 1.5, c[1] + 4.2)]), fill=INK)
    # the ring handle on the side
    r = band(SIDE, 0.48, 1, 0.5, 1)[0]
    for width, colour in ((3.0, INK), (1.4, SILVER_LIGHT)):
        pad = (width - 1.4) / 2.0
        d.ellipse(at([(r[0] - 3.8 - pad, r[1] - 1.6 - pad), (r[0] + 3.8 + pad, r[1] + 6.6 + pad)]), outline=colour, width=int(width * SS))
    dot(d, r[0], r[1] - 1.6, 1.8, SILVER_SHADE)


def chest(full):
    canvas = Image.new("RGBA", (SIZE[0] * SS, SIZE[1] * SS))
    lid(canvas, full)

    def inside(d):
        d.polygon(at([BACK_LEFT, BACK_RIGHT, mix(BACK_RIGHT, FRONT[1], 0.4), mix(BACK_LEFT, FRONT[0], 0.4)]), fill=WOOD_DARK)

    part(canvas, OPENING, GOLD_SHADE if full else HOLLOW, None if full else inside)
    if full:
        for x, y, size, tilt in ACORNS[:8]:
            acorn(canvas, x, y, size, tilt)
        gem(canvas, *GEMS[1])
        for x, y, size, tilt in ACORNS[8:]:
            acorn(canvas, x, y, size, tilt)
        for g in (GEMS[0], GEMS[2], GEMS[3]):
            gem(canvas, *g)
    box(canvas)
    return canvas


def main():
    small = (SIZE[0] * SAVE_SCALE, SIZE[1] * SAVE_SCALE)
    for name, full in (("full", True), ("empty", False)):
        art = chest(full).convert("RGBa").resize(small, Image.LANCZOS).convert("RGBA")
        art.save(os.path.join(ASSETS, "treasure_chest_%s.png" % name))
        print("treasure_chest_%s.png: %dx%d, drawing %s" % ((name,) + art.size + (art.getbbox(),)))


if __name__ == "__main__":
    main()
