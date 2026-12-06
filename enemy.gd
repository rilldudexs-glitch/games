extends Node3D

signal killed(enemy)

const Util = preload("res://util.gd")

const GRAVITY := 18.0
const LAUNCH_SPEED := 10.0
const ATTACK_RANGE := 1.7
const ATTACK_TIME := 0.9
const HIT_RATIO := 0.5
const ATTACK_COOLDOWN := 1.6
const BAR_W := 1.2
const ATTACK_ANIM := "1H_Melee_Attack_Chop"

# Jenis musuh
const KINDS := {
	"minion": {
		"model": "res://assets/characters/Skeleton_Minion.glb",
		"hp": 30, "speed": 2.8, "damage": 8, "scale": 1.0, "armor": false,
	},
	"warrior": {
		"model": "res://assets/characters/Skeleton_Warrior.glb",
		"hp": 70, "speed": 2.2, "damage": 15, "scale": 1.15, "armor": true,
	},
}

# Diisi oleh main.gd
var target = null
var kind := "minion"

var max_hp := 30
var hp := 30

var _speed := 2.8
var _damage := 8
var _armor := false
var _model: Node3D
var _anim: AnimationPlayer
var _bar_bg: MeshInstance3D
var _bar_fill: MeshInstance3D
var _bar_y := 2.4
var _vy := 0.0
var _air := false
var _cooldown := 0.0
var _attack_left := 0.0
var _hit_pending := false
var _stun := 0.0
var _dead := false


func _ready() -> void:
	add_to_group("enemies")
	var cfg: Dictionary = KINDS[kind]
	max_hp = int(cfg["hp"])
	hp = max_hp
	_speed = float(cfg["speed"])
	_damage = int(cfg["damage"])
	_armor = bool(cfg["armor"])
	var s := float(cfg["scale"])
	_bar_y = 2.4 * s

	var scene := load(String(cfg["model"])) as PackedScene
	_model = scene.instantiate() as Node3D
	_model.scale = Vector3(s, s, s)
	add_child(_model)
	Util.slim(_model)
	_anim = Util.find_anim_player(_model)
	Util.loop_anims(_anim, ["Idle_Combat", "Walking_D_Skeletons", "Jump_Idle"])
	Util.play(_anim, "Idle_Combat")
	_bar_bg = _make_quad(Color(0.15, 0.15, 0.15), 0)
	_bar_fill = _make_quad(Color(0.9, 0.25, 0.25), 1)


func _make_quad(color: Color, prio: int) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(BAR_W, 0.14)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.no_depth_test = true
	mat.render_priority = prio
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = Vector3(0.0, _bar_y, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _update_bar() -> void:
	var ratio := clampf(float(hp) / float(max_hp), 0.001, 1.0)
	_bar_fill.scale.x = ratio
	_bar_fill.position.x = -(1.0 - ratio) * BAR_W * 0.5


func _popup(amount: int) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var label := Label3D.new()
	label.text = str(amount)
	label.font_size = 72
	label.pixel_size = 0.01
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.modulate = Color(1.0, 0.9, 0.3)
	label.outline_size = 12
	parent.add_child(label)
	label.global_position = global_position + Vector3(randf_range(-0.3, 0.3), _bar_y - 0.2, 0.0)
	var tw := label.create_tween()
	tw.tween_property(label, "position:y", label.position.y + 1.0, 0.5)
	tw.parallel().tween_property(label, "modulate:a", 0.0, 0.5)
	tw.tween_callback(label.queue_free)


func _apply_air(delta: float) -> void:
	if not _air:
		return
	_vy -= GRAVITY * delta
	position.y += _vy * delta
	if position.y <= 0.0:
		position.y = 0.0
		_vy = 0.0
		_air = false
		if not _dead:
			_stun = 0.5
			Util.restart(_anim, "Hit_B")


func _process(delta: float) -> void:
	_apply_air(delta)
	if _dead:
		return
	_cooldown = maxf(_cooldown - delta, 0.0)

	# Di udara: melayang tak berdaya
	if _air:
		return

	if _stun > 0.0:
		_stun -= delta
		return

	if target == null or not is_instance_valid(target):
		Util.play(_anim, "Idle_Combat")
		return

	var to: Vector3 = target.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	if dist > 0.01:
		_model.rotation.y = lerp_angle(_model.rotation.y, atan2(to.x, to.z), minf(1.0, 10.0 * delta))

	# Sedang menyerang
	if _attack_left > 0.0:
		_attack_left -= delta
		if _hit_pending and _attack_left <= ATTACK_TIME * (1.0 - HIT_RATIO):
			_hit_pending = false
			if dist <= ATTACK_RANGE + 0.7 and target.position.y < 1.5:
				target.take_damage(_damage)
		return

	if dist > ATTACK_RANGE:
		position += to.normalized() * _speed * delta
		Util.play(_anim, "Walking_D_Skeletons")
	elif _cooldown <= 0.0:
		_attack_left = ATTACK_TIME
		_hit_pending = true
		_cooldown = ATTACK_COOLDOWN
		Util.restart(_anim, ATTACK_ANIM, Util.length(_anim, ATTACK_ANIM) / ATTACK_TIME)
	else:
		Util.play(_anim, "Idle_Combat")


func take_damage(amount: int, source: Vector3 = Vector3.ZERO, kb: float = 0.6, launch: bool = false) -> void:
	if _dead:
		return
	hp -= amount
	_update_bar()
	_popup(amount)

	var away := global_position - source
	away.y = 0.0
	if away.length() > 0.01:
		position += away.normalized() * kb

	if launch:
		_air = true
		_vy = LAUNCH_SPEED
	elif _air:
		_vy = maxf(_vy, 4.0)  # juggle: tiap pukulan menahan musuh di udara

	if hp <= 0:
		_dead = true
		remove_from_group("enemies")
		_bar_bg.visible = false
		_bar_fill.visible = false
		Util.restart(_anim, "Death_A")
		killed.emit(self)
		await get_tree().create_timer(1.5).timeout
		queue_free()
		return

	# Musuh berarmor tidak terganggu pukulan ringan saat menyerang
	var interrupt := launch or _air or kb >= 2.5 or not _armor or _attack_left <= 0.0
	if interrupt:
		_attack_left = 0.0
		_hit_pending = false
		if _air:
			Util.restart(_anim, "Hit_B")
		else:
			_stun = 0.35
			Util.restart(_anim, "Hit_A")
