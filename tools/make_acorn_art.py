#!/usr/bin/env python3
"""Builds the acorn art in godot/private/ from two screenshot source images (a cartoon acorn with a
thick dark outline on a flat gray background crossed by faint lines): one lying flat, one tilted.

    python3 tools/make_acorn_art.py misc/acorn/flat.png misc/acorn/tilted.png

Writes godot/private/acorn_flat.png and acorn_tilted.png: background removed, mirrored
horizontally (so the nut points right, the way it flies), cropped and shrunk. The art is licensed and kept
out of the repository (see CREDITS.md). Needs Pillow.
"""
import os
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageOps

OUT = os.path.join(os.path.dirname(__file__), "..", "godot", "private")
OUTLINE_MAX = 75  # pixels darker than this belong to the black outline
HEIGHT = 66       # about 3x the in-game size: stays sharp full screen without shimmering


def cut_out(path):
    im = Image.open(path).convert("RGB")
    # The outline closes the acorn off: flood the outside from a corner, stopping at it.
    walls = im.convert("L").point(lambda v: 0 if v < OUTLINE_MAX else 255)
    padded = ImageOps.expand(walls, 1, 255)
    ImageDraw.floodfill(padded, (0, 0), 128)
    solid = padded.crop((1, 1, im.width + 1, im.height + 1)).point(lambda v: 0 if v == 128 else 255)
    solid = solid.filter(ImageFilter.GaussianBlur(0.8))  # a soft edge
    out = im.convert("RGBA")
    out.putalpha(solid)
    return ImageOps.mirror(out.crop(solid.point(lambda v: 255 if v > 40 else 0).getbbox()))


def main(flat, tilted):
    os.makedirs(OUT, exist_ok=True)
    for name, path in (("acorn_flat", flat), ("acorn_tilted", tilted)):
        art = cut_out(path)
        art = art.resize((round(art.width * HEIGHT / art.height), HEIGHT), Image.LANCZOS)
        art.save(os.path.join(OUT, name + ".png"))
        print("%s: %dx%d" % (name, art.width, art.height))


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    main(sys.argv[1], sys.argv[2])
