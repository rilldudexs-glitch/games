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
	# Langit malam gelap + kabut
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.04, 0.05, 0.09)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.36, 0.52)
	env.ambient_light_energy = 0.95
	env.fog_enabled = true
	env.fog_light_color = Color(0.06, 0.07, 0.12)
	env.fog_density = 0.028
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	# Cahaya bulan
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-50, -35, 0)
	moon.light_color = Color(0.55, 0.65, 1.0)
	moon.light_energy = 1.0
	add_child(moon)

	# Lantai batu gelap
	var noise := FastNoiseLite.new()
	noise.frequency = 0.04
	var tex := NoiseTexture2D.new()
	tex.noise = noise
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(120, 120)
	ground.mesh = plane
	var ground_mat := StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.2, 0.2, 0.24)
	ground_mat.albedo_texture = tex
	ground_mat.uv1_scale = Vector3(14, 14, 1)
	ground.material_override = ground_mat
	add_child(ground)

	# Cincin arena berpendar redup
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 9.8
	tm.outer_radius = 10.0
	tm.rings = 48
	tm.ring_segments = 6
	ring.mesh = tm
	ring.scale = Vector3(1, 0.03, 1)
	ring.position.y = 0.02
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(0.5, 0.12, 0.08)
	ring_mat.emission_enabled = true
	ring_mat.emission = Color(0.9, 0.2, 0.1)
	ring_mat.emission_energy_multiplier = 0.8
	ring.material_override = ring_mat
	add_child(ring)

	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.3, 0.3, 0.34)
	stone.roughness = 1.0
	var dark_stone := StandardMaterial3D.new()
	dark_stone.albedo_color = Color(0.18, 0.18, 0.21)
	dark_stone.roughness = 1.0

	# Pilar reruntuhan melingkar, tingginya acak (ada yang patah)
	for i in 14:
		var ang := TAU * float(i) / 14.0
		var pos := Vector3(cos(ang), 0.0, sin(ang)) * 22.0
		var h := rng.randf_range(2.5, 7.0)
		_add_pillar(pos, h, stone, rng)

	# Dinding reruntuhan di tepi arena
	for i in 44:
		var side := i % 4
		var t := rng.randf_range(-29.0, 29.0)
		var p := Vector3.ZERO
		match side:
			0: p = Vector3(t, 0, -29.5)
			1: p = Vector3(t, 0, 29.5)
			2: p = Vector3(-29.5, 0, t)
			_: p = Vector3(29.5, 0, t)
		var w := rng.randf_range(2.0, 5.0)
		var h2 := rng.randf_range(1.0, 4.5)
		var box := BoxMesh.new()
		box.size = Vector3(w, h2, rng.randf_range(1.0, 1.8))
		var mi := MeshInstance3D.new()
		mi.mesh = box
		mi.material_override = dark_stone
		mi.position = p + Vector3(0, h2 * 0.5, 0)
		mi.rotation.y = rng.randf_range(-0.3, 0.3) + (0.0 if side < 2 else PI * 0.5)
		add_child(mi)

	# Puing berserakan di lantai
	for i in 26:
		var x := rng.randf_range(-26.0, 26.0)
		var z := rng.randf_range(-26.0, 26.0)
		if Vector2(x, z).length() < 8.0:
			continue
		var rs := rng.randf_range(0.3, 1.0)
		var rb := BoxMesh.new()
		rb.size = Vector3(rs, rs * 0.7, rs * rng.randf_range(0.7, 1.4))
		var rmi := MeshInstance3D.new()
		rmi.mesh = rb
		rmi.material_override = dark_stone
		rmi.position = Vector3(x, rs * 0.3, z)
		rmi.rotation = Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0, TAU), rng.randf_range(-0.3, 0.3))
		add_child(rmi)

	# Obor berapi di 4 sudut
	for c in [Vector3(-14, 0, -14), Vector3(14, 0, -14), Vector3(-14, 0, 14), Vector3(14, 0, 14)]:
		_add_brazier(c, stone)


func _add_pillar(pos: Vector3, h: float, mat: Material, rng: RandomNumberGenerator) -> void:
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.75
	cyl.bottom_radius = 0.9
	cyl.height = h
	cyl.radial_segments = 8
	var mi := MeshInstance3D.new()
	mi.mesh = cyl
	mi.material_override = mat
	mi.position = pos + Vector3(0, h * 0.5, 0)
	add_child(mi)
	var base := BoxMesh.new()
	base.size = Vector3(2.0, 0.5, 2.0)
	var bi := MeshInstance3D.new()
	bi.mesh = base
	bi.material_override = mat
	bi.position = pos + Vector3(0, 0.25, 0)
	add_child(bi)
	# Pecahan jatuh di dekatnya
	var chunk := BoxMesh.new()
	chunk.size = Vector3(1.1, 0.6, 0.9)
	var ci := MeshInstance3D.new()
	ci.mesh = chunk
	ci.material_override = mat
	ci.position = pos + Vector3(rng.randf_range(-2.0, 2.0), 0.3, rng.randf_range(-2.0, 2.0))
	ci.rotation.y = rng.randf_range(0, TAU)
	add_child(ci)


func _add_brazier(pos: Vector3, mat: Material) -> void:
	var stand := CylinderMesh.new()
	stand.top_radius = 0.5
	stand.bottom_radius = 0.3
	stand.height = 1.3
	stand.radial_segments = 8
	var si := MeshInstance3D.new()
	si.mesh = stand
	si.material_override = mat
	si.position = pos + Vector3(0, 0.65, 0)
	add_child(si)

	var fire_mat := StandardMaterial3D.new()
	fire_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fire_mat.albedo_color = Color(1.0, 0.5, 0.12)
	fire_mat.emission_enabled = true
	fire_mat.emission = Color(1.0, 0.45, 0.1)
	var fire_mesh := SphereMesh.new()
	fire_mesh.radius = 0.38
	fire_mesh.height = 0.9
	fire_mesh.radial_segments = 8
	fire_mesh.rings = 4
	var fi := MeshInstance3D.new()
	fi.mesh = fire_mesh
	fi.material_override = fire_mat
	fi.position = pos + Vector3(0, 1.6, 0)
	add_child(fi)

	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.2)
	light.light_energy = 2.2
	light.omni_range = 11.0
	light.position = pos + Vector3(0, 2.0, 0)
	add_child(light)
	var tw := create_tween().set_loops()
	tw.tween_property(light, "light_energy", 1.5, randf_range(0.15, 0.3))
	tw.tween_property(light, "light_energy", 2.5, randf_range(0.15, 0.3))

	# Percikan api naik
	var sparks := CPUParticles3D.new()
	sparks.amount = 14
	sparks.lifetime = 2.2
	sparks.direction = Vector3.UP
	sparks.spread = 20.0
	sparks.gravity = Vector3(0, 0.6, 0)
	sparks.initial_velocity_min = 0.8
	sparks.initial_velocity_max = 1.8
	sparks.scale_amount_min = 0.5
	sparks.scale_amount_max = 1.0
	var pm := SphereMesh.new()
	pm.radius = 0.04
	pm.height = 0.08
	pm.radial_segments = 4
	pm.rings = 2
	pm.material = fire_mat
	sparks.mesh = pm
	sparks.position = pos + Vector3(0, 1.9, 0)
	add_child(sparks)

