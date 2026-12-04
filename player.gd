extends Node2D

const SPEED := 320.0
const HALF := 24.0

# Diisi oleh main.gd
var joystick = null
var arena := Rect2(0, 0, 1280, 720)


func _process(delta: float) -> void:
	# Keyboard (untuk tes di PC) atau joystick layar (HP)
	var dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if joystick != null and joystick.output != Vector2.ZERO:
		dir = joystick.output
	position += dir * SPEED * delta
	position = position.clamp(
		arena.position + Vector2(HALF, HALF),
		arena.end - Vector2(HALF, HALF)
	)


func _draw() -> void:
	draw_rect(Rect2(-HALF, -HALF, HALF * 2, HALF * 2), Color(0.3, 0.7, 1.0))
