class_name BeeIcon
extends Control
## The little bee of the shop row and of the HUD counter.


func _init(diameter := 22.0) -> void:
    custom_minimum_size = Vector2(diameter, diameter)
    size = Vector2(diameter, diameter)
    mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
    BeeGuard.draw_bee(self, size * Vector2(0.55, 0.62), size.x / 22.0)
