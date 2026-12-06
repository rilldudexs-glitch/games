extends Node3D
# Bola energi yang dilempar musuh jarak jauh. Lurus, bisa dihindari dengan dodge.

const Fx = preload("res://fx.gd")
const Sfx = preload("res://sfx.gd")

const SPEED := 10.0
const LIFE := 3.0
const HIT_RADIUS := 0.8

# Diisi oleh enemy.gd
var target = null
var damage := 10

var _dir := Vector3(0, 0, 1)
var _life := LIFE


func _ready() -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.22
	mesh.height = 0.44
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.7, 0.35, 1.0)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	add_child(mi)
	if target != null and is_instance_valid(target):
		var aim: Vector3 = target.global_position + Vector3(0.0, 1.0, 0.0)
		_dir = (aim - global_position).normalized()
	Sfx.play(self, "bolt", -6.0)


func _process(delta: float) -> void:
	position += _dir * SPEED * delta
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	if target == null or not is_instance_valid(target):
		return
	var center: Vector3 = target.global_position + Vector3(0.0, 1.0, 0.0)
	if center.distance_to(global_position) <= HIT_RADIUS:
		target.take_damage(damage)
		Fx.spark(get_parent(), global_position, Color(0.7, 0.4, 1.0), 14, 4.0)
		Sfx.play(self, "bolt_hit", -4.0)
		queue_free()
