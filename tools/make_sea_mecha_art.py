#!/usr/bin/env python3
"""Draws the sea bed walker of the dive levels 11b and 12b: original art, drawn from scratch by this
script (a yellow diving-bell machine on two piston legs, with a porthole, a periscope and a gun).

    python3 tools/make_sea_mecha_art.py

Writes godot/assets/sea_mecha_1..6.png (300x240, shown at 150x120, facing left, feet on the bottom
edge): 1-3 walking, 4 firing with the gun level, 5 the gun kicked up, 6 the gun still up, smoking.
Prints the gun's mouth in frame 4 (Enemy.MECHA_MUZZLE) as fractions of the picture. Needs Pillow.
"""
import math
import os
from PIL import Image, ImageChops, ImageDraw, ImageFilter

ASSETS = os.path.join(os.path.dirname(__file__), "..", "godot", "assets")
SIZE = (150, 120)      # in-game size
SAVE_SCALE = 2
SS = 6                 # drawn this many times the in-game size
OUTLINE = 1.8          # in-game px

INK = (26, 24, 36, 255)
HULL = (232, 176, 48, 255)
HULL_LIGHT = (252, 214, 100, 255)
HULL_SHADE = (180, 122, 32, 255)
BRASS = (150, 108, 62, 255)
STEEL = (96, 112, 122, 255)
STEEL_LIGHT = (150, 168, 176, 255)
STEEL_DARK = (62, 74, 86, 255)
GLASS = (46, 128, 104, 255)
GLOW = (132, 255, 168, 255)
GLOW_CORE = (226, 255, 232, 255)

HULL_BOX = (46, 24, 122, 90)
GUN_PIVOT = (76.0, 76.0)
GUN_LENGTH = 62.0
RAISED = math.radians(32)  # how far the gun kicks up


def at(points):
    return [(x * SS, y * SS) for x, y in points]


def oval(box, steps=48):
    cx, cy = (box[0] + box[2]) / 2.0, (box[1] + box[3]) / 2.0
    rx, ry = (box[2] - box[0]) / 2.0, (box[3] - box[1]) / 2.0
    return [(cx + rx * math.cos(math.tau * i / steps), cy + ry * math.sin(math.tau * i / steps)) for i in range(steps)]


def bar(a, b, wa, wb):
    """The four corners of a bar from a to b, wa wide at a and wb at b."""
    length = math.hypot(b[0] - a[0], b[1] - a[1]) or 1.0
    nx, ny = -(b[1] - a[1]) / length, (b[0] - a[0]) / length
    return [(a[0] + nx * wa / 2, a[1] + ny * wa / 2), (b[0] + nx * wb / 2, b[1] + ny * wb / 2),
            (b[0] - nx * wb / 2, b[1] - ny * wb / 2), (a[0] - nx * wa / 2, a[1] - ny * wa / 2)]


def part(canvas, shapes, colour, detail=None):
    """One outlined piece made of polygons; `detail(draw)` paints inside it."""
    mask = Image.new("L", canvas.size, 0)
    d = ImageDraw.Draw(mask)
    for shape in shapes:
        d.polygon(at(shape), fill=255)
    box = mask.getbbox()
    pad = int(OUTLINE * SS) + 2
    box = (max(0, box[0] - pad), max(0, box[1] - pad), min(canvas.width, box[2] + pad), min(canvas.height, box[3] + pad))
    grown = mask.crop(box).filter(ImageFilter.MaxFilter(2 * int(OUTLINE * SS) + 1))
    canvas.paste(INK, box, grown)
    layer = Image.new("RGBA", canvas.size, colour)
    if detail:
        detail(ImageDraw.Draw(layer))
    layer.putalpha(ImageChops.multiply(layer.getchannel("A"), mask))
    canvas.alpha_composite(layer)


def disc(canvas, c, r, colour, detail=None):
    part(canvas, [oval((c[0] - r, c[1] - r, c[0] + r, c[1] + r))], colour, detail)


def leg(canvas, hip, foot, colour):
    """A piston leg with a backward knee and a wide flat foot; `foot` is the middle of its sole."""
    ankle = (foot[0] + 2.0, foot[1] - 8.0)
    knee = ((hip[0] + ankle[0]) / 2.0 + 13.0, (hip[1] + ankle[1]) / 2.0)
    part(canvas, [bar(hip, knee, 11, 8)], colour)
    part(canvas, [bar(knee, ankle, 8, 10)], colour)
    disc(canvas, knee, 5.5, BRASS)
    part(canvas, [[(foot[0] - 17, foot[1]), (foot[0] - 12, foot[1] - 7), (foot[0] - 5, foot[1] - 10), (foot[0] + 9, foot[1] - 10),
                   (foot[0] + 13, foot[1])]], colour)


def flash(canvas, mouth, angle, far):
    """The burst of green light at (or, `far`, just beyond) the gun's mouth."""
    ux, uy = -math.cos(angle), -math.sin(angle)
    c = (mouth[0] + ux * (9 if far else 3), mouth[1] + uy * (9 if far else 3))
    reach = 8.0 if far else 11.0
    star = []
    for i in range(14):
        a = math.tau * i / 14
        r = reach if i % 2 == 0 else reach * 0.4
        star.append((c[0] + r * math.cos(a), c[1] + r * math.sin(a)))
    d = ImageDraw.Draw(canvas)
    d.polygon(at(star), fill=GLOW)
    d.polygon(at(oval((c[0] - reach * 0.34, c[1] - reach * 0.34, c[0] + reach * 0.34, c[1] + reach * 0.34))), fill=GLOW_CORE)


def gun(canvas, angle):
    """The gun turned `angle` up from level; returns its mouth."""
    def along(dist, off=0.0):
        return (GUN_PIVOT[0] - dist * math.cos(angle) + off * math.sin(angle),
                GUN_PIVOT[1] - dist * math.sin(angle) - off * math.cos(angle))

    part(canvas, [bar(along(-4), along(40), 21, 19)], STEEL,
         lambda d: d.line(at([along(-4, 5), along(40, 5)]), fill=STEEL_LIGHT, width=4 * SS))
    part(canvas, [bar(along(38), along(GUN_LENGTH - 7), 12, 12)], STEEL_DARK)
    part(canvas, [bar(along(GUN_LENGTH - 9), along(GUN_LENGTH), 19, 21)], BRASS)
    part(canvas, [bar(along(14), along(21), 24, 24)], BRASS)
    disc(canvas, GUN_PIVOT, 10, STEEL_DARK)
    disc(canvas, GUN_PIVOT, 3.5, BRASS)
    return along(GUN_LENGTH)


def walker(phase, angle=0.0, burst=None, smoke=False, standing=False):
    canvas = Image.new("RGBA", (SIZE[0] * SS, SIZE[1] * SS))
    swing, lift = math.cos(phase), math.sin(phase)
    bob = 0.0 if standing else -2.0 * abs(lift)
    near = (92.0, 118.0) if standing else (90.0 + 15.0 * swing, 118.0 - 9.0 * max(0.0, lift))
    far = (68.0, 118.0) if standing else (78.0 - 15.0 * swing, 118.0 - 9.0 * max(0.0, -lift))

    leg(canvas, (72.0, 80.0 + bob), far, STEEL_DARK)
    # the claw arm, behind
    part(canvas, [bar((110, 58 + bob), (130, 74 + bob), 10, 9)], STEEL_DARK)
    part(canvas, [[(124, 72 + bob), (138, 74 + bob), (142, 86 + bob), (136, 94 + bob), (135, 84 + bob), (129, 81 + bob)],
                  [(124, 72 + bob), (122, 82 + bob), (125, 93 + bob), (130, 94 + bob), (128, 84 + bob), (132, 78 + bob)]], STEEL)
    # the air tank on its back
    part(canvas, [[(112, 36 + bob), (124, 34 + bob), (132, 42 + bob), (132, 62 + bob), (124, 69 + bob), (112, 67 + bob)]], STEEL,
         lambda d: d.line(at([(126, 38 + bob), (126, 66 + bob)]), fill=STEEL_LIGHT, width=3 * SS))
    # the periscope
    part(canvas, [bar((98, 30 + bob), (98, 10 + bob), 7, 7)], STEEL)
    part(canvas, [[(84, 4 + bob), (102, 4 + bob), (102, 15 + bob), (84, 15 + bob)]], BRASS)
    disc(canvas, (84, 9.5 + bob), 4.5, GLOW)
    # the hull: a riveted bell
    hull = (HULL_BOX[0], HULL_BOX[1] + bob, HULL_BOX[2], HULL_BOX[3] + bob)

    def plates(d):
        d.polygon(at(oval((hull[0] - 20, hull[1] + 44, hull[2] + 20, hull[3] + 40))), fill=HULL_SHADE)
        d.arc([(hull[0] + 7) * SS, (hull[1] + 6) * SS, (hull[2] - 7) * SS, (hull[3] - 6) * SS], 215, 300, fill=HULL_LIGHT, width=5 * SS)
        d.line(at([(98, hull[1]), (104, hull[1] + 22), (104, hull[1] + 44), (98, hull[3])]), fill=BRASS, width=6 * SS, joint="curve")
        for dy in (10, 22, 34, 46, 57):
            d.ellipse(at([(109, hull[1] + dy), (112.5, hull[1] + dy + 3.5)]), fill=INK)

    part(canvas, [oval(hull)], HULL, plates)
    # the porthole it looks through
    eye = (68.0, 48.0 + bob)
    disc(canvas, eye, 18, BRASS)

    def glass(d):
        d.ellipse(at([(eye[0] - 11, eye[1] - 7), (eye[0] + 3, eye[1] + 7)]), fill=GLOW)
        d.ellipse(at([(eye[0] - 8, eye[1] - 3), (eye[0] - 2, eye[1] + 3)]), fill=GLOW_CORE)
        d.line(at([(eye[0] - 14, eye[1] - 12), (eye[0] + 14, eye[1] - 3)]), fill=BRASS, width=7 * SS)  # a frowning lid

    disc(canvas, eye, 12.5, GLASS, glass)
    d = ImageDraw.Draw(canvas)
    for i in range(6):
        a = math.tau * i / 6 + 0.5
        p = (eye[0] + 15.3 * math.cos(a), eye[1] + 15.3 * math.sin(a))
        d.ellipse(at([(p[0] - 1.4, p[1] - 1.4), (p[0] + 1.4, p[1] + 1.4)]), fill=HULL_LIGHT)
    leg(canvas, (94.0, 82.0 + bob), near, STEEL)
    mouth = gun(canvas, angle)
    if burst is not None:
        flash(canvas, mouth, angle, burst)
    if smoke:
        for dx, dy, r in ((-3, -9, 3.5), (1, -18, 2.6), (-6, -25, 1.8)):
            disc(canvas, (mouth[0] + dx, mouth[1] + dy), r, (198, 232, 244, 255))
    return canvas, mouth


def main():
    frames = [walker(0.35), walker(0.35 + math.tau / 3), walker(0.35 + 2 * math.tau / 3),
              walker(0.0, burst=False, standing=True), walker(0.0, RAISED, burst=True, standing=True),
              walker(0.0, RAISED, smoke=True, standing=True)]
    small = (SIZE[0] * SAVE_SCALE, SIZE[1] * SAVE_SCALE)
    for i, (canvas, _) in enumerate(frames, 1):
        art = canvas.convert("RGBa").resize(small, Image.LANCZOS).convert("RGBA")
        art.save(os.path.join(ASSETS, "sea_mecha_%d.png" % i))
        print("sea_mecha_%d.png: %dx%d, drawing %s" % ((i,) + art.size + (art.getbbox(),)))
    mouth = frames[3][1]
    print("MECHA_MUZZLE: Vector2(%.3f, %.3f)" % (mouth[0] / SIZE[0], mouth[1] / SIZE[1]))


if __name__ == "__main__":
    main()
