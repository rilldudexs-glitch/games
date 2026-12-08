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
const Absurd = preload("res://absurd.gd")
const MODES := ["wave", "race", "wave", "survive", "boss"]
const ARENA := ["pvp", "ffa", "gravity", "dynamite", "koth", "ice", "horse", "box"]
const MODE_NAMES := {"ice": "LANTAI LICIN", "horse": "BALAP KUDA", "box": "KARDUS KABUR", "pvp": "PvP", "ffa": "FREE FOR ALL", "gravity": "GRAVITASI GILA", "dynamite": "PEGANG DINAMIT", "koth": "RAJA BUKIT", "wave": "LAWAN MUSUH", "race": "OBSTACLE RACE!", "survive": "BERTAHAN HIDUP", "boss": "BOSS AYAM RAKSASA"}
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
static var sel_mode := "campaign"
static var sel_bots := 4
var _single := false
var _bots: Array = []
var _extra := ""
var _fuse := 0.0
var _holder: Node3D
var _pass_cd := 0.0
var _dyn: Node3D
var _dyn_label: Label3D
var _marker: Node3D
var _pts := {}
var _grav_t := 0.0
var _grav_phase := -1
var _retarget_t := 0.0
var _ice_disc: MeshInstance3D
var _ice_ring: MeshInstance3D
var _ice_t := 0.0
var _decoys: Array = []
var _horses: Array = []
var _clock := 0.0
var _found := 0
var _box_total := 0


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
	_overlay.menu_pressed.connect(_on_menu)
	if autostart:
		autostart = false
		_overlay.visible = false
		_start_game(sel_mode, sel_bots)
	else:
		_overlay.show_menu(_best, sel_mode, sel_bots)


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
	if _wave <= 0:
		_hud.round_text = ""
	elif _single:
		_hud.round_text = MODE_NAMES[_mode] + _extra
	else:
		_hud.round_text = "RONDE %d/5 · %s" % [(_wave - 1) % 5 + 1, MODE_NAMES[_mode]]
	_hud.score = _score

	if _state != "play":
		return
	if _wave_gap > 0.0:
		_wave_gap -= delta
		if _wave_gap <= 0.0:
			_begin_wave()
		return

	if ARENA.has(_mode):
		_arena_tick(delta)
		return
	var alive := get_tree().get_nodes_in_group("enemies").size()
	_spawn_timer += delta
	if _mode == "race":
		_mode_t -= delta
		_extra = "  %ds" % maxi(ceili(_mode_t), 0)
		if _mode_t <= 0.0:
			if _single:
				_finish(false, "Waktu habis")
			else:
				_player.take_damage(15)
				_end_race()
			return
	if _mode == "survive":
		_mode_t -= delta
		_extra = "  %ds" % maxi(ceili(_mode_t), 0)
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
	if _single:
		_overlay.show_result("KAMU KALAH", MODE_NAMES[_mode] + "    Skor %d" % _score, _best, record, false)
	else:
		_overlay.show_result("KAMU KALAH", "Ronde %d    Skor %d" % [_wave, _score], _best, record, false)


func _on_retry() -> void:
	Engine.time_scale = 1.0
	autostart = true
	get_tree().reload_current_scene.call_deferred()


func _on_menu() -> void:
	Engine.time_scale = 1.0
	autostart = false
	get_tree().reload_current_scene.call_deferred()


func _finish(win: bool, info: String) -> void:
	if _state != "play":
		return
	_state = "over"
	Engine.time_scale = 1.0
	if win:
		_score += 500
	var record := _score > _best
	if record:
		_best = _score
		_save_best(_best)
	var title := "MENANG!" if win else "KAMU KALAH"
	_overlay.show_result(title, info + "    Skor %d" % _score, _best, record, win)


# ---------------------------------------------------------------- alur game

func _start_game(mode: String = "campaign", bots: int = 4) -> void:
	sel_mode = mode
	sel_bots = bots
	_state = "play"
	_wave = 0
	_score = 0
	_kills = 0
	_hp_mult = 1.0
	_to_spawn.clear()
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	Absurd.ice = false
	Absurd.spd = 1.0
	Absurd.grav = 1.0
	_single = mode != "campaign"
	if _single:
		_wave = 1
		_mode = mode
		Enemy.ev = ""
		_wave_gap = 2.0
		_show_banner(MODE_NAMES[mode], 2.4)
	else:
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
		"pvp", "ffa", "gravity", "dynamite", "koth", "ice", "horse", "box":
			_spawn_bots(sel_bots)
			if _mode == "ice":
				_ice_build()
			elif _mode == "horse":
				_horse_build()
			elif _mode == "box":
				_box_build()
			if _mode == "dynamite":
				_dyn_start()
			elif _mode == "koth":
				_hill_build()
			elif _mode == "gravity":
				_grav_t = 0.0
				_grav_phase = -1
		_:
			_to_spawn = _wave_kinds(_wave)
	if _mode != "race":
		_player.position = Vector3(0.0, 0.0, 0.0)
	_extra = ""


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
	if _single:
		_finish(true, MODE_NAMES[_mode])
		return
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



# ---------------------------------------------------------------- mode arena (komputer)

func _spawn_bots(n: int) -> void:
	_bots.clear()
	for i in n:
		var b := Enemy.new()
		b.kind = "bot"
		b.target = _player
		b.hp_mult = 1.0
		b.tint_override = Color.from_hsv(randf(), 0.45, 0.85)
		b.killed.connect(_on_enemy_killed)
		var ang := TAU * float(i) / float(n) + randf() * 0.3
		var r := 11.0 + float(i % 3) * 2.0
		b.position = Vector3(cos(ang) * r, 0.0, sin(ang) * r)
		add_child(b)
		_bots.append(b)


func _alive_bots() -> Array:
	var out: Array = []
	for b in _bots:
		if is_instance_valid(b) and not b._dead:
			out.append(b)
	_bots = out
	return out


func _nearest(from: Node3D, list: Array) -> Node3D:
	var best: Node3D = null
	var bd := 1e9
	for o in list:
		if o == from or not is_instance_valid(o):
			continue
		var d: float = o.global_position.distance_to(from.global_position)
		if d < bd:
			bd = d
			best = o
	return best


func _arena_tick(delta: float) -> void:
	var bots := _alive_bots()
	_retarget_t -= delta
	var retarget := _retarget_t <= 0.0
	if retarget:
		_retarget_t = 0.4
	match _mode:
		"pvp":
			for b in bots:
				b.target = _player
			_extra = "  Sisa %d" % bots.size()
		"ffa", "gravity":
			if retarget:
				var all: Array = bots.duplicate()
				all.append(_player)
				for b in bots:
					b.target = _nearest(b, all)
			_extra = "  Sisa %d" % bots.size()
			if _mode == "gravity":
				_grav_t += delta
				var ph := int(_grav_t / 7.0) % 2
				if ph != _grav_phase:
					_grav_phase = ph
					Absurd.grav = 2.4 if ph == 0 else 0.3
					_show_banner("GRAVITASI KUAT!" if ph == 0 else "GRAVITASI LEMAH!", 1.5)
		"dynamite":
			_dyn_tick(delta, bots)
			return
		"ice":
			_ice_tick(delta, bots, retarget)
			return
		"horse":
			_horse_tick(delta, bots)
			return
		"box":
			_box_tick(delta, bots)
			return
		"koth":
			_hill_tick(delta, bots, retarget)
			return
	if bots.is_empty():
		Absurd.grav = 1.0
		_finish(true, MODE_NAMES[_mode])


func _dyn_start() -> void:
	_dyn = Node3D.new()
	for i in 3:
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.07
		cm.bottom_radius = 0.07
		cm.height = 0.5
		mi.mesh = cm
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color(0.85, 0.1, 0.1)
		mi.material_override = mt
		mi.position = Vector3((i - 1) * 0.15, 0.0, 0.0)
		_dyn.add_child(mi)
	_dyn_label = Label3D.new()
	_dyn_label.font_size = 160
	_dyn_label.pixel_size = 0.01
	_dyn_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_dyn_label.no_depth_test = true
	_dyn_label.modulate = Color(1.0, 0.9, 0.2)
	_dyn_label.outline_size = 24
	_dyn_label.position = Vector3(0, 0.6, 0)
	_dyn.add_child(_dyn_label)
	_fuse = 14.0
	_dyn_give(_nearest(_player, _bots))


func _dyn_give(f: Node3D) -> void:
	_holder = f
	if _dyn.get_parent() != null:
		_dyn.get_parent().remove_child(_dyn)
	f.add_child(_dyn)
	_dyn.position = Vector3(0, 2.7, 0)
	_pass_cd = 1.2
	Fx.spark(self, f.global_position + Vector3(0, 1.5, 0), Color(1.0, 0.3, 0.2), 14, 6.0)


func _dyn_tick(delta: float, bots: Array) -> void:
	var fighters: Array = bots.duplicate()
	fighters.append(_player)
	if _holder == null or not is_instance_valid(_holder) or (_holder != _player and _holder._dead):
		_dyn_give(fighters.pick_random())
	_fuse -= delta
	_pass_cd -= delta
	_dyn_label.text = str(maxi(ceili(_fuse), 0))
	var held: bool = _holder == _player
	_extra = "  Sisa %d  %s" % [bots.size(), "KAMU PEGANG DINAMIT!" if held else ""]
	for b in bots:
		b.no_attack = true
		if b == _holder:
			b.flee_from = null
			b.target = _nearest(b, fighters)
		else:
			b.flee_from = _holder
			b.target = _player
	# oper dinamit lewat sentuhan
	if _pass_cd <= 0.0:
		for f in fighters:
			if f != _holder and f.global_position.distance_to(_holder.global_position) < 1.8:
				_dyn_give(f)
				break
	if _fuse <= 0.0:
		var hpos: Vector3 = _holder.global_position
		Fx.confetti(self, hpos + Vector3(0, 1, 0))
		Fx.ring(self, hpos, Color(1.0, 0.5, 0.1), 6.0)
		_shake = 1.0
		if _holder == _player:
			_fuse = 9999.0
			_player._invuln = 0.0
			_player._dodge_left = 0.0
			_player.take_damage(99999)
			return
		var victim: Node3D = _holder
		_dyn.get_parent().remove_child(_dyn)
		victim.take_damage(99999, hpos, 3.0, true)
		bots = _alive_bots()
		if bots.is_empty():
			_finish(true, MODE_NAMES[_mode])
			return
		fighters = bots.duplicate()
		fighters.append(_player)
		_fuse = maxf(14.0 - float(sel_bots - bots.size()) * 0.8, 6.0)
		_dyn_give(fighters.pick_random())


func _hill_build() -> void:
	_pts.clear()
	_marker = Node3D.new()
	add_child(_marker)
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 3.5
	cm.bottom_radius = 3.5
	cm.height = 0.06
	disc.mesh = cm
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(1.0, 0.85, 0.2, 0.55)
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.emission_enabled = true
	mt.emission = Color(1.0, 0.8, 0.1)
	mt.emission_energy_multiplier = 1.2
	disc.material_override = mt
	disc.position.y = 0.05
	add_child(disc)


func _hill_tick(delta: float, bots: Array, retarget: bool) -> void:
	var members: Array = []
	if _player.global_position.length() < 3.5:
		members.append(_player)
	for b in bots:
		if b.global_position.length() < 3.5:
			members.append(b)
	if members.size() == 1:
		var k: int = 0 if members[0] == _player else members[0].get_instance_id()
		_pts[k] = float(_pts.get(k, 0.0)) + delta
	if retarget:
		for b in bots:
			var inside: bool = b.global_position.length() < 3.5
			var tgt: Node3D = null
			if _player.global_position.length() < 3.5 and (not inside or true):
				tgt = _player
			else:
				var others: Array = []
				for o in bots:
					if o != b and o.global_position.length() < 3.5:
						others.append(o)
				tgt = _nearest(b, others)
			if tgt == null:
				b.target = _marker
				b.no_attack = true
			else:
				b.target = tgt
				b.no_attack = false
	var mine := float(_pts.get(0, 0.0))
	var top := 0.0
	for k in _pts:
		if k != 0:
			top = maxf(top, float(_pts[k]))
	_extra = "  Kamu %d/30   Terbaik komputer %d" % [int(mine), int(top)]
	if mine >= 30.0:
		_finish(true, "Raja bukit!")
	elif top >= 30.0:
		_finish(false, "Komputer jadi raja bukit")


# ---------------------------------------------------------------- lantai licin

func _ice_build() -> void:
	Absurd.ice = true
	_ice_t = 0.0
	_ice_disc = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 13.0
	cm.bottom_radius = 13.0
	cm.height = 0.1
	cm.radial_segments = 48
	_ice_disc.mesh = cm
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(0.6, 0.85, 1.0)
	mt.roughness = 0.05
	mt.metallic = 0.4
	mt.emission_enabled = true
	mt.emission = Color(0.3, 0.55, 0.8)
	mt.emission_energy_multiplier = 0.5
	_ice_disc.material_override = mt
	_ice_disc.position.y = 0.04
	add_child(_ice_disc)
	_ice_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 12.85
	tm.outer_radius = 13.15
	tm.rings = 48
	tm.ring_segments = 6
	_ice_ring.mesh = tm
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(1.0, 0.2, 0.2)
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ice_ring.material_override = rm
	_ice_ring.position.y = 0.1
	_ice_ring.scale.y = 0.3
	add_child(_ice_ring)
	for b in _bots:
		b.position = b.position.normalized() * 8.0


func _ice_tick(delta: float, bots: Array, retarget: bool) -> void:
	_ice_t += delta
	var r := maxf(13.0 - _ice_t * 0.1, 6.5)
	_ice_disc.scale = Vector3(r / 13.0, 1.0, r / 13.0)
	_ice_ring.scale = Vector3(r / 13.0, 0.3, r / 13.0)
	if retarget:
		var all: Array = bots.duplicate()
		all.append(_player)
		for b in bots:
			b.target = _nearest(b, all)
	for b in bots:
		var d := Vector2(b.global_position.x, b.global_position.z).length()
		if d > r + 0.4:
			Fx.confetti(self, b.global_position + Vector3(0, 1, 0))
			b.take_damage(99999, b.global_position, 0.0, false)
	if Vector2(_player.global_position.x, _player.global_position.z).length() > r + 0.4 and _player.hp > 0:
		_player._invuln = 0.0
		_player._dodge_left = 0.0
		_player.take_damage(99999)
	_extra = "  Sisa %d" % bots.size()
	if bots.is_empty():
		Absurd.ice = false
		_finish(true, MODE_NAMES[_mode])


# ---------------------------------------------------------------- balap kuda

func _horse_build() -> void:
	Absurd.spd = 1.6
	_horses.clear()
	var c := Course.new()
	c.plain = true
	c.player = null
	add_child(c)
	_course = c
	_player.position = Vector3(0.0, 0.0, 22.0)
	_yaw = 0.0
	var n := _bots.size()
	for i in n:
		var b: Node3D = _bots[i]
		b.position = Vector3(-6.0 + 12.0 * float(i + 1) / float(n + 1), 0.0, 22.0)
		b._speed = randf_range(7.6, 10.0)
		b.no_attack = true
		var mk := Node3D.new()
		mk.position = Vector3(b.position.x, 0.0, -34.0)
		add_child(mk)
		b.target = mk
		_mount(b)
	_mount(_player)


func _mount(f: Node3D) -> void:
	var h := Absurd.make_horse()
	f.add_child(h)
	f._model.position.y = 0.75
	_horses.append([f, h])


func _horse_tick(delta: float, bots: Array) -> void:
	_clock += delta
	var rank := 1
	var lead := 1e9
	for pair in _horses:
		var f: Node3D = pair[0]
		var h: Node3D = pair[1]
		if not is_instance_valid(f):
			continue
		h.rotation.y = f._model.rotation.y
		Absurd.animate_horse(h, _clock, true)
		if f == _player:
			continue
		lead = minf(lead, f.global_position.z)
		if f.global_position.z < _player.global_position.z:
			rank += 1
		if f.global_position.z < -24.0:
			_finish(false, "Komputer sampai duluan")
			return
	_extra = "  Posisi %d/%d" % [rank, _horses.size()]
	if _player.global_position.z < -24.0:
		_finish(true, "Juara %d" % rank)


# ---------------------------------------------------------------- kardus kabur

func _box_build() -> void:
	_decoys.clear()
	_found = 0
	_box_total = _bots.size()
	_mode_t = 90.0
	for b in _bots:
		b.hp_mult = 0.5
		b.target = _player
		b.disguise_as_box(false, true)
		b.position = _box_spot()
	for i in 25:
		var d := Enemy.new()
		d.kind = "bot"
		d.target = _player
		add_child(d)
		d.disguise_as_box(true, i % 3 == 0)
		d.decoy_hit.connect(_on_decoy_hit)
		d.position = _box_spot()
		_decoys.append(d)


func _box_spot() -> Vector3:
	for i in 20:
		var p := Vector3(randf_range(-22.0, 22.0), 0.0, randf_range(-22.0, 22.0))
		if p.length() > 6.0:
			return p
	return Vector3(15.0, 0.0, 15.0)


func _on_decoy_hit() -> void:
	_player.take_damage(6)


func _box_tick(delta: float, bots: Array) -> void:
	_mode_t -= delta
	_found = _box_total - bots.size()
	_extra = "  Ketemu %d/%d  %ds" % [_found, _box_total, maxi(ceili(_mode_t), 0)]
	if bots.is_empty():
		for d in _decoys:
			if is_instance_valid(d):
				d.queue_free()
		_finish(true, "Semua kardus ketemu")
	elif _mode_t <= 0.0:
		_finish(false, "Waktu habis")
