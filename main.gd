extends Node3D

const Player = preload("res://player.gd")
const Enemy = preload("res://enemy.gd")
const Joystick = preload("res://joystick.gd")
const AttackButton = preload("res://attack_button.gd")
const Hud = preload("res://hud.gd")
const LookPad = preload("res://look_pad.gd")

const MAX_ENEMIES := 6
const SPAWN_EVERY := 3.0
const SPAWN_RADIUS := 12.0
const CAM_DIST := 6.0
const CAM_HEIGHT := 1.5
const LOOK_SENS := 0.005
const PITCH_MIN := 0.12
const PITCH_MAX := 1.2

var _player
var _camera: Camera3D
var _spawn_timer := 0.0
var _yaw := 0.0
var _pitch := 0.4
var _focus := Vector3.ZERO


func _ready() -> void:
	_build_world()

	_player = Player.new()
	_player.died.connect(_on_player_died)
	add_child(_player)

	_camera = Camera3D.new()
	_camera.fov = 60.0
	add_child(_camera)
	_update_camera(1.0)

	# UI layar sentuh
	var layer := CanvasLayer.new()
	add_child(layer)

	var look := LookPad.new()
	layer.add_child(look)
	look.dragged.connect(_on_look)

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
	_update_camera(delta)

	_spawn_timer += delta
	if _spawn_timer >= SPAWN_EVERY:
		_spawn_timer = 0.0
		if get_tree().get_nodes_in_group("enemies").size() < MAX_ENEMIES:
			_spawn_enemy()


func _on_look(relative: Vector2) -> void:
	_yaw -= relative.x * LOOK_SENS
	_pitch = clampf(_pitch + relative.y * LOOK_SENS, PITCH_MIN, PITCH_MAX)


# Kamera orbit di belakang pemain
func _update_camera(delta: float) -> void:
	_player.cam_yaw = _yaw
	var focus: Vector3 = _player.position + Vector3(0.0, CAM_HEIGHT, 0.0)
	_focus = _focus.lerp(focus, minf(1.0, 10.0 * delta))
	var offset := Vector3(
		sin(_yaw) * cos(_pitch),
		sin(_pitch),
		cos(_yaw) * cos(_pitch)
	) * CAM_DIST
	_camera.position = _focus + offset
	_camera.look_at(_focus, Vector3.UP)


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
