#!/usr/bin/env python3
"""Builds the rock golem boss art (run 15) in godot/private/ from eleven screenshot source frames (a
grey stone golem with pink eyes, facing left, on a flat grey background crossed by two thin guide
lines).

    python3 tools/make_golem_art.py misc/golem/golem_{01,02,03,04,05,06,07,08,09,10,11}.png

The frames, in order: 1-3 walking, 4-7 the slam (fists up, arms raised roaring, the leap, the
landing), 8-11 the throw (hand to the chin, arm raised, letting go, follow-through). Writes
godot/private/golem_1..11.png: guide lines and background removed, every frame pasted on one common
canvas, the upright guide line (the golem's own axis) in the same place and the lowest point of the
drawing on the canvas bottom (the game lifts the leaping frame itself). Prints the canvas size, the
body's box (Enemy.KINDS "boss_golem" "hit") and the hands the rock is held in and leaves from
(Enemy.GOLEM_HOLD and GOLEM_RELEASE), as fractions of the canvas. The art is licensed and kept out
of the repository (see CREDITS.md). Needs Pillow.
"""
import os
import sys
from collections import deque
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "godot", "private")
BG = (202, 200, 202)  # the background: a neutral grey (the golem's stone is bluer)
TOL = 6               # this close to it (and no bluer) = background
POCKET = 40           # a gap shut in by the drawing is background when it is at least this many pixels
SMUDGE = 450          # the largest pale smudge cleaned off outside the outline, in pixels
GAME_H = 170.0        # in-game height of the standing golem (frame 4)
STANDING = 3
SAVE_SCALE = 2        # the art is saved at this many times its in-game size
HOLD = (8, (272, 96))       # frame (0-based), source pixel: the raised fist that holds the rock...
RELEASE = (9, (84, 268))    # ...and the open hand it leaves from


def is_bg(p, tol=TOL):
    return max(abs(p[i] - BG[i]) for i in range(3)) <= tol and p[2] - p[0] <= 4


def is_line(p):
    """A pixel of a guide line (or of its soft edge): a neutral grey darker than the background."""
    return 80 <= p[0] <= 199 and abs(p[2] - p[0]) <= 4 and -4 <= p[1] - p[0] <= 1


def guides(im):
    """The upright guide line (its middle column) and the level one (rows; none when out of view)."""
    w, h = im.size
    px = im.load()
    cols = [x for x in range(w) if sum(1 for y in range(60) if sum(px[x, y]) < 480) > 40]
    rows = [y for y in range(h) if sum(1 for x in range(40) if sum(px[x, y]) < 480) > 30]
    if not cols:
        sys.exit("no upright guide line found")
    return cols, rows


def erase_guides(im, cols, rows):
    """Paints the guide lines over with the background wherever they show (the drawing covers them
    elsewhere)."""
    w, h = im.size
    px = im.load()
    for lines, length, at in ((cols, h, lambda c, i: (c, i)), (rows, w, lambda c, i: (i, c))):
        if not lines:
            continue
        first, last = lines[0] - 3, lines[-1] + 3
        for i in range(length):
            if not (is_bg(px[at(first - 1, i)], 12) or is_bg(px[at(last + 1, i)], 12)):
                continue  # the drawing is on both sides: it hides the line here
            for c in range(first, last + 1):
                if is_line(px[at(c, i)]):
                    px[at(c, i)] = BG


def neighbours(x, y, w, h):
    for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
        if 0 <= nx < w and 0 <= ny < h:
            yield nx, ny


def flood(w, h, start, wanted, seen):
    blob, q = [], deque(start)
    while q:
        x, y = q.popleft()
        if seen[y][x] or not wanted(x, y):
            continue
        seen[y][x] = True
        blob.append((x, y))
        q.extend(neighbours(x, y, w, h))
    return blob


def cut_out(path):
    """The frame without background and guide lines, with the upright line's x and the crop's corner."""
    im = Image.open(path).convert("RGB")
    cols, rows = guides(im)
    erase_guides(im, cols, rows)
    w, h = im.size
    px = im.load()
    seen = [[False] * w for _ in range(h)]
    border = [(x, y) for x in range(w) for y in (0, h - 1)] + [(x, y) for y in range(h) for x in (0, w - 1)]
    gone = set(flood(w, h, border, lambda x, y: is_bg(px[x, y]), seen))
    for sy in range(h):  # the gaps between arms and legs
        for sx in range(w):
            if not seen[sy][sx] and is_bg(px[sx, sy], 4):
                blob = flood(w, h, [(sx, sy)], lambda x, y: is_bg(px[x, y]), seen)
                if len(blob) >= POCKET:
                    gone.update(blob)
    # the video's noise leaves pale smudges outside the outline: neutral and light, unlike the stone.
    # They are small; a big patch that matches is stone showing through a break in the outline.
    def smudge(x, y):
        p = px[x, y]
        return (x, y) not in gone and 180 <= sum(p) / 3.0 <= 207 and abs(p[2] - p[0]) <= 8

    looked, smudges = [[False] * w for _ in range(h)], []
    for x, y in gone:
        for nx, ny in neighbours(x, y, w, h):
            if not looked[ny][nx] and smudge(nx, ny):
                blob = flood(w, h, [(nx, ny)], smudge, looked)
                if len(blob) <= SMUDGE:
                    smudges.extend(blob)
    gone.update(smudges)
    out = im.convert("RGBA")
    out_px = out.load()
    for x, y in gone:
        out_px[x, y] = (0, 0, 0, 0)
    # soften the edge: the picture's own blend of the dark outline into the background becomes alpha
    for y in range(h):
        for x in range(w):
            if (x, y) in gone or not any(n in gone for n in neighbours(x, y, w, h)):
                continue
            lum = sum(px[x, y]) / 3.0
            if 60 < lum < 200 and abs(px[x, y][2] - px[x, y][0]) <= 14:
                alpha = (201.0 - lum) / (201.0 - 30.0)
                out_px[x, y] = (24, 28, 34, round(255 * min(1.0, alpha)))
    # drop specks left over from the lines
    seen = [[False] * w for _ in range(h)]
    blobs = []
    for sy in range(h):
        for sx in range(w):
            if not seen[sy][sx] and out_px[sx, sy][3] > 0:
                blobs.append(flood(w, h, [(sx, sy)], lambda x, y: out_px[x, y][3] > 0, seen))
    biggest = max(len(b) for b in blobs)
    for b in blobs:
        if len(b) < biggest // 100:
            for x, y in b:
                out_px[x, y] = (0, 0, 0, 0)
    box = out.getchannel("A").point(lambda a: 255 if a > 60 else 0).getbbox()
    axis = (cols[0] + cols[-1]) / 2.0
    return out.crop(box), axis - box[0], (box[0], box[1])


def main(paths):
    if len(paths) != 11:
        sys.exit(__doc__)
    frames = [cut_out(p) for p in paths]
    left = max(axis for _, axis, _ in frames)
    right = max(im.width - axis for im, axis, _ in frames)
    width, height = int(left + right) + 4, max(im.height for im, _, _ in frames) + 2
    scale = GAME_H / frames[STANDING][0].height  # in-game px per source px
    small = (round(width * scale * SAVE_SCALE), round(height * scale * SAVE_SCALE))
    os.makedirs(OUT, exist_ok=True)
    placed = []
    for i, (im, axis, _) in enumerate(frames, 1):
        canvas = Image.new("RGBA", (width, height))
        at = (round(2 + left - axis), height - im.height)
        canvas.paste(im, at)
        placed.append(at)
        canvas.convert("RGBa").resize(small, Image.LANCZOS).convert("RGBA").save(os.path.join(OUT, "golem_%d.png" % i))
    print("canvas %dx%d, in game \"w\": %.0f, \"h\": %.0f" % (small + (width * scale, height * scale)))
    # the body: the standing frame, without the fists' reach
    im, _, _ = frames[STANDING]
    at = placed[STANDING]
    print("standing frame box: Rect2(%.2f, %.2f, %.2f, %.2f)" % (
        at[0] / width, at[1] / height, im.width / width, im.height / height))
    for name, (i, (sx, sy)) in (("GOLEM_HOLD", HOLD), ("GOLEM_RELEASE", RELEASE)):
        corner = frames[i][2]
        print("%s: Vector2(%.3f, %.3f)" % (name, (placed[i][0] + sx - corner[0]) / width, (placed[i][1] + sy - corner[1]) / height))


if __name__ == "__main__":
    main(sys.argv[1:])
