#!/usr/bin/env python3
"""Builds the space skunk of the moon runs (16-18): the three skunk frames with a glass space helmet
(collar ring and antenna included) over the head.

    python3 tools/make_space_skunk_art.py

Reads godot/assets/skunk_1..3.png and writes godot/assets/space_skunk_1..3.png, a little wider and
taller than the originals (the helmet sticks out in front of the nose and under the chin). The
in-game size and hitbox are in Enemy.KINDS (godot/scripts/enemy.gd). Needs Pillow.
"""
import math
import os
from PIL import Image, ImageDraw

ASSETS = os.path.join(os.path.dirname(__file__), "..", "godot", "assets")
PAD = 30               # extra width on the left, for the front of the helmet
PAD_BOTTOM = 10        # ...and extra height under the feet, for its bottom (it rests on the ground)
SS = 4                 # supersampling
# the head in each source frame: centre x, centre y, vertical radius of the helmet round it
HEADS = [(46, 192, 55), (49, 187, 59), (45, 192, 55)]
WIDER = 1.27           # the skunk is drawn narrower than its picture: this keeps the helmet round

DARK = (22, 26, 34, 255)
GLASS = (150, 220, 255)
SILVER = (214, 224, 234, 255)
SHADE = (140, 156, 176, 255)
RED = (232, 64, 52, 255)
ORANGE = (255, 160, 40, 255)


def helmet(size, cx, cy, ry, wider=WIDER):
    """The back layer (antenna, drawn behind the glass) and the glass with its collar."""
    rx = ry * wider
    big = (size[0] * SS, size[1] * SS)

    def box(x, y, a, b):
        return [(x - a) * SS, (y - b) * SS, (x + a) * SS, (y + b) * SS]

    def at(angle, k=1.0):  # a point on the helmet (degrees, clockwise from the right)
        return (cx + rx * k * math.cos(math.radians(angle)), cy + ry * k * math.sin(math.radians(angle)))

    layer = Image.new("RGBA", big)
    d = ImageDraw.Draw(layer)
    # antenna
    foot, tip = at(-62), (at(-62)[0] + 17, at(-62)[1] - 30)
    for colour, width in ((DARK, 8), (SILVER, 3)):
        d.line([(foot[0] * SS, foot[1] * SS), (tip[0] * SS, tip[1] * SS)], fill=colour, width=width * SS)
    d.ellipse(box(tip[0], tip[1], 10, 8), fill=DARK)
    d.ellipse(box(tip[0], tip[1], 7, 5.5), fill=RED)
    d.ellipse(box(tip[0] - 2.5, tip[1] - 2, 2.2, 1.7), fill=(255, 220, 210, 255))

    # the glass: nearly clear in the middle, bluer toward the edge
    glass = Image.new("RGBA", big)
    g = ImageDraw.Draw(glass)
    steps = 14
    for i in range(steps):
        k = 1.0 - 0.02 * i
        alpha = int(150 - 112 * (i / (steps - 1)) ** 0.5)
        g.ellipse(box(cx, cy, rx * k, ry * k), fill=GLASS + (alpha,))
    layer = Image.alpha_composite(layer, glass)
    d = ImageDraw.Draw(layer)
    d.ellipse(box(cx, cy, rx + 1, ry + 1), outline=DARK, width=6 * SS)
    d.ellipse(box(cx, cy, rx - 5, ry - 5), outline=(205, 242, 255, 210), width=2 * SS)

    # reflections
    shine = Image.new("RGBA", big)
    s = ImageDraw.Draw(shine)
    s.arc(box(cx, cy, rx - 12, ry - 11), 196, 262, fill=(255, 255, 255, 235), width=7 * SS)
    s.arc(box(cx, cy, rx - 12, ry - 11), 270, 282, fill=(255, 255, 255, 235), width=6 * SS)
    s.arc(box(cx, cy, rx - 11, ry - 10), 24, 62, fill=(255, 255, 255, 130), width=4 * SS)
    layer = Image.alpha_composite(layer, shine)

    # the collar: a ring seen from the side, where the head goes into it
    ring = Image.new("RGBA", big)
    r = ImageDraw.Draw(ring)
    outer = [at(a, 1.06) for a in range(-48, 77, 4)]
    inner = [(x - 17 * (0.55 + 0.45 * math.cos(math.radians(a - 14))), y) for a, (x, y) in
             zip(range(76, -49, -4), [at(a, 0.97) for a in range(76, -49, -4)])]
    shape = [(x * SS, y * SS) for x, y in outer + inner]
    r.polygon(shape, fill=SILVER)
    r.line(shape + shape[:2], fill=DARK, width=5 * SS, joint="curve")
    seam = [at(a, 0.99) for a in range(-40, 69, 4)]
    r.line([((x - 3) * SS, y * SS) for x, y in seam], fill=SHADE, width=4 * SS, joint="curve")
    lamp = at(20, 0.94)
    r.ellipse(box(lamp[0] - 3, lamp[1], 6, 5), fill=DARK)
    r.ellipse(box(lamp[0] - 3, lamp[1], 4, 3.2), fill=ORANGE)
    layer = Image.alpha_composite(layer, ring)
    return layer.resize(size, Image.LANCZOS)


def main():
    for i, (cx, cy, ry) in enumerate(HEADS, 1):
        skunk = Image.open(os.path.join(ASSETS, "skunk_%d.png" % i)).convert("RGBA")
        out = Image.new("RGBA", (skunk.width + PAD, skunk.height + PAD_BOTTOM))
        out.paste(skunk, (PAD, 0))
        out = Image.alpha_composite(out, helmet(out.size, cx + PAD, cy, ry))
        out.save(os.path.join(ASSETS, "space_skunk_%d.png" % i))
        print("space_skunk_%d: %dx%d" % ((i,) + out.size))


if __name__ == "__main__":
    main()
