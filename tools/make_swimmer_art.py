#!/usr/bin/env python3
"""Draws the squirrel swimming without the Diver Armor in the dive levels (10b-12b): a squirrel in a
black wetsuit with yellow fins, an oxygen bottle on its back and a diving mask, lying along the water,
its tail streaming behind. Two frames, the legs kicking: godot/assets/swimmer_1.png and swimmer_2.png.

    python3 tools/make_swimmer_art.py

Our own drawing: the head is cut from godot/assets/squirrel.png, everything else is drawn here. The
picture is SIZE pixels, drawn in game at SIZE / SCALE (Squirrel.SWIM_DRAW_W/H in godot/scripts/squirrel.gd
must match). Needs Pillow.
"""
import math
import os
from PIL import Image, ImageDraw

ASSETS = os.path.join(os.path.dirname(__file__), "..", "godot", "assets")
SIZE = (336, 200)
SCALE = 4              # picture pixels per game pixel
SS = 3                 # drawn this many times bigger, then reduced
HEAD_FROM = (38, 0, 98, 57)   # the squirrel's head in squirrel.png
HEAD_AT = (190, 4)            # where its corner goes
HEAD_SCALE = 2.25

INK = (38, 22, 18, 255)
SUIT = (40, 40, 46, 255)
SUIT_LIGHT = (92, 92, 102, 255)
YELLOW = (252, 204, 44, 255)
YELLOW_SHADE = (222, 164, 22, 255)
FUR = (176, 84, 44, 255)
FUR_DARK = (132, 58, 30, 255)
FUR_LIGHT = (214, 130, 84, 255)
PAW = (190, 98, 56, 255)
GREY = (190, 192, 196, 255)
GREEN = (126, 156, 30, 255)
GLASS = (176, 226, 250, 60)

HIP = (104, 124)
SHOULDER = (196, 118)
# the two frames: where each leg's ankle is, and the fin's angle
LEGS = [
    {"far": ((50, 96), -150), "near": ((54, 158), 112)},
    {"far": ((44, 142), 150), "near": ((62, 100), -125)},
]
OL = 4  # outline


def P(p):
    return (p[0] * SS, p[1] * SS)


def disc(d, c, r, fill):
    d.ellipse([c[0] * SS - r * SS, c[1] * SS - r * SS, c[0] * SS + r * SS, c[1] * SS + r * SS], fill=fill)


def capsule(d, a, b, width, fill, ink=INK, outline=OL):
    """A thick line with round ends, outlined."""
    for w, col in ((width + 2 * outline, ink), (width, fill)):
        d.line([P(a), P(b)], fill=col, width=round(w * SS))
        disc(d, a, w / 2.0, col)
        disc(d, b, w / 2.0, col)


def poly(d, points, fill, ink=INK, outline=OL):
    pts = [P(p) for p in points]
    d.polygon(pts, fill=fill)
    d.line(pts + [pts[0]], fill=ink, width=round(outline * SS), joint="curve")
    for p in pts:
        d.ellipse([p[0] - outline * SS / 2, p[1] - outline * SS / 2, p[0] + outline * SS / 2, p[1] + outline * SS / 2], fill=ink)


def rotated(points, origin, degrees):
    a = math.radians(degrees)
    c, s = math.cos(a), math.sin(a)
    return [(origin[0] + x * c - y * s, origin[1] + x * s + y * c) for x, y in points]


def fin(d, ankle, degrees):
    shape = [(0, -8), (30, -19), (54, -17), (47, -4), (56, 0), (47, 4), (54, 17), (30, 19), (0, 8)]
    poly(d, rotated(shape, ankle, degrees), YELLOW)
    # a lighter blade and a darker edge
    inner = [(10, -4), (34, -10), (46, -9), (42, -2), (46, 0), (42, 2), (46, 9), (34, 10), (10, 4)]
    d.polygon([P(p) for p in rotated(inner, ankle, degrees)], fill=YELLOW_SHADE)
    top = [(0, -6), (28, -15), (50, -13), (28, -9), (4, -2)]
    d.polygon([P(p) for p in rotated(top, ankle, degrees)], fill=YELLOW)


def leg(d, hip, ankle, degrees):
    knee = ((hip[0] + ankle[0]) / 2.0 + 4, (hip[1] + ankle[1]) / 2.0 + (8 if ankle[1] > hip[1] else -8))
    capsule(d, hip, knee, 24, SUIT)
    capsule(d, knee, ankle, 19, SUIT)
    capsule(d, (hip[0] - 2, hip[1] - 5), (knee[0], knee[1] - 4), 6, SUIT_LIGHT, SUIT_LIGHT, 0)
    fin(d, ankle, degrees)


def tail(d):
    """The bushy tail streaming back and a little up."""
    outer = [(118, 78), (96, 50), (62, 28), (28, 20), (6, 34), (6, 58), (26, 76), (62, 92), (96, 100)]
    pts = [P(p) for p in outer]
    d.polygon(pts, fill=FUR)
    d.line(pts + [pts[0]], fill=INK, width=OL * SS, joint="curve")
    for p in pts:
        d.ellipse([p[0] - OL * SS / 2, p[1] - OL * SS / 2, p[0] + OL * SS / 2, p[1] + OL * SS / 2], fill=INK)
    for a, b in (((98, 62), (60, 44)), ((86, 76), (44, 64)), ((60, 36), (24, 36))):  # fur stripes
        d.line([P(a), P(b)], fill=FUR_DARK, width=3 * SS)
    d.line([P((70, 30)), P((30, 28))], fill=FUR_LIGHT, width=3 * SS)


def tank(d):
    a, b = (96, 62), (186, 50)
    capsule(d, a, b, 38, YELLOW)
    capsule(d, (a[0] + 4, a[1] - 11), (b[0] - 6, b[1] - 12), 9, (255, 232, 130, 255), YELLOW, 0)  # shine
    for x in (130, 160):  # the bands
        t = (x - a[0]) / (b[0] - a[0])
        cy = a[1] + (b[1] - a[1]) * t
        d.line([P((x, cy - 19)), P((x, cy + 19))], fill=INK, width=3 * SS)
    capsule(d, (183, 40), (192, 38), 14, YELLOW_SHADE)  # neck and valve
    disc(d, (198, 40), 9, INK)
    disc(d, (198, 40), 6.5, YELLOW)
    disc(d, (198, 40), 2, INK)


def torso(d):
    capsule(d, (110, 118), SHOULDER, 52, SUIT)
    capsule(d, (118, 104), (190, 100), 7, SUIT_LIGHT, SUIT_LIGHT, 0)
    # the harness: a grey strap with a buckle
    d.line([P((150, 94)), P((156, 144))], fill=INK, width=14 * SS)
    d.line([P((150, 94)), P((156, 144))], fill=GREY, width=8 * SS)
    d.rectangle([P((145, 118))[0], P((145, 118))[1], P((162, 134))[0], P((162, 134))[1]], fill=GREY, outline=INK, width=3 * SS)


def arm(d):
    capsule(d, (196, 122), (240, 134), 19, SUIT)
    capsule(d, (232, 132), (262, 130), 15, PAW)  # the paw under the chin
    d.line([P((248, 123)), P((252, 135))], fill=INK, width=2 * SS)


def head(img):
    src = Image.open(os.path.join(ASSETS, "squirrel.png")).convert("RGBA").crop(HEAD_FROM)
    big = src.resize((round(src.width * HEAD_SCALE * SS), round(src.height * HEAD_SCALE * SS)), Image.LANCZOS)
    img.alpha_composite(big, (HEAD_AT[0] * SS, HEAD_AT[1] * SS))


def hood(d):
    """The wetsuit's hood over the back of the head (and the cut edge of its picture)."""
    pts = [(206, 12), (192, 22), (182, 58), (186, 100), (204, 126), (222, 112), (214, 84), (218, 40)]
    p = [P(q) for q in pts]
    d.polygon(p, fill=SUIT)
    d.line(p + [p[0]], fill=INK, width=OL * SS, joint="curve")
    d.line([P((200, 30)), P((194, 70)), P((200, 108))], fill=SUIT_LIGHT, width=3 * SS, joint="curve")


def mask(img):
    """The diving mask: one wide lens over both eyes, a yellow frame, a green rim at the front."""
    box = (214, 33, 308, 82)
    layer = Image.new("RGBA", img.size)
    d = ImageDraw.Draw(layer)
    b = [c * SS for c in box]
    d.rounded_rectangle(b, radius=22 * SS, fill=GLASS)
    d.rounded_rectangle([b[0] + 6 * SS, b[1] + 5 * SS, b[0] + 44 * SS, b[1] + 11 * SS], radius=3 * SS, fill=(255, 255, 255, 110))  # shine
    img.alpha_composite(layer)
    d = ImageDraw.Draw(img)
    strap = [P((220, 48)), P((196, 44)), P((196, 62)), P((220, 66))]
    d.polygon(strap, fill=SUIT)
    d.line(strap + [strap[0]], fill=INK, width=2 * SS)
    out = [b[0] - 3 * SS, b[1] - 3 * SS, b[2] + 3 * SS, b[3] + 3 * SS]
    d.rounded_rectangle(out, radius=25 * SS, outline=INK, width=3 * SS)   # the outline, outside the frame
    d.rounded_rectangle(b, radius=22 * SS, outline=YELLOW, width=7 * SS)  # the frame
    d.rounded_rectangle([b[0] + 7 * SS, b[1] + 7 * SS, b[2] - 7 * SS, b[3] - 7 * SS], radius=15 * SS, outline=INK, width=2 * SS)  # ...and the lens's edge
    d.arc([b[2] - 40 * SS, b[1], b[2], b[3]], -70, 70, fill=GREEN, width=7 * SS)  # the front edge


def regulator(d):
    pts = [(198, 40), (206, 60), (210, 98), (238, 126), (268, 128), (286, 116)]  # the hose to the mouth, over the shoulder
    d.line([P(p) for p in pts], fill=INK, width=9 * SS, joint="curve")
    d.line([P(p) for p in pts], fill=GREY, width=5 * SS, joint="curve")
    disc(d, (286, 114), 10, INK)
    disc(d, (286, 114), 7.5, GREY)
    disc(d, (286, 114), 3.5, YELLOW)


def frame(i):
    img = Image.new("RGBA", (SIZE[0] * SS, SIZE[1] * SS))
    d = ImageDraw.Draw(img)
    tail(d)
    leg(d, (HIP[0] - 8, HIP[1] - 4), *LEGS[i]["far"])
    tank(d)
    torso(d)
    leg(d, HIP, *LEGS[i]["near"])
    head(img)
    d = ImageDraw.Draw(img)
    hood(d)
    mask(img)
    d = ImageDraw.Draw(img)
    regulator(d)
    arm(d)
    out = img.convert("RGBa").resize(SIZE, Image.LANCZOS).convert("RGBA")
    return out


def main():
    for i in (0, 1):
        out = frame(i)
        out.save(os.path.join(ASSETS, "swimmer_%d.png" % (i + 1)))
    print("swimmer_1..2: %dx%d, drawn at %.0fx%.0f in game, box %s" % (SIZE + (SIZE[0] / SCALE, SIZE[1] / SCALE, out.getchannel("A").point(lambda a: 255 if a > 20 else 0).getbbox())))


if __name__ == "__main__":
    main()
