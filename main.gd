extends Node3D

const Player = preload("res://player.gd")
const Enemy = preload("res://enemy.gd")
const Joystick = preload("res://joystick.gd")
const AttackButton = preload("res://attack_button.gd")
const Hud = preload("res://hud.gd")

const MAX_ENEMIES := 6
const SPAWN_EVERY := 3.0
const SPAWN_RADIUS := 15.0
const CAM_OFFSET := Vector3(0, 11, 8)

var _player
var _camera: Camera3D
var _spawn_timer := 0.0


func _ready() -> void:
	_build_world()

	_player = Player.new()
	_player.died.connect(_on_player_died)
	add_child(_player)

	_camera = Camera3D.new()
	_camera.fov = 50.0
	add_child(_camera)
	_camera.position = CAM_OFFSET
	_camera.look_at(Vector3.ZERO, Vector3.UP)

	# UI layar sentuh
	var layer := CanvasLayer.new()
	add_child(layer)

	var joystick := Joystick.new()
	layer.add_child(joystick)
	_player.joystick = joystick

	var button := AttackButton.new()
	layer.add_child(button)
	button.pressed.connect(_player.attack)

	var hud := Hud.new()
	layer.add_child(hud)
	hud.player = _player

	for i in 3:
		_spawn_enemy()


func _process(delta: float) -> void:
	# Kamera mengikuti pemain
	var want: Vector3 = _player.position + CAM_OFFSET
	_camera.position = _camera.position.lerp(want, minf(1.0, 6.0 * delta))

	_spawn_timer += delta
	if _spawn_timer >= SPAWN_EVERY:
		_spawn_timer = 0.0
		if get_tree().get_nodes_in_group("enemies").size() < MAX_ENEMIES:
			_spawn_enemy()


func _spawn_enemy() -> void:
	var enemy := Enemy.new()
	enemy.target = _player
	var angle := randf() * TAU
	var pos: Vector3 = _player.position + Vector3(cos(angle), 0.0, sin(angle)) * SPAWN_RADIUS
	pos.x = clampf(pos.x, -27.0, 27.0)
	pos.z = clampf(pos.z, -27.0, 27.0)
	enemy.position = pos
	add_child(enemy)


func _on_player_died() -> void:
	# Mati = mulai ulang
	get_tree().reload_current_scene.call_deferred()


func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.45, 0.6, 0.8)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.75, 0.8)
	env.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.shadow_enabled = false
	add_child(sun)

	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	ground.mesh = plane
	var ground_mat := StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.28, 0.4, 0.25)
	ground.material_override = ground_mat
	add_child(ground)

	# Pilar penanda supaya gerakan terasa
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var pillar_mat := StandardMaterial3D.new()
	pillar_mat.albedo_color = Color(0.5, 0.5, 0.55)
	for i in 24:
		var x := rng.randf_range(-27.0, 27.0)
		var z := rng.randf_range(-27.0, 27.0)
		if Vector2(x, z).length() < 5.0:
			continue
		var h := rng.randf_range(1.0, 3.0)
		var box := BoxMesh.new()
		box.size = Vector3(1.0, h, 1.0)
		var mi := MeshInstance3D.new()
		mi.mesh = box
		mi.material_override = pillar_mat
		mi.position = Vector3(x, h * 0.5, z)
		add_child(mi)
