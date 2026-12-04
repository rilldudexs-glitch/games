extends Control
# Joystick layar: muncul di titik sentuh pada separuh kiri layar.

const RADIUS := 90.0

var output := Vector2.ZERO

var _finger := -1
var _origin := Vector2.ZERO
var _pos := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _finger == -1 and event.position.x < get_viewport_rect().size.x * 0.5:
			_finger = event.index
			_origin = event.position
			_pos = event.position
			_refresh()
		elif not event.pressed and event.index == _finger:
			_finger = -1
			output = Vector2.ZERO
			queue_redraw()
	elif event is InputEventScreenDrag and event.index == _finger:
		_pos = event.position
		_refresh()


func _refresh() -> void:
	output = ((_pos - _origin) / RADIUS).limit_length(1.0)
	queue_redraw()


func _draw() -> void:
	if _finger == -1:
		return
	draw_circle(_origin, RADIUS, Color(1, 1, 1, 0.15))
	draw_circle(_origin + output * RADIUS, 36.0, Color(1, 1, 1, 0.4))
