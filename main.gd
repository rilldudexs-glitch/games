extends Node3D

const Player = preload("res://player.gd")
const Enemy = preload("res://enemy.gd")
const Joystick = preload("res://joystick.gd")
const TouchButton = preload("res://touch_button.gd")
const Hud = preload("res://hud.gd")
const LookPad = preload("res://look_pad.gd")
const StyleMeter = preload("res://style_meter.gd")
const Overlay = preload("res://overlay.gd")
const Fx = preload("res://fx.gd")
const Course = preload("res://course.gd")
const MODES := ["wave", "race", "wave", "survive", "boss"]
const MODE_NAMES := {"wave": "LAWAN MUSUH", "race": "OBSTACLE RACE!", "survive": "BERTAHAN HIDUP", "boss": "BOSS AYAM RAKSASA"}
const SAVE_PATH := "user://save.cfg"

const MAX_ENEMIES := 7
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
var _state := "menu"
var _wave := 0
var _mode := "wave"
var _course: Node3D
var _mode_t := 0.0
var _score := 0
var _best := 0
var _to_spawn: Array = []
var _wave_gap := 0.0
var _hp_mult := 1.0
var _hud
var _overlay
var _banner_t := 0.0

static var autostart := false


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
	_hud = hud

	_best = _load_best()
	var top := CanvasLayer.new()
	top.layer = 20
	add_child(top)
	_overlay = Overlay.new()
	top.add_child(_overlay)
	_overlay.start_pressed.connect(_start_game)
	_overlay.retry_pressed.connect(_on_retry)
	if autostart:
		autostart = false
		_overlay.visible = false
		_start_game()
	else:
		_overlay.show_menu(_best)


func _make_button(layer: CanvasLayer, offset: Vector2, radius: float, text: String, color: Color):
	var b := TouchButton.new()
	b.btn_offset = offset
	b.btn_radius = radius
	b.btn_label = text
	b.btn_color = color
	layer.add_child(b)
	return b


func _process(delta: float) -> void:
	if _state == "menu":
		_yaw += delta * 0.15
	_update_camera(delta)

	# Teks banner memudar
	if _banner_t > 0.0:
		_banner_t -= delta
		_hud.banner_alpha = clampf(_banner_t / 0.8, 0.0, 1.0)
	_hud.wave = _wave
	_hud.round_text = "RONDE %d/5 · %s" % [(_wave - 1) % 5 + 1, MODE_NAMES[_mode]] if _wave > 0 else ""
	_hud.score = _score

	if _state != "play":
		return
	if _wave_gap > 0.0:
		_wave_gap -= delta
		if _wave_gap <= 0.0:
			_begin_wave()
		return

	var alive := get_tree().get_nodes_in_group("enemies").size()
	_spawn_timer += delta
	if _mode == "race":
		_mode_t -= delta
		if _mode_t <= 0.0:
			_player.take_damage(15)
			_end_race()
			return
	if _mode == "survive":
		_mode_t -= delta
		if _to_spawn.is_empty() and _spawn_timer > 2.5:
			_to_spawn = _wave_kinds(_wave).slice(0, 4)
		if _mode_t <= 0.0:
			for e in get_tree().get_nodes_in_group("enemies"):
				if is_instance_valid(e):
					Fx.confetti(self, e.global_position + Vector3(0, 1, 0))
					e.queue_free()
			_to_spawn.clear()
			_wave_clear()
			return
	if not _to_spawn.is_empty():
		if _spawn_timer >= 0.9 and alive < MAX_ENEMIES:
			_spawn_timer = 0.0
			_spawn_enemy(String(_to_spawn.pop_front()))
	elif alive == 0 and _mode != "race" and _mode != "survive":
		_wave_clear()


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
	_hud.flash = 1.0
	_style.penalty()
	_shake = 0.5


func _on_perfect_dodge() -> void:
	_style.register("dodge", 14.0)


func _on_enemy_killed(enemy) -> void:
	_kills += 1
	if _kills % 8 == 0:
		_boom()
	if enemy.kind == "boss":
		_shake = 0.8
	_style.register("kill", 14.0)
	_player.heal(4)
	var mult := maxi(_style.rank_index(), 0) + 1
	_score += (500 if enemy.kind == "boss" else 100) * mult


# Ledakan besar tiap 8 kill: semua musuh di sekitar terlempar
func _boom() -> void:
	_shake = 0.9
	Fx.ring(self, _player.global_position, Color(1.0, 0.8, 0.2), 9.0)
	Fx.confetti(self, _player.global_position + Vector3(0, 1.2, 0))
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e.global_position.distance_to(_player.global_position) < 9.0:
			e.take_damage(10, _player.global_position, 3.0, true)
	_show_banner("LEDAKAN!!!", 1.2)


func _on_player_died() -> void:
	if _state != "play":
		return
	_state = "over"
	Engine.time_scale = 1.0
	var record := _score > _best
	if record:
		_best = _score
		_save_best(_best)
	_overlay.show_gameover(_score, _best, _wave, record)


func _on_retry() -> void:
	Engine.time_scale = 1.0
	autostart = true
	get_tree().reload_current_scene.call_deferred()


# ---------------------------------------------------------------- alur game

func _start_game() -> void:
	_state = "play"
	_wave = 0
	_score = 0
	_kills = 0
	_hp_mult = 1.0
	_to_spawn.clear()
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	_next_wave()


func _next_wave() -> void:
	_wave += 1
	_wave_gap = 2.5
	_hp_mult = 1.0 + 0.12 * float(_wave - 1)
	Enemy.ev = ""
	_mode = MODES[(_wave - 1) % MODES.size()]
	var title := "RONDE %d/5\n%s" % [(_wave - 1) % 5 + 1, MODE_NAMES[_mode]]
	if _mode == "wave" and _wave >= 2 and randf() < 0.6:
		var evs := {
			"gravity": "GRAVITASI RENDAH", "giant": "MUSUH RAKSASA", "mini": "MUSUH MINI",
			"hats": "BANJIR TOPI", "rain": "HUJAN AYAM",
		}
		var key: String = evs.keys().pick_random()
		Enemy.ev = key
		title += " - " + String(evs[key])
	_show_banner(title, 3.0)


func _begin_wave() -> void:
	_spawn_timer = 0.0
	_to_spawn.clear()
	match _mode:
		"race":
			_course = Course.new()
			_course.player = _player
			_course.finished.connect(_end_race)
			add_child(_course)
			_player.position = Vector3(0.0, 0.0, 22.0)
			_yaw = 0.0
			_mode_t = 75.0
			_to_spawn = ["chicken", "chicken", "chicken"]
		"survive":
			_mode_t = 35.0
			_to_spawn = _wave_kinds(_wave).slice(0, 5)
		"boss":
			_to_spawn = ["boss", "chicken", "chicken", "minion", "minion"]
		_:
			_to_spawn = _wave_kinds(_wave)
	if _mode != "race":
		_player.position = Vector3(0.0, 0.0, 0.0)


func _end_race() -> void:
	if _mode != "race" or _wave_gap > 0.0:
		return
	if _course != null:
		_course.queue_free()
		_course = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e):
			e.queue_free()
	_to_spawn.clear()
	_wave_clear()


func _wave_clear() -> void:
	_score += 300 * _wave
	_player.heal(25)
	Fx.ring(self, _player.global_position, Color(0.4, 0.8, 1.0), 6.0)
	_style.register("kill", 20.0)
	_next_wave()


func _show_banner(text: String, secs: float) -> void:
	_hud.banner = text
	_banner_t = secs
	_hud.banner_alpha = 1.0


# Susunan musuh tiap gelombang; boss tiap kelipatan 4
func _wave_kinds(w: int) -> Array:
	var n := mini(4 + w * 2, 18)
	var list: Array = []
	for i in n:
		var r := randf()
		var kind := "minion"
		if w >= 2 and r > 0.88:
			kind = "box"
		elif w >= 1 and r > 0.78:
			kind = "chicken"
		elif w >= 3 and r > 0.7:
			kind = "warrior"
		elif w >= 2 and r > 0.65:
			kind = "thrower"
		elif w >= 2 and r > 0.45:
			kind = "runner"
		list.append(kind)
	if Enemy.ev == "rain":
		for i in 8:
			list.append("chicken")
	return list


func _load_best() -> int:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		return int(cfg.get_value("score", "best", 0))
	return 0


func _save_best(v: int) -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	cfg.set_value("score", "best", v)
	cfg.save(SAVE_PATH)


# ---------------------------------------------------------------- dunia

func _spawn_enemy(kind: String) -> void:
	var enemy := Enemy.new()
	enemy.target = _player
	enemy.kind = kind
	enemy.hp_mult = _hp_mult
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

