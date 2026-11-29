class_name Torch
extends Entity
## Night-mode scenery (runs 10-12): a candle in a cage on a pole, with an animated flame and a warm
## glow. It scrolls with the ground, behind everything, and is not an obstacle.
## The pictures are licensed and local-only (godot/private/torch.png and flame_1..7.png, see
## CREDITS.md); without them a drawn torch and a flickering drawn flame are used.

const TORCH_ART := "res://private/torch.png"
const FLAME_ART := ["res://private/flame_1.png", "res://private/flame_2.png", "res://private/flame_3.png",
    "res://private/flame_4.png", "res://private/flame_5.png", "res://private/flame_6.png",
    "res://private/flame_7.png"]
const FLAME_FRAME_TIME := 0.09   # seconds per frame of the flame animation (7 frames loop)
const TORCH_H := 100.0           # drawn height of the pole + cage (the art is 89x190)
const SINK := 6.0                # px the pole is planted into the ground
const GLOW_SIZE := 280.0
static var _torch_tex: Texture2D = null
static var _flame_tex: Array[Texture2D] = []
static var _glow_tex: GradientTexture2D = null
static var _checked := false

var flame_index := 0
var _flame_t := 0.0
var _flame: Sprite2D
var _glow: Sprite2D
var _age := randf() * 10.0
var has_art := false


## The optional torch + flame pictures; the flame frames are [] (and has_art false) when any is missing.
static func load_art() -> void:
    if _checked:
        return
    _checked = true
    var frames: Array[Texture2D] = []
    var ok := ResourceLoader.exists(TORCH_ART)
    for f: String in FLAME_ART:
        ok = ok and ResourceLoader.exists(f)
    if ok:
        _torch_tex = load(TORCH_ART)
        for f: String in FLAME_ART:
            frames.append(load(f))
        _flame_tex = frames


static func art_available() -> bool:
    load_art()
    return _torch_tex != null and not _flame_tex.is_empty()


static func _glow_texture() -> GradientTexture2D:
    if _glow_tex == null:
        var g := Gradient.new()
        g.colors = PackedColorArray([Color(1.0, 0.62, 0.22, 0.7), Color(1.0, 0.42, 0.12, 0.28), Color(1.0, 0.3, 0.05, 0.0)])
        g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
        var t := GradientTexture2D.new()
        t.gradient = g
        t.fill = GradientTexture2D.FILL_RADIAL
        t.fill_from = Vector2(0.5, 0.5)
        t.fill_to = Vector2(1.0, 0.5)
        t.width = 128
        t.height = 128
        _glow_tex = t
    return _glow_tex


func _init() -> void:
    h = TORCH_H
    w = TORCH_H * 89.0 / 190.0


func _ready() -> void:
    has_art = Torch.art_available()
    # the glow first (behind the pole), added to the light: it brightens whatever is behind
    _glow = Sprite2D.new()
    _glow.texture = Torch._glow_texture()
    _glow.scale = Vector2(GLOW_SIZE / 128.0, GLOW_SIZE / 128.0)
    var mat := CanvasItemMaterial.new()
    mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
    _glow.material = mat
    _glow.position = Vector2(w / 2.0, -h * 0.12)  # around the flame
    add_child(_glow)
    if has_art:
        set_sprite(Torch._torch_tex)
        _flame = Sprite2D.new()
        _flame.centered = false
        _flame.texture = Torch._flame_tex[0]
        var s := h / 190.0  # the flame is drawn at the same scale as the pole
        _flame.scale = Vector2(s, s)
        _flame.position = Vector2((w - _flame.texture.get_width() * s) / 2.0, h * 0.06 - _flame.texture.get_height() * s)
        add_child(_flame)
    else:
        queue_redraw()
    place(x, y)


## One tick: scrolls with the ground and plays the flame.
func update(scroll_speed: float, delta: float) -> void:
    x -= scroll_speed
    if x + w + GLOW_SIZE / 2.0 < 0.0:
        active = false
    var ts := Cfg.time_scale
    _flame_t += delta * ts
    _age += delta * ts
    while _flame_t >= FLAME_FRAME_TIME:
        _flame_t -= FLAME_FRAME_TIME
        flame_index = (flame_index + 1) % 7
        if has_art:
            _flame.texture = Torch._flame_tex[flame_index]
    # the glow breathes with the flame
    _glow.modulate.a = 0.8 + 0.2 * sin(_age * 17.0) * sin(_age * 7.3 + 1.0)
    if not has_art:
        queue_redraw()
    sync()


## Stand-in drawing when the licensed art is absent: a cage and pole, and a flickering flame.
func _draw() -> void:
    if has_art:
        return
    var pole_w := w * 0.26
    draw_rect(Rect2((w - pole_w) / 2.0, h * 0.45, pole_w, h * 0.55), Color8(130, 80, 40))
    draw_rect(Rect2(w * 0.12, h * 0.05, w * 0.76, h * 0.42), Color8(45, 45, 55))
    draw_rect(Rect2(w * 0.3, h * 0.1, w * 0.4, h * 0.34), Color8(240, 225, 170))  # candle
    for k in 3:
        draw_line(Vector2(w * (0.2 + 0.3 * k), h * 0.05), Vector2(w * (0.2 + 0.3 * k), h * 0.47), Color8(25, 25, 32), 2.0)
    var f := 0.5 + 0.5 * sin(_age * 21.0)
    var base := Vector2(w / 2.0, h * 0.06)
    draw_circle(base + Vector2(0.0, -5.0), 9.0 + f * 2.0, Color8(240, 120, 30))
    draw_colored_polygon(PackedVector2Array([base + Vector2(-8.0, -4.0), base + Vector2(sin(_age * 13.0) * 4.0, -26.0 - f * 6.0), base + Vector2(8.0, -4.0)]), Color8(250, 150, 40))
    draw_circle(base + Vector2(0.0, -4.0), 5.0, Color8(255, 225, 120))
