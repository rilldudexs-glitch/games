extends Control
# Tombol bulat di layar sentuh. Posisi diukur dari pojok kanan bawah.

signal pressed
signal released

var btn_offset := Vector2(130, 130)
var btn_radius := 70.0
var btn_label := ""
var btn_color := Color(1, 0.3, 0.3)

var _finger := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func center() -> Vector2:
	return get_viewport_rect().size - btn_offset


func hit(pos: Vector2) -> bool:
	return pos.distance_to(center()) <= btn_radius * 1.25


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.pressed and _finger == -1 and hit(event.position):
			_finger = event.index
			pressed.emit()
			queue_redraw()
		elif not event.pressed and event.index == _finger:
			_finger = -1
			released.emit()
			queue_redraw()


func _draw() -> void:
	var c := center()
	var alpha := 0.7 if _finger != -1 else 0.45
	draw_circle(c, btn_radius, Color(btn_color.r, btn_color.g, btn_color.b, alpha))
	draw_arc(c, btn_radius, 0.0, TAU, 32, Color(1, 1, 1, 0.85), 3.0)
	var font := get_theme_default_font()
	var fs := int(btn_radius * 0.42)
	draw_string_outline(font, c + Vector2(-btn_radius, fs * 0.35), btn_label, HORIZONTAL_ALIGNMENT_CENTER, btn_radius * 2.0, fs, 5, Color(0, 0, 0, 0.85))
	draw_string(font, c + Vector2(-btn_radius, fs * 0.35), btn_label, HORIZONTAL_ALIGNMENT_CENTER, btn_radius * 2.0, fs, Color(1, 1, 1, 1.0))
