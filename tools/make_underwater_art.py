#!/usr/bin/env python3
"""Draws the scrolling underwater background of the dive levels (runs 13b-15b): original art, drawn
from scratch by this script.

    python3 tools/make_underwater_art.py

Writes two horizontally looping layers (see Background in godot/scripts/background.gd, which draws
the water itself, the light and the bubbles):

  godot/assets/underwater_far.png    1600x330  hazy rock mounds, an arch and a sunken wreck
                                               (scrolls slowly; its bottom is hidden by the floor)
  godot/assets/underwater_floor.png  1600x180  the sand, flat where the diver stands (FEET rows down),
                                               corals and weeds behind, dark weeds in front

Needs Pillow.
"""
import math
import os
import random
from PIL import Image, ImageDraw

ASSETS = os.path.join(os.path.dirname(__file__), "..", "godot", "assets")
W = 1600
FAR_H = 330
FLOOR_H = 180
FEET = 76              # rows of the floor layer above the sand: Background puts the sand at the feet line
SS = 3                 # supersampling
MARGIN = 220           # drawn beyond both ends, so the layer loops

FAR = (44, 112, 154)
FAR_SHADE = (38, 100, 142)
FAR_LIGHT = (58, 130, 170)
SAND = (126, 168, 168)
SAND_TOP = (190, 216, 200)
SAND_SHADE = (96, 138, 148)
SAND_DEEP = (62, 104, 124)
SILHOUETTE = (14, 46, 68)
CORALS = [(214, 112, 112), (142, 110, 176), (226, 160, 92), (76, 156, 140)]


class Layer:
    """A supersampled canvas whose shapes are repeated every W pixels."""

    def __init__(self, height):
        self.height = height
        self.im = Image.new("RGBA", ((W + 2 * MARGIN) * SS, height * SS))
        self.d = ImageDraw.Draw(self.im)

    def _each(self, points):
        for off in (-W, 0, W):
            yield [((x + off + MARGIN) * SS, y * SS) for x, y in points]

    def polygon(self, points, colour):
        for p in self._each(points):
            self.d.polygon(p, fill=colour)

    def ellipse(self, cx, cy, rx, ry, colour):
        for (a, b) in self._each([(cx - rx, cy - ry), (cx + rx, cy + ry)]):
            self.d.ellipse([a, b], fill=colour)

    def stroke(self, points, widths, colour):
        """A line along `points`, as thick as `widths` (start, end), with round joints."""
        n = len(points) - 1
        for i in range(n + 1):
            r = (widths[0] + (widths[1] - widths[0]) * i / max(n, 1)) / 2.0
            self.ellipse(points[i][0], points[i][1], r, r, colour)
        for i in range(n):
            (x0, y0), (x1, y1) = points[i], points[i + 1]
            length = math.hypot(x1 - x0, y1 - y0) or 1.0
            nx, ny = -(y1 - y0) / length, (x1 - x0) / length
            a = (widths[0] + (widths[1] - widths[0]) * i / n) / 2.0
            b = (widths[0] + (widths[1] - widths[0]) * (i + 1) / n) / 2.0
            self.polygon([(x0 + nx * a, y0 + ny * a), (x1 + nx * b, y1 + ny * b),
                          (x1 - nx * b, y1 - ny * b), (x0 - nx * a, y0 - ny * a)], colour)

    def save(self, name):
        wide = self.im.resize((W + 2 * MARGIN, self.height), Image.LANCZOS)
        art = wide.crop((MARGIN, 0, MARGIN + W, self.height))
        art.save(os.path.join(ASSETS, name))
        print("%s: %dx%d" % ((name,) + art.size))


def weed(layer, rng, x, base, height, width, colour, sway):
    phase = rng.uniform(0, math.tau)
    points = [(x + sway * math.sin(phase + 4.2 * t) * t, base - height * t) for t in (i / 12.0 for i in range(13))]
    layer.stroke(points, (width, width * 0.25), colour)


def mound(layer, rng, cx, base, rx, ry):
    """A rounded boulder: a bumpy dome, lit from above."""
    bumps = [rng.uniform(0.9, 1.08) for _ in range(13)]
    dome = [(cx - rx * math.cos(math.pi * i / 12.0) * bumps[i], base - ry * math.sin(math.pi * i / 12.0) * bumps[i]) for i in range(13)]
    layer.polygon(dome + [(cx + rx, base + 20), (cx - rx, base + 20)], FAR)
    layer.polygon(dome[1:8] + [(cx - rx * 0.05, base - ry * 0.55), (cx - rx * 0.6, base - ry * 0.3)], FAR_LIGHT)
    layer.polygon(dome[8:] + [(cx + rx, base + 20), (cx + rx * 0.25, base + 20), (cx + rx * 0.45, base - ry * 0.45)], FAR_SHADE)
    for _ in range(int(rx / 18)):
        layer.ellipse(cx + rng.uniform(-0.6, 0.6) * rx, base - rng.uniform(0.1, 0.6) * ry, rng.uniform(3, 7), rng.uniform(2, 4), FAR_SHADE)


def arch(layer, cx, base):
    for i in range(25):
        a = math.pi * i / 24.0
        layer.ellipse(cx - 105 * math.cos(a), base - 40 - 135 * math.sin(a), 27 + 7 * math.sin(i * 2.3), 25 + 6 * math.cos(i * 1.7), FAR)
    for side in (-105, 105):
        layer.polygon([(cx + side - 34, base + 20), (cx + side - 24, base - 60), (cx + side + 24, base - 60), (cx + side + 36, base + 20)], FAR)
    rim = [(cx - 110 * math.cos(a), base - 48 - 142 * math.sin(a)) for a in (math.pi * i / 40.0 for i in range(5, 20))]
    layer.stroke(rim, (4, 11), FAR_LIGHT)


def wreck(layer, x, base):
    """The bow of a sunken ship, leaning, with its broken mast."""
    layer.polygon([(x, base - 70), (x + 40, base - 20), (x + 90, base + 20), (x + 290, base + 20), (x + 300, base - 62),
                   (x + 250, base - 50), (x + 232, base - 74), (x + 205, base - 52), (x + 120, base - 66)], FAR_SHADE)
    layer.stroke([(x + 4, base - 70), (x - 52, base - 104)], (7, 4), FAR_SHADE)
    layer.stroke([(x + 130, base - 60), (x + 168, base - 205)], (12, 7), FAR_SHADE)
    layer.stroke([(x + 125, base - 160), (x + 205, base - 140)], (6, 5), FAR_SHADE)
    layer.stroke([(x + 20, base - 62), (x + 150, base - 80), (x + 292, base - 60)], (4, 4), FAR_LIGHT)
    for k in range(4):
        layer.ellipse(x + 95 + 48 * k, base - 30, 9, 9, FAR)


def far_layer():
    rng = random.Random(13)
    layer = Layer(FAR_H)
    base = FAR_H - 20
    arch(layer, 260, base)
    wreck(layer, 900, base)
    for cx, rx, ry in [(40, 110, 85), (160, 70, 48), (455, 90, 120), (560, 130, 68), (720, 60, 140), (790, 95, 62),
                       (1270, 105, 100), (1385, 70, 150), (1475, 120, 70)]:
        mound(layer, rng, cx, base, rx, ry)
    for _ in range(34):
        weed(layer, rng, rng.uniform(0, W), base + 14, rng.uniform(50, 150), rng.uniform(4, 8), FAR_SHADE, rng.uniform(8, 18))
    layer.save("underwater_far.png")


def branch_coral(layer, rng, x, y, size, colour, angle=-math.pi / 2, depth=3):
    end = (x + math.cos(angle) * size, y + math.sin(angle) * size)
    layer.stroke([(x, y), end], (3 + 2.6 * depth, 2 + 2.4 * (depth - 1)), colour)
    if depth > 1:
        for turn in (-0.55, 0.5):
            branch_coral(layer, rng, end[0], end[1], size * 0.78, colour, angle + turn + rng.uniform(-0.15, 0.15), depth - 1)


def tube_coral(layer, rng, x, base, colour):
    dark = tuple(c * 3 // 5 for c in colour)
    for k in range(rng.randint(3, 4)):
        tx, top = x + k * 12 - 18, base - rng.uniform(16, 46)
        layer.stroke([(tx, base + 4), (tx + rng.uniform(-4, 4), top)], (11, 11), colour)
        layer.ellipse(tx, top - 1, 4.5, 3, dark)


def fan_coral(layer, x, base, colour):
    for i in range(11):
        a = math.pi * (0.1 + 0.08 * i)
        tip = (x - 34 * math.cos(a), base - 44 * math.sin(a))
        layer.stroke([(x, base), tip], (5, 2.5), colour)
        layer.ellipse(tip[0], tip[1], 3.5, 3.5, colour)


def floor_layer():
    rng = random.Random(14)
    layer = Layer(FLOOR_H)
    top = FEET
    # behind the sand's edge: weeds and corals
    for _ in range(26):
        weed(layer, rng, rng.uniform(0, W), top + 8, rng.uniform(24, 72), rng.uniform(4, 6.5), (40, 118, 112), rng.uniform(5, 11))
    for i, x in enumerate([70, 330, 610, 880, 1130, 1420]):
        colour = CORALS[i % len(CORALS)]
        if i % 3 == 0:
            branch_coral(layer, rng, x, top + 6, 20, colour)
        elif i % 3 == 1:
            tube_coral(layer, rng, x, top + 2, colour)
        else:
            fan_coral(layer, x, top + 6, colour)
    # the sand: a flat top, where the diver stands
    layer.polygon([(0, top), (W, top), (W, FLOOR_H), (0, FLOOR_H)], SAND)
    layer.polygon([(0, top), (W, top), (W, top + 5), (0, top + 5)], SAND_TOP)
    for _ in range(24):  # ripples
        x, y = rng.uniform(0, W), rng.uniform(top + 12, top + 52)
        layer.ellipse(x, y, rng.uniform(26, 74), rng.uniform(2, 3.5), SAND_SHADE if rng.random() < 0.65 else SAND_TOP)
    for _ in range(30):  # pebbles and shells
        x, y = rng.uniform(0, W), rng.uniform(top + 10, top + 46)
        layer.ellipse(x, y, rng.uniform(3, 7), rng.uniform(2, 4), SAND_DEEP)
        layer.ellipse(x - 1, y - 1.5, 2.5, 1.2, SAND_TOP)
    for x in (230, 760, 1290):  # starfish
        star = [(x + (12 if i % 2 == 0 else 4.5) * math.cos(math.pi * i / 5.0), top + 26 + (7 if i % 2 == 0 else 3) * math.sin(math.pi * i / 5.0)) for i in range(10)]
        layer.polygon(star, CORALS[0])
    # in front: a dark bed of rocks and weeds along the bottom of the screen
    edge = [(x, FLOOR_H - 22 - 9 * math.sin(math.tau * x / W * 5) - 5 * math.sin(math.tau * x / W * 13 + 1.0)) for x in range(0, W + 1, 20)]
    layer.polygon(edge + [(W, FLOOR_H + 4), (0, FLOOR_H + 4)], SILHOUETTE)
    for _ in range(46):
        weed(layer, rng, rng.uniform(0, W), FLOOR_H - 12, rng.uniform(22, 66), rng.uniform(3.5, 6.5), SILHOUETTE, rng.uniform(4, 12))
    for x in (130, 505, 960, 1215, 1530):
        branch_coral(layer, rng, x, FLOOR_H - 18, 15, SILHOUETTE)
    layer.save("underwater_floor.png")


if __name__ == "__main__":
    far_layer()
    floor_layer()
