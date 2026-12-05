extends Node2D

const SPEED := 110.0
const HALF := 20.0
const MAX_HP := 30
const TOUCH_DAMAGE := 10
const KNOCKBACK := 25.0

# Diisi oleh main.gd
var target = null

var hp := MAX_HP
var _hurt := 0.0


func _ready() -> void:
	add_to_group("enemies")


func _process(delta: float) -> void:
	_hurt = maxf(_hurt - delta, 0.0)
	if target != null and is_instance_valid(target):
		var to_target: Vector2 = target.global_position - global_position
		if to_target.length() > 1.0:
			position += to_target.normalized() * SPEED * delta
		if to_target.length() < HALF + 24.0:
			target.take_damage(TOUCH_DAMAGE)
	queue_redraw()


func take_damage(amount: int) -> void:
	hp -= amount
	_hurt = 0.12
	if target != null and is_instance_valid(target):
		position += (global_position - target.global_position).normalized() * KNOCKBACK
	if hp <= 0:
		queue_free()


func _draw() -> void:
	var body := Color(0.9, 0.25, 0.25)
	if _hurt > 0.0:
		body = Color(1, 1, 1)
	draw_rect(Rect2(-HALF, -HALF, HALF * 2, HALF * 2), body)

	# Bar HP
	draw_rect(Rect2(-HALF, -HALF - 12, HALF * 2, 5), Color(0.2, 0.2, 0.2))
	var ratio := clampf(float(hp) / float(MAX_HP), 0.0, 1.0)
	draw_rect(Rect2(-HALF, -HALF - 12, HALF * 2 * ratio, 5), Color(0.9, 0.3, 0.3))
