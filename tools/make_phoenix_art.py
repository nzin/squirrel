#!/usr/bin/env python3
"""Builds the phoenix art in godot/private/ from 17 screenshot-like source frames plus 3 fireballs.

    python3 tools/make_phoenix_art.py misc/phoenix/17.png ... misc/phoenix/33.png  --fireballs misc/phoenix/34.png misc/phoenix/35.png misc/phoenix/36.png

Frames, in order: 4 of the burning ashes, 5 of the phoenix being born from the fire, 8 of it flying
(wings flapping). They sit on a flat gray background with faint guide lines. Writes
godot/private/phoenix_1..17.png - all on ONE canvas, so the game can stretch them to one size:
the ash and birth frames are aligned on the base of the ash heap (bottom, centred), the flight
frames on the middle of the bird, at a fixed height above it. The fire keeps soft edges (alpha from
the distance to the background); the gray ash heap stays opaque (enclosed background patches larger than a
few hundred pixels are the inside of the heap; smaller ones, between feathers or tail strands, are
transparent).
godot/private/fireball_1..3.png come from the 3 orbs on a dark background (alpha from brightness,
so the faint watermark text drops out); all the same size, centred.
Prints the canvas size and the collision box (fractions of the canvas) of the flying bird.
The art is licensed and kept out of the repository (see CREDITS.md). Needs Pillow.
"""
import os
import sys
from collections import deque
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "godot", "private")
BG = (146, 144, 147)
NEAR = 22          # a pixel this close to the background (per channel) is background-like
SOFT_FULL = 80     # colour distance at which a pixel is fully opaque
POCKET_MIN = 600   # an enclosed background patch at least this big is the inside of the ash heap
ASH, BORN, FLY = 4, 5, 8


def dist(p):
    return max(abs(p[0] - BG[0]), abs(p[1] - BG[1]), abs(p[2] - BG[2]))


def cut_frame(path):
    im = Image.open(path).convert("RGB")
    w, h = im.size
    px = im.load()
    like = [[dist(px[x, y]) <= NEAR for x in range(w)] for y in range(h)]
    # background-like pixels connected to the border
    outside = [[False] * w for _ in range(h)]
    q = deque()
    for x in range(w):
        q.extend([(x, 0), (x, h - 1)])
    for y in range(h):
        q.extend([(0, y), (w - 1, y)])
    while q:
        x, y = q.popleft()
        if x < 0 or y < 0 or x >= w or y >= h or outside[y][x] or not like[y][x]:
            continue
        outside[y][x] = True
        q.extend([(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)])
    # enclosed background-like patches: big ones are the inside of the heap (kept opaque)
    keep = [[False] * w for _ in range(h)]
    seen = [[False] * w for _ in range(h)]
    for sy in range(h):
        for sx in range(w):
            if not like[sy][sx] or outside[sy][sx] or seen[sy][sx]:
                continue
            comp, stack = [], [(sx, sy)]
            seen[sy][sx] = True
            while stack:
                x, y = stack.pop()
                comp.append((x, y))
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if 0 <= nx < w and 0 <= ny < h and like[ny][nx] and not outside[ny][nx] and not seen[ny][nx]:
                        seen[ny][nx] = True
                        stack.append((nx, ny))
            if len(comp) >= POCKET_MIN:
                for x, y in comp:
                    keep[y][x] = True
    out = Image.new("RGBA", (w, h))
    op = out.load()
    for y in range(h):
        for x in range(w):
            if keep[y][x]:
                op[x, y] = px[x, y] + (255,)
                continue
            if outside[y][x]:
                continue
            d = dist(px[x, y])
            a = 1.0 if d >= SOFT_FULL else max(0.0, (d - NEAR) / (SOFT_FULL - NEAR))
            if a <= 0.0:
                continue
            col = [max(0, min(255, int((c - bgc * (1.0 - a)) / a))) for c, bgc in zip(px[x, y], BG)]
            op[x, y] = (col[0], col[1], col[2], int(a * 255))
    return out.crop(out.getbbox())


def base_center(f):
    """x of the middle of the lowest opaque rows (the base of the ash heap)."""
    al = f.split()[3].load()
    w, h = f.size
    xs = [x for y in range(max(0, h - 8), h) for x in range(w) if al[x, y] > 128]
    return (min(xs) + max(xs)) / 2.0 if xs else w / 2.0


def cut_fireball(path):
    im = Image.open(path).convert("RGB")
    w, h = im.size
    px = im.load()
    out = Image.new("RGBA", (w, h))
    op = out.load()
    for y in range(h):
        for x in range(w):
            r, g, b = px[x, y]
            v = max(r, g, b)
            a = max(0.0, min(1.0, (v - 70) / 100.0))
            if a > 0.0:
                op[x, y] = (r, g, b, int(a * 255))
    return out.crop(out.getbbox())


def main(paths, fireballs):
    os.makedirs(OUT, exist_ok=True)
    frames = [cut_frame(p) for p in paths]
    assert len(frames) == ASH + BORN + FLY, "expected %d frames" % (ASH + BORN + FLY)
    grow = frames[:ASH + BORN]
    flying = frames[ASH + BORN:]
    half = max(max(base_center(f), f.width - base_center(f)) for f in grow)
    cw = int(max(2 * half, max(f.width for f in flying)) + 2)
    ground_h = max(f.height for f in grow)
    fly_h = max(f.height for f in flying)
    ch = int(max(ground_h, fly_h / 0.8))
    cy = ch * 0.4  # the flying bird's centre sits at 40% of the height
    sheet = Image.new("RGBA", (cw * len(frames), ch), (30, 30, 50, 255))
    canvases = []
    for i, f in enumerate(frames):
        canvas = Image.new("RGBA", (cw, ch))
        if i < ASH + BORN:
            canvas.paste(f, (int(cw / 2 - base_center(f)), ch - f.height))
        else:
            canvas.paste(f, ((cw - f.width) // 2, int(cy - f.height / 2)))
        canvas.save(os.path.join(OUT, "phoenix_%d.png" % (i + 1)))
        sheet.alpha_composite(canvas, (cw * i, 0))
        canvases.append(canvas)
    sheet.convert("RGB").save(os.path.join(OUT, "phoenix_sheet_preview.png"))
    # collision box of the flying bird: rows/cols at least 12% opaque, on every flight frame
    lo_x, lo_y, hi_x, hi_y = 0.0, 0.0, 1.0, 1.0
    for c in canvases[ASH + BORN:]:
        al = c.split()[3].load()
        rows = [sum(1 for x in range(cw) if al[x, y] > 40) for y in range(ch)]
        cols = [sum(1 for y in range(ch) if al[x, y] > 40) for x in range(cw)]
        r = [i for i, v in enumerate(rows) if v > 0.12 * cw]
        k = [i for i, v in enumerate(cols) if v > 0.12 * ch]
        lo_x, lo_y = max(lo_x, k[0] / cw), max(lo_y, r[0] / ch)
        hi_x, hi_y = min(hi_x, (k[-1] + 1) / cw), min(hi_y, (r[-1] + 1) / ch)
    print("canvas %dx%d (frames 1-%d)  flying hit Rect2(%.2f, %.2f, %.2f, %.2f)" % (cw, ch, len(frames), lo_x, lo_y, hi_x - lo_x, hi_y - lo_y))
    balls = [cut_fireball(p) for p in fireballs]
    side = max(max(b.width, b.height) for b in balls)
    for i, b in enumerate(balls):
        c = Image.new("RGBA", (side, side))
        c.paste(b, ((side - b.width) // 2, (side - b.height) // 2))
        c.save(os.path.join(OUT, "fireball_%d.png" % (i + 1)))
    print("%d fireballs, each %dx%d" % (len(balls), side, side))


if __name__ == "__main__":
    args = sys.argv[1:]
    if "--fireballs" not in args:
        sys.exit(__doc__)
    i = args.index("--fireballs")
    main(args[:i], args[i + 1:])
