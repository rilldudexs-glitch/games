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
const Maps = preload("res://maps.gd")
const Sfx = preload("res://sfx.gd")
const Music = preload("res://music.gd")
const Absurd = preload("res://absurd.gd")
const Util = preload("res://util.gd")
const Store = preload("res://store.gd")
const Mods = preload("res://mods.gd")
const Net = preload("res://net.gd")
const Lobby = preload("res://lobby.gd")
const MODES := ["wave", "race", "wave", "survive", "boss"]
const ARENA := ["pvp", "ffa", "gravity", "dynamite", "koth", "ice", "horse", "box", "chickens", "balloon", "bomb", "football", "bowling"]
const POWER_MODES := ["pvp", "ffa", "gravity", "ice", "koth"]
static var TIPS := {
	"pvp": "Habisi semua komputer. Terakhir berdiri menang!",
	"ffa": "Semua lawan semua. Sisakan kamu sendiri!",
	"gravity": "Gravitasi bergantian kuat dan lemah. Habisi semua lawan!",
	"dynamite": "Sentuh orang lain untuk oper dinamit. Yang pegang pas meledak kalah!",
	"koth": "Jaga lingkaran kuning sampai 30 poin. Dorong yang lain keluar!",
	"ice": "Lantai licin dan mengecil. Dorong lawan sampai jatuh!",
	"horse": "Naik kuda, sampai garis finis duluan!",
	"box": "Cari kardus yang asli. Kardus palsu kena denda!",
	"chickens": "Pukul 25 ayam sebelum waktu habis!",
	"bowling": "Hajar pin manusia! Lempar satu ke yang lain biar strike. 10 pin, 60 detik!",
	"balloon": "Pecahkan 30 balon sebelum waktu habis!",
	"bomb": "Hindari lingkaran merah. Bom akan jatuh!",
	"football": "Dorong bola raksasa ke gawang lawan. Dulu-duluan 3 gol!",
	"race": "Sampai garis finis. Awas palu, ubin jatuh, dan air!",
	"survive": "Bertahan dari serbuan musuh sampai waktu habis.",
	"boss": "Kalahkan ayam raksasa dan pasukannya!",
	"wave": "Habisi semua musuh di tiap gelombang.",
}
static var MODE_NAMES := {"bowling": "BOWLING MANUSIA", "chickens": "TANGKAP AYAM", "balloon": "PECAH BALON", "bomb": "HUJAN BOM", "football": "SEPAK BOLA", "ice": "LANTAI LICIN", "horse": "BALAP KUDA", "box": "KARDUS KABUR", "pvp": "PvP", "ffa": "FREE FOR ALL", "gravity": "GRAVITASI GILA", "dynamite": "PEGANG DINAMIT", "koth": "RAJA BUKIT", "koth_hill": "RAJA BUKIT", "koth_cars": "RAJA BUKIT", "wave": "LAWAN MUSUH", "race": "OBSTACLE RACE!", "survive": "BERTAHAN HIDUP", "boss": "BOSS AYAM RAKSASA"}
const SAVE_PATH := "user://save.cfg"

const MAX_ENEMIES := 7
const SPAWN_RADIUS := 12.0
const CAM_DIST := 4.8
const CAM_HEIGHT := 1.6
const LOOK_SENS := 0.005
const PITCH_MIN := 0.12
const PITCH_MAX := 1.2

var _player
var _touch_layer
var _player2   # multiplayer (host): pemain kedua yang dikendalikan lewat jaringan
var _net
var _lobby
var net_role := ""
var _net_cw := -1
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
var _mr = null
var _score := 0
var _best := 0
var _to_spawn: Array = []
var _wave_gap := 0.0
var _hp_mult := 1.0
var _hud
var _overlay
var _banner_t := 0.0

static var autostart := false
static var sel_mode := "pvp"
static var sel_bots := 4
static var sel_rounds := 1
static var round_no := 1
static var round_wins := 0
static var round_score := 0
var _single := false
var _grab_btn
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
var _mode_cnt := 0
var _bombs: Array = []
var _bomb_t := 0.0
var _ball: Node3D
var _fb_v := Vector3.ZERO
var _fb_cd := 0.0
var _fb_you := 0
var _fb_cpu := 0
var _pu: Array = []
var _pu_t := 4.0
var _ev_t := 14.0
var _wind := Vector3.ZERO
var _fx_t := {}
var _taunt_cd := 0.0
var _hl_combo := 0
var _world: Node3D
var _map_id := ""
var _balls: Array = []
var _ball_t := 0.0
var _ice_disc: MeshInstance3D
var _ice_ring: MeshInstance3D
var _ice_t := 0.0
var _decoys: Array = []
var _horses: Array = []
var _clock := 0.0
var _found := 0
var _box_total := 0


func _ready() -> void:
	Mods.init()
	for mid in Mods.ORDER:
		MODE_NAMES[mid] = Mods.DEFS[mid]["n"]
		TIPS[mid] = Mods.DEFS[mid]["d"]
	Engine.time_scale = 1.0
	Store.load_all()
	Store.apply_settings(get_viewport())
	_set_map("plaza")
	Music.play.call_deferred(self, "menu")

	_player = Player.new()
	_player.died.connect(_on_player_died)
	_player.hit_landed.connect(_on_hit_landed)
	_player.got_hit.connect(_on_got_hit)
	_player.perfect_dodge.connect(_on_perfect_dodge)
	_player.style_changed.connect(_on_style_changed)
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
	_touch_layer = layer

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
	style_btn.pressed.connect(func(): _act("style"))
	attack_btn.pressed.connect(func(): _act("attack"))
	attack_btn.released.connect(func(): _act("attack_up"))
	dodge_btn.pressed.connect(func(): _act("dodge"))
	jump_btn.pressed.connect(func(): _act("jump"))
	launch_btn.pressed.connect(func(): _act("launch"))
	gun_btn.pressed.connect(func(): _act("shoot"))
	var taunt_btn = _make_button(layer, Vector2(610, 110), 44.0, "EJEK", Color(1.0, 0.5, 0.8))
	taunt_btn.pressed.connect(_taunt)
	_grab_btn = _make_button(layer, Vector2(610, 235), 44.0, "GRAB", Color(1.0, 0.6, 0.2))
	_grab_btn.pressed.connect(func(): _act("grab"))
	_grab_btn.visible = false
	look.buttons = [attack_btn, dodge_btn, jump_btn, launch_btn, gun_btn, style_btn, taunt_btn, _grab_btn]

	var hud := Hud.new()
	layer.add_child(hud)
	hud.player = _player
	hud.style = _style
	_hud = hud

	_build_pause()
	_best = _load_best()
	var top := CanvasLayer.new()
	top.layer = 20
	add_child(top)
	_overlay = Overlay.new()
	top.add_child(_overlay)
	_overlay.start_pressed.connect(_on_start)
	_overlay.retry_pressed.connect(_on_retry)
	_overlay.menu_pressed.connect(_on_menu)
	_overlay.costume_done.connect(_on_menu)
	_overlay.net_pressed.connect(_open_lobby)
	_net = Net.new()
	_net.name = "Net"
	_net.main = self
	add_child(_net)
	_net.connected.connect(_on_net_connected)
	_net.lost.connect(_on_net_lost)
	_net.start_requested.connect(_on_net_start)
	_lobby = Lobby.new()
	_lobby.visible = false
	top.add_child(_lobby)
	_lobby.host_pressed.connect(_lobby_host)
	_lobby.join_pressed.connect(_lobby_join)
	_lobby.mode_pressed.connect(_lobby_mode)
	_lobby.cancel_pressed.connect(_lobby_cancel)
	if autostart:
		autostart = false
		_overlay.visible = false
		_start_game(sel_mode, sel_bots)
	else:
		_overlay.show_menu(_best, sel_mode, sel_bots, sel_rounds)


var _cd_label: Label
var _counting := false
var _pause_btn: Button
var _pause_box: Control


func _build_pause() -> void:
	var pl := CanvasLayer.new()
	pl.layer = 15
	pl.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(pl)
	_pause_btn = Button.new()
	_pause_btn.text = "II"
	_pause_btn.focus_mode = Control.FOCUS_NONE
	_pause_btn.add_theme_font_size_override("font_size", 30)
	_pause_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_pause_btn.offset_left = -92.0
	_pause_btn.offset_right = -20.0
	_pause_btn.offset_top = 12.0
	_pause_btn.offset_bottom = 68.0
	_pause_btn.visible = false
	_pause_btn.pressed.connect(_set_pause.bind(true))
	pl.add_child(_pause_btn)

	_cd_label = Label.new()
	_cd_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cd_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cd_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cd_label.add_theme_font_size_override("font_size", 190)
	_cd_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_cd_label.add_theme_constant_override("outline_size", 18)
	_cd_label.pivot_offset = Vector2(640, 360)
	_cd_label.visible = false
	pl.add_child(_cd_label)

	_pause_box = Control.new()
	_pause_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_box.visible = false
	pl.add_child(_pause_box)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_box.add_child(dim)
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_CENTER)
	vb.offset_left = -170.0
	vb.offset_right = 170.0
	vb.offset_top = -130.0
	vb.offset_bottom = 130.0
	vb.add_theme_constant_override("separation", 18)
	_pause_box.add_child(vb)
	var t := Label.new()
	t.text = "JEDA"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 48)
	vb.add_child(t)
	var names := ["LANJUT", "ULANG", "KELUAR KE MENU"]
	for i in 3:
		var b := Button.new()
		b.text = names[i]
		b.custom_minimum_size = Vector2(340, 64)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 28)
		vb.add_child(b)
		if i == 0:
			b.pressed.connect(_set_pause.bind(false))
		elif i == 1:
			b.pressed.connect(_pause_then.bind(_on_retry))
		else:
			b.pressed.connect(_pause_then.bind(_on_menu))


# ---------------------------------------------------------------- multiplayer

# Tombol layar: pemain lokal langsung, tamu kirim ke host
func _act(a: String) -> void:
	if net_role == "client":
		_net.send_act(a)
		return
	_do_act(_player, a)


func _remote_act(a: String) -> void:
	if _player2 != null and is_instance_valid(_player2) and _state == "play":
		_do_act(_player2, a)


func _do_act(p, a: String) -> void:
	match a:
		"style":
			p.cycle_style()
		"attack":
			p.attack()
		"attack_up":
			p.attack_released()
		"dodge":
			p.dodge()
		"jump":
			p.jump()
		"launch":
			p.launcher()
		"shoot":
			p.shoot()
		"grab":
			p.grab()


func _humans() -> Array:
	var out: Array = []
	for p in [_player, _player2]:
		if p != null and is_instance_valid(p) and not p._dead:
			out.append(p)
	return out


func _nearest_human(b) -> Node3D:
	var hs := _humans()
	if hs.is_empty():
		return _player
	return _nearest(b, hs)


func _spawn_player2(vs: bool) -> void:
	if _player2 != null and is_instance_valid(_player2):
		_player2.queue_free()
	_player2 = Player.new()
	_player2.jacket_override = Color(0.2, 0.4, 0.95)
	_player2.joystick = _net.stick
	_player2.died.connect(func(): _net_down(false))
	add_child(_player2)
	if vs:
		_player.add_to_group("rivals")
		_player2.add_to_group("rivals")


# Salah satu pemain kalah (host_down = pemain host)
func _net_down(host_down: bool) -> void:
	if _state != "play" or net_role != "host":
		return
	if _mode == "ffa":
		_net_end(not host_down, host_down)
	elif _player._dead and (_player2 == null or _player2._dead):
		_net_end(false, false)


func _net_end(host_win: bool, client_win: bool) -> void:
	_net_cw = 1 if client_win else 0
	_round_end(host_win, MODE_NAMES[_mode])


func _net_result(win: bool, title: String, text: String) -> void:
	if _state == "over":
		return
	_state = "over"
	Sfx.play(self, "win" if win else "lose", -2.0)
	_overlay.show_result(title, text, 0, false, win)


func _open_lobby() -> void:
	_lobby.reset()
	_lobby.visible = true


func _lobby_host() -> void:
	var err: String = _net.host()
	if err != "":
		_lobby.set_status(err)
		return
	net_role = "host"
	var ips: Array = _net.local_ips()
	_lobby.set_status("Menunggu tamu...\nIP kamu: " + (", ".join(ips) if not ips.is_empty() else "(cek WiFi)"))


func _lobby_join(ip: String) -> void:
	var err: String = _net.join(ip)
	if err != "":
		_lobby.set_status(err)
		return
	net_role = "client"
	_lobby.set_status("Menyambung ke %s..." % ip)


func _lobby_mode(mode: String) -> void:
	sel_rounds = 1
	round_no = 1
	_lobby.visible = false
	_overlay.visible = false
	var bots := 5 if mode == "pvp" else 2
	_net.host_start(mode, bots)
	_start_game(mode, bots)


func _lobby_cancel() -> void:
	_net.close()
	net_role = ""
	_player.puppet = false
	_lobby.visible = false


func _on_net_connected() -> void:
	if net_role == "host":
		_lobby.set_connected(true)
		_lobby.set_status("Tamu sudah masuk! Pilih mode:")
	else:
		_player.puppet = true
		_lobby.set_connected(false)
		_lobby.set_status("Tersambung! Menunggu host memilih mode...")


func _on_net_start(mode: String, bots: int) -> void:
	sel_rounds = 1
	round_no = 1
	_lobby.visible = false
	_overlay.visible = false
	_start_game(mode, bots)


func _on_net_lost() -> void:
	if _state == "play":
		_show_banner("Sambungan putus", 2.0)
		await get_tree().create_timer(2.0, true, false, true).timeout
		_on_menu()
	else:
		_lobby.reset()
		_lobby.set_status("Sambungan putus")
		_player.puppet = false
		net_role = ""


# Cutscene pembuka: kamera dari bawah menatap karakter, lalu berputar ke posisi bermain.
# Ketuk layar untuk melewati.
func _intro() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 18
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var skip := [false]
	var vp := get_viewport().get_visible_rect().size
	for top in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.size = Vector2(vp.x, 80.0)
		bar.position = Vector2(0.0, 0.0 if top else vp.y - 80.0)
		layer.add_child(bar)
	var title := Label.new()
	title.text = String(MODE_NAMES.get(_mode, "SLASHING WORLD"))
	title.size = Vector2(vp.x, 120.0)
	title.position = Vector2(0.0, 100.0)
	title.pivot_offset = Vector2(vp.x * 0.5, 60.0)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 78)
	title.add_theme_color_override("font_color", Color(1.0, 0.9, 0.35))
	title.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.0))
	title.add_theme_constant_override("outline_size", 14)
	title.modulate.a = 0.0
	layer.add_child(title)
	var tap := Control.new()
	tap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tap.gui_input.connect(func(ev: InputEvent): if ev is InputEventScreenTouch or ev is InputEventMouseButton: skip[0] = true)
	layer.add_child(tap)

	var p = _player
	_touch_layer.visible = false
	_hud.visible = false
	p._anim.process_mode = Node.PROCESS_MODE_ALWAYS
	p._sword.visible = false
	Util.play(p._anim, "Idle")
	var face: Vector3 = p.facing
	face.y = 0.0
	face = face.normalized() if face.length() > 0.01 else Vector3(0, 0, 1)
	var side := face.cross(Vector3.UP)
	var base_fov := _camera.fov
	const A := 2.2
	const B := 1.1
	var tw := title.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(title, "modulate:a", 1.0, 0.5).set_delay(0.5)
	tw.tween_interval(1.0)
	tw.tween_property(title, "modulate:a", 0.0, 0.4)
	Sfx.play(self, "boing", -8.0, 0.6)
	var start := Time.get_ticks_msec()
	var end_pos := Vector3.ZERO
	var end_look := Vector3.ZERO
	while is_inside_tree() and not skip[0]:
		await get_tree().process_frame
		var t := float(Time.get_ticks_msec() - start) / 1000.0
		if t >= A + B:
			break
		var pos: Vector3
		var look: Vector3
		if t < A:
			var k := t / A
			pos = p.position + face * lerpf(3.6, 2.6, k) + side * lerpf(1.2, 0.3, k) + Vector3(0.0, lerpf(0.08, 0.7, k), 0.0)
			look = p.position + Vector3(0.0, lerpf(1.5, 1.75, k), 0.0)
			_camera.fov = lerpf(66.0, 52.0, k)
			end_pos = pos
			end_look = look
		else:
			var k := smoothstep(0.0, 1.0, (t - A) / B)
			var focus: Vector3 = p.position + Vector3(0.0, CAM_HEIGHT, 0.0)
			var off := Vector3(sin(_yaw) * cos(_pitch), sin(_pitch), cos(_yaw) * cos(_pitch)) * CAM_DIST
			pos = end_pos.lerp(focus + off, k)
			look = end_look.lerp(focus, k)
			_camera.fov = lerpf(52.0, base_fov, k)
		_camera.position = pos
		_camera.look_at(look, Vector3.UP)
	_camera.fov = base_fov
	_focus = p.position + Vector3(0.0, CAM_HEIGHT, 0.0)
	p._anim.process_mode = Node.PROCESS_MODE_INHERIT
	_touch_layer.visible = true
	_hud.visible = true
	layer.queue_free()


# Cutscene boss muncul: kamera rendah menatap ke atas, nama boss, lalu kembali bermain
func _boss_cine(boss) -> void:
	if _state != "play" or not is_instance_valid(boss) or net_role != "":
		return
	_counting = true
	_pause_btn.visible = false
	get_tree().paused = true
	var layer := CanvasLayer.new()
	layer.layer = 18
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var skip := [false]
	var vp := get_viewport().get_visible_rect().size
	for top in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.size = Vector2(vp.x, 80.0)
		bar.position = Vector2(0.0, 0.0 if top else vp.y - 80.0)
		layer.add_child(bar)
	var title := Label.new()
	title.text = String(MODE_NAMES.get("boss", "BOSS"))
	title.size = Vector2(vp.x, 120.0)
	title.position = Vector2(0.0, 100.0)
	title.pivot_offset = Vector2(vp.x * 0.5, 60.0)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 74)
	title.add_theme_color_override("font_color", Color(1.0, 0.25, 0.2))
	title.add_theme_color_override("font_outline_color", Color(0.1, 0.0, 0.0))
	title.add_theme_constant_override("outline_size", 14)
	title.modulate.a = 0.0
	title.scale = Vector2(1.6, 1.6)
	layer.add_child(title)
	var tap := Control.new()
	tap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tap.gui_input.connect(func(ev: InputEvent): if ev is InputEventScreenTouch or ev is InputEventMouseButton: skip[0] = true)
	layer.add_child(tap)
	_touch_layer.visible = false
	_hud.visible = false
	boss._anim.process_mode = Node.PROCESS_MODE_ALWAYS
	var base_fov := _camera.fov
	var tw := title.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(title, "modulate:a", 1.0, 0.3).set_delay(0.6)
	tw.parallel().tween_property(title, "scale", Vector2.ONE, 0.4).set_delay(0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.3)
	tw.tween_property(title, "modulate:a", 0.0, 0.3)
	Sfx.play(self, "bonk", 0.0, 0.4)
	const A := 2.8
	const B := 0.7
	var start := Time.get_ticks_msec()
	var end_pos := Vector3.ZERO
	var end_look := Vector3.ZERO
	var shook := false
	while is_inside_tree() and not skip[0] and is_instance_valid(boss):
		await get_tree().process_frame
		if not is_instance_valid(boss):
			break
		var t := float(Time.get_ticks_msec() - start) / 1000.0
		if t >= A + B:
			break
		var to_p: Vector3 = _player.position - boss.position
		to_p.y = 0.0
		to_p = to_p.normalized() if to_p.length() > 0.01 else Vector3(0, 0, 1)
		var side := to_p.cross(Vector3.UP)
		var pos: Vector3
		var look: Vector3
		if t < A:
			var k := t / A
			pos = boss.position + to_p * lerpf(11.0, 8.0, k) + side * lerpf(2.5, 0.0, k) + Vector3(0.0, lerpf(0.4, 1.2, k), 0.0)
			look = boss.position + Vector3(0.0, lerpf(3.6, 4.0, k), 0.0)
			_camera.fov = lerpf(70.0, 55.0, k)
			end_pos = pos
			end_look = look
			if t > 0.7 and not shook:
				shook = true
				_shake = 1.2
				Absurd.vibe(250)
				Sfx.play(self, "bonk", 2.0, 0.3)
			if shook:
				_shake = maxf(_shake - 0.02, 0.0)
				end_pos += Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * _shake * 0.15
		else:
			var k := smoothstep(0.0, 1.0, (t - A) / B)
			var focus: Vector3 = _player.position + Vector3(0.0, CAM_HEIGHT, 0.0)
			var off := Vector3(sin(_yaw) * cos(_pitch), sin(_pitch), cos(_yaw) * cos(_pitch)) * CAM_DIST
			pos = end_pos.lerp(focus + off, k)
			look = end_look.lerp(focus, k)
			_camera.fov = lerpf(55.0, base_fov, k)
		_camera.position = pos if t >= A else end_pos
		_camera.look_at(look, Vector3.UP)
	_camera.fov = base_fov
	_shake = 0.0
	_focus = _player.position + Vector3(0.0, CAM_HEIGHT, 0.0)
	if is_instance_valid(boss):
		boss._anim.process_mode = Node.PROCESS_MODE_INHERIT
	_touch_layer.visible = true
	_hud.visible = true
	layer.queue_free()
	get_tree().paused = false
	_counting = false


func _countdown() -> void:
	_counting = true
	_pause_btn.visible = false
	get_tree().paused = true
	if round_no <= 1 and is_inside_tree():
		await _intro()
	var seq := ["3", "2", "1", "GO!"]
	var cols := [Color(1, 0.4, 0.4), Color(1, 0.8, 0.3), Color(0.5, 1, 0.5), Color(0.4, 0.9, 1)]
	for i in seq.size():
		if not is_inside_tree():
			return
		_cd_label.text = seq[i]
		_cd_label.add_theme_color_override("font_color", cols[i])
		_cd_label.visible = true
		_cd_label.scale = Vector2(1.7, 1.7)
		var tw := create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(_cd_label, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Sfx.play(self, "go" if i == 3 else "beep", -4.0)
		if i == 3:
			get_tree().paused = false
			_counting = false
		await get_tree().create_timer(0.8 if i < 3 else 0.5, true, false, true).timeout
	if is_inside_tree():
		_cd_label.visible = false
		if TIPS.has(_mode) and _state == "play":
			_show_banner(String(TIPS[_mode]), 3.5)


func _set_pause(on: bool) -> void:
	get_tree().paused = on
	_pause_box.visible = on
	_pause_btn.visible = not on and _state == "play"


func _pause_then(fn: Callable) -> void:
	get_tree().paused = false
	_pause_box.visible = false
	fn.call()


func _make_button(layer: CanvasLayer, offset: Vector2, radius: float, text: String, color: Color):
	var b := TouchButton.new()
	b.btn_offset = offset
	b.btn_radius = radius
	b.btn_label = text
	b.btn_color = color
	layer.add_child(b)
	return b


func _process(delta: float) -> void:
	_hud.banner_age += delta
	if _pause_btn != null and not get_tree().paused:
		_pause_btn.visible = _state == "play" and not _counting and net_role == ""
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
		var rt := ""
		if sel_rounds > 1:
			rt = "RONDE %d/%d · " % [round_no, sel_rounds]
		_hud.round_text = rt + MODE_NAMES[_mode] + _extra
	else:
		_hud.round_text = "RONDE %d/5 · %s" % [(_wave - 1) % 5 + 1, MODE_NAMES[_mode]]
	_hud.score = _score

	if net_role == "host" and _player2 != null and is_instance_valid(_player2):
		_player2.cam_yaw = _net.p2_yaw
	if _state != "play":
		return
	if net_role == "client":
		return
	if _wave_gap > 0.0:
		_wave_gap -= delta
		if _wave_gap <= 0.0:
			_begin_wave()
		return

	if ARENA.has(_mode) or Mods.DEFS.has(_mode):
		_arena_tick(delta)
		return
	var alive := get_tree().get_nodes_in_group("enemies").size()
	_spawn_timer += delta
	if _mode == "race":
		_mode_t -= delta
		var left_m := 0
		if _course != null:
			left_m = maxi(int(_player.position.z - _course.finish_z), 0)
		_extra = "  %ds  sisa %dm" % [maxi(ceili(_mode_t), 0), left_m]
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
	var sm: float = float(Engine.get_meta("sens_mul", 1.0))
	_yaw -= relative.x * LOOK_SENS * sm
	_pitch = clampf(_pitch + relative.y * LOOK_SENS * sm, PITCH_MIN, PITCH_MAX)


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

const STYLE_FX := {
	1: {"col": Color(1.0, 0.7, 0.3), "words": ["BAK!", "BUK!", "DUAK!"]},
	3: {"col": Color(0.4, 1.0, 0.6), "words": ["HIYAA!", "WATAA!", "HAIYAH!"]},
	4: {"col": Color(1.0, 0.85, 0.3), "words": ["DUGG!", "BRUAAK!", "HUUUP!"]},
	5: {"col": Color(1.0, 0.4, 0.9), "words": ["PLAK!", "WKWK!", "BONK!", "CIAAT!"]},
	2: {"col": Color(0.6, 0.8, 1.0), "words": ["DOR!"]},
}


func _on_style_changed(i: int) -> void:
	_style.register("switch", 5.0)
	var fx: Dictionary = STYLE_FX.get(i, STYLE_FX[1])
	_show_banner("GAYA: " + String(Player.STYLE_NAMES[i]), 0.9)
	Fx.ring(self, _player.global_position + Vector3(0, 0.1, 0), fx["col"], 2.2)
	Fx.spark(self, _player.global_position + Vector3(0, 1.0, 0), fx["col"], 14, 5.0)
	Sfx.play(self, "boing", -6.0, 1.0 + 0.15 * float(i))


func _fov_punch() -> void:
	if _camera == null or get_tree().paused:
		return
	var tw := create_tween()
	tw.tween_property(_camera, "fov", 55.0, 0.05)
	tw.tween_property(_camera, "fov", 60.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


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
	Absurd.vibe(45 if strong else 20)
	var fx: Dictionary = STYLE_FX.get(_player.style_idx, STYLE_FX[1])
	if strong:
		_shake = maxf(_shake, 0.3)
		_hit_stop(0.07)
		_fov_punch()
		# Teriak khas tiap gaya + gelombang kejut
		var near: Vector3 = _player.global_position + _player.facing * 1.6 + Vector3(0, 0.1, 0)
		Fx.ring(self, near, fx["col"], 2.4 if _player.style_idx != 4 else 4.0)
		if _player.style_idx == 4:
			_shake = maxf(_shake, 0.7)
			Absurd.vibe(70)
		if randf() < 0.6:
			_hud.banner = String(fx["words"].pick_random())
			_banner_t = 0.45
			_hud.banner_alpha = 1.0


func _on_got_hit() -> void:
	_hud.flash = 1.0
	_style.penalty()
	Absurd.vibe(90)
	_shake = 0.5


func _on_perfect_dodge() -> void:
	_style.register("dodge", 14.0)


func _on_enemy_killed(enemy) -> void:
	_kills += 1
	_mode_cnt += 1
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
	if net_role == "host":
		_net_down(true)
		return
	if _single:
		_round_end(false, MODE_NAMES[_mode])
		return
	_state = "over"
	Engine.time_scale = 1.0
	var record := _score > _best
	if record:
		_best = _score
		_save_best(_best)
	var rew := Store.settle(false, _kills) + "\n" + _highlight()
	if _single:
		_overlay.show_result("KAMU KALAH", MODE_NAMES[_mode] + "    Skor %d\n%s" % [_score, rew], _best, record, false)
	else:
		_overlay.show_result("KAMU KALAH", "Ronde %d    Skor %d\n%s" % [_wave, _score, rew], _best, record, false)


# Akhir satu ronde pada mode tunggal: lanjut ke ronde berikutnya atau tampilkan hasil akhir
func _round_end(win: bool, info: String) -> void:
	_state = "over"
	if net_role == "host":
		var cw := win if _net_cw < 0 else _net_cw == 1
		_net.host_result(cw, "MENANG!" if cw else "KAMU KALAH", info)
	Sfx.play(self, "win" if win else "lose", -2.0)
	Engine.time_scale = 1.0
	if win:
		_score += 500
		round_wins += 1
	var rew := Store.settle(win, _kills)
	if round_no < sel_rounds:
		_show_banner("RONDE %d: %s" % [round_no, "MENANG!" if win else "KALAH"], 2.0)
		if win:
			Engine.time_scale = 0.3
			await get_tree().create_timer(0.9, true, false, true).timeout
			Engine.time_scale = 1.0
		await get_tree().create_timer(1.6, true, false, true).timeout
		round_no += 1
		round_score = _score
		autostart = true
		get_tree().reload_current_scene.call_deferred()
		return
	var record := _score > _best
	if record:
		_best = _score
		_save_best(_best)
	var title := "MENANG!" if win else "KAMU KALAH"
	var txt := info + "    Skor %d\n%s\n%s" % [_score, rew, _highlight()]
	var champ := win
	if sel_rounds > 1:
		champ = round_wins * 2 > sel_rounds
		title = "MENANG!" if champ else ("SERI" if round_wins * 2 == sel_rounds else "KAMU KALAH")
		txt = "%s    Ronde menang %d/%d    Skor %d\n%s\n%s" % [info, round_wins, sel_rounds, _score, rew, _highlight()]
	if win:
		Engine.time_scale = 0.3
		await get_tree().create_timer(0.9, true, false, true).timeout
		Engine.time_scale = 1.0
	_overlay.show_result(title, txt, _best, record, champ)


func _on_start(mode: String, bots: int, rounds: int) -> void:
	sel_rounds = rounds
	round_no = 1
	round_wins = 0
	round_score = 0
	_start_game(mode, bots)


func _reset_match() -> void:
	round_no = 1
	round_wins = 0
	round_score = 0


func _on_retry() -> void:
	if net_role != "":
		_on_menu()
		return
	Engine.time_scale = 1.0
	_reset_match()
	autostart = true
	get_tree().reload_current_scene.call_deferred()


func _on_menu() -> void:
	if net_role != "":
		_net.close()
		net_role = ""
	Engine.time_scale = 1.0
	_reset_match()
	autostart = false
	get_tree().reload_current_scene.call_deferred()


func _finish(win: bool, info: String) -> void:
	if _state != "play":
		return
	if _single:
		_round_end(win, info)
		return
	_state = "over"
	Sfx.play(self, "win" if win else "lose", -2.0)
	Engine.time_scale = 1.0
	if win:
		_score += 500
	var record := _score > _best
	if record:
		_best = _score
		_save_best(_best)
	var title := "MENANG!" if win else "KAMU KALAH"
	var txt := info + "    Skor %d\n%s\n%s" % [_score, Store.settle(win, _kills), _highlight()]
	if win:
		Engine.time_scale = 0.3
		await get_tree().create_timer(0.9, true, false, true).timeout
		Engine.time_scale = 1.0
	_overlay.show_result(title, txt, _best, record, win)


# ---------------------------------------------------------------- alur game

func _start_game(mode: String = "pvp", bots: int = 4) -> void:
	Music.play.call_deferred(self, "battle")
	_countdown.call_deferred()
	sel_mode = mode
	sel_bots = bots
	_state = "play"
	_wave = 0
	_score = round_score
	_kills = 0
	_hp_mult = 1.0
	_to_spawn.clear()
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	if _mr != null:
		_mr.stop()
		_mr = null
	Engine.time_scale = 1.0
	Absurd.ice = false
	Absurd.spd = 1.0
	Absurd.grav = 1.0
	Absurd.jump = 1.0
	Absurd.stat_bowl = 0
	Absurd.stat_hats = 0
	_hl_combo = 0
	_fx_t.clear()
	_pu.clear()
	_player.scale = Vector3.ONE
	_single = mode != "campaign"
	Absurd.nodmg = mode.begins_with("koth")
	Absurd.reset_limits()
	_grab_btn.visible = Absurd.nodmg
	var map := "plaza"
	if mode == "gravity":
		map = "city"
	elif mode == "koth_hill":
		map = "hill"
	elif mode == "koth_cars":
		map = "cars"
	elif mode == "football":
		map = "pitch"
	elif mode == "race":
		map = "race"
	elif Mods.DEFS.has(mode):
		map = String(Mods.DEFS[mode].get("map", "plaza"))
	elif Maps.HAS.has(mode):
		map = String(Maps.HAS[mode])
	_set_map(map)
	if net_role == "client":
		_wave = 1
		_mode = mode
		_single = true
		_extra = ""
		return
	if net_role == "host":
		_spawn_player2(mode == "ffa")
	if _single:
		_wave = 1
		_mode = "koth" if mode.begins_with("koth") else mode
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
	if Mods.DEFS.has(_mode):
		_player.position = Vector3.ZERO
		_extra = ""
		_mr = Mods.new()
		_mr.start(self, Mods.DEFS[_mode])
		return
	match _mode:
		"race":
			_course = Course.new()
			_course.player = _player
			_course.finished.connect(_end_race)
			_course.checkpoint.connect(func(n: int): _show_banner("CHECKPOINT %d!" % n, 1.2))
			_course.fell.connect(func(): _show_banner("NYEBUR!", 1.0))
			add_child(_course)
			Absurd.lim_x0 = -9.6
			Absurd.lim_x1 = 14.0
			Absurd.lim_z0 = -215.0
			Absurd.lim_z1 = 26.0
			_player.position = Vector3(0.0, 0.0, 22.0)
			_yaw = 0.0
			_mode_t = 170.0
		"survive":
			_mode_t = 35.0
			_to_spawn = _wave_kinds(_wave).slice(0, 5)
		"boss":
			_to_spawn = ["boss", "chicken", "chicken", "minion", "minion"]
		"bowling":
			_mode_cnt = 0
			_mode_t = 60.0
			_player.position = Vector3(0.0, 0.0, 20.0)
			_yaw = 0.0
			_bowling_pins()
		"chickens", "balloon", "bomb":
			_mode_cnt = 0
			_mode_t = 40.0 if _mode == "bomb" else 45.0
			_bombs.clear()
			_bomb_t = 1.0
		"football":
			_spawn_bots(sel_bots)
			_football_build()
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
	if _mode == "koth" and _map_id != "plaza":
		_player.position = Vector3(0.0, 0.0, 26.0)
	elif _mode != "race":
		_player.position = Vector3(0.0, 0.0, 0.0)
	if _player2 != null and is_instance_valid(_player2):
		_player2.position = _player.position + Vector3(2.5, 0.0, 0.0)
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
	if net_role == "host":
		_net.host_banner(text, secs)
	_hud.banner = text
	_banner_t = secs
	_hud.banner_alpha = 1.0
	_hud.banner_age = 0.0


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
			kind = "warrior" if randf() < 0.5 else "shield"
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
	Store.load_all()
	Store.check_day()
	return Store.best


func _save_best(v: int) -> void:
	Store.best = v
	Store.save_all()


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
	if kind == "boss":
		_boss_cine.call_deferred(enemy)


func _build_plaza() -> void:
	# Siang cerah, ringan: tanpa kabut, bayangan, partikel
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.78, 0.95)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.ambient_light_energy = 0.9
	var we := WorldEnvironment.new()
	we.environment = env
	_world.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.light_color = Color(1.0, 0.97, 0.9)
	sun.light_energy = 0.9
	_world.add_child(sun)

	# Lantai plaza polos
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(120, 120)
	ground.mesh = plane
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.55, 0.57, 0.6)
	ground.material_override = gm
	_world.add_child(ground)

	# Garis batas arena
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 29.7
	tm.outer_radius = 30.0
	tm.rings = 48
	tm.ring_segments = 4
	ring.mesh = tm
	ring.scale = Vector3(1, 0.03, 1)
	ring.position.y = 0.02
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(0.95, 0.85, 0.2)
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = rm
	_world.add_child(ring)

	# Beberapa blok bangunan murah di luar arena
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 16:
		var ang := TAU * float(i) / 16.0
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var h := rng.randf_range(10.0, 26.0)
		bm.size = Vector3(rng.randf_range(7.0, 11.0), h, rng.randf_range(7.0, 11.0))
		b.mesh = bm
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color.from_hsv(rng.randf_range(0.0, 0.12), 0.1, rng.randf_range(0.6, 0.85))
		b.material_override = mt
		b.position = Vector3(cos(ang), 0.0, sin(ang)) * 40.0 + Vector3(0, h * 0.5, 0)
		_world.add_child(b)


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
		if sel_mode.begins_with("koth_"):
			r = 25.5 + float(i % 2)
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
	_fx_tick(delta)
	_hl_combo = maxi(_hl_combo, _player._combo)
	if _mr != null and Mods.DEFS.has(_mode):
		_mr.tick(delta)
		return
	if POWER_MODES.has(_mode):
		_pu_tick(delta)
		if net_role == "":
			_ev_tick(delta)
	var bots := _alive_bots()
	_retarget_t -= delta
	var retarget := _retarget_t <= 0.0
	if retarget:
		_retarget_t = 0.4
	match _mode:
		"pvp":
			if retarget or _player2 == null:
				for b in bots:
					b.target = _nearest_human(b)
			_extra = "  Sisa %d" % bots.size()
		"ffa", "gravity":
			if retarget:
				var all: Array = bots.duplicate()
				all.append(_player)
				if _player2 != null and is_instance_valid(_player2) and not _player2._dead:
					all.append(_player2)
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
		"bowling":
			_bowling_tick(delta)
			return
		"chickens":
			_chickens_tick(delta)
			return
		"balloon":
			_balloon_tick(delta)
			return
		"bomb":
			_bomb_tick(delta)
			return
		"football":
			_football_tick(delta, bots)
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
	if net_role == "host" and _mode == "ffa":
		return  # VS: berakhir kalau salah satu pemain kalah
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


func _in_zone(f: Node3D) -> bool:
	var r := Vector2(f.global_position.x, f.global_position.z).length()
	return r < (4.2 if _map_id != "plaza" else 3.5)


func _hill_build() -> void:
	_pts.clear()
	_marker = Node3D.new()
	add_child(_marker)
	var zr := 3.5 if _map_id == "plaza" else 4.2
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = zr
	cm.bottom_radius = zr
	cm.height = 0.06
	disc.mesh = cm
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(1.0, 0.85, 0.2, 0.55)
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.emission_enabled = true
	mt.emission = Color(1.0, 0.8, 0.1)
	mt.emission_energy_multiplier = 1.2
	disc.material_override = mt
	disc.position.y = Absurd.ground(0.0, 0.0) + 0.06
	add_child(disc)


func _hill_tick(delta: float, bots: Array, retarget: bool) -> void:
	if _map_id == "hill":
		_balls_tick(delta, bots)
	var members: Array = []
	if _in_zone(_player):
		members.append(_player)
	for b in bots:
		if _in_zone(b):
			members.append(b)
	if members.size() == 1:
		var k: int = 0 if members[0] == _player else members[0].get_instance_id()
		_pts[k] = float(_pts.get(k, 0.0)) + delta
	if retarget:
		for b in bots:
			var inside: bool = _in_zone(b)
			var tgt: Node3D = null
			if _in_zone(_player):
				tgt = _player
			else:
				var others: Array = []
				for o in bots:
					if o != b and _in_zone(o):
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
	var kinds := ["kuda", "zebra", "llama", "bebek", "babi", "sapi", "motor"]
	var kind: String = String(Store.sel["mount"]) if f == _player else String(kinds.pick_random())
	var h := Absurd.make_mount(kind)
	f.add_child(h)
	f._model.position.y = float(h.get_meta("ride", 0.75))
	if f == _player:
		_player.riding = true
	else:
		f._idle_anim = "Crouch_Idle"
		f._walk_anim = "Crouch_Idle"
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
		Absurd.animate_mount(h, _clock, true)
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


# ---------------------------------------------------------------- peta

func _set_map(id: String) -> void:
	if _world != null:
		_world.queue_free()
	_world = Node3D.new()
	add_child(_world)
	_map_id = id
	Absurd.map = id if id in ["hill", "cars"] else ""
	_balls.clear()
	match id:
		"city":
			_build_city()
		"hill":
			_build_plaza_light(Color(0.45, 0.7, 0.95))
			_build_hill()
		"cars":
			_build_plaza_light(Color(0.55, 0.75, 0.9))
			_build_cars()
		"pitch":
			_build_plaza_light(Color(0.55, 0.8, 0.97), Color(0.2, 0.55, 0.2))
		"race":
			_build_race_map()
		_:
			if not Maps.build(id, _world):
				_build_plaza()


# Peta obstacle race: padang rumput panjang, air di sisi kanan jalur
func _build_race_map() -> void:
	_build_plaza_light(Color(0.5, 0.78, 0.97), Color(0.3, 0.6, 0.28))
	var big := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(260, 340)
	big.mesh = pl
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.3, 0.6, 0.28)
	big.material_override = gm
	big.position = Vector3(0, -0.02, -95)
	_world.add_child(big)
	var water := MeshInstance3D.new()
	var wp := PlaneMesh.new()
	wp.size = Vector2(110, 340)
	water.mesh = wp
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.12, 0.45, 0.85)
	wm.roughness = 0.1
	wm.metallic = 0.3
	water.material_override = wm
	water.position = Vector3(8.8 + 55.0, 0.02, -95)
	_world.add_child(water)


# Langit, cahaya, dan lantai polos (dipakai peta bukit dan mobil)
func _build_plaza_light(sky: Color, ground_col: Color = Color(0.55, 0.57, 0.6)) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.8, 0.86)
	env.ambient_light_energy = 0.9
	var we := WorldEnvironment.new()
	we.environment = env
	_world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.light_energy = 0.9
	_world.add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(160, 160)
	ground.mesh = plane
	var gm := StandardMaterial3D.new()
	gm.albedo_color = ground_col
	ground.material_override = gm
	_world.add_child(ground)


func _multi(mesh: Mesh, xforms: Array, colors: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
		mm.set_instance_color(i, colors[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var mt := StandardMaterial3D.new()
	mt.vertex_color_use_as_albedo = true
	mi.material_override = mt
	_world.add_child(mi)


func _build_city() -> void:
	_build_plaza_light(Color(0.55, 0.78, 0.97), Color(0.28, 0.29, 0.32))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var cube := BoxMesh.new()
	cube.size = Vector3(1, 1, 1)
	var bx: Array = []
	var bc: Array = []
	var wx: Array = []
	var wc: Array = []
	# gedung dan apartemen di sekeliling plaza
	for ring_i in 2:
		var cnt := 14 + ring_i * 8
		var rad := 42.0 + float(ring_i) * 20.0
		for i in cnt:
			var ang := TAU * float(i) / float(cnt) + float(ring_i) * 0.2
			var w := rng.randf_range(9.0, 15.0)
			var d := rng.randf_range(9.0, 15.0)
			var h := rng.randf_range(18.0, 55.0)
			var pos := Vector3(cos(ang) * rad, h * 0.5, sin(ang) * rad)
			var basis := Basis(Vector3.UP, -ang).scaled(Vector3(w, h, d))
			bx.append(Transform3D(basis, pos))
			bc.append([Color(0.85, 0.8, 0.7), Color(0.7, 0.35, 0.3), Color(0.55, 0.65, 0.75), Color(0.92, 0.92, 0.9), Color(0.6, 0.72, 0.6), Color(0.9, 0.75, 0.5)][rng.randi() % 6])
			# pita jendela biru
			var floors := int(h / 4.0)
			for f in floors:
				var yy := 2.5 + float(f) * 4.0
				var wb := Basis(Vector3.UP, -ang).scaled(Vector3(w + 0.15, 1.4, d + 0.15))
				wx.append(Transform3D(wb, Vector3(pos.x, yy, pos.z)))
				wc.append(Color(0.25, 0.4, 0.55))
	_multi(cube, bx, bc)
	_multi(cube, wx, wc)
	_city_street(cube, rng)
	# marka jalan penyeberangan
	var zx: Array = []
	var zc: Array = []
	for i in 10:
		var tx := Transform3D(Basis().scaled(Vector3(0.9, 0.02, 6.0)), Vector3(-9.0 + float(i) * 2.0, 0.02, 0.0))
		zx.append(tx)
		zc.append(Color(0.95, 0.95, 0.95))
		zx.append(Transform3D(Basis().scaled(Vector3(6.0, 0.02, 0.9)), Vector3(0.0, 0.02, -9.0 + float(i) * 2.0)))
		zc.append(Color(0.95, 0.95, 0.95))
	_multi(cube, zx, zc)


func _city_street(cube: BoxMesh, rng: RandomNumberGenerator) -> void:
	var xf: Array = []
	var cl: Array = []
	# jalan melingkar + trotoar
	for i in 64:
		var ang := TAU * float(i) / 64.0
		var bs := Basis(Vector3.UP, -ang + PI * 0.5)
		var seg := TAU * 34.0 / 64.0 + 0.3
		xf.append(Transform3D(bs.scaled(Vector3(seg, 0.05, 8.0)), Vector3(cos(ang) * 34.0, 0.03, sin(ang) * 34.0)))
		cl.append(Color(0.2, 0.2, 0.23))
		xf.append(Transform3D(bs.scaled(Vector3(seg, 0.12, 2.0)), Vector3(cos(ang) * 29.0, 0.06, sin(ang) * 29.0)))
		cl.append(Color(0.7, 0.7, 0.68))
		xf.append(Transform3D(bs.scaled(Vector3(seg, 0.12, 2.0)), Vector3(cos(ang) * 39.0, 0.06, sin(ang) * 39.0)))
		cl.append(Color(0.7, 0.7, 0.68))
		if i % 2 == 0:
			xf.append(Transform3D(bs.scaled(Vector3(2.2, 0.06, 0.25)), Vector3(cos(ang) * 34.0, 0.07, sin(ang) * 34.0)))
			cl.append(Color(0.95, 0.9, 0.3))
	# mobil parkir
	for i in 22:
		var ang2 := TAU * float(i) / 22.0 + 0.1
		var rr := 31.2 if i % 2 == 0 else 36.8
		var bs2 := Basis(Vector3.UP, -ang2 + PI * 0.5)
		var pos := Vector3(cos(ang2) * rr, 0.0, sin(ang2) * rr)
		var ccol := Color.from_hsv(rng.randf(), 0.65, rng.randf_range(0.6, 0.95))
		xf.append(Transform3D(bs2.scaled(Vector3(4.2, 0.9, 1.9)), pos + Vector3(0, 0.6, 0)))
		cl.append(ccol)
		xf.append(Transform3D(bs2.scaled(Vector3(2.2, 0.7, 1.7)), pos + Vector3(0, 1.4, 0)))
		cl.append(Color(0.75, 0.85, 0.95))
	# tiang lampu
	for i in 18:
		var ang3 := TAU * float(i) / 18.0
		var lp := Vector3(cos(ang3) * 28.2, 0.0, sin(ang3) * 28.2)
		xf.append(Transform3D(Basis().scaled(Vector3(0.2, 6.0, 0.2)), lp + Vector3(0, 3.0, 0)))
		cl.append(Color(0.25, 0.25, 0.28))
		xf.append(Transform3D(Basis().scaled(Vector3(0.7, 0.3, 0.7)), lp + Vector3(0, 6.1, 0)))
		cl.append(Color(1.0, 0.95, 0.7))
	_multi(cube, xf, cl)
	# pohon di trotoar luar
	var per := {}
	var names := ["CommonTree_1", "CommonTree_3", "BirchTree_1", "BirchTree_2", "Bush_1"]
	for i in 26:
		var nm: String = names[rng.randi() % names.size()]
		if not per.has(nm):
			per[nm] = []
		var ang4 := TAU * float(i) / 26.0 + 0.07
		var s := rng.randf_range(2.0, 3.0)
		per[nm].append(Maps._tf(Vector3(cos(ang4) * 39.3, 0.1, sin(ang4) * 39.3), Vector3(s, s, s), rng.randf() * TAU))
	for nm in per.keys():
		Maps._nat_mm(_world, String(nm), per[nm])


func _build_hill() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := 1.0
	var n := 56
	var o := -28.0
	for ix in n:
		for iz in n:
			var x0 := o + float(ix) * step
			var z0 := o + float(iz) * step
			var p := [Vector2(x0, z0), Vector2(x0 + step, z0), Vector2(x0 + step, z0 + step), Vector2(x0, z0 + step)]
			var vs: Array = []
			for q in p:
				var h := Absurd.ground(q.x, q.y)
				var col := Color(0.3, 0.6, 0.25).lerp(Color(0.55, 0.52, 0.48), clampf(h / Absurd.HILL_TOP, 0.0, 1.0))
				vs.append([Vector3(q.x, h, q.y), col])
			for k in [0, 2, 1, 0, 3, 2]:
				st.set_color(vs[k][1])
				st.add_vertex(vs[k][0])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mt := StandardMaterial3D.new()
	mt.vertex_color_use_as_albedo = true
	mi.material_override = mt
	_world.add_child(mi)
	# bendera di puncak
	var pole := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.06
	pm.bottom_radius = 0.06
	pm.height = 3.0
	pole.mesh = pm
	pole.position = Vector3(0, Absurd.ground(0, 0) + 1.5, 0)
	# batu penopang di lereng, supaya bukit tinggi tidak tampak mengambang
	_world.add_child(pole)


func _build_cars() -> void:
	var cube := BoxMesh.new()
	cube.size = Vector3(1, 1, 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	Absurd.build_cars_grid()
	var xf: Array = []
	var cl: Array = []
	var half := Absurd.CARS_N * Absurd.CARS_CELL * 0.5
	for j in Absurd.CARS_N:
		for i in Absurd.CARS_N:
			var k: int = Absurd.cars_grid[j * Absurd.CARS_N + i]
			var cx := (float(i) + 0.5) * Absurd.CARS_CELL - half
			var cz := (float(j) + 0.5) * Absurd.CARS_CELL - half
			for lvl in k * 2:
				var y := float(lvl) * 1.0 + 0.5
				var alongx := lvl % 2 == 0
				for side in [-1.0, 1.0]:
					var off := Vector3(0, y, side * 1.0) if alongx else Vector3(side * 1.0, y, 0)
					var sz := Vector3(3.9, 0.95, 1.85) if alongx else Vector3(1.85, 0.95, 3.9)
					xf.append(Transform3D(Basis.IDENTITY.scaled(sz), Vector3(cx, 0, cz) + off))
					cl.append(Color.from_hsv(rng.randf(), 0.7, rng.randf_range(0.55, 1.0)))
	_multi(cube, xf, cl)


# Bola menggelinding dari puncak (peta bukit)
func _balls_tick(delta: float, bots: Array) -> void:
	_ball_t -= delta
	if _ball_t <= 0.0 and _balls.size() < 5:
		_ball_t = 3.0
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.9
		sm.height = 1.8
		mi.mesh = sm
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color(0.5, 0.35, 0.25)
		mi.material_override = mt
		_world.add_child(mi)
		_balls.append([mi, randf() * TAU, 5.0, {}])
	var fighters: Array = bots.duplicate()
	fighters.append(_player)
	for b in _balls.duplicate():
		var mi: MeshInstance3D = b[0]
		b[2] = float(b[2]) + (7.0 + float(b[2]) * 0.25) * delta
		var r: float = b[2]
		var ang: float = b[1]
		var x := cos(ang) * r
		var z := sin(ang) * r
		mi.position = Vector3(x, Absurd.ground(x, z) + 0.9, z)
		mi.rotation.z -= 6.0 * delta
		if r > 29.0:
			mi.queue_free()
			_balls.erase(b)
			continue
		for f in fighters:
			if not is_instance_valid(f):
				continue
			var fp: Vector3 = f.global_position
			if Vector2(fp.x - x, fp.z - z).length() < 1.6 and fp.y < Absurd.ground(fp.x, fp.z) + 1.6:
				var key: int = f.get_instance_id()
				var last: float = float(b[3].get(key, -9.0))
				if _clock - last > 1.5:
					b[3][key] = _clock
					var away := Vector3(cos(ang), 0.0, sin(ang))
					if f == _player:
						_player.take_damage(8)
						_player.position += away * 2.5
					else:
						f.take_damage(8, fp - away, 3.0, true)
	_clock += delta


# ---------------------------------------------------------------- adegan terkonyol

func _highlight() -> String:
	if Absurd.stat_bowl >= 2:
		return "Adegan terkonyol: musuh jadi bola bowling x%d" % Absurd.stat_bowl
	if Absurd.stat_hats >= 3:
		return "Adegan terkonyol: %d topi mental ke langit" % Absurd.stat_hats
	if _hl_combo >= 3:
		return "Adegan terkonyol: kombo %d hit dengan tinju makin raksasa" % _hl_combo
	return "Adegan terkonyol: belum ada, coba lebih absurd!"


# ---------------------------------------------------------------- ejek

func _taunt() -> void:
	if _state != "play" or _taunt_cd > 0.0:
		return
	_taunt_cd = 5.0
	_player.emote()
	for b in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(b) and b.global_position.distance_to(_player.global_position) < 12.0 and not b.has_meta("taunted"):
			b.set_meta("taunted", true)
			b._speed *= 1.4
			var bb = b
			get_tree().create_timer(4.0).timeout.connect(func():
				if is_instance_valid(bb):
					bb._speed /= 1.4
					bb.remove_meta("taunted"))
	_style.register("kill", 8.0)


# ---------------------------------------------------------------- power-up

func _pu_tick(delta: float) -> void:
	_pu_t -= delta
	if _pu_t <= 0.0 and _pu.size() < 3:
		_pu_t = 8.0
		var box := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.9, 0.9, 0.9)
		box.mesh = bm
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color(1.0, 0.85, 0.1)
		mt.emission_enabled = true
		mt.emission = Color(1.0, 0.7, 0.0)
		mt.emission_energy_multiplier = 1.2
		box.material_override = mt
		var ang := randf() * TAU
		var rr := randf_range(3.0, 18.0)
		var px := cos(ang) * rr
		var pz := sin(ang) * rr
		box.position = Vector3(px, Absurd.ground(px, pz) + 1.0, pz)
		var lbl := Label3D.new()
		lbl.text = "?"
		lbl.font_size = 200
		lbl.pixel_size = 0.01
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.position.y = 1.0
		box.add_child(lbl)
		add_child(box)
		_pu.append(box)
	for b in _pu.duplicate():
		if not is_instance_valid(b):
			_pu.erase(b)
			continue
		b.rotation.y += delta * 2.0
		if b.global_position.distance_to(_player.global_position + Vector3(0, 1, 0)) < 1.8:
			_pu.erase(b)
			b.queue_free()
			_apply_pu()


# Kejadian acak absurd tiap ~18 detik di mode arena
func _ev_tick(delta: float) -> void:
	if _wind != Vector3.ZERO:
		_player._kv += _wind * delta * 5.0
		for b in _alive_bots():
			b._fly += _wind * delta * 6.0
	_ev_t -= delta
	if _ev_t > 0.0:
		return
	_ev_t = randf_range(16.0, 22.0)
	match ["rain", "wind", "boss", "mini", "bounce"].pick_random():
		"rain":
			_show_banner("HUJAN AYAM!", 1.6)
			for i in 7:
				var c := Enemy.new()
				c.kind = "chicken"
				c.target = _player
				c.flee_from = _player
				c.no_attack = true
				var p := _rand_spot(2.0, 14.0)
				c.position = Vector3(p.x, Absurd.ground(p.x, p.z) + 9.0 + randf() * 5.0, p.z)
				c._air = true
				add_child(c)
				c.get_tree().create_timer(9.0).timeout.connect(func(): if is_instance_valid(c): c.queue_free())
		"wind":
			_show_banner("ANGIN KENCANG!", 1.6)
			var a := randf() * TAU
			_wind = Vector3(cos(a), 0.0, sin(a)) * 3.0
			get_tree().create_timer(4.0).timeout.connect(func(): _wind = Vector3.ZERO)
		"boss":
			var bots := _alive_bots()
			if not bots.is_empty():
				var b = bots.pick_random()
				_show_banner("MUSUH RAKSASA!", 1.6)
				b._model.scale *= 1.7
				b.body_r = maxf(b.body_r, 0.5) * 1.5
				b.hp = int(b.hp * 1.6)
				b.max_hp = maxi(b.max_hp, b.hp)
				b._update_bar()
		"mini":
			_show_banner("KAMU MENGECIL!", 1.6)
			_fx_t["mini"] = 8.0
			_player.scale = Vector3.ONE * 0.6
			Absurd.spd = 1.4
		"bounce":
			_show_banner("LANTAI PEGAS!", 1.6)
			_fx_t["bounce"] = 6.0
			Absurd.jump = 2.0


func _apply_pu() -> void:
	var k: String = ["giant", "speed", "jump", "bomb"].pick_random()
	match k:
		"giant":
			_fx_t["giant"] = 8.0
			_player.scale = Vector3.ONE * 1.4
			_show_banner("RAKSASA!", 1.4)
		"speed":
			_fx_t["speed"] = 8.0
			Absurd.spd = 1.6
			_show_banner("KECEPATAN!", 1.4)
		"jump":
			_fx_t["jump"] = 8.0
			Absurd.jump = 1.8
			_show_banner("LOMPAT SUPER!", 1.4)
		"bomb":
			_boom()
			_show_banner("BOM!", 1.2)


func _fx_tick(delta: float) -> void:
	_taunt_cd = maxf(_taunt_cd - delta, 0.0)
	for k in _fx_t.keys():
		_fx_t[k] = float(_fx_t[k]) - delta
		if float(_fx_t[k]) <= 0.0:
			_fx_t.erase(k)
			match k:
				"giant":
					_player.scale = Vector3.ONE
				"speed":
					Absurd.spd = 1.0
				"jump", "bounce":
					Absurd.jump = 1.0
				"mini":
					_player.scale = Vector3.ONE
					Absurd.spd = 1.0


# ---------------------------------------------------------------- tangkap ayam, balon, hujan bom

func _count_enemies() -> int:
	var c := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and not e._dead:
			c += 1
	return c


func _rand_spot(rmin: float, rmax: float) -> Vector3:
	var a := randf() * TAU
	var r := randf_range(rmin, rmax)
	return Vector3(cos(a) * r, 0.0, sin(a) * r)


# Bowling manusia: 10 pin berdiri segitiga, pukul sampai terlempar menabrak yang lain
func _bowling_pins() -> void:
	var rows := [4, 3, 2, 1]
	for r in rows.size():
		var n: int = rows[r]
		for i in n:
			var b := Enemy.new()
			b.kind = "bot"
			b.target = _player
			b.still = true
			b.no_attack = true
			b.hp_mult = 0.2
			b.tint_override = Color(0.95, 0.95, 1.0)
			b.killed.connect(_on_enemy_killed)
			b.position = Vector3((float(i) - float(n - 1) * 0.5) * 1.7, 0.0, -16.0 - float(r) * 1.5)
			add_child(b)


func _bowling_tick(delta: float) -> void:
	_mode_t -= delta
	_extra = "  Pin %d/10  %ds" % [_mode_cnt, maxi(ceili(_mode_t), 0)]
	if _mode_cnt >= 10:
		_finish(true, MODE_NAMES[_mode])
	elif _mode_t <= 0.0:
		_finish(false, "Waktu habis")


func _chickens_tick(delta: float) -> void:
	_mode_t -= delta
	while _count_enemies() < 14:
		var c := Enemy.new()
		c.kind = "chicken"
		c.target = _player
		c.flee_from = _player
		c.no_attack = true
		c.killed.connect(_on_enemy_killed)
		c.position = _rand_spot(8.0, 22.0)
		add_child(c)
	_extra = "  Ayam %d/25  %ds" % [_mode_cnt, maxi(ceili(_mode_t), 0)]
	if _mode_cnt >= 25:
		_finish(true, MODE_NAMES[_mode])
	elif _mode_t <= 0.0:
		_finish(false, "Waktu habis")


func _balloon_tick(delta: float) -> void:
	_mode_t -= delta
	while _count_enemies() < 12:
		var c := Enemy.new()
		c.kind = "chicken"
		c.target = _player
		c.killed.connect(_on_enemy_killed)
		c.position = _rand_spot(4.0, 22.0)
		add_child(c)
		c.disguise_as_balloon(Color.from_hsv(randf(), 0.8, 1.0))
	_extra = "  Balon %d/30  %ds" % [_mode_cnt, maxi(ceili(_mode_t), 0)]
	if _mode_cnt >= 30:
		_finish(true, MODE_NAMES[_mode])
	elif _mode_t <= 0.0:
		_finish(false, "Waktu habis")


func _bomb_tick(delta: float) -> void:
	_mode_t -= delta
	_extra = "  %ds" % maxi(ceili(_mode_t), 0)
	_bomb_t -= delta
	if _bomb_t <= 0.0:
		_bomb_t = maxf(0.35, 0.9 - (40.0 - _mode_t) * 0.012)
		var pos := _rand_spot(0.0, 24.0)
		if randf() < 0.6:
			pos = _player.position + Vector3(randf_range(-5.0, 5.0), 0.0, randf_range(-5.0, 5.0))
		pos.x = clampf(pos.x, -26.0, 26.0)
		pos.z = clampf(pos.z, -26.0, 26.0)
		pos.y = 0.0
		var disc := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 3.2
		cm.bottom_radius = 3.2
		cm.height = 0.03
		disc.mesh = cm
		var dm := StandardMaterial3D.new()
		dm.albedo_color = Color(1.0, 0.1, 0.1, 0.5)
		dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		disc.material_override = dm
		disc.position = pos + Vector3(0, 0.05, 0)
		add_child(disc)
		var bomb := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.55
		sm.height = 1.1
		bomb.mesh = sm
		var bm := StandardMaterial3D.new()
		bm.albedo_color = Color(0.08, 0.08, 0.1)
		bomb.material_override = bm
		bomb.position = pos + Vector3(0, 14.0, 0)
		add_child(bomb)
		_bombs.append([disc, bomb, 0.0, pos])
	for b in _bombs.duplicate():
		b[2] = float(b[2]) + delta
		var t: float = float(b[2]) / 1.3
		(b[1] as Node3D).position.y = lerpf(14.0, 0.6, minf(t, 1.0))
		if t >= 1.0:
			var pos: Vector3 = b[3]
			Fx.ring(self, pos, Color(1.0, 0.5, 0.1), 6.0)
			Fx.confetti(self, pos + Vector3(0, 1, 0))
			_shake = maxf(_shake, 0.3)
			var d := Vector2(_player.position.x - pos.x, _player.position.z - pos.z).length()
			if d < 3.2 and _player.position.y < 2.0:
				_player.take_damage(14)
			(b[0] as Node3D).queue_free()
			(b[1] as Node3D).queue_free()
			_bombs.erase(b)
	if _mode_t <= 0.0:
		_finish(true, MODE_NAMES[_mode])


# ---------------------------------------------------------------- sepak bola

func _football_build() -> void:
	_fb_you = 0
	_fb_cpu = 0
	_mode_t = 100.0
	_fb_v = Vector3.ZERO
	_ball = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	(_ball as MeshInstance3D).mesh = sm
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.97, 0.97, 0.97)
	(_ball as MeshInstance3D).material_override = bm
	_ball.position = Vector3(0, 1.0, 0)
	add_child(_ball)
	for gz in [-27.0, 27.0]:
		var col := Color(1.0, 0.85, 0.2) if gz < 0.0 else Color(0.3, 0.6, 1.0)
		for gx in [-4.5, 4.5]:
			var post := MeshInstance3D.new()
			var pm := BoxMesh.new()
			pm.size = Vector3(0.4, 3.0, 0.4)
			post.mesh = pm
			var pmt := StandardMaterial3D.new()
			pmt.albedo_color = col
			post.material_override = pmt
			post.position = Vector3(gx, 1.5, gz)
			add_child(post)
		var bar := MeshInstance3D.new()
		var brm := BoxMesh.new()
		brm.size = Vector3(9.4, 0.4, 0.4)
		bar.mesh = brm
		var bmt := StandardMaterial3D.new()
		bmt.albedo_color = col
		bar.material_override = bmt
		bar.position = Vector3(0, 3.0, gz)
		add_child(bar)
	_player.position = Vector3(0.0, 0.0, 10.0)
	var n := _bots.size()
	for i in n:
		var b: Node3D = _bots[i]
		b.position = Vector3(-14.0 + 28.0 * float(i + 1) / float(n + 1), 0.0, -10.0 - float(i % 3) * 3.0)
		b.no_attack = true
		b.target = _ball


func _football_tick(delta: float, bots: Array) -> void:
	_mode_t -= delta
	_fb_cd = maxf(_fb_cd - delta, 0.0)
	_extra = "  Kamu %d - %d Komputer  %ds" % [_fb_you, _fb_cpu, maxi(ceili(_mode_t), 0)]
	for b in bots:
		b.target = _ball
		b.no_attack = true
	var fighters: Array = bots.duplicate()
	fighters.append(_player)
	if _fb_cd <= 0.0:
		for f in fighters:
			var d: Vector3 = _ball.position - f.global_position
			d.y = 0.0
			if d.length() < 1.9:
				var dir := d.normalized()
				var power := 9.0
				if f == _player:
					power = 17.0 if _player._attack_left > 0.0 else 9.0
				else:
					dir = (Vector3(0, 0, 27.0) - _ball.position)
					dir.y = 0.0
					dir = dir.normalized().rotated(Vector3.UP, randf_range(-0.3, 0.3))
					power = 11.0
				_fb_v = dir * power
				_fb_cd = 0.35
				Fx.spark(self, _ball.position, Color(1, 1, 1), 8, 4.0)
				break
	_ball.position += _fb_v * delta
	_fb_v *= pow(0.45, delta)
	_ball.rotation.x += _fb_v.z * delta * 0.5
	_ball.rotation.z -= _fb_v.x * delta * 0.5
	var bp := _ball.position
	if absf(bp.x) > 26.0:
		_fb_v.x = -_fb_v.x * 0.8
		_ball.position.x = clampf(bp.x, -26.0, 26.0)
	if absf(bp.z) > 27.0:
		if absf(bp.x) < 4.5:
			if bp.z < 0.0:
				_fb_you += 1
			else:
				_fb_cpu += 1
			_show_banner("GOL!", 1.4)
			Fx.confetti(self, Vector3(bp.x, 2.0, signf(bp.z) * 26.0))
			_ball.position = Vector3(0, 1.0, 0)
			_fb_v = Vector3.ZERO
			_fb_cd = 1.0
		else:
			_fb_v.z = -_fb_v.z * 0.8
			_ball.position.z = clampf(bp.z, -27.0, 27.0)
	if _fb_you >= 3:
		_finish(true, "Menang %d - %d" % [_fb_you, _fb_cpu])
	elif _fb_cpu >= 3:
		_finish(false, "Kalah %d - %d" % [_fb_you, _fb_cpu])
	elif _mode_t <= 0.0:
		_finish(_fb_you > _fb_cpu, "Skor akhir %d - %d" % [_fb_you, _fb_cpu])
