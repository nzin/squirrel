#!/usr/bin/env python3
"""Builds the carnivorous plant art in godot/private/ from five screenshot source frames (a cartoon
plant with a red, white-spotted, toothed head on a flat light-gray background crossed by two guide
lines).

    python3 tools/make_plant_art.py misc/plant/1.png misc/plant/2.png misc/plant/3.png misc/plant/4.png misc/plant/5.png

The frames, in order: head raised (closed), head stretched out (closed), jaws wide open, jaws half
shut, jaws wide open again. Writes godot/private/plant_1..5.png: background and guide lines removed,
every frame pasted on one common canvas aligned on the guide lines' crossing (the plant's root stays
put while its head moves). Prints the canvas size and each frame's head box (fractions of the canvas:
what Enemy.KINDS "plant" uses as "jaws"). The art is licensed and kept out of the repository (see
CREDITS.md). Needs Pillow.
"""
import os
import sys
from collections import deque
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "godot", "private")
BG = 199          # the flat gray of the screenshots
TOL = 20          # this close to it (and neutral) = background
POCKET_TOL = 7    # enclosed pockets (inside the tendrils' curls) must match this tightly
HEIGHT = 240      # canvas height saved: 3x the in-game size


def neutral(p, spread=14):
    return max(p) - min(p) <= spread


def near_bg(p, tol):
    return neutral(p) and abs(sum(p) / 3.0 - BG) <= tol


def guide_lines(im):
    """The columns and rows taken up by the guide lines."""
    w, h = im.size
    px = im.load()

    def grayish(p):
        return neutral(p) and 70 < p[0] < 185

    cols = [x for x in range(w) if sum(grayish(px[x, y]) for y in range(h)) > h * 0.4]
    rows = [y for y in range(h) if sum(grayish(px[x, y]) for x in range(w)) > w * 0.35]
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
    on_line = lambda x, y: any(abs(x - c) <= 2 for c in cols) or any(abs(y - r) <= 2 for r in rows)

    def background(x, y):
        p = px[x, y]
        return near_bg(p, TOL) or (on_line(x, y) and neutral(p, 24) and 90 <= sum(p) / 3 <= 225)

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
    for _ in range(2):  # the anti-aliasing between the outline and the gray
        halo = [(x, y) for y in range(h) for x in range(w)
                if not gone[y][x] and neutral(px[x, y]) and 100 <= sum(px[x, y]) / 3 <= 225
                and any(gone[ny][nx] for nx, ny in neighbours(x, y, w, h))]
        for x, y in halo:
            gone[y][x] = True
    # Gray still shut in by the drawing (the tendrils' curls, under the stem) is background too, but
    # the lips are shaded with the same gray: background is ringed by dark outline, a lip by white.
    for blob in list(blobs(w, h, lambda x, y: not gone[y][x] and near_bg(px[x, y], POCKET_TOL))):
        if len(blob) < 40:
            continue
        ring = set(blob)
        for _ in range(4):
            ring |= {n for p in ring for n in neighbours(p[0], p[1], w, h)}
        ring -= set(blob)
        white = sum(neutral(px[p], 24) and sum(px[p]) / 3 > 218 for p in ring) / len(ring)
        dark = sum(sum(px[p]) / 3 < 80 for p in ring) / len(ring)
        if white < 0.08 and dark >= 0.1:
            for x, y in blob:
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


def head_box(canvas):
    """Bounding box of the red head (the largest red patches)."""
    w, h = canvas.size
    px = canvas.load()
    red = lambda x, y: px[x, y][3] > 128 and px[x, y][0] > 120 and px[x, y][1] < 70 and px[x, y][2] < 70
    points = [p for blob in blobs(w, h, red) if len(blob) > 60 for p in blob]
    xs, ys = [p[0] for p in points], [p[1] for p in points]
    return min(xs) / w, min(ys) / h, (max(xs) - min(xs)) / w, (max(ys) - min(ys)) / h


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
    for i, (f, fx, fy) in enumerate(frames):
        canvas = Image.new("RGBA", (cw, ch))
        canvas.paste(f, (round(fx - left), round(fy - top)))
        canvas = canvas.resize(size, Image.LANCZOS)
        canvas.save(os.path.join(OUT, "plant_%d.png" % (i + 1)))
        sheet.alpha_composite(canvas, (size[0] * i, 0))
        print("frame %d head: Rect2(%.2f, %.2f, %.2f, %.2f)" % ((i + 1,) + head_box(canvas)))
    sheet.convert("RGB").save(os.path.join(OUT, "plant_sheet_preview.png"))
    print("canvas %dx%d (aspect %.3f)" % (size + (size[0] / size[1],)))


if __name__ == "__main__":
    if len(sys.argv) != 6:
        sys.exit(__doc__)
    main(sys.argv[1:])
