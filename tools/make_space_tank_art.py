#!/usr/bin/env python3
"""Builds the space tank art (moon runs, 13-15) in godot/private/ from thirteen screenshot source
frames (a red tank with spikes on blue tracks, facing left, on a flat grey background).

    python3 tools/make_space_tank_art.py misc/space_tank/tank_{01,02,03,04,05,06,07,08,09,10,11,12,13}.png

The frames, in order: 1-3 driving, 4-7 getting ready (the lid rises and the cannon comes out), 8-10
firing (the cannon pulls back, the blast, its ring fading), 11-13 putting it all away. Writes
godot/private/space_tank_1..13.png: background removed, every frame pasted on one common canvas, the
tracks lined up and standing on the canvas bottom. Prints the canvas size, the tank's box shut
(Enemy.KINDS "space_tank" "hit") and open ("hit_open"), and the cannon's mouth when it fires
(Enemy.TANK_MUZZLE), as fractions of the canvas. The art is licensed and kept out of the repository
(see CREDITS.md). Needs Pillow.
"""
import os
import sys
from collections import deque
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "godot", "private")
TOL = 9              # this close to the background grey (and neutral) = background
POCKET = 25          # a gap shut in by the drawing is background when it is at least this many pixels
GAME_W = 100.0       # in-game width of the shut tank (frame 1)
SAVE_SCALE = 2       # the art is saved at this many times its in-game size
TRACKS = 60          # the bottom rows of a frame hold only the tracks: they line the frames up
MUZZLE = (8, (150, 229))  # frame (0-based), source pixel: the cannon's mouth as it fires
RING = {8: 175, 9: 120}   # frames with the blast's glowing ring, and the source column it stays left of
CYAN = (120, 240, 255)    # its colour
SHUT, OPEN = 0, 6         # the frames the two boxes are measured on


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


def cut_out(path, index):
    """The frame without its background, cropped to the drawing, and the crop's corner."""
    im = Image.open(path).convert("RGB")
    w, h = im.size
    px = im.load()
    bg = px[3, 3]

    def is_bg(x, y, tol=TOL):
        p = px[x, y]
        return max(p) - min(p) <= 6 and abs(p[0] - bg[0]) <= tol

    seen = [[False] * w for _ in range(h)]
    border = [(x, y) for x in range(w) for y in (0, h - 1)] + [(x, y) for y in range(h) for x in (0, w - 1)]
    gone = set(flood(w, h, border, is_bg, seen))
    for sy in range(h):  # inside the hose's loop, the blast's ring...
        for sx in range(w):
            if not seen[sy][sx] and is_bg(sx, sy, 6):
                blob = flood(w, h, [(sx, sy)], is_bg, seen)
                if len(blob) >= POCKET:
                    gone.update(blob)
    out = im.convert("RGBA")
    out_px = out.load()
    for x, y in gone:
        out_px[x, y] = (0, 0, 0, 0)
    # soften the edge: the picture's own blend of the dark outline into the background becomes alpha
    for y in range(h):
        for x in range(w):
            if (x, y) in gone or not any(n in gone for n in neighbours(x, y, w, h)):
                continue
            p = px[x, y]
            lum = sum(p) / 3.0
            if 35 < lum < bg[0] - 6 and max(p) - min(p) <= 30:
                alpha = (bg[0] - lum) / (bg[0] - 20.0)
                out_px[x, y] = (14, 14, 24, round(255 * min(1.0, alpha)))
    # ...and the noisy pale rim left outside the outline goes
    for _ in range(2):
        rim = [(x, y) for y in range(h) for x in range(w)
               if (x, y) not in gone and max(px[x, y]) - min(px[x, y]) <= 14 and abs(sum(px[x, y]) / 3.0 - bg[0]) <= 22
               and any(n in gone for n in neighbours(x, y, w, h))]
        for x, y in rim:
            out_px[x, y] = (0, 0, 0, 0)
        gone.update(rim)
    # the ring glows into the grey: take the grey back out of it
    for y in range(h):
        for x in range(RING.get(index, 0)):
            p = px[x, y]
            if (x, y) in gone or not (p[1] - p[0] > 10 and p[2] - p[1] < 35 and p[1] > 135):
                continue
            a = min(1.0, (p[1] - p[0]) / float(CYAN[1] - CYAN[0]))
            colour = tuple(max(0, min(255, round((p[i] - (1.0 - a) * bg[i]) / a))) for i in range(3))
            out_px[x, y] = colour + (round(255 * a),)
    # drop stray specks of the video's noise
    seen = [[False] * w for _ in range(h)]
    for sy in range(h):
        for sx in range(w):
            if not seen[sy][sx] and out_px[sx, sy][3] > 0:
                blob = flood(w, h, [(sx, sy)], lambda x, y: out_px[x, y][3] > 0, seen)
                if len(blob) < 60:
                    for x, y in blob:
                        out_px[x, y] = (0, 0, 0, 0)
    solid = out.getchannel("A").point(lambda a: 255 if a > 60 else 0)
    box = solid.getbbox()
    return out.crop(box), (box[0], box[1])


def main(paths):
    if len(paths) != 13:
        sys.exit(__doc__)
    frames = [cut_out(p, i) for i, p in enumerate(paths)]
    axes = []  # per frame, the middle of its tracks
    for im, _ in frames:
        band = im.getchannel("A").crop((0, im.height - TRACKS, im.width, im.height)).point(lambda a: 255 if a > 60 else 0)
        box = band.getbbox()
        axes.append((box[0] + box[2]) / 2.0)
    left = max(axes)
    right = max(im.width - axis for (im, _), axis in zip(frames, axes))
    width, height = int(left + right) + 4, max(im.height for im, _ in frames) + 2
    scale = GAME_W / frames[SHUT][0].width  # in-game px per source px
    small = (round(width * scale * SAVE_SCALE), round(height * scale * SAVE_SCALE))
    os.makedirs(OUT, exist_ok=True)
    placed = []
    for i, ((im, _), axis) in enumerate(zip(frames, axes), 1):
        canvas = Image.new("RGBA", (width, height))
        at = (round(2 + left - axis), height - im.height)
        canvas.paste(im, at)
        placed.append(at)
        canvas.convert("RGBa").resize(small, Image.LANCZOS).convert("RGBA").save(os.path.join(OUT, "space_tank_%d.png" % i))
    print("canvas %dx%d, in game \"w\": %.0f, \"h\": %.0f" % (small + (width * scale, height * scale)))
    for name, i in (("shut", SHUT), ("open", OPEN)):
        im = frames[i][0]
        print("%s frame box: Rect2(%.2f, %.2f, %.2f, %.2f)" % (
            name, placed[i][0] / width, placed[i][1] / height, im.width / width, im.height / height))
    i, (sx, sy) = MUZZLE
    corner = frames[i][1]
    print("TANK_MUZZLE: Vector2(%.3f, %.3f)" % ((placed[i][0] + sx - corner[0]) / width, (placed[i][1] + sy - corner[1]) / height))


if __name__ == "__main__":
    main(sys.argv[1:])
