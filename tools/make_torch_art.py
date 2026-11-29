#!/usr/bin/env python3
"""Builds the night-mode torch art in godot/private/ from two screenshot-like sources: a torch
(a candle in a metal cage on a wooden pole) and a sheet of flame frames side by side, both on a flat
blue-gray background.

    python3 tools/make_torch_art.py misc/night/torch.png misc/night/flames.png

Writes godot/private/torch.png (background removed, trimmed) and godot/private/flame_1..N.png (the
frames of the sheet: soft alpha, so the glow fades out; all the same size, bottom-aligned so the
flame's base stays put). Prints the sizes. The art is licensed and kept out of the repository
(see CREDITS.md). Needs Pillow.
"""
import os
import sys
from collections import deque
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "godot", "private")
BG = (92, 92, 107)
TOL = 22          # torch: this close to the background colour (per channel) = background
POCKET_TOL = 12   # torch: enclosed pockets (between the cage bars) must match this tightly
FLAME_FULL = 70   # flames: colour distance from the background at which a pixel is fully opaque
FLAME_NONE = 14   # ... and below which it is fully transparent (the background noise)


def near(p, tol):
    return abs(p[0] - BG[0]) <= tol and abs(p[1] - BG[1]) <= tol and abs(p[2] - BG[2]) <= tol


def cut_torch(path):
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
        if x < 0 or y < 0 or x >= w or y >= h or gone[y][x] or not near(px[x, y], TOL):
            continue
        gone[y][x] = True
        q.extend([(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)])
    seen = [[False] * w for _ in range(h)]
    for sy in range(h):
        for sx in range(w):
            if gone[sy][sx] or seen[sy][sx] or not near(px[sx, sy], POCKET_TOL):
                continue
            comp, stack = [], [(sx, sy)]
            seen[sy][sx] = True
            while stack:
                x, y = stack.pop()
                comp.append((x, y))
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if 0 <= nx < w and 0 <= ny < h and not seen[ny][nx] and not gone[ny][nx] and near(px[nx, ny], POCKET_TOL):
                        seen[ny][nx] = True
                        stack.append((nx, ny))
            if len(comp) >= 12:
                for x, y in comp:
                    gone[y][x] = True
    out = Image.new("RGBA", (w, h))
    op = out.load()
    for y in range(h):
        for x in range(w):
            if not gone[y][x]:
                op[x, y] = px[x, y] + (255,)
    return out.crop(out.getbbox())


def cut_flames(path):
    im = Image.open(path).convert("RGB")
    w, h = im.size
    px = im.load()
    out = Image.new("RGBA", (w, h))
    op = out.load()
    for y in range(h):
        for x in range(w):
            r, g, b = px[x, y]
            d = max(abs(r - BG[0]), abs(g - BG[1]), abs(b - BG[2]))
            a = max(0.0, min(1.0, (d - FLAME_NONE) / (FLAME_FULL - FLAME_NONE)))
            if a <= 0.0:
                continue
            # un-blend the background: what colour would this pixel be on its own at that opacity
            col = [max(0, min(255, int((c - bgc * (1.0 - a)) / a))) for c, bgc in zip((r, g, b), BG)]
            op[x, y] = (col[0], col[1], col[2], int(a * 255))
    # split the sheet at the empty columns between the flames
    al = out.split()[3].load()
    cols = [any(al[x, y] > 40 for y in range(h)) for x in range(w)]
    spans, start = [], None
    for x in range(w + 1):
        on = x < w and cols[x]
        if on and start is None:
            start = x
        elif not on and start is not None:
            spans.append((start, x))
            start = None
    # merge spans separated by tiny gaps (a spark drifting away from its flame)
    merged = []
    for s in spans:
        if merged and s[0] - merged[-1][1] < 8:
            merged[-1] = (merged[-1][0], s[1])
        else:
            merged.append(s)
    return [out.crop((a, 0, b, h)) for a, b in merged if b - a > 20]


def main(torch_path, flames_path):
    os.makedirs(OUT, exist_ok=True)
    torch = cut_torch(torch_path)
    torch.save(os.path.join(OUT, "torch.png"))
    print("torch %dx%d" % torch.size)
    frames = cut_flames(flames_path)
    trimmed = []
    for f in frames:
        bb = f.getbbox()
        trimmed.append(f.crop(bb))
    cw = max(f.width for f in trimmed)
    ch = max(f.height for f in trimmed)
    sheet = Image.new("RGBA", (cw * len(trimmed) + torch.width, max(ch, torch.height)), (30, 30, 50, 255))
    for i, f in enumerate(trimmed):
        canvas = Image.new("RGBA", (cw, ch))
        canvas.paste(f, ((cw - f.width) // 2, ch - f.height))  # bottom-centred: the base stays put
        canvas.save(os.path.join(OUT, "flame_%d.png" % (i + 1)))
        sheet.alpha_composite(canvas, (cw * i, 0))
    sheet.alpha_composite(torch, (cw * len(trimmed), 0))
    sheet.convert("RGB").save(os.path.join(OUT, "torch_sheet_preview.png"))
    print("%d flame frames, each %dx%d" % (len(trimmed), cw, ch))


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    main(sys.argv[1], sys.argv[2])
