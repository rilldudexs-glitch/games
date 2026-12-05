extends Node3D

signal died

const Util = preload("res://util.gd")

const SPEED := 6.0
const MAX_HP := 100
const ATTACK_TIME := 0.55
const HIT_RATIO := 0.4
const ATTACK_RANGE := 2.6
const ATTACK_DAMAGE := 15
const LIMIT := 25.0
const ATTACK_ANIM := "1H_Melee_Attack_Slice_Horizontal"

# Diisi oleh main.gd
var joystick = null
var cam_yaw := 0.0

var max_hp := MAX_HP
var hp := MAX_HP
var facing := Vector3(0, 0, 1)

var _model: Node3D
var _anim: AnimationPlayer
var _attack_left := 0.0
var _hit_pending := false
var _invuln := 0.0
var _stun := 0.0
var _dead := false


func _ready() -> void:
	var scene := load("res://assets/characters/Knight.glb") as PackedScene
	_model = scene.instantiate() as Node3D
	add_child(_model)
	# Sembunyikan aksesori yang tidak dipakai (perisai, pedang ekstra)
	Util.hide_nodes(_model, [
		"1H_Sword_Offhand", "2H_Sword",
		"Badge_Shield", "Rectangle_Shield", "Round_Shield", "Spike_Shield",
	])
	_anim = Util.find_anim_player(_model)
	Util.loop_anims(_anim, ["Idle", "Running_A"])
	Util.play(_anim, "Idle")


func _process(delta: float) -> void:
	if _dead:
		return
	_invuln = maxf(_invuln - delta, 0.0)

	if _stun > 0.0:
		_stun -= delta
		return

	if _attack_left > 0.0:
		_attack_left -= delta
		if _hit_pending and _attack_left <= ATTACK_TIME * (1.0 - HIT_RATIO):
			_hit_pending = false
			_do_hit()
		if _attack_left > 0.0:
			return

	# Keyboard (tes di PC) atau joystick layar (HP)
	var input := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if joystick != null and joystick.output != Vector2.ZERO:
		input = joystick.output

	# Arah gerak relatif terhadap arah kamera
	var fwd := Vector3(-sin(cam_yaw), 0.0, -cos(cam_yaw))
	var right := Vector3(cos(cam_yaw), 0.0, -sin(cam_yaw))
	var dir := right * input.x + fwd * -input.y
	if dir.length() > 0.05:
		facing = dir.normalized()
		position += dir * SPEED * delta
		position.x = clampf(position.x, -LIMIT, LIMIT)
		position.z = clampf(position.z, -LIMIT, LIMIT)
		_model.rotation.y = lerp_angle(_model.rotation.y, atan2(facing.x, facing.z), minf(1.0, 14.0 * delta))
		Util.play(_anim, "Running_A")
	else:
		Util.play(_anim, "Idle")


func _unhandled_input(event: InputEvent) -> void:
	# Spasi = serang (tes di PC)
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		attack()


func attack() -> void:
	if _dead or _stun > 0.0 or _attack_left > 0.0:
		return
	# Auto-aim ke musuh terdekat
	var best = null
	var best_d := 5.0
	for node in get_tree().get_nodes_in_group("enemies"):
		var e = node
		var d: float = e.global_position.distance_to(global_position)
		if d < best_d:
			best_d = d
			best = e
	if best != null:
		var to: Vector3 = best.global_position - global_position
		to.y = 0.0
		if to.length() > 0.01:
			facing = to.normalized()
			_model.rotation.y = atan2(facing.x, facing.z)

	_attack_left = ATTACK_TIME
	_hit_pending = true
	Util.restart(_anim, ATTACK_ANIM, Util.length(_anim, ATTACK_ANIM) / ATTACK_TIME)


func _do_hit() -> void:
	for node in get_tree().get_nodes_in_group("enemies"):
		var e = node
		var to: Vector3 = e.global_position - global_position
		to.y = 0.0
		var d := to.length()
		if d <= ATTACK_RANGE and (d < 0.8 or to.normalized().dot(facing) > 0.2):
			e.take_damage(ATTACK_DAMAGE, global_position)


func take_damage(amount: int) -> void:
	if _invuln > 0.0 or _dead:
		return
	hp -= amount
	_invuln = 0.6
	if hp <= 0:
		hp = 0
		_dead = true
		Util.restart(_anim, "Death_A")
		await get_tree().create_timer(2.0).timeout
		died.emit()
	else:
		_stun = 0.3
		_attack_left = 0.0
		_hit_pending = false
		Util.restart(_anim, "Hit_A")
