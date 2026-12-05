class_name BeeGuard
extends Node2D
## The Bee Protectors: small bees circling the squirrel, 120 degrees apart. This node holds where they
## are and draws them; what a touch costs is Game._update_bees, their life points are in Loadout.

const RADIUS := 52.0
const TURN := TAU / 1.5    # radians per second: one round in 1.5 s
const SIZE := Vector2(18.0, 16.0)  # a bee's collision box
const REHIT := 0.5         # seconds before a bee can touch the same opponent again

var angle := 0.0
var centre := Vector2.ZERO
var alive: Array[bool] = []
var _time := 0.0
var _resting: Array[Dictionary] = []  # per bee: opponent instance id -> time it may be touched again


func _init() -> void:
    reset()


func reset() -> void:
    angle = -PI / 2.0
    _time = 0.0
    alive.clear()
    _resting.clear()
    for i in Weapons.BEE_COUNT:
        alive.append(false)
        _resting.append({})


## Move the bees on around `around` by `gd` seconds of game time; `hp` are their life points.
func update(gd: float, around: Vector2, hp: Array[int]) -> void:
    _time += gd
    angle = fposmod(angle + TURN * gd, TAU)
    centre = around
    for i in alive.size():
        alive[i] = hp[i] > 0
    queue_redraw()


## Middle of bee `i`. Near the ground the lower part of the circle skims it instead of digging in.
func bee_position(i: int) -> Vector2:
    var p := centre + Vector2.from_angle(angle + i * TAU / Weapons.BEE_COUNT) * RADIUS
    p.y = minf(p.y, Cfg.SOIL_Y - SIZE.y / 2.0)
    return p


func bee_rect(i: int) -> Rect2:
    return Rect2(bee_position(i) - SIZE / 2.0, SIZE)


func can_touch(i: int, opponent: Object) -> bool:
    return _time >= float(_resting[i].get(opponent.get_instance_id(), 0.0))


func touched(i: int, opponent: Object) -> void:
    _resting[i][opponent.get_instance_id()] = _time + REHIT


func _draw() -> void:
    for i in alive.size():
        if alive[i]:
            draw_bee(self, bee_position(i), 1.0, sin(_time * 45.0 + i * 2.0))


## A small friendly bee facing right, centred on `c`; `k` scales it, `flap` (-1..1) moves the wings.
static func draw_bee(on: CanvasItem, c: Vector2, k: float, flap := 0.6) -> void:
    var dark := Color8(45, 30, 15)
    var wing := Color(0.85, 0.95, 1.0, 0.85)
    var lift := (3.0 + 2.0 * flap) * k
    for dx: float in [-4.0, 1.0]:  # two wings, behind the body
        Shot.fill_ellipse(on, c + Vector2(dx * k, -4.0 * k - lift * 0.6), 4.0 * k, (2.5 + lift / k * 0.7) * k, Color8(110, 145, 175))
        Shot.fill_ellipse(on, c + Vector2(dx * k, -4.0 * k - lift * 0.6), 3.0 * k, (1.5 + lift / k * 0.7) * k, wing)
    on.draw_colored_polygon(PackedVector2Array([c + Vector2(-8, -2) * k, c + Vector2(-13, 1) * k, c + Vector2(-8, 3) * k]), dark)  # sting
    Shot.fill_ellipse(on, c, 9.5 * k, 7.0 * k, dark)
    Shot.fill_ellipse(on, c, 8.0 * k, 5.6 * k, Color8(255, 205, 35))
    for sx: float in [-4.0, 0.5]:  # stripes
        on.draw_rect(Rect2(c.x + sx * k - 1.2 * k, c.y - 5.2 * k, 2.4 * k, 10.4 * k), dark)
    on.draw_circle(c + Vector2(5.0, -1.5) * k, 2.2 * k, Color.WHITE)  # eye
    on.draw_circle(c + Vector2(5.8, -1.3) * k, 1.1 * k, dark)
