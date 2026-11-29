#!/usr/bin/env python3
"""Builds the snake art in godot/private/ from four screenshot-like source frames (a cartoon snake,
head raised, body slithering) on a flat light-gray background crossed by thin guide lines.

    python3 tools/make_snake_art.py misc/snake/37.png misc/snake/38.png misc/snake/39.png misc/snake/40.png

Writes godot/private/snake_1..4.png: background and guide lines removed, every frame pasted on one
common canvas, aligned on the head (left) and the ground (bottom), so the snake's head stays put
while its body wiggles. Prints the canvas size and the head/neck collision box (fractions of the
canvas). The art is licensed and kept out of the repository (see CREDITS.md). Needs Pillow.
"""
import os
import sys
from collections import deque
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "godot", "private")
BG_MIN, BG_MAX = 55, 235  # the flat gray (about 199), the darker guide lines, up to the near-white
HALO_MIN = 60             # darker neutral pixels touching the background are anti-aliasing: trimmed


def neutral(p):
    return max(p) - min(p) <= 12


def is_bg(p):
    return neutral(p) and BG_MIN <= sum(p) // 3 <= BG_MAX


def cut_out(path):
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
    for _ in range(2):  # anti-aliasing halo between the outline and the gray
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
    for y in range(h):
        for x in range(w):
            if not gone[y][x]:
                op[x, y] = px[x, y] + (255,)
    return out.crop(out.getbbox())


def main(paths):
    os.makedirs(OUT, exist_ok=True)
    frames = [cut_out(p) for p in paths]
    cw = max(f.width for f in frames)
    ch = max(f.height for f in frames)
    sheet = Image.new("RGBA", (cw * len(frames), ch), (30, 60, 30, 255))
    canvases = []
    for i, f in enumerate(frames):
        canvas = Image.new("RGBA", (cw, ch))
        canvas.paste(f, (0, ch - f.height))  # head on the left, ground at the bottom
        canvas.save(os.path.join(OUT, "snake_%d.png" % (i + 1)))
        sheet.alpha_composite(canvas, (cw * i, 0))
        canvases.append(canvas)
        print("frame %d: %dx%d" % (i + 1, f.width, f.height))
    sheet.convert("RGB").save(os.path.join(OUT, "snake_sheet_preview.png"))
    # the head and neck: the part that matters when something runs into it (the first 40% of the width)
    hi_y = 1.0
    lo_y = 0.0
    for c in canvases:
        al = c.split()[3].load()
        top = min(y for y in range(ch) for x in range(int(cw * 0.4)) if al[x, y] > 40)
        lo_y = max(lo_y, top / ch)
    print("canvas %dx%d  head+neck: x 0.00-0.40, y from %.2f (tallest frame's top is 0)" % (cw, ch, lo_y))


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    main(sys.argv[1:])
