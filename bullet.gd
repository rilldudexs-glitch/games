extends Node3D
# Peluru kecil dari "pistol".

const SPEED := 32.0
const LIFE := 0.9
const RADIUS := 1.0

# Diisi oleh player.gd
var shooter = null
var direction := Vector3(0, 0, 1)
var damage := 4

var _life := LIFE


func _ready() -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.12
	mesh.height = 0.24
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 0.85, 0.3)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	add_child(mi)


func _process(delta: float) -> void:
	position += direction * SPEED * delta
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	var cands: Array = get_tree().get_nodes_in_group("enemies")
	for r in get_tree().get_nodes_in_group("rivals"):
		if r != shooter and not r._dead:
			cands.append(r)
	for node in cands:
		var e = node
		var center: Vector3 = e.global_position + Vector3(0.0, 1.0, 0.0)
		if center.distance_to(global_position) <= RADIUS:
			e.take_damage(damage, global_position, 0.2, false)
			if shooter != null and is_instance_valid(shooter):
				shooter.notify_hit("gun")
			queue_free()
			return
