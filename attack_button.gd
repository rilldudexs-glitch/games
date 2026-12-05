extends Control
# Tombol serang di pojok kanan bawah layar.

signal pressed

const RADIUS := 70.0

var _finger := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _center() -> Vector2:
	return get_viewport_rect().size - Vector2(130, 130)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _finger == -1 and event.position.distance_to(_center()) <= RADIUS * 1.3:
			_finger = event.index
			pressed.emit()
			queue_redraw()
		elif not event.pressed and event.index == _finger:
			_finger = -1
			queue_redraw()


func _draw() -> void:
	var c := _center()
	var alpha := 0.5 if _finger != -1 else 0.25
	draw_circle(c, RADIUS, Color(1, 0.3, 0.3, alpha))
	draw_arc(c, RADIUS, 0.0, TAU, 32, Color(1, 1, 1, 0.6), 3.0)
