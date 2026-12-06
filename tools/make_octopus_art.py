#!/usr/bin/env python3
"""Builds the octopus boss art (end of 15b) in godot/private/ from six screenshot source frames (a red
octopus on a flat blue background crossed by two thin guide lines), mirrored so that it looks left,
at the diver.

    python3 tools/make_octopus_art.py misc/octopus/octopus_{01,02,03,04,05,06}.png

The frames, in order: 1-3 attacking (tentacles lashing), 4-6 swimming as it arrives (tentacles drawn
together, opening, spread). Writes godot/private/octopus_1..6.png: guide lines and background removed,
mirrored, every frame pasted on one common canvas with the point where the guide lines cross in the
same place. Prints the canvas size, the boxes (Enemy.KINDS "boss_octopus" "hit" and "hit_attack") and
the point its ink leaves from (Enemy.OCTOPUS_INK), as fractions of the canvas. The art is licensed and
kept out of the repository (see CREDITS.md). Needs Pillow.
"""
import os
import sys
from collections import deque
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "godot", "private")
BG = (106, 172, 197)      # the background
BLUE = 91                 # ...its blue less its red: nothing in the octopus is that blue
EDGE = (46, 14, 18)       # the outline's colour
CLEAR = 60                # blue less red above this = background
POCKET = 12               # a gap shut in by the drawing is background when it is at least this many pixels
GAME_SCALE = 0.48         # in-game px per source px (the head comes out about 95 px wide)
SAVE_SCALE = 2            # the art is saved at this many times its in-game size
# boxes and points, in source px from the crossing of the guide lines, once mirrored (x: - is ahead)
BOX = (-60, -150, 200, 150)            # swimming: the head and the top of the arms
BOX_ATTACK = (-170, -150, 200, 150)    # attacking: with the arms thrown forward
INK = (-40, 30)                        # in front of it, under the eye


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


def guides(im):
    """The columns of the upright guide line and the rows of the level one."""
    w, h = im.size
    px = im.load()
    cols = [x for x in range(w) if sum(1 for y in range(30) if px[x, y][0] - px[x, y][2] > -60) > 20]
    rows = [y for y in range(h) if sum(1 for x in range(30) if px[x, y][0] - px[x, y][2] > -60) > 20]
    if not cols or not rows:
        sys.exit("guide lines not found")
    return cols, rows


def erase_guides(im, cols, rows):
    """Paints the guide lines over with the background wherever they show (the drawing hides them
    elsewhere)."""
    w, h = im.size
    px = im.load()
    for lines, length, at in ((cols, h, lambda c, i: (c, i)), (rows, w, lambda c, i: (i, c))):
        for i in range(length):
            for c in range(lines[0] - 3, lines[-1] + 4):
                p = px[at(c, i)]
                if p[2] - p[0] > 12 and p[1] > 110:  # greyed background, not the red and brown drawing
                    px[at(c, i)] = BG


def cut_out(path):
    """The frame without background and guide lines, cropped, and where the guide lines cross in it."""
    im = Image.open(path).convert("RGB")
    cols, rows = guides(im)
    erase_guides(im, cols, rows)
    w, h = im.size
    px = im.load()

    def is_bg(x, y):
        return px[x, y][2] - px[x, y][0] > CLEAR

    seen = [[False] * w for _ in range(h)]
    border = [(x, y) for x in range(w) for y in (0, h - 1)] + [(x, y) for y in range(h) for x in (0, w - 1)]
    gone = set(flood(w, h, border, is_bg, seen))
    for sy in range(h):  # the gaps between the arms
        for sx in range(w):
            if not seen[sy][sx] and is_bg(sx, sy):
                blob = flood(w, h, [(sx, sy)], is_bg, seen)
                if len(blob) >= POCKET:
                    gone.update(blob)
    out = im.convert("RGBA")
    out_px = out.load()
    for x, y in gone:
        out_px[x, y] = (0, 0, 0, 0)
    # soften the edge: the picture's own blend of the outline into the background becomes alpha
    ring = set(n for x, y in gone for n in neighbours(x, y, w, h) if n not in gone)
    ring |= set(n for x, y in ring for n in neighbours(x, y, w, h) if n not in gone)
    for x, y in ring:
        blue = px[x, y][2] - px[x, y][0]
        edge_blue = EDGE[2] - EDGE[0]
        if blue > 0:
            alpha = max(0.0, min(1.0, (BLUE - blue) / float(BLUE - edge_blue)))
            out_px[x, y] = EDGE + (round(255 * alpha),)
    # drop stray specks of the video's noise
    seen = [[False] * w for _ in range(h)]
    for sy in range(h):
        for sx in range(w):
            if not seen[sy][sx] and out_px[sx, sy][3] > 0:
                blob = flood(w, h, [(sx, sy)], lambda x, y: out_px[x, y][3] > 0, seen)
                if len(blob) < 80:
                    for x, y in blob:
                        out_px[x, y] = (0, 0, 0, 0)
    box = out.getchannel("A").point(lambda a: 255 if a > 60 else 0).getbbox()
    cross = ((cols[0] + cols[-1]) / 2.0 - box[0], (rows[0] + rows[-1]) / 2.0 - box[1])
    out = out.crop(box)
    # mirrored: it looks left
    return out.transpose(Image.FLIP_LEFT_RIGHT), (out.width - cross[0], cross[1])


def main(paths):
    if len(paths) != 6:
        sys.exit(__doc__)
    frames = [cut_out(p) for p in paths]
    left = max(cx for _, (cx, _) in frames)
    right = max(im.width - cx for im, (cx, _) in frames)
    above = max(cy for _, (_, cy) in frames)
    below = max(im.height - cy for im, (_, cy) in frames)
    width, height = int(left + right) + 4, int(above + below) + 4
    cross = (left + 2, above + 2)
    small = (round(width * GAME_SCALE * SAVE_SCALE), round(height * GAME_SCALE * SAVE_SCALE))
    os.makedirs(OUT, exist_ok=True)
    for i, (im, (cx, cy)) in enumerate(frames, 1):
        canvas = Image.new("RGBA", (width, height))
        canvas.paste(im, (round(cross[0] - cx), round(cross[1] - cy)))
        canvas.convert("RGBa").resize(small, Image.LANCZOS).convert("RGBA").save(os.path.join(OUT, "octopus_%d.png" % i))
    print("canvas %dx%d, in game \"w\": %.0f, \"h\": %.0f" % (small + (width * GAME_SCALE, height * GAME_SCALE)))
    for name, (x0, y0, x1, y1) in (("hit", BOX), ("hit_attack", BOX_ATTACK)):
        print("\"%s\": Rect2(%.2f, %.2f, %.2f, %.2f)" % (name, (cross[0] + x0) / width, (cross[1] + y0) / height,
                                                     (x1 - x0) / width, (y1 - y0) / height))
    print("OCTOPUS_INK: Vector2(%.3f, %.3f)" % ((cross[0] + INK[0]) / width, (cross[1] + INK[1]) / height))


if __name__ == "__main__":
    main(sys.argv[1:])
