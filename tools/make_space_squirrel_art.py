#!/usr/bin/env python3
"""Builds the squirrel of the moon runs (16-18): its picture with the space skunk's glass helmet
(collar ring and antenna included) over the head.

    python3 tools/make_space_squirrel_art.py

Reads godot/assets/squirrel.png and writes godot/assets/space_squirrel.png, at twice the size and
with room added above (the antenna) and on the right (the front of the helmet): SCALE, PAD_TOP and
PAD_RIGHT must match Squirrel.HELMET_* (godot/scripts/squirrel.gd). Needs Pillow.
"""
import os
from PIL import Image

from make_space_skunk_art import ASSETS, helmet

SCALE = 2        # the new picture has this many pixels for one of squirrel.png
PAD_TOP = 24     # added room, in squirrel.png pixels
PAD_RIGHT = 10
HEAD = (68, 30)  # the middle of the head in squirrel.png...
RADIUS = 33      # ...and the helmet's vertical radius round it
WIDER = 1.07     # the helmet's width for its height: the game draws squirrel.png slightly narrower
DRAWN = 55.0     # the radius the helmet's line widths are made for (see make_space_skunk_art.py)


def main():
    squirrel = Image.open(os.path.join(ASSETS, "squirrel.png")).convert("RGBA")
    size = ((squirrel.width + PAD_RIGHT) * SCALE, (squirrel.height + PAD_TOP) * SCALE)
    out = Image.new("RGBA", size)
    big = squirrel.convert("RGBa").resize((squirrel.width * SCALE, squirrel.height * SCALE), Image.LANCZOS).convert("RGBA")
    out.paste(big, (0, PAD_TOP * SCALE))
    # the skunk faces left, the squirrel right: draw the helmet mirrored
    k = RADIUS * SCALE / DRAWN
    drawn = (round(size[0] / k), round(size[1] / k))
    cx, cy = HEAD[0] * SCALE / k, (HEAD[1] + PAD_TOP) * SCALE / k
    glass = helmet(drawn, drawn[0] - cx, cy, DRAWN, WIDER).transpose(Image.FLIP_LEFT_RIGHT)
    out = Image.alpha_composite(out, glass.convert("RGBa").resize(size, Image.LANCZOS).convert("RGBA"))
    out.save(os.path.join(ASSETS, "space_squirrel.png"))
    print("space_squirrel: %dx%d, drawing %s" % (size + (out.getchannel("A").point(lambda a: 255 if a > 20 else 0).getbbox(),)))


if __name__ == "__main__":
    main()
