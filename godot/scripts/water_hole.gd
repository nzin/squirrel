class_name WaterHole
extends Entity
## A gap in the ground filled with water (the water runs). Whoever walks into it is eaten by the
## crocodile (see Game._check_water and CrocBite).

const LIP := 6.0        # px at each edge that still count as land (the grassy bank)
const SURFACE := 10.0   # the water lies this far below the ground's top

const PIT := Color8(55, 24, 20)
const WATER_TOP := Color8(86, 178, 220)
const WATER_DEEP := Color8(24, 70, 122)
const FOAM := Color8(205, 240, 255)
const GRASS := Color8(139, 178, 62)
const GRASS_DARK := Color8(84, 120, 40)

var _wave := 0.0


func setup(px: float, width: float) -> void:
    w = width
    h = Cfg.SOIL_HEIGHT
    place(px, Cfg.SOIL_Y)


## True when something centred at screen x `cx` is over the water.
func covers(cx: float) -> bool:
    return active and cx > x + LIP and cx < x + w - LIP


func update(scroll_speed: float, delta: float) -> void:
    x -= scroll_speed
    _wave += delta
    if x + w < 0.0:
        active = false
    sync()
    queue_redraw()


## y of the rippling surface at `px` (local coordinates).
func _ripple(px: float) -> float:
    return SURFACE + 1.8 * sin(px * 0.11 + _wave * 4.0)


func _draw() -> void:
    draw_rect(Rect2(0.0, 0.0, w, h), PIT)
    var points := PackedVector2Array()
    var colors := PackedColorArray()
    var surface := PackedVector2Array()
    var steps := maxi(2, int(w / 8.0))
    for i in steps + 1:
        var px := w * i / steps
        var p := Vector2(px, _ripple(px))
        points.append(p)
        colors.append(WATER_TOP)
        surface.append(p)
    points.append(Vector2(w, h))
    colors.append(WATER_DEEP)
    points.append(Vector2(0.0, h))
    colors.append(WATER_DEEP)
    draw_polygon(points, colors)
    draw_polyline(surface, FOAM, 2.0, true)
    # a few glints drifting on the water
    for i in int(w / 45.0) + 1:
        var gx := fposmod(i * 47.0 + _wave * 12.0, maxf(1.0, w - 22.0)) + 4.0
        var gy := 28.0 + (i % 3) * 19.0
        draw_line(Vector2(gx, gy), Vector2(gx + 14.0, gy), Color(FOAM, 0.45), 2.0)
    # grassy banks hanging over both edges
    for side: float in [0.0, w]:
        var inward := 1.0 if side == 0.0 else -1.0
        draw_colored_polygon(PackedVector2Array([
            Vector2(side - inward * 3.0, 0.0), Vector2(side + inward * 7.0, 1.0),
            Vector2(side + inward * 4.0, 9.0), Vector2(side + inward * 1.0, 17.0),
            Vector2(side - inward * 3.0, 14.0),
        ]), GRASS)
        draw_polyline(PackedVector2Array([
            Vector2(side + inward * 7.0, 1.0), Vector2(side + inward * 4.0, 9.0),
            Vector2(side + inward * 1.0, 17.0),
        ]), GRASS_DARK, 1.5, true)
