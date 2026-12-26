extends Node3D
# World Forge v0.2: Desa Bara, quest Master Brom, tambang, slime, kostum.

const Character := preload("res://character.gd")
const World := preload("res://world.gd")
const SPEED := 6.0
const REACH := 2.4
const STICK_RADIUS := 110.0
const BOUND := 22.0
const RESPAWN := 8.0
const LOOK_SPEED := 0.006  # radian per piksel geser
const TAP_SLOP := 20.0  # geser lebih dari ini = putar kamera, bukan ketuk
# [jenis hitungan, jumlah, teks]
const QUESTS := [
	["kayu", 3, "Kumpulkan kayu", "Tungkuku kedinginan. Bawakan 3 kayu dari Hutan Barat."],
	["batu", 3, "Tambang batu", "Baja bagus butuh batu keras. Ayunkan beliungmu, 3 batu!"],
	["slime", 2, "Kalahkan slime", "Slime di Rawa Utara mengganggu jalur pedagang. Habisi 2."],
]

var player: Character
var npc: Character
var solids: Array = []  # [posisi, radius]
var outfit := 0
var pending := {}  # target yang akan kena saat hantaman
var shake := 0.0
var npc_clock := 0.0
var wardrobe: Control
var wardrobe_button: Button
var camera: Camera3D
var targets: Array[Dictionary] = []  # pohon, batu, slime
var inv := {"kayu": 0, "batu": 0, "slime": 0}
var quest := 0
var accepted := false
var hp := 10
var cooldown := 0.0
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
	solids = World.build(self, BOUND)
	player = Character.new()
	add_child(player)
	player.dress(Character.OUTFITS[outfit])
	player.position = Vector3(0, 0, 2)
	player.rotation.y = PI
	_master()
	for p in [Vector3(-7, 0, -3), Vector3(-10, 0, 2), Vector3(-8, 0, 7), Vector3(-13, 0, -6)]:
		_spawn("kayu", p)
	for p in [Vector3(8, 0, -3), Vector3(11, 0, 3), Vector3(7, 0, 8), Vector3(13, 0, -7)]:
		_spawn("batu", p)
	for p in [Vector3(-3, 0, -15), Vector3(4, 0, -17), Vector3(0, 0, -20)]:
		_spawn("slime", p)
	camera = Camera3D.new()
	add_child(camera)
	_hud()
	_say("Temui Master Brom di bengkel. Ketuk kanan = aksi.")

# Master Brom: pandai besi berjanggut putih, sibuk menempa saat tidak diajak bicara.
func _master() -> void:
	npc = Character.new()
	add_child(npc)
	npc.dress({"shirt": Color(0.55, 0.18, 0.12), "pants": Color(0.2, 0.18, 0.18), "trim": Color(0.3, 0.2, 0.12), "hat": "", "cape": false, "aura": 0}, Color(0.8, 0.6, 0.4))
	var white := Color(0.92, 0.92, 0.9)
	var head: Node3D = npc.body.get_child(2)
	_box(head, Vector3(0.6, 0.3, 0.12), Vector3(0, 0.02, 0.28), white)
	_box(head, Vector3(0.36, 0.22, 0.1), Vector3(0, -0.2, 0.28), white)
	_box(head, Vector3(0.6, 0.1, 0.6), Vector3(0, 0.6, 0), white)
	_box(npc.body, Vector3(0.7, 0.85, 0.05), Vector3(0, 0.25, 0.26), Color(0.35, 0.24, 0.14))
	npc.hold("palu")
	npc.position = Vector3(0, 0, -4)
	npc.scale = Vector3.ONE * 1.15
	var tag := Label3D.new()
	tag.text = "Master Brom\nPandai Besi Desa Bara"
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.position.y = 3.0
	tag.font_size = 48
	tag.outline_size = 16
	tag.modulate = Color(1.0, 0.75, 0.3)
	npc.add_child(tag)

func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	return Character.box(parent, size, pos, color)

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
	_wardrobe(layer)
	base = _panel(layer, STICK_RADIUS * 2, 0.2)
	knob = _panel(layer, 90, 0.6)

func _button(text: String, color: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 76)
	b.add_theme_font_size_override("font_size", 30)
	b.add_theme_color_override("font_color", color)
	b.focus_mode = Control.FOCUS_NONE
	return b

func _wardrobe(layer: CanvasLayer) -> void:
	wardrobe_button = _button("Kostum", Color.WHITE)
	wardrobe_button.custom_minimum_size.x = 190
	layer.add_child(wardrobe_button)
	wardrobe_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	wardrobe_button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var list := VBoxContainer.new()
	list.custom_minimum_size.x = 440
	list.visible = false
	layer.add_child(list)
	list.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	list.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	list.position.y = 112
	wardrobe = list
	for i in Character.OUTFITS.size():
		var o: Dictionary = Character.OUTFITS[i]
		var b := _button("%s  [%s]" % [o.name, o.rarity], o.color)
		b.pressed.connect(wear.bind(i))
		list.add_child(b)
	wardrobe_button.pressed.connect(func() -> void: wardrobe.visible = not wardrobe.visible)

func wear(i: int) -> void:
	outfit = i
	player.swing = -1.0
	pending = {}
	player.dress(Character.OUTFITS[i])
	wardrobe.hide()
	_say("%s (%s) dipakai." % [Character.OUTFITS[i].name, Character.OUTFITS[i].rarity])

func _say(text: String) -> void:
	toast.text = text

# Kiri = stik jalan. Jari lain: geser = putar kamera, cubit = zoom, ketuk = aksi.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if wardrobe_button.get_global_rect().has_point(event.position) or (wardrobe.visible and wardrobe.get_global_rect().has_point(event.position)):
				return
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

# Satu tombol: ngobrol kalau dekat Master Brom, selain itu ayunkan alat.
func act() -> void:
	if cooldown > 0 or player.swing >= 0:
		return
	if player.position.distance_to(npc.position) < REACH:
		cooldown = 0.45
		_talk()
		return
	var best := {}
	var best_d := REACH
	for t in targets:
		var d: float = player.position.distance_to(t.node.position)
		if t.dead <= 0 and d < best_d:
			best = t
			best_d = d
	if best.is_empty():
		return
	var to: Vector3 = best.node.position - player.position
	player.rotation.y = atan2(to.x, to.z)
	pending = best
	player.hold("beliung" if best.kind == "batu" else "kapak")
	player.start_swing()

# Kerusakan baru dihitung saat alat benar-benar menghantam.
func _impact() -> void:
	var best := pending
	pending = {}
	if best.is_empty() or best.dead > 0 or player.position.distance_to(best.node.position) > REACH + 0.5:
		return
	best.hp -= 1
	shake = 0.25
	var n: Node3D = best.node
	_debris(n.position.lerp(player.position, 0.35) + Vector3(0, 0.8, 0), {"kayu": Color(0.6, 0.4, 0.2), "batu": Color(0.75, 0.75, 0.8), "slime": Color(0.4, 1.0, 0.6)}[best.kind])
	n.scale = Vector3(1.15, 0.75, 1.15)
	create_tween().tween_property(n, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK)
	if best.hp <= 0:
		best.dead = RESPAWN
		n.hide()
		# slime hanya dihitung selama quest slime aktif
		if best.kind != "slime" or (accepted and quest == 2):
			inv[best.kind] += 1
		_say("+1 %s" % best.kind)

func _debris(pos: Vector3, color: Color) -> void:
	for i in 8:
		var bit := _box(self, Vector3.ONE * randf_range(0.1, 0.22), pos, color)
		var fly := pos + Vector3(randf_range(-1.2, 1.2), randf_range(-0.6, 1.0), randf_range(-1.2, 1.2))
		var tw := bit.create_tween()
		tw.tween_property(bit, "position", fly, 0.3).set_ease(Tween.EASE_OUT)
		tw.tween_property(bit, "scale", Vector3.ZERO, 0.2)
		tw.tween_callback(bit.queue_free)

func _talk() -> void:
	if quest >= QUESTS.size():
		_say("Master Brom: Tanganmu sudah layak menempa. Bengkelku segera dibuka!")
		return
	var q: Array = QUESTS[quest]
	if not accepted:
		accepted = true
		_say("Master Brom: %s" % q[3])
	elif inv[q[0]] >= q[1]:
		inv[q[0]] -= q[1]
		quest += 1
		accepted = false
		hp = 10
		_say("Master Brom: Hmph, lumayan juga. Ketuk lagi, Nak.")
	else:
		_say("Master Brom: Apa ini? Belum cukup!")

func _blocked(pos: Vector3) -> bool:
	if pos.distance_to(npc.position) < 0.9:
		return true
	for c in solids:
		if pos.distance_to(c[0]) < c[1]:
			return true
	for t in targets:
		if t.dead <= 0 and t.kind != "slime" and pos.distance_to(t.node.position) < 1.1:
			return true
	return false

func _process(delta: float) -> void:
	cooldown -= delta
	var dir := Vector3(stick.x, 0, stick.y).rotated(Vector3.UP, yaw)
	# berhenti di tempat selama mengayun
	var move := dir * SPEED * delta if player.swing < 0 else Vector3.ZERO
	# per sumbu supaya bisa meluncur di samping rintangan
	for step in [Vector3(move.x, 0, 0), Vector3(0, 0, move.z)]:
		var next: Vector3 = (player.position + step).clamp(Vector3(-BOUND, 0, -BOUND), Vector3(BOUND, 0, BOUND))
		if not _blocked(next) or _blocked(player.position):
			player.position = next
	var moving: bool = move.length() > 0.01
	if moving:
		player.rotation.y = lerp_angle(player.rotation.y, atan2(dir.x, dir.z), minf(delta * 14.0, 1.0))
	if player.animate(delta, moving):
		_impact()
	_master_idle(delta)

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
	shake = maxf(shake - delta, 0.0)
	camera.position += Vector3(randf() - 0.5, randf() - 0.5, 0) * shake * 0.6
	var task := "Semua quest selesai"
	if quest < QUESTS.size():
		var q: Array = QUESTS[quest]
		task = "%s: %d/%d" % [q[2], mini(inv[q[0]], q[1]), q[1]] if accepted else "Temui Master Brom"
	info.text = "HP %d/10\nKayu %d   Batu %d\n%s" % [hp, inv.kayu, inv.batu, task]

# Menempa di landasan; berbalik menghadap pemain kalau didekati.
func _master_idle(delta: float) -> void:
	var near := player.position.distance_to(npc.position) < 4.0
	npc_clock -= delta
	var to := (player.position if near else Vector3(1.4, 0, -4)) - npc.position
	npc.rotation.y = lerp_angle(npc.rotation.y, atan2(to.x, to.z), minf(delta * 5.0, 1.0))
	if not near and npc_clock <= 0 and npc.swing < 0:
		npc_clock = 1.8
		npc.start_swing()
	if npc.animate(delta, false) and not near:
		_debris(Vector3(1.4, 1.1, -4), Color(1.0, 0.65, 0.15))
