extends Node3D

signal died
signal hit_landed(kind: String, strong: bool)
signal got_hit
signal perfect_dodge

const Util = preload("res://util.gd")
const Bullet = preload("res://bullet.gd")

const SPEED := 6.5
const MAX_HP := 100
const LIMIT := 25.0
const GRAVITY := 26.0
const JUMP_SPEED := 9.5
const MAX_JUMPS := 2

const DODGE_TIME := 0.5
const DODGE_SPEED := 11.0
const DODGE_COOLDOWN := 0.45

const COMBO_WINDOW := 0.4

const LAUNCH_ANIM := "Punch_Cross"
const LAUNCH_TIME := 0.55
const LAUNCH_HIT := 0.3
const LAUNCH_RANGE := 2.7
const LAUNCH_DAMAGE := 8

const GUN_COOLDOWN := 0.18
const GUN_DAMAGE := 4

# Combo di tanah: tebas, tebas, tusuk (maju jauh), tebasan penutup (kuat)
const COMBO := [
	{"kind": "slash1", "anim": "Sword_Attack", "time": 0.65, "hit": 0.28, "dmg": 12, "range": 2.8, "lunge": 1.2, "kb": 0.6, "strong": false, "spin": 0.0},
	{"kind": "slash2", "anim": "Sword_Attack", "time": 0.6, "hit": 0.26, "dmg": 12, "range": 2.8, "lunge": 1.2, "kb": 0.6, "strong": false, "spin": 0.0},
	{"kind": "thrust", "anim": "Sword_Attack", "time": 0.7, "hit": 0.3, "dmg": 16, "range": 3.4, "lunge": 3.0, "kb": 0.8, "strong": false, "spin": 0.0},
	{"kind": "finisher", "anim": "Sword_Attack", "time": 1.0, "hit": 0.5, "dmg": 26, "range": 3.2, "lunge": 1.5, "kb": 3.0, "strong": true, "spin": 6.283},
]
# Serangan di udara
const AIR_COMBO := [
	{"kind": "air1", "anim": "Sword_Attack", "time": 0.6, "hit": 0.26, "dmg": 10, "range": 3.0, "lunge": 0.0, "kb": 0.0, "strong": false, "spin": 0.0},
	{"kind": "air2", "anim": "Sword_Attack", "time": 0.6, "hit": 0.26, "dmg": 10, "range": 3.0, "lunge": 0.0, "kb": 0.0, "strong": false, "spin": 6.283},
]

# Diisi oleh main.gd
var joystick = null
var cam_yaw := 0.0

var max_hp := MAX_HP
var hp := MAX_HP
var facing := Vector3(0, 0, 1)

var _model: Node3D
var _anim: AnimationPlayer
var _sword: Node3D
var _pistol: Node3D

var _vy := 0.0
var _grounded := true
var _jumps_left := MAX_JUMPS

var _attack_left := 0.0
var _attack_len := 0.1
var _attack_step: Dictionary = {}
var _hit_pending := false
var _queued := false
var _combo := 0
var _air_combo := 0
var _combo_timer := 0.0

var _launch_left := 0.0
var _launch_hit_pending := false

var _dodge_left := 0.0
var _dodge_cd := 0.0
var _dodge_dir := Vector3.ZERO
var _dodge_noted := false

var _gun_left := 0.0
var _gun_cd := 0.0

var _invuln := 0.0
var _stun := 0.0
var _dead := false


func _ready() -> void:
	_model = Util.make_character("male")
	add_child(_model)
	_sword = Util.attach_hand(_model, Util.make_sword())
	_pistol = Util.attach_hand(_model, Util.make_pistol())
	_pistol.visible = false
	_anim = Util.find_anim_player(_model)
	Util.play(_anim, "Sword_Idle")


func is_airborne() -> bool:
	return not _grounded


func heal(amount: int) -> void:
	if _dead:
		return
	hp = mini(hp + amount, max_hp)


func notify_hit(kind: String) -> void:
	hit_landed.emit(kind, false)


# ---------------------------------------------------------------- loop

func _process(delta: float) -> void:
	_sword.visible = _gun_left <= 0.0
	_pistol.visible = _gun_left > 0.0
	_apply_gravity(delta)
	if _dead:
		return

	_invuln = maxf(_invuln - delta, 0.0)
	_dodge_cd = maxf(_dodge_cd - delta, 0.0)
	_gun_cd = maxf(_gun_cd - delta, 0.0)
	if _attack_left <= 0.0 and _launch_left <= 0.0:
		_combo_timer -= delta
		if _combo_timer <= 0.0:
			_combo = 0

	if _stun > 0.0:
		_stun -= delta
		return
	if _dodge_left > 0.0:
		_process_dodge(delta)
		return
	if _launch_left > 0.0:
		_process_launch(delta)
		return
	if _attack_left > 0.0:
		_process_attack(delta)
		return
	if _gun_left > 0.0:
		_gun_left -= delta
		return
	_process_move(delta)


func _apply_gravity(delta: float) -> void:
	var g := GRAVITY
	var floating := _attack_left > 0.0 and not _grounded
	if floating:
		g *= 0.12
	_vy -= g * delta
	if floating:
		_vy = maxf(_vy, -1.2)
	position.y += _vy * delta
	if position.y <= 0.0:
		position.y = 0.0
		_vy = 0.0
		_grounded = true
		_jumps_left = MAX_JUMPS
	else:
		_grounded = false


func _input_dir() -> Vector3:
	var input := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if joystick != null and joystick.output != Vector2.ZERO:
		input = joystick.output
	# Arah gerak relatif terhadap arah kamera
	var fwd := Vector3(-sin(cam_yaw), 0.0, -cos(cam_yaw))
	var right := Vector3(cos(cam_yaw), 0.0, -sin(cam_yaw))
	return right * input.x + fwd * -input.y


func _clamp_arena() -> void:
	position.x = clampf(position.x, -LIMIT, LIMIT)
	position.z = clampf(position.z, -LIMIT, LIMIT)


func _face(dir: Vector3) -> void:
	facing = dir.normalized()
	_model.rotation.y = atan2(facing.x, facing.z)


func _process_move(delta: float) -> void:
	var dir := _input_dir()
	if dir.length() > 0.05:
		facing = dir.normalized()
		position += dir * SPEED * delta
		_clamp_arena()
		_model.rotation.y = lerp_angle(_model.rotation.y, atan2(facing.x, facing.z), minf(1.0, 14.0 * delta))
		if _grounded:
			Util.play(_anim, "Jog_Fwd")
		else:
			Util.play(_anim, "Jump")
	else:
		if _grounded:
			Util.play(_anim, "Sword_Idle")
		else:
			Util.play(_anim, "Jump")


func _aim_at_nearest(max_dist: float) -> void:
	var best = null
	var best_d := max_dist
	for node in get_tree().get_nodes_in_group("enemies"):
		var e = node
		var to: Vector3 = e.global_position - global_position
		to.y = 0.0
		var d := to.length()
		if d < best_d:
			best_d = d
			best = e
	if best != null:
		var dir: Vector3 = best.global_position - global_position
		dir.y = 0.0
		if dir.length() > 0.01:
			_face(dir)


func _in_cone(e, rng: float) -> bool:
	var to: Vector3 = e.global_position - global_position
	if absf(to.y) > 2.6:
		return false
	to.y = 0.0
	var d := to.length()
	return d <= rng and (d < 0.9 or to.normalized().dot(facing) > 0.1)


func _cancel_actions() -> void:
	_attack_left = 0.0
	_hit_pending = false
	_queued = false
	_launch_left = 0.0
	_launch_hit_pending = false
	_gun_left = 0.0


# ---------------------------------------------------------------- serangan

func attack() -> void:
	if _dead or _stun > 0.0 or _dodge_left > 0.0 or _launch_left > 0.0:
		return
	if _attack_left > 0.0:
		_queued = true  # disimpan, dijalankan setelah serangan sekarang selesai
		return
	_begin_next_attack()


func _begin_next_attack() -> void:
	var step: Dictionary
	if _grounded:
		step = COMBO[_combo]
		_combo = (_combo + 1) % COMBO.size()
	else:
		step = AIR_COMBO[_air_combo]
		_air_combo = (_air_combo + 1) % AIR_COMBO.size()
	_aim_at_nearest(5.0)
	_model.rotation.y = atan2(facing.x, facing.z)
	_attack_step = step
	_attack_len = float(step["time"])
	_attack_left = _attack_len
	_hit_pending = true
	_queued = false
	var anim_name: String = step["anim"]
	Util.restart(_anim, anim_name, Util.length(_anim, anim_name) / _attack_len)


func _process_attack(delta: float) -> void:
	_attack_left -= delta
	var elapsed := _attack_len - _attack_left
	# Maju sedikit saat menebas
	var lunge := float(_attack_step["lunge"])
	var spin := float(_attack_step["spin"])
	if spin != 0.0:
		_model.rotation.y += spin * delta / _attack_len
	if lunge > 0.0 and _grounded:
		position += facing * (lunge / _attack_len) * delta
		_clamp_arena()
	if _hit_pending and elapsed >= float(_attack_step["hit"]):
		_hit_pending = false
		_do_hit(_attack_step)
	if _attack_left <= 0.0:
		_attack_left = 0.0
		_combo_timer = COMBO_WINDOW
		if _queued:
			_queued = false
			_begin_next_attack()


func _do_hit(step: Dictionary) -> void:
	var rng := float(step["range"])
	var landed := false
	for node in get_tree().get_nodes_in_group("enemies"):
		var e = node
		if _in_cone(e, rng):
			e.take_damage(int(step["dmg"]), global_position, float(step["kb"]), false)
			landed = true
	if landed:
		hit_landed.emit(String(step["kind"]), bool(step["strong"]))


# ---------------------------------------------------------------- launcher

func launcher() -> void:
	if _dead or _stun > 0.0 or _dodge_left > 0.0 or _launch_left > 0.0 or not _grounded:
		return
	_cancel_actions()
	_aim_at_nearest(5.0)
	_launch_left = LAUNCH_TIME
	_launch_hit_pending = true
	Util.restart(_anim, LAUNCH_ANIM, Util.length(_anim, LAUNCH_ANIM) / LAUNCH_TIME)


func _process_launch(delta: float) -> void:
	_launch_left -= delta
	var elapsed := LAUNCH_TIME - _launch_left
	if _launch_hit_pending and elapsed >= LAUNCH_HIT:
		_launch_hit_pending = false
		var landed := false
		for node in get_tree().get_nodes_in_group("enemies"):
			var e = node
			if _in_cone(e, LAUNCH_RANGE):
				e.take_damage(LAUNCH_DAMAGE, global_position, 0.3, true)
				landed = true
		if landed:
			# Ikut melompat supaya bisa lanjut serang di udara
			_vy = JUMP_SPEED + 0.5
			_grounded = false
			_jumps_left = MAX_JUMPS - 1
			hit_landed.emit("launcher", true)
	if _launch_left <= 0.0:
		_launch_left = 0.0


# ---------------------------------------------------------------- dodge

func dodge() -> void:
	if _dead or _stun > 0.0 or _dodge_cd > 0.0 or _dodge_left > 0.0:
		return
	_cancel_actions()
	var d := _input_dir()
	if d.length() < 0.2:
		d = facing
	_face(d)
	_dodge_dir = facing
	_dodge_left = DODGE_TIME
	_dodge_cd = DODGE_COOLDOWN
	_dodge_noted = false
	Util.restart(_anim, "Roll", Util.length(_anim, "Roll") / DODGE_TIME)


func _process_dodge(delta: float) -> void:
	_dodge_left -= delta
	position += _dodge_dir * DODGE_SPEED * delta
	_clamp_arena()
	if _dodge_left <= 0.0:
		_dodge_left = 0.0


# ---------------------------------------------------------------- lompat

func jump() -> void:
	if _dead or _stun > 0.0 or _dodge_left > 0.0 or _launch_left > 0.0 or _attack_left > 0.0:
		return
	if _jumps_left <= 0:
		return
	_vy = JUMP_SPEED
	_grounded = false
	_jumps_left -= 1
	_gun_left = 0.0
	Util.play(_anim, "Jump", 0.05)


# ---------------------------------------------------------------- tembak

func shoot() -> void:
	if _dead or _stun > 0.0 or _gun_cd > 0.0:
		return
	if _attack_left > 0.0 or _launch_left > 0.0 or _dodge_left > 0.0:
		return
	_gun_cd = GUN_COOLDOWN
	_gun_left = 0.4
	_aim_at_nearest(25.0)
	Util.restart(_anim, "Pistol_Shoot", 1.5)
	var b := Bullet.new()
	b.shooter = self
	b.direction = facing
	b.damage = GUN_DAMAGE
	get_parent().add_child(b)
	b.global_position = global_position + Vector3(0.0, 1.2, 0.0) + facing * 0.8


# ---------------------------------------------------------------- kena serang

func take_damage(amount: int) -> void:
	if _dead:
		return
	if _dodge_left > 0.0:
		# Berhasil menghindar tepat waktu
		if not _dodge_noted:
			_dodge_noted = true
			perfect_dodge.emit()
		return
	if _invuln > 0.0:
		return
	hp -= amount
	_invuln = 0.7
	got_hit.emit()
	_cancel_actions()
	if hp <= 0:
		hp = 0
		_dead = true
		Util.restart(_anim, "Death01")
		await get_tree().create_timer(2.0).timeout
		died.emit()
	else:
		_stun = 0.28
		Util.restart(_anim, "Hit_Chest")
