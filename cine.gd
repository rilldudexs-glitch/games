# Adegan pendek saat bertemu dan mengalahkan boss: layar bioskop, kamera mendekat, ucapan. Ketuk untuk lewati.
extends CanvasLayer

const INTRO := ["Kau dengar lonceng itu? Giliranmu dipanggil.", "Gerobak ini tidak pernah kosong... naiklah.", "Napasmu harum. Tempat tumbuh yang bagus.",
	"Satu lagi yang datang membawa janji?", "Sebut namaku... kalau kau masih bisa membacanya.", "Berlututlah. Kebenaran di sini sudah ditulis.",
	"Tungku ini lapar akan baja buatanmu.", "Semua yang tenggelam jadi milikku.", "Wajahmu bagus. Boleh kupinjam?", "Akhirnya... sang penempa pulang."]

const HERO := "Ash"
# film pembuka: [lama, judul, narasi, kamera awal, kamera akhir, titik pandang, terang]
const SHOTS := [
	[5.5, "DESA BARA", "Tempat api tempa tidak pernah padam...", Vector3(-14, 24, 34), Vector3(6, 15, 24), Vector3(0, 2, -8), 1.0],
	[5.5, "", "...sampai suatu malam, batu mulai tumbuh di tubuh orang-orang.", Vector3(52, 6, 2), Vector3(60, 4, -1), Vector3(72, 1.5, 0), 0.55],
	[6.5, "", "Di malam yang sama, sepotong bara jatuh dari langit.", Vector3(8, 6, 16), Vector3(5, 3, 11), Vector3(0, 2, 3), 0.55],
	[5.5, "ASH", "Dari bara itu, seorang anak manusia membuka mata.", Vector3(2.5, 1.2, 6.5), Vector3(1.6, 2.2, 7.5), Vector3(0, 1.1, 3), 0.8],
	[6.0, "Master Brom", "\"Kau bisa memegang palu, " + HERO + "? Kalau begitu, desa ini masih punya harapan.\"", Vector3(3, 4.5, 9), Vector3(4.5, 3.2, 0), Vector3(0.5, 1.6, -8), 1.0],
]
var shot := -1  # -1 = adegan boss
var _ember := MeshInstance3D.new()
var _skip := Button.new()

var active := false
static var off := false  # dimatikan oleh tes
var seen := {}  # boss yang intronya sudah diputar sesi ini
var main: Node
var boss: Dictionary
var ending := false
var clock := 0.0
var length := 0.0
var _hidden: Array = []
var _name := Label.new()
var _line := Label.new()

func _init(game: Node) -> void:
	main = game
	layer = 60
	visible = false
	process_priority = 10  # sesudah main.gd, supaya kamera adegan yang menang
	var screen := Control.new()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.gui_input.connect(func(e: InputEvent) -> void:
		if clock > 0.6 and e is InputEventMouseButton and e.pressed:  # sentuhan HP ikut jadi klik
			if shot >= 0 and shot < SHOTS.size() - 1:
				_shot(shot + 1)
			else:
				stop())
	add_child(screen)
	for top in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		bar.offset_top = 0.0 if top else -150.0
		bar.offset_bottom = 90.0 if top else 0.0
		screen.add_child(bar)
	for pair in [[_name, 44, Color(1.0, 0.78, 0.25), -215.0], [_line, 26, Color.WHITE, -100.0]]:
		var l: Label = pair[0]
		l.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		l.offset_top = pair[3]
		l.offset_bottom = pair[3] + 60.0
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", pair[1])
		l.add_theme_color_override("font_color", pair[2])
		l.add_theme_constant_override("outline_size", 10)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		screen.add_child(l)
	_skip.text = "LEWATI"
	_skip.add_theme_font_size_override("font_size", 24)
	_skip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_skip.position = Vector2(-180, 18)
	_skip.custom_minimum_size = Vector2(150, 54)
	_skip.pressed.connect(stop)
	screen.add_child(_skip)
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	var fire := StandardMaterial3D.new()
	fire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fire.albedo_color = Color(1.0, 0.65, 0.2)
	ball.material = fire
	_ember.mesh = ball
	_ember.visible = false

func play(t: Dictionary, line: String, last: bool) -> void:
	if off or active:
		return
	shot = -1
	boss = t
	ending = last
	clock = 0.0
	length = 3.6
	_name.text = t.name + (" tumbang" if last else "")
	_line.text = "\"%s\"" % line
	_line.visible_ratio = 0.0
	_show()

func opening() -> void:
	if off or active:
		return
	if not _ember.is_inside_tree():
		main.add_child(_ember)
	clock = 0.0
	_show()
	_shot(0)

func _shot(i: int) -> void:
	shot = i
	clock = 0.0
	length = SHOTS[i][0]
	_name.text = SHOTS[i][1]
	_line.text = SHOTS[i][2]
	_line.visible_ratio = 0.0

func _show() -> void:
	active = true
	visible = true
	_skip.visible = true
	_hidden = main.get_children().filter(func(c: Node) -> bool: return c is CanvasLayer and c != self and c.visible)
	for c: CanvasLayer in _hidden:
		c.visible = false

func stop() -> void:
	active = false
	visible = false
	for c: CanvasLayer in _hidden:
		c.visible = true
	if shot >= 0:
		shot = -1
		_ember.visible = false
		var p: Node3D = main.player
		p.visible = true
		p.position = main.SPAWN
		p.rotation = Vector3(0, PI, 0)
		main.env.adjustment_brightness = 1.0
	elif ending:
		boss.node.hide()
		boss.fall = 0.0

func _process(delta: float) -> void:
	if not active:
		return
	clock += delta
	if shot >= 0:
		_opening(delta)
		return
	var n: Node3D = boss.node
	if not is_instance_valid(n) or clock >= length:
		stop()
		return
	_line.visible_ratio = clampf((clock - 0.4) / 1.6, 0.0, 1.0)
	main._stream(delta)
	var to: Vector3 = main.player.position - n.position
	to.y = 0
	to = to.normalized() if to.length() > 0.1 else Vector3.BACK
	var k := smoothstep(0.0, 1.0, clock / length)
	var camera: Camera3D = main.camera
	camera.position = n.position + to.rotated(Vector3.UP, lerpf(0.5, -0.15, k)) * lerpf(12.0, 8.0, k) + Vector3(0, lerpf(2.2, 3.4, k), 0)
	camera.look_at(n.position + Vector3(0, lerpf(3.0, 1.2, k) if ending else 2.8, 0))
	if ending:
		if boss.get("fall", 0.0) > 0:
			main._ragdoll(boss, delta * 0.55)  # gerak lambat
		return
	n.rotation.y = lerp_angle(n.rotation.y, atan2(to.x, to.z), minf(delta * 6.0, 1.0))
	main._enemy_anim(boss, delta, false, false)
	var roar := smoothstep(0.8, 1.6, clock) * (1.0 - smoothstep(2.8, 3.4, clock))
	boss.rig.rotation.x -= 0.28 * roar
	for a: Array in boss.arms:
		a[0].rotation.x -= 2.4 * roar
	if boss.head:
		boss.head.rotation.x -= 0.4 * roar
	camera.position += Vector3(randf() - 0.5, randf() - 0.5, 0) * 0.12 * roar

func _opening(delta: float) -> void:
	if clock >= length:
		if shot == SHOTS.size() - 1:
			stop()
			return
		_shot(shot + 1)
	var row: Array = SHOTS[shot]
	var k := smoothstep(0.0, 1.0, clock / length)
	var camera: Camera3D = main.camera
	camera.position = (row[3] as Vector3).lerp(row[4], k)
	camera.look_at(row[5])
	main.env.adjustment_brightness = move_toward(main.env.adjustment_brightness, row[6], delta * 0.8)
	_line.visible_ratio = clampf((clock - 0.3) / 2.2, 0.0, 1.0)
	var p: Node3D = main.player
	var spawn: Vector3 = main.SPAWN
	p.position = Vector3(62, 0, 0) if shot == 1 else spawn  # adegan gua: dunia dimuat dari posisi pemain
	main._stream(delta)
	p.position = spawn if shot != 1 else p.position
	p.rotation = Vector3.ZERO
	p.visible = shot >= 3
	_ember.visible = shot == 2
	if shot == 2:  # bara jatuh dari langit lalu meledak terang
		var fall := clampf(clock / 4.5, 0.0, 1.0)
		_ember.position = (spawn + Vector3(-18, 30, -10)).lerp(spawn + Vector3(0, 0.5, 0), fall * fall)
		_ember.scale = Vector3.ONE * (1.0 + maxf(clock - 4.5, 0.0) * 5.0)
		if clock > 4.5:
			main.env.adjustment_brightness = 1.25 - (clock - 4.5) * 0.25
	elif shot == 3:  # terbaring, lalu bangkit
		var up := smoothstep(1.2, 3.4, clock)
		p.rotation.x = lerpf(-PI / 2, 0.0, up)
		p.position.y = 0.3 * (1.0 - up)
	elif shot == 4:  # berjalan ke bengkel
		var walked := minf(clock / 4.5, 1.0)
		p.position = spawn.lerp(Vector3(1.2, 0, -6.0), walked)
		p.rotation.y = PI
		p.animate(delta, walked < 1.0)
		return
	p.animate(delta, false)
