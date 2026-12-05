extends Node3D

const Util = preload("res://util.gd")

const SPEED := 2.6
const MAX_HP := 30
const ATTACK_RANGE := 1.7
const ATTACK_TIME := 0.9
const HIT_RATIO := 0.5
const ATTACK_COOLDOWN := 1.6
const ATTACK_DAMAGE := 10
const KNOCKBACK := 1.2
const BAR_W := 1.2
const ATTACK_ANIM := "1H_Melee_Attack_Chop"

# Diisi oleh main.gd
var target = null

var hp := MAX_HP

var _model: Node3D
var _anim: AnimationPlayer
var _bar_bg: MeshInstance3D
var _bar_fill: MeshInstance3D
var _cooldown := 0.0
var _attack_left := 0.0
var _hit_pending := false
var _stun := 0.0
var _dead := false


func _ready() -> void:
	add_to_group("enemies")
	var scene := load("res://assets/characters/Skeleton_Minion.glb") as PackedScene
	_model = scene.instantiate() as Node3D
	add_child(_model)
	_anim = Util.find_anim_player(_model)
	Util.loop_anims(_anim, ["Idle_Combat", "Walking_D_Skeletons"])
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
	mi.position = Vector3(0, 2.4, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _update_bar() -> void:
	var ratio := clampf(float(hp) / float(MAX_HP), 0.001, 1.0)
	_bar_fill.scale.x = ratio
	_bar_fill.position.x = -(1.0 - ratio) * BAR_W * 0.5


func _process(delta: float) -> void:
	if _dead:
		return
	_cooldown = maxf(_cooldown - delta, 0.0)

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
			if dist <= ATTACK_RANGE + 0.7:
				target.take_damage(ATTACK_DAMAGE)
		return

	if dist > ATTACK_RANGE:
		position += to.normalized() * SPEED * delta
		Util.play(_anim, "Walking_D_Skeletons")
	elif _cooldown <= 0.0:
		_attack_left = ATTACK_TIME
		_hit_pending = true
		_cooldown = ATTACK_COOLDOWN
		Util.restart(_anim, ATTACK_ANIM, Util.length(_anim, ATTACK_ANIM) / ATTACK_TIME)
	else:
		Util.play(_anim, "Idle_Combat")


func take_damage(amount: int, source: Vector3 = Vector3.ZERO) -> void:
	if _dead:
		return
	hp -= amount
	_update_bar()
	var away := global_position - source
	away.y = 0.0
	if away.length() > 0.01:
		position += away.normalized() * KNOCKBACK
	if hp <= 0:
		_dead = true
		remove_from_group("enemies")
		_bar_bg.visible = false
		_bar_fill.visible = false
		Util.restart(_anim, "Death_A")
		await get_tree().create_timer(1.5).timeout
		queue_free()
	else:
		_stun = 0.35
		_attack_left = 0.0
		_hit_pending = false
		Util.restart(_anim, "Hit_A")
