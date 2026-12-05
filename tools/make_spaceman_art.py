#!/usr/bin/env python3
"""Builds the spaceman art in godot/private/ from twelve screenshot source frames (a cartoon
spaceman with a big glass helmet and a blaster, facing left, on a flat gray background crossed by
faint guide lines).

    python3 tools/make_spaceman_art.py misc/spaceman/{1,2,3,4,5,6,7,8,9,10,11,12}.png

The frames, in order: 1-4 walking, 5-8 jumping (take-off, legs apart with the blaster up twice,
coming down), 9-12 running and shooting. Writes godot/private/spaceman_1..12.png: background
removed, every frame pasted on one common canvas with the helmets lined up. Walking and running
frames stand on the canvas bottom; the jumping ones keep their helmet at the height it has in the
take-off frame, so that the legs fold up under it. Prints the canvas size, the body's box
(Enemy.KINDS "spaceman" "hit") and the blaster's muzzle in the shooting frames
(Enemy.SPACE_MUZZLES), as fractions of the canvas. The art is licensed and kept out of the
repository (see CREDITS.md). Needs Pillow.
"""
import os
import sys
from collections import deque
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "godot", "private")
TOL = 18          # this close to the background gray (and neutral) = background (and the faint lines)
POCKET_TOL = 7    # for the gaps shut in by the drawing
# The suit is shaded with the very gray of the background, so the gaps the outline shuts in (inside
# the hose's loop, between arm and leg) cannot be told apart by colour: a point in each, per frame.
GAPS = [
    [(231, 139), (250, 143)], [(227, 123), (246, 128)], [(191, 118), (209, 124)], [(274, 148), (292, 152)],
    [(293, 158)], [(278, 190), (294, 198)], [(255, 219), (267, 233)], [(275, 138)],
    [(240, 127), (259, 133)], [(246, 119), (264, 125)], [(227, 126), (247, 135)], [(258, 127), (277, 130), (245, 247)],
]
HEIGHT = 240      # canvas height saved: 3x the in-game size
JUMPING = range(4, 8)
SHOOTING = (5, 6, 9)  # the frames a bolt leaves from (0-based)


def neutral(p, spread=16):
    return max(p) - min(p) <= spread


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


def cut_out(path, gaps):
    """The picture without its background (nor the `gaps` shut in it), cropped to the drawing."""
    im = Image.open(path).convert("RGB")
    w, h = im.size
    px = im.load()
    bg = sum(px[3, 3]) / 3.0

    def near_bg(x, y, tol):
        p = px[x, y]
        return neutral(p) and abs(sum(p) / 3.0 - bg) <= tol

    gone = [[False] * w for _ in range(h)]
    q = deque()
    for x in range(w):
        q.extend([(x, 0), (x, h - 1)])
    for y in range(h):
        q.extend([(0, y), (w - 1, y)])
    while q:
        x, y = q.popleft()
        if gone[y][x] or not near_bg(x, y, TOL):
            continue
        gone[y][x] = True
        q.extend(neighbours(x, y, w, h))
    for blob in list(blobs(w, h, lambda x, y: not gone[y][x] and near_bg(x, y, POCKET_TOL))):
        if any(point in blob for point in gaps):
            for x, y in blob:
                gone[y][x] = True
    for _ in range(2):  # the anti-aliasing between the dark outline and the gray
        halo = [(x, y) for y in range(h) for x in range(w)
                if not gone[y][x] and neutral(px[x, y]) and 80 <= sum(px[x, y]) / 3 <= 190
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
    return out.crop(out.getbbox())


def helmet(art):
    """(middle x, top y) of the glass helmet: the largest light blue patch."""
    w, h = art.size
    px = art.load()

    def glass(x, y):
        r, g, b, a = px[x, y]
        return a > 128 and b > 220 and g > 190 and b - r > 30

    blob = max(blobs(w, h, glass), key=len)
    xs, ys = [p[0] for p in blob], [p[1] for p in blob]
    return (min(xs) + max(xs)) / 2.0, min(ys)


def muzzle(canvas):
    """The tip of the blaster: the leftmost point above the legs."""
    w, h = canvas.size
    px = canvas.load()
    points = [(x, y) for y in range(int(h * 0.2), int(h * 0.55)) for x in range(w) if px[x, y][3] > 128]
    left = min(x for x, _ in points)
    ys = [y for x, y in points if x <= left + 3]
    return left / w, sum(ys) / len(ys) / h


def main(paths):
    os.makedirs(OUT, exist_ok=True)
    frames = []  # (art, x and y of its top left corner: x from the helmet's middle, y from the ground)
    for path, gaps in zip(paths, GAPS):
        art = cut_out(path, gaps)
        hx, hy = helmet(art)
        frames.append([art, -hx, -art.height, hy])
    take_off = frames[JUMPING[0]]
    for i in JUMPING[1:]:
        frames[i][2] = take_off[2] + take_off[3] - frames[i][3]
    left = min(f[1] for f in frames)
    right = max(f[1] + f[0].width for f in frames)
    top = min(f[2] for f in frames)
    cw, ch = round(right - left), round(-top)
    scale = HEIGHT / ch
    size = (round(cw * scale), HEIGHT)
    sheet = Image.new("RGBA", (size[0] * 4, HEIGHT * 3), (60, 120, 190, 255))
    body = None
    muzzles = []
    for i, (art, fx, fy, _) in enumerate(frames):
        canvas = Image.new("RGBA", (cw, ch))
        canvas.paste(art, (round(fx - left), round(fy - top)))
        canvas = canvas.resize(size, Image.LANCZOS)
        canvas.save(os.path.join(OUT, "spaceman_%d.png" % (i + 1)))
        sheet.alpha_composite(canvas, (size[0] * (i % 4), HEIGHT * (i // 4)))
        if i < 4:
            b = canvas.getchannel("A").point(lambda v: 255 if v > 127 else 0).getbbox()
            body = b if body is None else (min(body[0], b[0]), min(body[1], b[1]), max(body[2], b[2]), max(body[3], b[3]))
        if i in SHOOTING:
            muzzles.append((i,) + muzzle(canvas))
    sheet.convert("RGB").save(os.path.join(OUT, "spaceman_sheet_preview.png"))
    print("walking body: Rect2(%.2f, %.2f, %.2f, %.2f)" % (body[0] / size[0], body[1] / size[1],
          (body[2] - body[0]) / size[0], (body[3] - body[1]) / size[1]))
    for m in muzzles:
        print("muzzle %d: Vector2(%.2f, %.2f)" % m)
    print("canvas %dx%d (aspect %.3f)" % (size + (size[0] / size[1],)))


if __name__ == "__main__":
    if len(sys.argv) != 13:
        sys.exit(__doc__)
    main(sys.argv[1:])
