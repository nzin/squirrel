#!/usr/bin/env python3
"""Builds the scrolling moon background (runs 13-15) in godot/private/ from one 1920x1200 source
picture: a flat-colour moon landscape under a navy sky with stars and two planets.

    python3 tools/make_moon_art.py misc/moon/moon.jpg

Writes two horizontally looping layers, at half the source size (see Background in
godot/scripts/background.gd, without them the game draws its own moon):

  godot/private/moon_sky.png      1600x505  sky, stars and planets (scrolls slowly)
  godot/private/moon_surface.png  1220x104  the ground, cut level: its flat top is the ground the
                                            characters stand on (screen y 496; scrolls with the world)

The ground is cut level at the lowest point of the picture's horizon (everything above it is sky),
flattened, and cut again at the bottom of the screen; the planets and stars are spread further down
the taller sky.

To make the ground loop, the three craters cut by the picture's edges are painted out (and the one
the level cut would slice), and a new stretch of ground is added after the right edge: its colour
bands morph from the last column into the first one, and it gets whole craters of its own. Needs Pillow.
"""
import os
import sys
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(__file__), "..", "godot", "private")
SIZE = (1920, 1200)            # the source picture all the coordinates below are measured on
SKY = (1, 39, 62)
GROUND_TOP = 640               # source row where the surface layer starts (just above the horizon)
HORIZON_FROM = 668             # the big planet ends above this row, the horizon is below it
SKY_H = 1010                   # source rows of the sky layer (reaching below the top of the ground)
SURFACE_H = 104                # height of the ground layer in the game: from the feet down
FLATTEN = 0.31                 # game px per source row of the ground (0.5 across)
SKY_W = 3200
BRIDGE = 520                   # new ground between the right edge and the left one
SS = 4                         # supersampling of the drawn shapes

# the ground colours, light to dark
BANDS = [(197, 233, 255), (169, 225, 254), (155, 215, 248), (133, 192, 226), (129, 189, 223),
         (115, 175, 209), (100, 160, 194), (73, 131, 164), (43, 104, 138)]
# craters cut by the picture's edges, or by the level cut:
# (box to paint out, column whose colours are stretched over it)
CUT_CRATERS = [((0, 1060, 420, 1188), 430), ((1752, 878, 1920, 950), 1748), ((1598, 1008, 1920, 1178), 1594),
               ((203, 716, 311, 768), 200)]
# whole craters for the new stretch: centre x (from the right edge), centre y, radius x, radius y
NEW_CRATERS = [(300, 778, 36, 13), (130, 826, 62, 19), (330, 930, 105, 30), (440, 1105, 250, 58)]
# planets of the source: centre, radius -> centre in the sky layer, scale
PLANETS = [((390.5, 173.5), 93.5, (390, 300), 1.0), ((1477.5, 472.5), 191.0, (1300, 750), 1.0),
           ((1477.5, 472.5), 191.0, (2560, 400), 0.34)]
STARS = [(60, 80, 7), (257, 295, 7), (136, 589, 7), (451, 382, 3), (587, 525, 3), (666, 53, 3),
         (811, 143, 7), (818, 397, 7), (925, 474, 7), (1147, 532, 7), (1213, 287, 7), (1250, 88, 7),
         (1512, 191, 7), (1828, 94, 7), (1834, 581, 7),
         (1985, 330, 7), (2105, 105, 3), (2190, 520, 7), (2335, 395, 3), (2390, 60, 7),
         (2710, 470, 7), (2795, 120, 7), (2905, 590, 3), (2990, 300, 7), (3095, 190, 3), (2480, 610, 3)]


def paint_out(im):
    for (x0, y0, x1, y1), src in CUT_CRATERS:
        column = im.crop((src, y0, src + 1, y1))
        im.paste(column.resize((x1 - x0, y1 - y0), Image.NEAREST), (x0, y0))


def horizon(im, x):
    px = im.load()
    for y in range(HORIZON_FROM, im.height):
        if sum(abs(px[x, y][i] - SKY[i]) for i in range(3)) > 150:
            return y
    sys.exit("no ground found in column %d" % x)


def labels(im, x):
    """The colour band of every row of column x below GROUND_TOP (-1: sky)."""
    top = horizon(im, x)
    out = []
    for y in range(GROUND_TOP, im.height):
        c = im.getpixel((x, y))
        out.append(-1 if y < top else min(range(len(BANDS)), key=lambda k: sum((c[i] - BANDS[k][i]) ** 2 for i in range(3))))
    return out


def signed_distance(column, k):
    """Per row, the distance to the nearest edge of band k in this column: positive inside."""
    far = len(column)
    inside = [v == k for v in column]
    out = [far if v else -far for v in inside]
    for order in (range(len(column)), range(len(column) - 1, -1, -1)):
        last = None  # the last row seen of each kind
        seen = {True: None, False: None}
        for y in order:
            seen[inside[y]] = y
            last = seen[not inside[y]]
            if last is not None:
                d = abs(y - last) - 0.5
                if d < abs(out[y]):
                    out[y] = d if inside[y] else -d
    return out


def shades(im, x, column):
    """For each band of column x, per row, the picture's own colour of that band's nearest stretch
    (the flat colours vary a little from place to place: this keeps the joins invisible)."""
    runs = {}
    start = 0
    for y in range(1, len(column) + 1):
        if y == len(column) or column[y] != column[start]:
            pixels = [im.getpixel((x, GROUND_TOP + i)) for i in range(start, y)]
            colour = tuple(sorted(p[c] for p in pixels)[len(pixels) // 2] for c in range(3))
            runs.setdefault(column[start], []).append((start, y - 1, colour))
            start = y
    return {k: [min(r, key=lambda s: max(s[0] - y, y - s[1], 0))[2] for y in range(len(column))] for k, r in runs.items()}


def morph(im, left, right, width):
    """A strip whose bands flow from column `left` of the picture into column `right`, with hard
    flat edges."""
    a, b = labels(im, left), labels(im, right)
    ca, cb = shades(im, left, a), shades(im, right, b)
    keys = sorted(set(a) | set(b))
    da = {k: signed_distance(a, k) for k in keys}
    db = {k: signed_distance(b, k) for k in keys}
    strip = Image.new("RGBA", (width, len(a)))
    px = strip.load()
    for x in range(width):
        t = (x + 1) / (width + 1)
        t = t * t * (3 - 2 * t)  # eases out of one edge and into the other
        for y in range(len(a)):
            k = max(keys, key=lambda k: da[k][y] * (1 - t) + db[k][y] * t)
            if k < 0:
                px[x, y] = BANDS[0] + (0,)
                continue
            from_a, from_b = ca.get(k, cb.get(k))[y], cb.get(k, ca.get(k))[y]
            px[x, y] = tuple(round(from_a[i] * (1 - t) + from_b[i] * t) for i in range(3)) + (255,)
    return strip


def crater(layer, cx, cy, rx, ry):
    """A crater in the picture's style (a thin rim around a dark hollow), wrapping round the layer."""
    pad = 12
    box = (2 * (rx + pad), 2 * (ry + pad))
    tile = Image.new("RGBA", (box[0] * SS, box[1] * SS), (74, 133, 168, 0))
    d = ImageDraw.Draw(tile)

    def ellipse(dx, dy, a, b, **kw):
        mx, my = box[0] / 2 + dx, box[1] / 2 + dy
        d.ellipse([(mx - a) * SS, (my - b) * SS, (mx + a) * SS, (my + b) * SS], **kw)

    rim = max(3, ry // 8)
    ellipse(0, 0, rx, ry, outline=(74, 133, 168, 255), width=rim * SS)
    ellipse(rx * 0.05, -ry * 0.08, rx * 0.86, ry * 0.76, fill=(43, 104, 138, 255))
    if rx >= 180:  # the big ones show their floor
        ellipse(-rx * 0.06, ry * 0.12, rx * 0.68, ry * 0.45, fill=(76, 136, 170, 255))
    tile = tile.resize(box, Image.LANCZOS)
    for off in (-layer.width, 0, layer.width):
        x = cx - box[0] // 2 + off
        if x + box[0] > 0 and x < layer.width:
            part = tile.crop((max(0, -x), 0, min(box[0], layer.width - x), box[1]))
            layer.alpha_composite(part, (max(0, x), cy - GROUND_TOP - box[1] // 2))


def surface(im):
    w, h = SIZE[0], SIZE[1] - GROUND_TOP
    layer = Image.new("RGBA", (w + BRIDGE, h))
    ground = im.crop((0, GROUND_TOP, w, SIZE[1])).convert("RGBA")
    px = ground.load()
    for x in range(w):
        for y in range(horizon(im, x) - GROUND_TOP):
            px[x, y] = BANDS[0] + (0,)  # (the ground's colour under the transparency: no dark fringe)
    layer.paste(ground, (0, 0))
    layer.paste(morph(im, w - 3, 2, BRIDGE + 4), (w - 2, 0))
    layer.paste(ground.crop((0, 0, 2, h)), (0, 0))
    for dx, cy, rx, ry in NEW_CRATERS:
        crater(layer, w + dx, cy, rx, ry)
    return layer


def level(im, ground):
    """The ground cut level at the lowest point of the horizon, as many rows as the screen shows."""
    top = max(horizon(im, x) for x in range(im.width)) + 1 - GROUND_TOP
    return ground.crop((0, top, ground.width, top + round(SURFACE_H / FLATTEN))).convert("RGB")


def sky(im):
    layer = Image.new("RGB", (SKY_W, SKY_H), SKY)
    for (sx, sy), r, (tx, ty), scale in PLANETS:
        size = int(2 * r) + 2
        left, top = int(sx - size / 2), int(sy - size / 2)
        planet = im.crop((left, top, left + size, top + size))
        mask = Image.new("L", (size * SS, size * SS), 0)
        mx, my = (sx - left) * SS, (sy - top) * SS
        ImageDraw.Draw(mask).ellipse([mx - r * SS, my - r * SS, mx + r * SS, my + r * SS], fill=255)
        mask = mask.resize((size, size), Image.LANCZOS)
        small = (int(size * scale), int(size * scale))
        layer.paste(planet.resize(small, Image.LANCZOS), (tx - small[0] // 2, ty - small[1] // 2), mask.resize(small, Image.LANCZOS))
    for x, y, r in STARS:
        y = int(y * 1.5)  # (the sky is taller than in the picture)
        dot = Image.new("L", (2 * (r + 2) * SS, 2 * (r + 2) * SS), 0)
        ImageDraw.Draw(dot).ellipse([2 * SS, 2 * SS, (2 * r + 2) * SS, (2 * r + 2) * SS], fill=255)
        dot = dot.resize((2 * (r + 2), 2 * (r + 2)), Image.LANCZOS)
        layer.paste((214, 240, 255), (x - r - 2, y - r - 2, x + r + 2, y + r + 2), dot)
    return layer


def halve(layer, height):
    """Half as wide and `height` tall, resampled as the loop it is (so the two ends still meet)."""
    pad = 8
    wide = Image.new(layer.mode, (layer.width + 2 * pad, layer.height))
    for off in (-layer.width, 0, layer.width):
        wide.paste(layer, (pad + off, 0))
    wide = wide.resize((wide.width // 2, height), Image.LANCZOS)
    return wide.crop((pad // 2, 0, pad // 2 + layer.width // 2, wide.height))


def main(path):
    im = Image.open(path).convert("RGB")
    if im.size != SIZE:
        sys.exit("expected a %dx%d picture, got %dx%d" % (SIZE + im.size))
    stars_and_planets = sky(im)
    paint_out(im)
    os.makedirs(OUT, exist_ok=True)
    for name, layer, height in (("sky", stars_and_planets, SKY_H // 2), ("surface", level(im, surface(im)), SURFACE_H)):
        art = halve(layer, height)
        art.save(os.path.join(OUT, "moon_%s.png" % name))
        print("moon_%s: %dx%d" % ((name,) + art.size))


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(sys.argv[1])
