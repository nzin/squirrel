#!/usr/bin/env python3
"""Builds the alien boss art in godot/private/ from six screenshot source frames (a big-headed alien
in a domed flying machine on a flat light-gray background crossed by two guide lines).

    python3 tools/make_alien_art.py misc/alien/1.png misc/alien/2.png misc/alien/3.png misc/alien/4.png misc/alien/5.png misc/alien/6.png

The first three frames are the machine flying, the last three the machine dropping bombs (its two
tubes out underneath). Writes godot/private/alien_1..6.png: background and guide lines removed, every
frame pasted on one common canvas aligned on the guide lines' crossing. Prints the canvas size and the
body's box in the flying frames (fractions of the canvas: what Enemy.KINDS "boss_alien" uses as
"hit"). The art is licensed and kept out of the repository (see CREDITS.md). Needs Pillow.
"""
import os
import sys
from collections import deque
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "godot", "private")
TOL = 18       # this close to the background gray (and neutral) = background
HEIGHT = 450   # canvas height saved: about 3x the in-game size


def neutral(p, spread=14):
    return max(p) - min(p) <= spread


def guide_lines(im):
    """The columns and rows of the guide lines, read where they reach the picture's top and left."""
    w, h = im.size
    px = im.load()
    bg = px[3, 3][0]
    cols = [x for x in range(w) if abs(px[x, 2][0] - bg) > 15]
    rows = [y for y in range(h) if abs(px[2, y][0] - bg) > 15]
    return cols, rows


def neighbours(x, y, w, h):
    for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
        if 0 <= nx < w and 0 <= ny < h:
            yield nx, ny


def blobs(w, h, wanted):
    seen = [[False] * w for _ in range(h)]
    for sy in range(h):
        for sx in range(w):
            if seen[sy][sx] or not wanted(sx, sy):
                continue
            blob, stack = [], [(sx, sy)]
            seen[sy][sx] = True
            while stack:
                x, y = stack.pop()
                blob.append((x, y))
                for nx, ny in neighbours(x, y, w, h):
                    if not seen[ny][nx] and wanted(nx, ny):
                        seen[ny][nx] = True
                        stack.append((nx, ny))
            yield blob


def cut_out(path):
    """(picture without its background, x and y of the guide lines' crossing)"""
    im = Image.open(path).convert("RGB")
    w, h = im.size
    px = im.load()
    cols, rows = guide_lines(im)
    if not cols or not rows:
        sys.exit("%s: no guide lines found" % path)
    bg = px[3, 3][0]
    on_line = lambda x, y: any(abs(x - c) <= 1 for c in cols) or any(abs(y - r) <= 1 for r in rows)

    def background(x, y):
        p = px[x, y]
        if neutral(p) and abs(sum(p) / 3.0 - bg) <= TOL:
            return True
        return on_line(x, y) and neutral(p, 20) and 62 <= sum(p) / 3 <= 225  # (the line's core is darker)

    gone = [[False] * w for _ in range(h)]
    q = deque()
    for x in range(w):
        q.extend([(x, 0), (x, h - 1)])
    for y in range(h):
        q.extend([(0, y), (w - 1, y)])
    while q:
        x, y = q.popleft()
        if gone[y][x] or not background(x, y):
            continue
        gone[y][x] = True
        q.extend(neighbours(x, y, w, h))
    for _ in range(2):  # the anti-aliasing and sharpening glow around the dark outline
        halo = [(x, y) for y in range(h) for x in range(w)
                if not gone[y][x] and neutral(px[x, y]) and 100 <= sum(px[x, y]) / 3 <= 248
                and any(gone[ny][nx] for nx, ny in neighbours(x, y, w, h))]
        for x, y in halo:
            gone[y][x] = True
    for blob in list(blobs(w, h, lambda x, y: not gone[y][x])):
        if len(blob) < 150:  # specks
            for x, y in blob:
                gone[y][x] = True
    out = Image.new("RGBA", (w, h))
    op = out.load()
    for y in range(h):
        for x in range(w):
            if not gone[y][x]:
                op[x, y] = px[x, y] + (255,)
    return out, sum(cols) / len(cols), sum(rows) / len(rows)


def main(paths):
    os.makedirs(OUT, exist_ok=True)
    frames = []
    for path in paths:
        art, cx, cy = cut_out(path)
        box = art.getbbox()
        frames.append((art.crop(box), box[0] - cx, box[1] - cy))  # (position relative to the crossing)
    left = min(fx for _, fx, _ in frames)
    top = min(fy for _, _, fy in frames)
    right = max(fx + f.width for f, fx, _ in frames)
    bottom = max(fy + f.height for f, _, fy in frames)
    cw, ch = round(right - left), round(bottom - top)
    scale = HEIGHT / ch
    size = (round(cw * scale), HEIGHT)
    sheet = Image.new("RGBA", (size[0] * len(frames), HEIGHT), (60, 120, 190, 255))
    body = None
    for i, (f, fx, fy) in enumerate(frames):
        canvas = Image.new("RGBA", (cw, ch))
        canvas.paste(f, (round(fx - left), round(fy - top)))
        canvas = canvas.resize(size, Image.LANCZOS)
        canvas.save(os.path.join(OUT, "alien_%d.png" % (i + 1)))
        sheet.alpha_composite(canvas, (size[0] * i, 0))
        if i < 3:
            b = canvas.getchannel("A").point(lambda v: 255 if v > 127 else 0).getbbox()
            body = b if body is None else (min(body[0], b[0]), min(body[1], b[1]), max(body[2], b[2]), max(body[3], b[3]))
    sheet.convert("RGB").save(os.path.join(OUT, "alien_sheet_preview.png"))
    print("body: Rect2(%.2f, %.2f, %.2f, %.2f)" % (body[0] / size[0], body[1] / size[1],
          (body[2] - body[0]) / size[0], (body[3] - body[1]) / size[1]))
    print("canvas %dx%d (aspect %.3f)" % (size + (size[0] / size[1],)))


if __name__ == "__main__":
    if len(sys.argv) != 7:
        sys.exit(__doc__)
    main(sys.argv[1:])
