extends Node3D
# World Forge v0.1: jalan, ngobrol sama NPC, tambang pohon/batu, lawan slime.

const SPEED := 6.0
const REACH := 2.4
const STICK_RADIUS := 110.0
const BOUND := 22.0
const RESPAWN := 8.0
const LOOK_SPEED := 0.006  # radian per piksel geser
const TAP_SLOP := 20.0  # geser lebih dari ini = putar kamera, bukan ketuk
# [jenis hitungan, jumlah, teks]
const QUESTS := [
	["kayu", 3, "Kumpulkan kayu"],
	["batu", 3, "Tambang batu"],
	["slime", 2, "Kalahkan slime"],
]

var player: Node3D
var npc: Node3D
var camera: Camera3D
var targets: Array[Dictionary] = []  # pohon, batu, slime
var inv := {"kayu": 0, "batu": 0, "slime": 0}
var quest := 0
var accepted := false
var hp := 10
var cooldown := 0.0
var walk := 0.0
var stick := Vector2.ZERO
var stick_id := -1
var stick_origin := Vector2.ZERO
var info: Label
var toast: Label
var knob: Panel
var base: Panel
var yaw := 0.0
var pitch := -0.4
var zoom := 9.0
var fingers := {}  # jari kamera: index -> {pos, moved}

func _ready() -> void:
	_world()
	player = _character(Color(0.2, 0.5, 0.9))
	npc = _character(Color(0.8, 0.6, 0.2))
	npc.position = Vector3(0, 0, -4)
	var tag := Label3D.new()
	tag.text = "Pandai Besi"
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.position.y = 2.6
	tag.font_size = 64
	npc.add_child(tag)
	for p in [Vector3(-7, 0, -3), Vector3(-10, 0, 2), Vector3(-8, 0, 7), Vector3(-13, 0, -6)]:
		_spawn("kayu", p)
	for p in [Vector3(8, 0, -3), Vector3(11, 0, 3), Vector3(7, 0, 8), Vector3(13, 0, -7)]:
		_spawn("batu", p)
	for p in [Vector3(-3, 0, -15), Vector3(4, 0, -17), Vector3(0, 0, -20)]:
		_spawn("slime", p)
	camera = Camera3D.new()
	add_child(camera)
	_hud()
	_say("Dekati Pandai Besi, ketuk kanan = aksi, geser = putar kamera.")

func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material = mat
	m.mesh = mesh
	m.position = pos
	parent.add_child(m)
	return m

func _character(shirt: Color) -> Node3D:
	var c := Node3D.new()
	add_child(c)
	var skin := Color(0.95, 0.8, 0.45)
	_box(c, Vector3(0.9, 0.9, 0.45), Vector3(0, 1.3, 0), shirt)
	_box(c, Vector3(0.55, 0.55, 0.55), Vector3(0, 2.05, 0), skin)
	for x in [-0.11, 0.11]:
		_box(c, Vector3(0.08, 0.1, 0.02), Vector3(x, 2.1, 0.285), Color.BLACK)
	# urutan: tangan kiri, tangan kanan, kaki kiri, kaki kanan
	var limbs: Array[Node3D] = []
	for l in [[-0.66, 1.7, skin], [0.66, 1.7, skin], [-0.23, 0.85, Color(0.2, 0.25, 0.3)], [0.23, 0.85, Color(0.2, 0.25, 0.3)]]:
		var pivot := Node3D.new()
		pivot.position = Vector3(l[0], l[1], 0)
		c.add_child(pivot)
		_box(pivot, Vector3(0.4, 0.85, 0.42), Vector3(0, -0.42, 0), l[2])
		limbs.append(pivot)
	c.set_meta("limbs", limbs)
	return c

func _world() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.5, 0.75, 0.95)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.6, 0.65)
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	add_child(sun)
	_box(self, Vector3(BOUND * 2 + 2, 1, BOUND * 2 + 2), Vector3(0, -0.5, 0), Color(0.35, 0.65, 0.3))

func _spawn(kind: String, pos: Vector3) -> void:
	var n := Node3D.new()
	n.position = pos
	add_child(n)
	match kind:
		"kayu":
			_box(n, Vector3(0.6, 2.2, 0.6), Vector3(0, 1.1, 0), Color(0.45, 0.28, 0.15))
			_box(n, Vector3(2.2, 1.4, 2.2), Vector3(0, 2.7, 0), Color(0.15, 0.45, 0.18))
		"batu":
			_box(n, Vector3(1.6, 1.1, 1.3), Vector3(0, 0.55, 0), Color(0.5, 0.5, 0.55))
			_box(n, Vector3(0.8, 0.6, 0.8), Vector3(0.3, 1.3, 0), Color(0.6, 0.6, 0.65))
		"slime":
			_box(n, Vector3(1.2, 0.9, 1.2), Vector3(0, 0.45, 0), Color(0.3, 0.9, 0.5))
			for x in [-0.25, 0.25]:
				_box(n, Vector3(0.16, 0.2, 0.04), Vector3(x, 0.55, 0.62), Color.BLACK)
	targets.append({"kind": kind, "node": n, "home": pos, "hp": 3, "dead": 0.0, "bite": 0.0})

func _panel(layer: Node, size: float, alpha: float) -> Panel:
	var p := Panel.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(1, 1, 1, alpha)
	s.set_corner_radius_all(int(size / 2))
	p.add_theme_stylebox_override("panel", s)
	p.size = Vector2(size, size)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.visible = false
	layer.add_child(p)
	return p

func _label(layer: Node, preset: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", 32)
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	layer.add_child(l)
	l.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, 24)
	return l

func _hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	info = _label(layer, Control.PRESET_TOP_LEFT)
	toast = _label(layer, Control.PRESET_CENTER_BOTTOM)
	toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast.grow_vertical = Control.GROW_DIRECTION_BEGIN
	base = _panel(layer, STICK_RADIUS * 2, 0.2)
	knob = _panel(layer, 90, 0.6)

func _say(text: String) -> void:
	toast.text = text

# Kiri = stik jalan. Jari lain: geser = putar kamera, cubit = zoom, ketuk = aksi.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if stick_id == -1 and event.position.x < get_viewport().get_visible_rect().size.x / 2:
				stick_id = event.index
				stick_origin = event.position
				base.position = stick_origin - base.size / 2
				knob.position = stick_origin - knob.size / 2
				base.show()
				knob.show()
			else:
				fingers[event.index] = {"pos": event.position, "moved": 0.0}
		elif event.index == stick_id:
			stick_id = -1
			stick = Vector2.ZERO
			base.hide()
			knob.hide()
		elif fingers.has(event.index):
			if fingers[event.index].moved < TAP_SLOP and not event.canceled:
				act()
			fingers.erase(event.index)
	elif event is InputEventScreenDrag:
		if event.index == stick_id:
			var d: Vector2 = (event.position - stick_origin).limit_length(STICK_RADIUS)
			stick = d / STICK_RADIUS
			knob.position = stick_origin + d - knob.size / 2
		elif fingers.has(event.index):
			_look(event.index, event.position)

func _look(id: int, pos: Vector2) -> void:
	var f: Dictionary = fingers[id]
	var d: Vector2 = pos - f.pos
	f.moved += d.length()
	if fingers.size() == 1:
		yaw -= d.x * LOOK_SPEED
		pitch = clampf(pitch - d.y * LOOK_SPEED, -1.3, -0.08)
	else:
		for other in fingers:
			if other != id:
				var o: Vector2 = fingers[other].pos
				zoom = clampf(zoom * o.distance_to(f.pos) / maxf(o.distance_to(pos), 1.0), 4.0, 18.0)
				fingers[other].moved = TAP_SLOP
				f.moved = maxf(f.moved, TAP_SLOP)
				break
	f.pos = pos

func _camera() -> void:
	var head := player.position + Vector3(0, 2, 0)
	camera.position = head + Basis.from_euler(Vector3(pitch, yaw, 0)) * Vector3(0, 0, zoom)
	camera.rotation = Vector3(pitch, yaw, 0)

# Satu tombol: ngobrol kalau dekat NPC, selain itu pukul target terdekat.
func act() -> void:
	if cooldown > 0:
		return
	cooldown = 0.45
	if player.position.distance_to(npc.position) < REACH:
		_talk()
		return
	var best := {}
	var best_d := REACH
	for t in targets:
		var d: float = player.position.distance_to(t.node.position)
		if t.dead <= 0 and d < best_d:
			best = t
			best_d = d
	var arm: Node3D = player.get_meta("limbs")[1]
	arm.rotation.x = -2.2
	create_tween().tween_property(arm, "rotation:x", 0.0, 0.3)
	if best.is_empty():
		return
	var to: Vector3 = best.node.position - player.position
	player.rotation.y = atan2(to.x, to.z)
	best.hp -= 1
	var n: Node3D = best.node
	n.scale = Vector3.ONE * 0.8
	create_tween().tween_property(n, "scale", Vector3.ONE, 0.2)
	if best.hp <= 0:
		best.dead = RESPAWN
		n.hide()
		# slime hanya dihitung selama quest slime aktif
		if best.kind != "slime" or (accepted and quest == 2):
			inv[best.kind] += 1
		_say("+1 %s" % best.kind)

func _talk() -> void:
	if quest >= QUESTS.size():
		_say("Pandai Besi: Semua tugas selesai. Bengkel segera dibuka!")
		return
	var q: Array = QUESTS[quest]
	if not accepted:
		accepted = true
		_say("Pandai Besi: %s (%d)." % [q[2], q[1]])
	elif inv[q[0]] >= q[1]:
		inv[q[0]] -= q[1]
		quest += 1
		accepted = false
		hp = 10
		_say("Pandai Besi: Bagus! Ketuk lagi untuk tugas berikutnya.")
	else:
		_say("Pandai Besi: Belum cukup.")

func _blocked(pos: Vector3) -> bool:
	if pos.distance_to(npc.position) < 0.9:
		return true
	for t in targets:
		if t.dead <= 0 and t.kind != "slime" and pos.distance_to(t.node.position) < 1.1:
			return true
	return false

func _process(delta: float) -> void:
	cooldown -= delta
	var dir := Vector3(stick.x, 0, stick.y).rotated(Vector3.UP, yaw)
	var move := dir * SPEED * delta
	# per sumbu supaya bisa meluncur di samping rintangan
	for step in [Vector3(move.x, 0, 0), Vector3(0, 0, move.z)]:
		var next: Vector3 = (player.position + step).clamp(Vector3(-BOUND, 0, -BOUND), Vector3(BOUND, 0, BOUND))
		if not _blocked(next) or _blocked(player.position):
			player.position = next
	var limbs: Array[Node3D] = player.get_meta("limbs")
	if stick.length() > 0.1:
		player.rotation.y = atan2(dir.x, dir.z)
		walk += delta * 10.0
	var swing := sin(walk) * 0.7 if stick.length() > 0.1 else 0.0
	limbs[0].rotation.x = swing
	limbs[2].rotation.x = -swing
	limbs[3].rotation.x = swing

	for t in targets:
		var n: Node3D = t.node
		if t.dead > 0:
			t.dead -= delta
			if t.dead <= 0:
				t.hp = 3
				n.position = t.home
				n.show()
			continue
		if t.kind != "slime":
			continue
		var to: Vector3 = player.position - n.position
		var goal: Vector3 = player.position if to.length() < 7.0 else t.home
		if n.position.distance_to(goal) > 1.2:
			n.position = n.position.move_toward(goal, 2.5 * delta)
			n.rotation.y = atan2(goal.x - n.position.x, goal.z - n.position.z)
		t.bite -= delta
		if to.length() < 1.4 and t.bite <= 0:
			t.bite = 1.2
			hp -= 1
			if hp <= 0:
				hp = 10
				player.position = Vector3.ZERO
				_say("Kamu pingsan. Kembali ke desa.")

	_camera()
	var task := "Semua quest selesai"
	if quest < QUESTS.size():
		var q: Array = QUESTS[quest]
		task = "%s: %d/%d" % [q[2], mini(inv[q[0]], q[1]), q[1]] if accepted else "Temui Pandai Besi"
	info.text = "HP %d/10\nKayu %d   Batu %d\n%s" % [hp, inv.kayu, inv.batu, task]
