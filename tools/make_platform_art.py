#!/usr/bin/env python3
"""Builds the wooden platform art in godot/private/ from two screenshot source images (a brown plank
with a dark outline on a flat gray-blue background): a short one and a long one.

    python3 tools/make_platform_art.py misc/platforms/short.png misc/platforms/long.png

Writes godot/private/platform_short.png and platform_long.png: background removed (the plank only,
anything else at the picture's edges is dropped), cropped and resized to the in-game size (see
Plank.WIDTHS in godot/scripts/plank.gd). Without them the game draws its own plank. Needs Pillow.
"""
import os
import sys
from collections import deque
from PIL import Image, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "godot", "private")
TOL = 30           # this close to the background colour (per channel) = background
SIZES = {"short": (115, 24), "long": (210, 24)}


def largest_blob(mask, w, h):
    seen = [[False] * w for _ in range(h)]
    best = []
    for sy in range(h):
        for sx in range(w):
            if seen[sy][sx] or not mask[sy][sx]:
                continue
            blob, q = [], deque([(sx, sy)])
            seen[sy][sx] = True
            while q:
                x, y = q.popleft()
                blob.append((x, y))
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if 0 <= nx < w and 0 <= ny < h and not seen[ny][nx] and mask[ny][nx]:
                        seen[ny][nx] = True
                        q.append((nx, ny))
            if len(blob) > len(best):
                best = blob
    return best


def cut_out(path):
    im = Image.open(path).convert("RGB")
    w, h = im.size
    px = im.load()
    bg = px[2, 2]
    mask = [[max(abs(px[x, y][i] - bg[i]) for i in range(3)) > TOL for x in range(w)] for y in range(h)]
    alpha = Image.new("L", (w, h), 0)
    ap = alpha.load()
    for x, y in largest_blob(mask, w, h):
        ap[x, y] = 255
    alpha = alpha.filter(ImageFilter.GaussianBlur(0.5))  # a soft edge
    out = im.convert("RGBA")
    out.putalpha(alpha)
    return out.crop(alpha.point(lambda v: 255 if v > 127 else 0).getbbox())


def main(short, long):
    os.makedirs(OUT, exist_ok=True)
    for name, path in (("short", short), ("long", long)):
        art = cut_out(path)
        found = art.size
        art = art.resize(SIZES[name], Image.LANCZOS)
        art.save(os.path.join(OUT, "platform_%s.png" % name))
        print("platform_%s: cut %dx%d, saved %dx%d" % ((name,) + found + art.size))


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    main(sys.argv[1], sys.argv[2])
