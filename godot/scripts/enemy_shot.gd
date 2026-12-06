class_name EnemyShot
extends Entity
## A projectile fired by an enemy. Lethal on any contact with the squirrel
## (unlike enemies, which only hurt on a head-on crossing); the player's
## acorns destroy it, and so does the Matrix Fist.
##   gas   skunk: a slow stink cloud rolling along the ground - jump over it
##   fire  ptero / boss: a fireball aimed at the squirrel
##   cannon  space tank: a small fireball fired straight and level from its cannon (jump, or shoot it down)
##   nut   raccoon: thrown in a horizontal straight line from its front paws (jump over it)
##   fireball  phoenix: an aimed fireball (3 animated frames when its art is installed)
##   quake  cyclops boss: a low wave of rocks and dust rolling along the ground (jump over it)
##   moonquake  rock golem boss: the same wave, of moon rock
##   rock  rock golem boss: a boulder thrown in a low floating arc at the squirrel (jump, or shoot it down)
##   virus boss: lobbed in a high arc that comes down on the squirrel (jump, or shoot it down)
##   bomb  alien boss: dropped from its flying machine, falls and drifts forward (shoot it down); where
##         it hits the ground it leaves...
##   flames  ...a patch of fire that scrolls along with the ground (jump over it)
##   bolt  spaceman: a fast blaster bolt aimed at the squirrel (jump, or shoot it down)
##   ink   octopus boss: a blob of ink spat at the diver (swim out of its way, or shoot it)
##   pulse  sea bed walker: a ring of green light fired up at the diver (swim out of its way, or shoot it)

const VIRUS_FLIGHT := 75.0  # physics ticks a lobbed virus stays in the air
const ROCK_FLIGHT := 62.0   # ...and the golem's boulder
## Ground, light rock and rim colour of an earthquake's wave, and its dust.
const QUAKE_COLOURS := {
    "quake": [Color8(120, 82, 48), Color8(150, 125, 95), Color8(60, 38, 20), Color(0.62, 0.5, 0.36, 0.35)],
    "moonquake": [Color8(150, 164, 176), Color8(214, 220, 228), Color8(24, 28, 34), Color(0.85, 0.88, 0.92, 0.4)],
}
## Optional licensed picture of the virus (cut from the boss art), local-only: drawn as a spiky ball otherwise.
const VIRUS_ART := "res://private/virus_bomb.png"
## Optional licensed fireball frames (the phoenix's), local-only: drawn like a "fire" otherwise.
const FIREBALL_ART := ["res://private/fireball_1.png", "res://private/fireball_2.png", "res://private/fireball_3.png"]
static var _fireball_art: Array[Texture2D] = []
static var _fireball_checked := false
## The phoenix fireball's light halo: a soft orange glow added to whatever is behind it.
const HALO_SIZE := 150.0
static var _halo_tex: GradientTexture2D = null
var _halo: Sprite2D
static var _virus_art: Texture2D = null
static var _virus_checked := false
const SPECS := {
    "gas":  {"w": 36.0, "h": 28.0, "speed": 4.2, "gravity": 0.0},
    "fire": {"w": 26.0, "h": 26.0, "speed": 6.0, "gravity": 0.0},
    "fireball": {"w": 38.0, "h": 38.0, "speed": 5.5, "gravity": 0.0},
    "quake": {"w": 64.0, "h": 36.0, "speed": 6.5, "gravity": 0.0},  # the earthquake's ground wave
    "moonquake": {"w": 64.0, "h": 36.0, "speed": 6.5, "gravity": 0.0},
    "rock": {"w": 54.0, "h": 48.0, "speed": 0.0, "gravity": 0.12},  # aimed floating lob: see setup()
    "cannon": {"w": 22.0, "h": 22.0, "speed": 8.5, "gravity": 0.0},  # level, from the tank's cannon
    "nut":  {"w": 18.0, "h": 20.0, "speed": 7.0, "gravity": 0.0},  # thrown in a straight horizontal line
    "virus": {"w": 40.0, "h": 40.0, "speed": 0.0, "gravity": 0.35},  # aimed lob: see setup()
    "bomb": {"w": 22.0, "h": 26.0, "speed": 2.5, "gravity": 0.3},   # dropped: drifts forward as it falls
    "flames": {"w": 46.0, "h": 30.0, "speed": 0.0, "gravity": 0.0},  # Game gives it the ground's speed
    "bolt": {"w": 22.0, "h": 10.0, "speed": 9.0, "gravity": 0.0},   # aimed, and fast
    "pulse": {"w": 24.0, "h": 24.0, "speed": 6.5, "gravity": 0.0},  # aimed, through the water
    "ink": {"w": 30.0, "h": 30.0, "speed": 6.0, "gravity": 0.0},    # ...as is the octopus' ink
}

var kind := "gas"
var vx := 0.0
var vy := 0.0
var gravity := 0.0
var age := 0.0
var landed := false       # a bomb that reached the ground (and was not shot down)
var hurt_player := false  # already cost the (armored) squirrel a health point: it hurts once, not every tick


## `aim` = unit direction for "fire"; for "virus" and "rock" it is the point to land on; other kinds have
## a fixed path.
static func create(shot_kind: String, px: float, py: float, aim := Vector2.LEFT) -> EnemyShot:
    var s := EnemyShot.new()
    s.setup(shot_kind, px, py, aim)
    return s


func setup(shot_kind: String, px: float, py: float, aim: Vector2) -> void:
    kind = shot_kind
    var spec: Dictionary = SPECS[kind]
    w = spec["w"]
    h = spec["h"]
    gravity = spec["gravity"]
    var speed: float = spec["speed"]
    if kind == "fire" or kind == "fireball" or kind == "bolt" or kind == "pulse" or kind == "ink":
        vx = aim.x * speed
        vy = aim.y * speed
    elif kind == "virus" or kind == "rock":  # a lob that reaches `aim` (the squirrel's feet) after `flight` ticks
        var from := Vector2(px, py)
        var flight := VIRUS_FLIGHT if kind == "virus" else ROCK_FLIGHT
        vx = (aim.x - from.x) / flight
        vy = (aim.y - from.y - 0.5 * gravity * flight * flight) / flight
    elif kind == "nut" or kind == "cannon":  # straight and level, in front of the thrower, like the gas cloud
        vx = -speed
    else:
        vx = -speed
    place(px - w / 2.0, py - h / 2.0)


static func _halo_texture() -> GradientTexture2D:
    if _halo_tex == null:
        var g := Gradient.new()
        g.colors = PackedColorArray([Color(1.0, 0.75, 0.3, 0.85), Color(1.0, 0.5, 0.15, 0.4), Color(1.0, 0.35, 0.05, 0.0)])
        g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
        var t := GradientTexture2D.new()
        t.gradient = g
        t.fill = GradientTexture2D.FILL_RADIAL
        t.fill_from = Vector2(0.5, 0.5)
        t.fill_to = Vector2(1.0, 0.5)
        t.width = 128
        t.height = 128
        _halo_tex = t
    return _halo_tex


func _ready() -> void:
    if kind == "fireball":  # a light halo around the fireball (drawn behind it: the sprite is the first child)
        _halo = Sprite2D.new()
        _halo.texture = EnemyShot._halo_texture()
        var mat := CanvasItemMaterial.new()
        mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
        _halo.material = mat
        _halo.position = Vector2(w / 2.0, h / 2.0)
        _halo.show_behind_parent = true
        add_child(_halo)
        _pulse_halo()


## The halo breathes with the flame.
func _pulse_halo() -> void:
    if _halo == null:
        return
    var s := HALO_SIZE / 128.0 * (1.0 + 0.1 * sin(age * 21.0))
    _halo.scale = Vector2(s, s)
    _halo.modulate.a = 0.85 + 0.15 * sin(age * 13.0 + 1.0)


## The optional fireball frames, or [] when the local art is absent.
static func fireball_art() -> Array[Texture2D]:
    if not _fireball_checked:
        _fireball_checked = true
        var frames: Array[Texture2D] = []
        for f: String in FIREBALL_ART:
            if not ResourceLoader.exists(f):
                frames.clear()
                break
            frames.append(load(f))
        _fireball_art = frames
    return _fireball_art


## The optional virus picture, or null when the local art is absent.
static func virus_art() -> Texture2D:
    if not _virus_checked:
        _virus_checked = true
        if ResourceLoader.exists(VIRUS_ART):
            _virus_art = load(VIRUS_ART)
    return _virus_art


func update(delta: float) -> void:
    var ts := Cfg.time_scale
    age += delta
    vy += gravity * ts
    x += vx * ts
    y += vy * ts
    if x + w < -20.0 or x > Cfg.SCREEN_W + 100.0 or y > Cfg.SCREEN_H or y + h < -100.0:
        active = false
    elif (kind == "nut" or kind == "virus" or kind == "bolt" or kind == "rock" or kind == "pulse" or kind == "ink") and y + h >= Cfg.SOIL_Y:
        active = false  # splat
    elif kind == "bomb" and y + h >= Cfg.SOIL_Y:
        y = Cfg.SOIL_Y - h
        active = false
        landed = true
    _pulse_halo()
    sync()
    queue_redraw()


## A grey boulder in the golem's own style, filling a w x h box.
static func draw_rock(canvas: CanvasItem, w: float, h: float) -> void:
    var size := Vector2(w, h)
    var edge := PackedVector2Array()
    for p: Vector2 in [Vector2(0.04, 0.42), Vector2(0.20, 0.10), Vector2(0.55, 0.02), Vector2(0.86, 0.18), Vector2(0.98, 0.55),
            Vector2(0.78, 0.92), Vector2(0.38, 0.98), Vector2(0.12, 0.76)]:
        edge.append(p * size)
    canvas.draw_colored_polygon(edge, Color8(196, 203, 211))
    canvas.draw_colored_polygon(PackedVector2Array([edge[3], edge[4], edge[5], edge[6], Vector2(0.58, 0.56) * size]), Color8(148, 166, 180))
    canvas.draw_polyline(PackedVector2Array([Vector2(0.20, 0.40) * size, Vector2(0.26, 0.22) * size, Vector2(0.52, 0.15) * size]), Color.WHITE, 2.0, true)
    canvas.draw_polyline(PackedVector2Array([Vector2(0.58, 0.04) * size, Vector2(0.50, 0.30) * size, Vector2(0.62, 0.45) * size]), Color8(24, 28, 34), 2.0, true)
    edge.append(edge[0])
    canvas.draw_polyline(edge, Color8(24, 28, 34), 3.5, true)


func _draw() -> void:
    var c := Vector2(w / 2.0, h / 2.0)
    match kind:
        "gas":
            var puff := 0.5 + 0.5 * sin(age * 9.0)
            draw_circle(c + Vector2(-8, 2), 11.0 + puff * 2.0, Color(0.55, 0.8, 0.25, 0.55))
            draw_circle(c + Vector2(6, -3), 12.0 - puff * 2.0, Color(0.45, 0.72, 0.2, 0.6))
            draw_circle(c + Vector2(2, 6), 9.0, Color(0.7, 0.9, 0.35, 0.5))
        "nut":
            draw_set_transform_matrix(Transform2D(age * 9.0, c).translated_local(-c))  # spins around its middle
            Shot.draw_acorn(self, w, h, Color8(196, 142, 60), Color8(110, 70, 30))
            draw_set_transform_matrix(Transform2D.IDENTITY)
        "bomb":  # a black round bomb, its fuse sparking
            draw_circle(Vector2(w / 2.0, h - w / 2.0), w / 2.0, Color8(24, 24, 30))
            draw_circle(Vector2(w * 0.36, h - w * 0.66), w * 0.13, Color(1.0, 1.0, 1.0, 0.65))
            draw_rect(Rect2(w * 0.36, 2.0, w * 0.28, h - w + 2.0), Color8(60, 60, 70))
            var spark := Vector2(w * 0.5 + 3.0 * sin(age * 30.0), 0.0)
            draw_circle(spark, 4.5 + 1.5 * sin(age * 43.0), Color(1.0, 0.6, 0.1))
            draw_circle(spark, 2.2, Color(1.0, 0.95, 0.6))
        "bolt":  # a streak of blue light along its path
            var along := Vector2(vx, vy).normalized()
            draw_line(c - along * 13.0, c + along * 10.0, Color(0.2, 0.6, 1.0, 0.5), 9.0, true)
            draw_line(c - along * 9.0, c + along * 10.0, Color8(120, 220, 255), 5.0, true)
            draw_line(c - along * 4.0, c + along * 9.0, Color.WHITE, 2.0, true)
            draw_circle(c + along * 9.0, 4.0 + sin(age * 40.0), Color8(210, 245, 255))
        "pulse":  # a throbbing ball of green light inside a ring, bubbles left behind
            var throb := sin(age * 22.0)
            var back := -Vector2(vx, vy).normalized()
            for k in 3:
                var side := back.orthogonal() * 4.0 * sin(age * 17.0 + k * 2.1)
                draw_arc(c + back * (17.0 + 10.0 * k) + side, 3.5 - k * 0.7, 0.0, TAU, 12, Color(0.8, 1.0, 0.9, 0.8 - 0.2 * k), 1.2, true)
            draw_circle(c, w * 0.5 + throb, Color(0.3, 1.0, 0.6, 0.35))
            draw_arc(c, w * 0.42 + throb, 0.0, TAU, 24, Color8(132, 255, 168), 3.0, true)
            draw_circle(c, w * 0.22, Color8(226, 255, 232))
        "ink":  # a wobbling blob of dark ink, drops trailing
            var wobble := sin(age * 19.0)
            var tail := -Vector2(vx, vy).normalized()
            for k in 3:
                var side := tail.orthogonal() * 5.0 * sin(age * 13.0 + k * 2.3)
                draw_circle(c + tail * (16.0 + 9.0 * k) + side, 6.0 - 1.5 * k, Color(0.14, 0.08, 0.24, 0.75 - 0.18 * k))
            draw_circle(c, w * 0.5 + wobble, Color(0.2, 0.1, 0.34, 0.55))
            draw_circle(c + Vector2(2.0 * wobble, -1.0), w * 0.38, Color8(30, 18, 48))
            draw_circle(c + Vector2(-4.0, -5.0), w * 0.1, Color8(150, 120, 200))
        "flames":  # three flickering tongues of fire on the ground
            for k in 3:
                var tongue := h * (0.75 + 0.25 * sin(age * 17.0 + k * 2.4)) * (1.0 if k == 1 else 0.75)
                var mid := w * (0.22 + 0.28 * k)
                for layer: Array in [[1.0, Color8(214, 62, 14)], [0.66, Color8(250, 140, 20)], [0.36, Color8(255, 222, 90)]]:
                    var s: float = layer[0]
                    draw_colored_polygon(PackedVector2Array([Vector2(mid - w * 0.22 * s, h),
                        Vector2(mid - w * 0.15 * s, h - tongue * 0.45 * s), Vector2(mid + 3.0 * sin(age * 11.0 + k), h - tongue * s),
                        Vector2(mid + w * 0.15 * s, h - tongue * 0.45 * s), Vector2(mid + w * 0.22 * s, h)]), layer[1])
        "virus":
            var spin := age * 3.0
            var art := virus_art()
            if art != null:
                draw_set_transform_matrix(Transform2D(spin, c).translated_local(-c))
                draw_texture_rect(art, Rect2(0, 0, w, h), false)
                draw_set_transform_matrix(Transform2D.IDENTITY)
            else:
                for k in 8:  # spikes
                    var a := spin + TAU * k / 8.0
                    draw_line(c + Vector2(cos(a), sin(a)) * w * 0.3, c + Vector2(cos(a), sin(a)) * w * 0.5, Color8(110, 40, 150), 3.0)
                draw_circle(c, w * 0.34, Color8(170, 70, 210))
                draw_circle(c, w * 0.14, Color8(235, 190, 250))
        "quake", "moonquake":  # a mound of earth (or moon rock) with flying rocks, heaving as it rolls
            var colours: Array = QUAKE_COLOURS[kind]
            var heave := 0.5 + 0.5 * sin(age * 18.0)
            var mound := PackedVector2Array([Vector2(0, h), Vector2(w * 0.18, h * (0.45 - 0.1 * heave)), Vector2(w * 0.5, h * (0.05 + 0.1 * heave)),
                Vector2(w * 0.82, h * (0.45 - 0.1 * heave)), Vector2(w, h)])
            draw_colored_polygon(mound, colours[0])
            draw_polyline(mound, colours[2], 2.5)
            for k in 3:
                var a := age * 7.0 + k * 2.1
                draw_circle(Vector2(w * (0.25 + 0.25 * k), h * 0.25 - 6.0 * absf(sin(a))), 4.0 + k, colours[1])
            draw_circle(Vector2(w * 0.5, h * 0.9), w * 0.28, colours[3])  # dust
        "rock":
            draw_set_transform_matrix(Transform2D(-age * 4.0, c).translated_local(-c))  # tumbles
            EnemyShot.draw_rock(self, w, h)
            draw_set_transform_matrix(Transform2D.IDENTITY)
        "fireball":
            var balls := EnemyShot.fireball_art()
            if not balls.is_empty():
                draw_texture_rect(balls[int(age * 12.0) % balls.size()], Rect2(0, 0, w, h), false)
            else:
                var flickb := 0.5 + 0.5 * sin(age * 25.0)
                draw_circle(c, w / 2.0 + flickb * 2.0, Color(1.0, 0.45, 0.1, 0.85))
                draw_circle(c, w / 3.0, Color(1.0, 0.85, 0.3))
        "cannon":  # a small fireball, its flames trailing behind
            var lick := sin(age * 31.0)
            draw_colored_polygon(PackedVector2Array([Vector2(w * 0.5, h * 0.08), Vector2(w * 1.9, h * (0.5 + 0.12 * lick)), Vector2(w * 0.5, h * 0.92)]), Color(1.0, 0.4, 0.08, 0.6))
            draw_colored_polygon(PackedVector2Array([Vector2(w * 0.5, h * 0.24), Vector2(w * 1.4, h * (0.5 - 0.1 * lick)), Vector2(w * 0.5, h * 0.76)]), Color(1.0, 0.65, 0.15, 0.85))
            draw_circle(c, w * 0.48 + lick, Color8(240, 96, 20))
            draw_circle(c - Vector2(w * 0.08, 0.0), w * 0.31, Color8(255, 190, 50))
            draw_circle(c - Vector2(w * 0.14, 0.0), w * 0.16, Color8(255, 244, 190))
        "fire":
            var flick := 0.5 + 0.5 * sin(age * 25.0)
            draw_circle(c, w / 2.0 + flick * 2.0, Color(1.0, 0.45, 0.1, 0.85))
            draw_circle(c, w / 3.0, Color(1.0, 0.85, 0.3))
