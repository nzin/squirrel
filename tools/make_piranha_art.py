#!/usr/bin/env python3
"""Builds the piranha art (12b) in godot/private/ from two source pictures of a yellow piranha on a
flat blue background (looking left): its mouth closed, and wide open.

    python3 tools/make_piranha_art.py misc/piranha/piranha_closed.png misc/piranha/piranha_open.png

Writes godot/private/piranha_1.png (closed) and piranha_2.png (open): background and stray specks
removed, the open one scaled to the same size as the closed one, both pasted on one common canvas with
their bodies in the same place. Prints the canvas size (Enemy.KINDS "piranha" "w" and "h") and the
fractions of it that make its collision box. The art is licensed and kept out of the repository (see
CREDITS.md); without it the game draws a plainer piranha itself. Needs Pillow.
"""
import os
import sys
from collections import deque
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "godot", "private")
STEP = 16                 # a background pixel differs from the one it was reached from by less than this
DARK = 70                 # ...and is lighter than this: the outline is dark
INK = (24, 18, 20)        # the outline's colour
POCKET = 12               # a gap shut in by the drawing is background when it is at least this many pixels
KEEP = 3000               # a piece of the cut-out smaller than this is a speck of the picture's noise
GAME_SCALE = 0.22         # in-game px per source px of the closed piranha
SAVE_SCALE = 2            # the art is saved at this many times its in-game size
# where the body is in each source picture (the big blue spot and the middle of the tail), and how
# much bigger the closed piranha is drawn than the open one
BODY = {"closed": ((346, 239), (511, 297)), "open": ((379, 199), (486, 267))}
OPEN_SCALE = 1.23


def neighbours(x, y, w, h):
    for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
        if 0 <= nx < w and 0 <= ny < h:
            yield nx, ny


def lum(p):
    return 0.299 * p[0] + 0.587 * p[1] + 0.114 * p[2]


def flood(w, h, seeds, grows, seen):
    """The pixels reached from `seeds` through pixels for which `grows(from_xy, to_xy)` holds."""
    blob, q = [], deque()
    for s in seeds:
        if not seen[s[1]][s[0]]:
            seen[s[1]][s[0]] = True
            q.append(s)
    while q:
        x, y = q.popleft()
        blob.append((x, y))
        for n in neighbours(x, y, w, h):
            if not seen[n[1]][n[0]] and grows((x, y), n):
                seen[n[1]][n[0]] = True
                q.append(n)
    return blob


def cut_out(path):
    """The picture without its background, as an RGBA image the size of the original."""
    im = Image.open(path).convert("RGB")
    w, h = im.size
    px = im.load()

    def close(a, b):
        return sum(abs(px[a][i] - px[b][i]) for i in range(3)) < STEP and lum(px[b]) > DARK

    seen = [[False] * w for _ in range(h)]
    border = [(x, y) for x in range(w) for y in (0, h - 1)] + [(x, y) for y in range(h) for x in (0, w - 1)]
    gone = set(flood(w, h, border, close, seen))
    bg_lum = sum(lum(px[p]) for p in gone) / len(gone)
    # the gaps shut in by the drawing (between teeth, say) that are the background's colour
    for sy in range(h):
        for sx in range(w):
            if not seen[sy][sx] and abs(lum(px[sx, sy]) - bg_lum) < 24 and px[sx, sy][2] > px[sx, sy][0] + 40:
                blob = flood(w, h, [(sx, sy)], lambda a, b: abs(lum(px[b]) - bg_lum) < 24 and px[b][2] > px[b][0] + 40, seen)
                if len(blob) >= POCKET:
                    gone.update(blob)
    out = im.convert("RGBA")
    out_px = out.load()
    for x, y in gone:
        out_px[x, y] = (0, 0, 0, 0)
    # the edge: what is left of the background blended into the outline becomes alpha
    ring = set(n for x, y in gone for n in neighbours(x, y, w, h) if n not in gone)
    ring |= set(n for x, y in ring for n in neighbours(x, y, w, h) if n not in gone)
    for x, y in ring:
        alpha = max(0.0, min(1.0, (bg_lum - lum(px[x, y])) / (bg_lum - lum(INK))))
        if alpha < 0.999 and lum(px[x, y]) < bg_lum:
            out_px[x, y] = INK + (round(255 * alpha),)
    # drop the specks of the picture's noise
    seen = [[False] * w for _ in range(h)]
    for sy in range(h):
        for sx in range(w):
            if not seen[sy][sx] and out_px[sx, sy][3] > 0:
                blob = flood(w, h, [(sx, sy)], lambda a, b: out_px[b][3] > 0, seen)
                if len(blob) < KEEP:
                    for x, y in blob:
                        out_px[x, y] = (0, 0, 0, 0)
    return out


def main(paths):
    if len(paths) != 2:
        sys.exit(__doc__)
    frames = []
    for name, path in zip(("closed", "open"), paths):
        art = cut_out(path)
        scale = OPEN_SCALE if name == "open" else 1.0
        if scale != 1.0:
            art = art.convert("RGBa").resize((round(art.width * scale), round(art.height * scale)), Image.LANCZOS).convert("RGBA")
        (ax, ay), (bx, by) = BODY[name]
        anchor = ((ax + bx) / 2.0 * scale, (ay + by) / 2.0 * scale)
        frames.append((art, anchor))
    boxes = [art.getchannel("A").point(lambda a: 255 if a > 60 else 0).getbbox() for art, _ in frames]
    left = max(ax - b[0] for (_, (ax, _)), b in zip(frames, boxes))
    right = max(b[2] - ax for (_, (ax, _)), b in zip(frames, boxes))
    above = max(ay - b[1] for (_, (_, ay)), b in zip(frames, boxes))
    below = max(b[3] - ay for (_, (_, ay)), b in zip(frames, boxes))
    width, height = int(left + right) + 4, int(above + below) + 4
    centre = (left + 2, above + 2)
    small = (round(width * GAME_SCALE * SAVE_SCALE), round(height * GAME_SCALE * SAVE_SCALE))
    os.makedirs(OUT, exist_ok=True)
    for i, (art, (ax, ay)) in enumerate(frames, 1):
        canvas = Image.new("RGBA", (width, height))
        canvas.alpha_composite(art, (round(centre[0] - ax), round(centre[1] - ay)))
        canvas.convert("RGBa").resize(small, Image.LANCZOS).convert("RGBA").save(os.path.join(OUT, "piranha_%d.png" % i))
    print("canvas %dx%d, in game \"w\": %.0f, \"h\": %.0f" % (small + (width * GAME_SCALE, height * GAME_SCALE)))
    # the box of the closed one's body and head, in fractions of the canvas
    x0, y0, x1, y1 = [(c + centre[k % 2] - frames[0][1][k % 2]) for k, c in enumerate(boxes[0])]
    print("closed fish spans x %.2f-%.2f, y %.2f-%.2f of the canvas" % (x0 / width, x1 / width, y0 / height, y1 / height))


if __name__ == "__main__":
    main(sys.argv[1:])
