extends Node2D

signal died

const SPEED := 320.0
const HALF := 24.0
const MAX_HP := 100
const ATTACK_COOLDOWN := 0.4
const ATTACK_REACH := 60.0
const ATTACK_RADIUS := 70.0
const ATTACK_DAMAGE := 15

# Diisi oleh main.gd
var joystick = null
var arena := Rect2(0, 0, 1280, 720)

var hp := MAX_HP
var facing := Vector2.RIGHT
var _cooldown := 0.0
var _slash := 0.0
var _invuln := 0.0


func _process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	_slash = maxf(_slash - delta, 0.0)
	_invuln = maxf(_invuln - delta, 0.0)

	# Keyboard (untuk tes di PC) atau joystick layar (HP)
	var dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if joystick != null and joystick.output != Vector2.ZERO:
		dir = joystick.output
	if dir != Vector2.ZERO:
		facing = dir.normalized()

	position += dir * SPEED * delta
	position = position.clamp(
		arena.position + Vector2(HALF, HALF),
		arena.end - Vector2(HALF, HALF)
	)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	# Spasi = serang (untuk tes di PC)
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		attack()


func attack() -> void:
	if _cooldown > 0.0 or hp <= 0:
		return
	_cooldown = ATTACK_COOLDOWN
	_slash = 0.15
	var center := global_position + facing * ATTACK_REACH
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy = node
		if enemy.global_position.distance_to(center) <= ATTACK_RADIUS:
			enemy.take_damage(ATTACK_DAMAGE)


func take_damage(amount: int) -> void:
	if _invuln > 0.0 or hp <= 0:
		return
	hp -= amount
	_invuln = 0.5
	if hp <= 0:
		died.emit()


func _draw() -> void:
	# Badan (berkedip saat kebal sesaat setelah kena hit)
	var body := Color(0.3, 0.7, 1.0)
	if _invuln > 0.0 and int(_invuln * 20.0) % 2 == 0:
		body = Color(1, 1, 1)
	draw_rect(Rect2(-HALF, -HALF, HALF * 2, HALF * 2), body)

	# Bar HP
	draw_rect(Rect2(-HALF, -HALF - 16, HALF * 2, 6), Color(0.2, 0.2, 0.2))
	var ratio := clampf(float(hp) / float(MAX_HP), 0.0, 1.0)
	draw_rect(Rect2(-HALF, -HALF - 16, HALF * 2 * ratio, 6), Color(0.3, 0.9, 0.4))

	# Tebasan
	if _slash > 0.0:
		var a := facing.angle()
		draw_arc(facing * ATTACK_REACH, ATTACK_RADIUS, a - 1.0, a + 1.0, 16, Color(1, 1, 1, 0.9), 6.0)
