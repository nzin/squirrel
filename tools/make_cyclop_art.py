#!/usr/bin/env python3
"""Builds the cyclops boss art in godot/private/ from 20 screenshot-like source frames on a flat gray
background: 4 walking, 10 of the club attack (5 of the wind-up, 2 of the lunge, 3 of the recovery) and
6 of the earthquake (club planted, jump, stomp, crouching roar).

    python3 tools/make_cyclop_art.py misc/cyclop/41.png ... misc/cyclop/60.png

Writes godot/private/cyclop_1..20.png: background removed, every frame on ONE canvas (so the game can
stretch them all to one size), aligned on the feet line (bottom) and on the horizontal centre of the
body (the skin-coloured pixels), so the club and the arms swing around a body that stays put.
Prints the canvas size and the collision box of the walking body (fractions of the canvas).
The art is licensed and kept out of the repository (see CREDITS.md). Needs Pillow.
"""
import os
import sys
from collections import deque
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "godot", "private")
BG_MIN, BG_MAX = 100, 175  # the flat gray (139) and its slight noise
HALO_MIN = 50              # darker neutral pixels touching the background are anti-aliasing: trimmed
WALK = 4


def neutral(p):
    return max(p) - min(p) <= 10


def is_bg(p):
    return neutral(p) and BG_MIN <= sum(p) // 3 <= BG_MAX


def is_skin(p):
    r, g, b = p
    return r > 215 and 150 < g < 215 and 140 < b < 205 and 20 < r - g < 90


def cut_out(path):
    """-> (image, x of the body's centre in that image)."""
    im = Image.open(path).convert("RGB")
    w, h = im.size
    px = im.load()
    gone = [[False] * w for _ in range(h)]
    q = deque()
    for x in range(w):
        q.extend([(x, 0), (x, h - 1)])
    for y in range(h):
        q.extend([(0, y), (w - 1, y)])
    while q:
        x, y = q.popleft()
        if x < 0 or y < 0 or x >= w or y >= h or gone[y][x] or not is_bg(px[x, y]):
            continue
        gone[y][x] = True
        q.extend([(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)])
    for _ in range(2):
        halo = []
        for y in range(h):
            for x in range(w):
                if not gone[y][x] and neutral(px[x, y]) and sum(px[x, y]) // 3 >= HALO_MIN:
                    if any(0 <= nx < w and 0 <= ny < h and gone[ny][nx] for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))):
                        halo.append((x, y))
        for x, y in halo:
            gone[y][x] = True
    out = Image.new("RGBA", (w, h))
    op = out.load()
    sx = sn = 0
    for y in range(h):
        for x in range(w):
            if not gone[y][x]:
                op[x, y] = px[x, y] + (255,)
                if is_skin(px[x, y]):
                    sx += x
                    sn += 1
    box = out.getbbox()
    cx = (sx / sn if sn else (box[0] + box[2]) / 2.0) - box[0]
    return out.crop(box), cx


def main(paths):
    os.makedirs(OUT, exist_ok=True)
    cuts = [cut_out(p) for p in paths]
    left = max(cx for _, cx in cuts)                      # room left of the body centre
    right = max(f.width - cx for f, cx in cuts)           # room right of it
    cw = int(left + right) + 2
    ch = max(f.height for f, _ in cuts)
    sheet = Image.new("RGBA", (cw * len(cuts), ch), (40, 40, 60, 255))
    canvases = []
    for i, (f, cx) in enumerate(cuts):
        canvas = Image.new("RGBA", (cw, ch))
        canvas.paste(f, (int(left - cx), ch - f.height))  # body centre aligned, feet on the bottom
        canvas.save(os.path.join(OUT, "cyclop_%d.png" % (i + 1)))
        sheet.alpha_composite(canvas, (cw * i, 0))
        canvases.append(canvas)
    sheet.convert("RGB").save(os.path.join(OUT, "cyclop_sheet_preview.png"))
    # the walking body: rows/columns at least 15% opaque, on every walk frame
    lo_x, lo_y, hi_x, hi_y = 0.0, 0.0, 1.0, 1.0
    for c in canvases[:WALK]:
        al = c.split()[3].load()
        rows = [sum(1 for x in range(cw) if al[x, y] > 40) for y in range(ch)]
        cols = [sum(1 for y in range(ch) if al[x, y] > 40) for x in range(cw)]
        r = [i for i, v in enumerate(rows) if v > 0.15 * cw]
        k = [i for i, v in enumerate(cols) if v > 0.15 * ch]
        lo_x, lo_y = max(lo_x, k[0] / cw), max(lo_y, r[0] / ch)
        hi_x, hi_y = min(hi_x, (k[-1] + 1) / cw), min(hi_y, (r[-1] + 1) / ch)
    print("canvas %dx%d  walking hit Rect2(%.2f, %.2f, %.2f, %.2f)" % (cw, ch, lo_x, lo_y, hi_x - lo_x, hi_y - lo_y))


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    main(sys.argv[1:])
