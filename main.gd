extends Node3D

const Player = preload("res://player.gd")
const Enemy = preload("res://enemy.gd")
const Joystick = preload("res://joystick.gd")
const TouchButton = preload("res://touch_button.gd")
const Hud = preload("res://hud.gd")
const LookPad = preload("res://look_pad.gd")
const StyleMeter = preload("res://style_meter.gd")

const MAX_ENEMIES := 7
const SPAWN_EVERY := 3.0
const SPAWN_RADIUS := 12.0
const CAM_DIST := 6.0
const CAM_HEIGHT := 1.5
const LOOK_SENS := 0.005
const PITCH_MIN := 0.12
const PITCH_MAX := 1.2

var _player
var _style
var _camera: Camera3D
var _spawn_timer := 0.0
var _yaw := 0.0
var _pitch := 0.4
var _focus := Vector3.ZERO
var _shake := 0.0
var _stopping := false
var _kills := 0
var _bosses := 0


func _ready() -> void:
	Engine.time_scale = 1.0
	_build_world()

	_player = Player.new()
	_player.died.connect(_on_player_died)
	_player.hit_landed.connect(_on_hit_landed)
	_player.got_hit.connect(_on_got_hit)
	_player.perfect_dodge.connect(_on_perfect_dodge)
	_player.style_changed.connect(func(_i): _style.register("switch", 5.0))
	add_child(_player)

	_style = StyleMeter.new()
	add_child(_style)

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

	var attack_btn = _make_button(layer, Vector2(130, 130), 72.0, "SERANG", Color(1.0, 0.3, 0.3))
	var dodge_btn = _make_button(layer, Vector2(290, 95), 52.0, "DODGE", Color(0.3, 0.7, 1.0))
	var jump_btn = _make_button(layer, Vector2(110, 285), 52.0, "LOMPAT", Color(0.4, 0.9, 0.4))
	var launch_btn = _make_button(layer, Vector2(270, 235), 50.0, "LAUNCH", Color(1.0, 0.8, 0.2))
	var gun_btn = _make_button(layer, Vector2(440, 110), 48.0, "TEMBAK", Color(0.8, 0.5, 1.0))
	var style_btn = _make_button(layer, Vector2(450, 245), 46.0, "GAYA", Color(0.9, 0.9, 0.9))
	style_btn.pressed.connect(_player.cycle_style)
	attack_btn.pressed.connect(_player.attack)
	attack_btn.released.connect(_player.attack_released)
	dodge_btn.pressed.connect(_player.dodge)
	jump_btn.pressed.connect(_player.jump)
	launch_btn.pressed.connect(_player.launcher)
	gun_btn.pressed.connect(_player.shoot)
	look.buttons = [attack_btn, dodge_btn, jump_btn, launch_btn, gun_btn, style_btn]

	var hud := Hud.new()
	layer.add_child(hud)
	hud.player = _player
	hud.style = _style

	for i in 3:
		_spawn_enemy()


func _make_button(layer: CanvasLayer, offset: Vector2, radius: float, text: String, color: Color):
	var b := TouchButton.new()
	b.btn_offset = offset
	b.btn_radius = radius
	b.btn_label = text
	b.btn_color = color
	layer.add_child(b)
	return b


func _process(delta: float) -> void:
	_update_camera(delta)

	_spawn_timer += delta
	if _spawn_timer >= SPAWN_EVERY:
		_spawn_timer = 0.0
		if get_tree().get_nodes_in_group("enemies").size() < MAX_ENEMIES:
			_spawn_enemy()


# ---------------------------------------------------------------- kamera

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

	# Getar layar
	_shake = maxf(_shake - delta * 1.5, 0.0)
	if _shake > 0.0:
		_camera.position += Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * _shake * 0.2


# Jeda singkat saat pukulan kuat kena (hit-stop)
func _hit_stop(duration: float) -> void:
	if _stopping:
		return
	_stopping = true
	Engine.time_scale = 0.08
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0
	_stopping = false


# ---------------------------------------------------------------- kejadian

func _on_hit_landed(kind: String, strong: bool) -> void:
	var base := 6.0
	match kind:
		"launcher":
			base = 10.0
		"finisher":
			base = 12.0
		"gun":
			base = 2.5
	if kind != "gun" and _player.is_airborne():
		base += 4.0
	_style.register(kind, base)
	if strong:
		_shake = maxf(_shake, 0.3)
		_hit_stop(0.07)


func _on_got_hit() -> void:
	_style.penalty()
	_shake = 0.5


func _on_perfect_dodge() -> void:
	_style.register("dodge", 14.0)


func _on_enemy_killed(enemy) -> void:
	_kills += 1
	if enemy.kind == "boss":
		_shake = 0.8
	_style.register("kill", 14.0)
	_player.heal(4)


func _on_player_died() -> void:
	# Mati = mulai ulang
	Engine.time_scale = 1.0
	get_tree().reload_current_scene.call_deferred()


# ---------------------------------------------------------------- dunia

func _pick_kind() -> String:
	# Boss muncul tiap 12 kill kalau belum ada
	if _kills >= 12 and floori(_kills / 12.0) > _bosses and get_tree().get_nodes_in_group("boss").is_empty():
		_bosses += 1
		return "boss"
	var r := randf()
	if r < 0.4:
		return "minion"
	if r < 0.6:
		return "runner"
	if r < 0.8:
		return "warrior"
	return "thrower"


func _spawn_enemy() -> void:
	var enemy := Enemy.new()
	enemy.target = _player
	enemy.kind = _pick_kind()
	enemy.killed.connect(_on_enemy_killed)
	var angle := randf() * TAU
	var pos: Vector3 = _player.position + Vector3(cos(angle), 0.0, sin(angle)) * SPAWN_RADIUS
	pos.x = clampf(pos.x, -27.0, 27.0)
	pos.z = clampf(pos.z, -27.0, 27.0)
	pos.y = 0.0
	enemy.position = pos
	add_child(enemy)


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
