class_name Background
extends Node2D
## Two horizontally tiling strips: sky above the soil line, ground below.
## Both scroll at the world speed (driven by Game.scroll_offset).
## On the moon (set_moon, runs 16-18) it draws two other tiling layers instead: a far sky with stars
## and planets that drifts slowly, and the cratered ground, cut level where the characters stand, at
## the world speed.
## Their pictures are local-only (godot/private/moon_sky.png and moon_surface.png, built by
## tools/make_moon_art.py, see CREDITS.md); without them a plainer moon is drawn.

const MOON_SKY_ART := "res://private/moon_sky.png"
const MOON_SURFACE_ART := "res://private/moon_surface.png"
const MOON_SKY_COLOR := Color8(1, 39, 62)
const MOON_SKY_SPEED := 0.15     # the sky's share of the world speed: it is far away
const MOON_SURFACE_Y := Cfg.SOIL_Y - 4.0  # top of the ground: just above the feet, which sink in a little
const MOON_TILE_W := 800.0       # width after which the stand-in repeats
const MOON_STARS := [Vector2(30, 60), Vector2(128, 222), Vector2(68, 441), Vector2(333, 40), Vector2(405, 107),
    Vector2(409, 299), Vector2(462, 355), Vector2(573, 398), Vector2(606, 214), Vector2(756, 144), Vector2(720, 435)]
const MOON_PLANETS := [[Vector2(195, 150), 47.0, Color8(47, 108, 141)], [Vector2(650, 375), 95.0, Color8(155, 215, 248)]]
const MOON_CRATERS := [Rect2(104, 509, 50, 9), Rect2(210, 521, 50, 8), Rect2(470, 520, 70, 9), Rect2(655, 522, 144, 12),
    Rect2(22, 540, 92, 11), Rect2(230, 545, 127, 17), Rect2(430, 562, 215, 27), Rect2(690, 577, 100, 16)]

var up_tex: Texture2D = Cfg.tex("background-up.jpg")
var down_tex: Texture2D = Cfg.tex("background-down.jpg")
var moon_sky_tex: Texture2D = null
var moon_surface_tex: Texture2D = null
var up_w := 0.0
var down_w := 0.0
var scroll := 0.0
var moon := false


static func moon_art_available() -> bool:
    return ResourceLoader.exists(MOON_SKY_ART) and ResourceLoader.exists(MOON_SURFACE_ART)


func _ready() -> void:
    up_w = float(int(up_tex.get_width() * (float(Cfg.SOIL_Y) / up_tex.get_height())))
    down_w = float(int(down_tex.get_width() * (float(Cfg.SOIL_HEIGHT) / down_tex.get_height())))
    if Background.moon_art_available():
        moon_sky_tex = Cfg.tex(MOON_SKY_ART)
        moon_surface_tex = Cfg.tex(MOON_SURFACE_ART)


func set_moon(value: bool) -> void:
    moon = value
    queue_redraw()


func set_scroll(value: float) -> void:
    scroll = value
    queue_redraw()


func _draw() -> void:
    if moon:
        _draw_moon()
        return
    var up_off := fmod(scroll, up_w)
    var down_off := fmod(scroll, down_w)
    for i in range(-1, 3):
        draw_texture_rect(up_tex, Rect2(i * up_w - up_off, 0, up_w, Cfg.SOIL_Y), false)
        draw_texture_rect(down_tex, Rect2(i * down_w - down_off, Cfg.SOIL_Y, down_w, Cfg.SOIL_HEIGHT), false)


func _draw_moon() -> void:
    if moon_surface_tex == null:
        _draw_plain_moon()
        return
    _tile(moon_sky_tex, scroll * MOON_SKY_SPEED, 0.0)
    _tile(moon_surface_tex, scroll, MOON_SURFACE_Y)


## One layer repeated across the screen (and a tile to the left, for the screen shake).
func _tile(tex: Texture2D, offset: float, top: float) -> void:
    var tw := float(tex.get_width())
    var off := fmod(offset, tw)
    for i in range(-1, 3):
        draw_texture(tex, Vector2(i * tw - off, top))


## Stand-in drawing when the licensed art is absent: stars, two planets and flat cratered ground.
func _draw_plain_moon() -> void:
    draw_rect(Rect2(-20, -20, Cfg.SCREEN_W + 40, Cfg.SCREEN_H + 40), MOON_SKY_COLOR)
    var sky_off := fmod(scroll * MOON_SKY_SPEED, MOON_TILE_W)
    for i in range(-1, 3):
        var at := Vector2(i * MOON_TILE_W - sky_off, 0)
        for star: Vector2 in MOON_STARS:
            draw_circle(at + star, 3.0, Color8(214, 240, 255))
        for planet: Array in MOON_PLANETS:
            draw_circle(at + (planet[0] as Vector2), planet[1], planet[2])
    draw_rect(Rect2(-20, MOON_SURFACE_Y, Cfg.SCREEN_W + 40, Cfg.SCREEN_H - MOON_SURFACE_Y + 20), Color8(197, 233, 255))
    draw_rect(Rect2(-20, 512, Cfg.SCREEN_W + 40, Cfg.SCREEN_H - 492), Color8(155, 215, 248))
    draw_rect(Rect2(-20, 550, Cfg.SCREEN_W + 40, Cfg.SCREEN_H - 530), Color8(129, 189, 223))
    var off := fmod(scroll, MOON_TILE_W)
    for i in range(-1, 3):
        for c: Rect2 in MOON_CRATERS:
            var centre := c.get_center() + Vector2(i * MOON_TILE_W - off, 0)
            draw_set_transform(centre, 0.0, Vector2(1.0, c.size.y / c.size.x))
            draw_circle(Vector2.ZERO, c.size.x / 2.0, Color8(43, 104, 138))
            draw_arc(Vector2.ZERO, c.size.x / 2.0 + 5.0, 0.0, TAU, 40, Color8(74, 133, 168), 3.0)
    draw_set_transform(Vector2.ZERO)
