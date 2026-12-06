class_name TreasureChest
extends Entity
## An open treasure chest on the sea bed of the dive levels. While it is full it shines; touching it
## empties it (Game._loot_chest) and the empty chest scrolls away.

# The pictures (tools/make_treasure_chest_art.py). Local-only replacements of the same names in
# godot/private/ are used instead when both are there.
const FULL := "treasure_chest_full.png"
const EMPTY := "treasure_chest_empty.png"
const PRIVATE_DIR := "res://private/"

const HEART := Vector2(38.0, 30.0)  # the middle of the heap, where the glow comes from
const SPARKLES: Array[Vector3] = [  # x, y, and when in its twinkle each one starts
    Vector3(14.0, 24.0, 0.0), Vector3(44.0, 12.0, 0.37), Vector3(66.0, 22.0, 0.71),
    Vector3(28.0, 4.0, 0.52), Vector3(3.0, 44.0, 0.86), Vector3(75.0, 40.0, 0.19),
]

static var _glow: GradientTexture2D

var collected := false
var elapsed := 0.0
var picture: Texture2D  # (held here: a canvas drawing does not keep its texture alive)


func _init() -> void:
    w = 76.0
    h = 64.0
    hitbox = Rect2(0.05, 0.1, 0.9, 0.9)
    picture = TreasureChest.art(FULL)


static func art(file: String) -> Texture2D:
    if ResourceLoader.exists(PRIVATE_DIR + FULL) and ResourceLoader.exists(PRIVATE_DIR + EMPTY):
        return Cfg.tex(PRIVATE_DIR + file)
    return Cfg.tex(file)


## A soft round patch of golden light, opaque in the middle.
static func glow() -> GradientTexture2D:
    if _glow == null:
        var fade := Gradient.new()
        fade.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
        fade.colors = PackedColorArray([Color(1.0, 0.9, 0.45, 1.0), Color(1.0, 0.86, 0.36, 0.55), Color(1.0, 0.82, 0.3, 0.0)])
        _glow = GradientTexture2D.new()
        _glow.gradient = fade
        _glow.fill = GradientTexture2D.FILL_RADIAL
        _glow.fill_from = Vector2(0.5, 0.5)
        _glow.fill_to = Vector2(1.0, 0.5)
        _glow.width = 128
        _glow.height = 128
    return _glow


func collect() -> void:
    collected = true
    picture = TreasureChest.art(EMPTY)
    queue_redraw()


func update(scroll_speed: float, delta: float) -> void:
    x -= scroll_speed
    elapsed += delta
    if x + w < -20.0:  # (its glow reaches past it)
        active = false
    sync()
    queue_redraw()


func _draw() -> void:
    if not collected:
        _draw_glow()
    draw_texture_rect(picture, Rect2(0.0, 0.0, w, h), false)
    if not collected:
        _draw_sparkles()


func _draw_glow() -> void:
    var pulse := 0.5 + 0.5 * sin(elapsed * 4.0)
    var reach := Vector2(66.0, 54.0) * (1.0 + 0.1 * pulse)
    draw_texture_rect(TreasureChest.glow(), Rect2(HEART - reach, reach * 2.0), false, Color(1.0, 1.0, 1.0, 0.55 + 0.25 * pulse))
    var bright := Color(1.0, 0.94, 0.6, 0.22 + 0.14 * pulse)
    var gone := Color(1.0, 0.94, 0.6, 0.0)
    for i in 9:  # slowly turning rays
        var a := elapsed * 0.5 + TAU * i / 9.0
        draw_polygon(PackedVector2Array([HEART, HEART + Vector2.from_angle(a - 0.1) * 72.0, HEART + Vector2.from_angle(a + 0.1) * 72.0]),
            PackedColorArray([bright, gone, gone]))


func _draw_sparkles() -> void:
    for s in SPARKLES:
        var shine := sin(PI * fposmod(elapsed * 0.9 + s.z, 1.0) * 2.0)
        if shine <= 0.0:
            continue
        var c := Vector2(s.x, s.y)
        var r := 7.0 * shine
        var star := PackedVector2Array()
        for i in 8:
            star.append(c + Vector2.from_angle(TAU * i / 8.0) * (r if i % 2 == 0 else r * 0.22))
        if r > 1.0:
            draw_colored_polygon(star, Color(1.0, 0.98, 0.82, 0.95))
