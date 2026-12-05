extends Control
# Geser jari di separuh kanan layar untuk memutar kamera.

signal dragged(relative: Vector2)

# Harus sama dengan posisi tombol serang (attack_button.gd)
const BUTTON_OFFSET := Vector2(130, 130)
const BUTTON_RADIUS := 70.0

var _finger := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _finger == -1:
			var vp := get_viewport_rect().size
			var on_button: bool = event.position.distance_to(vp - BUTTON_OFFSET) <= BUTTON_RADIUS * 1.3
			if event.position.x >= vp.x * 0.5 and not on_button:
				_finger = event.index
		elif not event.pressed and event.index == _finger:
			_finger = -1
	elif event is InputEventScreenDrag and event.index == _finger:
		dragged.emit(event.relative)
