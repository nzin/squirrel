class_name Plank
extends Entity
## A wooden platform (the water runs). One-way, like the clouds: pass through it going up, land on
## it when falling. Two lengths and two heights: tier 1 is reached with a jump from the ground,
## tier 2 only with a jump from tier 1.

const TOPS := {1: 405.0, 2: 310.0}  # y of the walking surface (the ground is at 500; a jump rises ~133)
const WIDTHS := {"short": 115.0, "long": 210.0}
const HEIGHT := 24.0
## The optional art cut from screenshots (godot/private/, see CREDITS.md); drawn by hand without it.
const ART := {"short": "res://private/platform_short.png", "long": "res://private/platform_long.png"}

const OUTLINE := Color8(50, 19, 5)
const WOOD := Color8(176, 117, 66)
const WOOD_LIGHT := Color8(193, 134, 82)
const WOOD_SHADE := Color8(119, 74, 36)

var size_kind := "short"
var tier := 1


func setup(kind: String, level: int, px: float) -> void:
    size_kind = kind
    tier = level
    w = WIDTHS[kind]
    h = HEIGHT
    if ResourceLoader.exists(ART[kind]):
        set_sprite(load(ART[kind]))
    place(px, TOPS[level])


func update(scroll_speed: float) -> void:
    x -= scroll_speed
    if x + w < 0.0:
        active = false
    sync()


func _draw() -> void:
    if sprite != null:
        return
    _slab(0.0, w, 0.0, h, OUTLINE)
    _slab(3.0, w - 3.0, 3.0, 18.0, WOOD)
    draw_rect(Rect2(4.0, 3.0, w - 8.0, 3.0), WOOD_LIGHT)
    # the shaded underside: too thin for _slab's cut corners (they would cross over)
    draw_colored_polygon(PackedVector2Array([
        Vector2(5.0, 17.0), Vector2(w - 5.0, 17.0), Vector2(w - 10.0, h - 3.0), Vector2(10.0, h - 3.0),
    ]), WOOD_SHADE)


## A bar with cut corners; the bottom ones are cut more, like the underside of a plank.
func _slab(left: float, right: float, top: float, bottom: float, color: Color) -> void:
    draw_colored_polygon(PackedVector2Array([
        Vector2(left + 3.0, top), Vector2(right - 3.0, top), Vector2(right, top + 3.0),
        Vector2(right, bottom - 6.0), Vector2(right - 7.0, bottom), Vector2(left + 7.0, bottom),
        Vector2(left, bottom - 6.0), Vector2(left, top + 3.0),
    ]), color)
