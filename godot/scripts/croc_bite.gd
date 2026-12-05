class_name CrocBite
extends Node2D
## The squirrel fell into the water: it splashes, a crocodile comes up with its jaws open, snaps
## them shut on it and sinks back. Driven in real time by Game; lasts until the respawn.

const SINK_TIME := 0.25     # the squirrel goes in
const RISE_AT := 0.15       # the crocodile starts to come up
const UP_AT := 0.55         # ...is fully up, jaws open
const CHOMP_AT := 0.8       # snap: the squirrel is gone
const DIVE_AT := 1.25       # back down
const GONE_AT := 1.65
const CROC_W := 190.0
const CROC_H := CROC_W * 256.0 / 432.0
const MOUTH_X := 0.2        # where the jaws are, as a fraction of the picture's width
const OPEN_TOP := 424.0     # y of the picture when fully up, jaws open
const SHUT_TOP := 404.0     # ...and jaws shut (that frame sits lower in its picture)
const WATERLINE := Cfg.SOIL_Y + WaterHole.SURFACE + 3.0
const SQUIRREL_SINK := 14.0 # how deep the squirrel ends up below the ground line

var t := 0.0
var chomped := false
var squirrel: Squirrel
var hole_x := 0.0
var hole_w := 0.0
var _from := Vector2.ZERO
var _to_x := 0.0
var _chomp_pending := false
# (held here: a texture nothing else keeps would be gone before the frame is drawn - a white box)
var _jaws_open: Texture2D = Cfg.tex("croco3.png")
var _jaws_shut: Texture2D = Cfg.tex("croco1.png")


## `s` has just hit the water of `hole`.
func start(s: Squirrel, hole: WaterHole) -> void:
    squirrel = s
    hole_x = hole.x
    hole_w = hole.w
    _from = Vector2(s.x, s.y)
    var cx := clampf(s.x + s.w / 2.0, hole.x + minf(28.0, hole.w / 2.0), hole.x + maxf(hole.w - 28.0, hole.w / 2.0))
    _to_x = cx - s.w / 2.0
    s.velocity_y = 0.0
    s.sprite.rotation = 0.0
    tick(0.0)


## True once, on the tick the jaws snap shut.
func take_chomp() -> bool:
    var c := _chomp_pending
    _chomp_pending = false
    return c


func tick(delta: float) -> void:
    t += delta
    var u := smoothstep(0.0, 1.0, t / SINK_TIME)
    squirrel.x = lerpf(_from.x, _to_x, u)
    squirrel.y = lerpf(_from.y, squirrel.ground_y + SQUIRREL_SINK, u)
    squirrel.sync()
    if not chomped and t >= CHOMP_AT:
        chomped = true
        _chomp_pending = true
        squirrel.visible = false
    queue_redraw()


## How far the crocodile is out of the water (0 = hidden, 1 = fully up).
func emerged() -> float:
    if t < DIVE_AT:
        return smoothstep(0.0, 1.0, (t - RISE_AT) / (UP_AT - RISE_AT))
    return 1.0 - smoothstep(0.0, 1.0, (t - DIVE_AT) / (GONE_AT - DIVE_AT))


func _draw() -> void:
    var cx := _to_x + squirrel.w / 2.0
    var up := emerged()
    if up > 0.0:
        var tex := _jaws_shut if chomped else _jaws_open
        var top := lerpf(WATERLINE, SHUT_TOP if chomped else OPEN_TOP, up)
        if chomped and t < DIVE_AT:
            top += 3.0 * sin((t - CHOMP_AT) * 28.0)  # chewing
        var shown := clampf(WATERLINE - top, 0.0, CROC_H)  # only what is above the water
        if shown > 0.0:
            var part := shown / CROC_H
            draw_texture_rect_region(tex, Rect2(cx - CROC_W * MOUTH_X, top, CROC_W, shown),
                Rect2(0.0, 0.0, tex.get_width(), tex.get_height() * part))
    # the water in front, hiding whatever is below the surface
    var top_color := Color(WaterHole.WATER_TOP, 0.9)
    var deep_color := Color(WaterHole.WATER_DEEP, 0.9)
    draw_polygon(PackedVector2Array([Vector2(hole_x + 3.0, WATERLINE), Vector2(hole_x + hole_w - 3.0, WATERLINE),
        Vector2(hole_x + hole_w - 3.0, Cfg.SCREEN_H), Vector2(hole_x + 3.0, Cfg.SCREEN_H)]),
        PackedColorArray([top_color, top_color, deep_color, deep_color]))
    draw_line(Vector2(hole_x + 4.0, WATERLINE), Vector2(hole_x + hole_w - 4.0, WATERLINE), WaterHole.FOAM, 2.0)
    _splash(cx, t, 1.0)
    if up > 0.0:
        _splash(cx + 60.0, t - RISE_AT, 0.8)
    if t > DIVE_AT:
        _splash(cx + 20.0, t - DIVE_AT - 0.2, 0.7)


## Drops thrown up from the surface at `at`, `age` seconds ago.
func _splash(at: float, age: float, size: float) -> void:
    if age < 0.0 or age > 0.6:
        return
    for i in 9:
        var side := (i - 4) / 4.0
        var p := Vector2(at + side * 70.0 * age * size + side * 12.0,
            WATERLINE - (230.0 - absf(side) * 90.0) * age * size + 480.0 * age * age)
        if p.y < WATERLINE:
            draw_circle(p, (4.5 - absf(side) * 2.0) * (1.0 - age), WaterHole.FOAM)
