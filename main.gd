extends Node3D
# World Forge v0.3: desa, gua, quest, tas, tempa, save.

const Character := preload("res://character.gd")
const World := preload("res://world.gd")
const Items := preload("res://items.gd")
const Forge := preload("res://forge.gd")
const SPEED := 6.0
const REACH := 2.4
const STICK_RADIUS := 110.0
const BOUND := 22.0
const LOOK_SPEED := 0.006  # radian per piksel geser
const CAVE := Vector3(200, 0, 0)
const PORTAL := Vector3(18, 0, 0)
const CAVE_EXIT := CAVE + Vector3(0, 0, 7)
const ANVIL := Vector3(1.4, 0, -4)

var player: Character
var npc: Character
var solids: Array = []  # [posisi, radius]
var outfit := 0
var pending := {}  # target yang akan kena saat hantaman
var shake := 0.0
var npc_clock := 0.0
var env: Environment
var bag: PanelContainer
var bag_list: VBoxContainer
var bag_tab := "Bahan"
var bag_button: Button
var action_button: Button
var forge: Forge
var camera: Camera3D
var targets: Array[Dictionary] = []  # bahan dan musuh
var inv := {"kayu": 0, "batu": 0, "besi": 0, "emas": 0, "kristal": 0, "inti": 0}
var kills := {"slime": 0, "boss": 0}
var weapons: Array = []
var equipped := -1
var save_path := "user://save.json"
var in_cave := false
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
	for c in get_children():
		if c is WorldEnvironment:
			env = c.environment
	for p in [Vector3(-7, 0, -3), Vector3(-10, 0, 2), Vector3(-8, 0, 7), Vector3(-13, 0, -6)]:
		_spawn("kayu", p)
	for p in [Vector3(8, 0, -3), Vector3(11, 0, 3), Vector3(7, 0, 8), Vector3(13, 0, -7)]:
		_spawn("batu", p)
	for p in [Vector3(-3, 0, -15), Vector3(4, 0, -17), Vector3(0, 0, -20)]:
		_spawn("slime", p)
	for p in [Vector3(-7, 0, 2), Vector3(7, 0, 0), Vector3(-7, 0, -6), Vector3(7, 0, -8)]:
		_spawn("besi", CAVE + p)
	for p in [Vector3(-7, 0, -13), Vector3(7, 0, -15), Vector3(-4, 0, -18)]:
		_spawn("emas", CAVE + p)
	for p in [Vector3(7, 0, -22), Vector3(-7, 0, -23)]:
		_spawn("kristal", CAVE + p)
	_spawn("inti", CAVE + Vector3(0, 0, -30))
	for p in [Vector3(0, 0, -7), Vector3(-3, 0, -14), Vector3(3, 0, -19)]:
		_spawn("golem", CAVE + p)
	_spawn("boss", CAVE + Vector3(0, 0, -26))
	camera = Camera3D.new()
	add_child(camera)
	_load()
	player.dress(Character.OUTFITS[outfit])
	_hud()
	_say("Temui Master Brom di bengkel.")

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
	var enemy: bool = Items.ENEMIES.has(kind)
	match kind:
		"kayu":
			_box(n, Vector3(0.6, 2.2, 0.6), Vector3(0, 1.1, 0), Color(0.45, 0.28, 0.15))
			_box(n, Vector3(2.2, 1.4, 2.2), Vector3(0, 2.7, 0), Color(0.15, 0.45, 0.18))
		"slime":
			_box(n, Vector3(1.2, 0.9, 1.2), Vector3(0, 0.45, 0), Color(0.3, 0.9, 0.5))
			for x in [-0.25, 0.25]:
				_box(n, Vector3(0.16, 0.2, 0.04), Vector3(x, 0.55, 0.62), Color.BLACK)
		"golem", "boss":
			var rock := Color(0.35, 0.33, 0.36) if kind == "golem" else Color(0.18, 0.1, 0.1)
			var eye := Color(0.4, 0.9, 1.0) if kind == "golem" else Color(1.0, 0.4, 0.05)
			_box(n, Vector3(1.3, 1.2, 0.8), Vector3(0, 1.35, 0), rock)
			_box(n, Vector3(0.7, 0.55, 0.6), Vector3(0, 2.23, 0), rock.lightened(0.1))
			for x in [-0.95, 0.95]:
				_box(n, Vector3(0.45, 1.4, 0.5), Vector3(x, 1.15, 0), rock.lightened(0.05))
			for x in [-0.35, 0.35]:
				_box(n, Vector3(0.45, 0.8, 0.5), Vector3(x, 0.4, 0), rock)
				Character.box(n, Vector3(0.14, 0.1, 0.04), Vector3(x * 0.5, 2.28, 0.32), eye, true)
			Character.box(n, Vector3(0.35, 0.35, 0.05), Vector3(0, 1.4, 0.42), eye, true)
			if kind == "boss":
				n.scale = Vector3.ONE * 1.8
		_:
			var c: Color = Items.MATS[kind].color
			_box(n, Vector3(1.6, 1.1, 1.3), Vector3(0, 0.55, 0), Color(0.5, 0.5, 0.55))
			_box(n, Vector3(0.8, 0.6, 0.8), Vector3(0.3, 1.3, 0), Color(0.6, 0.6, 0.65))
			if kind != "batu":
				for q in [Vector3(-0.45, 0.8, 0.66), Vector3(0.45, 0.45, 0.66), Vector3(0.3, 1.45, 0.42), Vector3(-0.81, 0.5, 0), Vector3(0.81, 0.8, -0.2), Vector3(-0.3, 1.15, -0.3)]:
					Character.box(n, Vector3(0.32, 0.32, 0.12), q, c, true)
	var hp_max: int = Items.ENEMIES[kind].hp if enemy else Items.MATS[kind].hp
	targets.append({"kind": kind, "node": n, "home": pos, "enemy": enemy, "size": n.scale, "hp": hp_max, "max": hp_max, "dead": 0.0, "bite": 0.0})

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
	toast = _label(layer, Control.PRESET_CENTER_TOP)
	toast.custom_minimum_size.x = 640
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 24)
	toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	base = _panel(layer, STICK_RADIUS * 2, 0.2)
	knob = _panel(layer, 90, 0.6)

	# tombol HUD ditangani di _input supaya bisa ditekan sambil jalan
	bag_button = _button("Tas", Color.WHITE)
	bag_button.custom_minimum_size = Vector2(190, 90)
	bag_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(bag_button)
	bag_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	bag_button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	action_button = _button("", Color.WHITE)
	action_button.custom_minimum_size = Vector2(230, 230)
	action_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var round_style := StyleBoxFlat.new()
	round_style.bg_color = Color(0.9, 0.45, 0.1, 0.8)
	round_style.set_corner_radius_all(115)
	action_button.add_theme_stylebox_override("normal", round_style)
	layer.add_child(action_button)
	action_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 40)
	action_button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	action_button.grow_vertical = Control.GROW_DIRECTION_BEGIN

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bag = PanelContainer.new()
	bag.custom_minimum_size.x = 760
	bag.hide()
	center.add_child(bag)
	bag_list = VBoxContainer.new()
	bag.add_child(bag_list)
	forge = Forge.new()
	center.add_child(forge)
	forge.done.connect(_forged)
	var solid := StyleBoxFlat.new()
	solid.bg_color = Color(0.1, 0.09, 0.12, 0.97)
	solid.set_corner_radius_all(16)
	solid.set_content_margin_all(16)
	for panel in [bag, forge]:
		panel.add_theme_stylebox_override("panel", solid)

func _button(text: String, color: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 64)
	b.add_theme_font_size_override("font_size", 30)
	b.add_theme_color_override("font_color", color)
	b.focus_mode = Control.FOCUS_NONE
	return b

func open_bag(tab: String) -> void:
	bag_tab = tab
	for c in bag_list.get_children():
		bag_list.remove_child(c)
		c.queue_free()
	var row := HBoxContainer.new()
	bag_list.add_child(row)
	for t in ["Bahan", "Senjata", "Kostum"]:
		var b := _button(t, Color(1.0, 0.8, 0.3) if t == tab else Color.WHITE)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(open_bag.bind(t))
		row.add_child(b)
	var close := _button("Tutup", Color(1, 0.6, 0.6))
	close.pressed.connect(bag.hide)
	row.add_child(close)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 470
	bag_list.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	match tab:
		"Bahan":
			for k in Items.MATS:
				var m: Dictionary = Items.MATS[k]
				var l := Label.new()
				l.text = "  %s  x%d   [%s]" % [m.name, inv[k], Items.RARITY[m.tier]]
				l.add_theme_font_size_override("font_size", 32)
				l.add_theme_color_override("font_color", Items.COLOR[m.tier])
				rows.add_child(l)
		"Senjata":
			if weapons.is_empty():
				var l := Label.new()
				l.text = "  Belum ada. Tempa di landasan Master Brom."
				l.add_theme_font_size_override("font_size", 30)
				rows.add_child(l)
			for i in weapons.size():
				var w: Dictionary = weapons[i]
				var mark := "DIPAKAI  " if i == equipped else ""
				var b := _button("%s%s (%s)  DMG %d  [%s]" % [mark, w.name, Items.QUALITY[w.quality][0], w.dmg, Items.RARITY[w.tier]], Items.COLOR[w.tier])
				b.pressed.connect(equip.bind(i))
				rows.add_child(b)
		"Kostum":
			for i in Character.OUTFITS.size():
				var o: Dictionary = Character.OUTFITS[i]
				var b := _button("%s  [%s]" % [o.name, o.rarity], o.color)
				b.pressed.connect(wear.bind(i))
				rows.add_child(b)
	bag.show()
	bag.reset_size()

func equip(i: int) -> void:
	equipped = i
	player.hold("")
	_save()
	open_bag("Senjata")

func wear(i: int) -> void:
	outfit = i
	player.swing = -1.0
	pending = {}
	player.dress(Character.OUTFITS[i])
	bag.hide()
	_save()
	_say("%s (%s) dipakai." % [Character.OUTFITS[i].name, Character.OUTFITS[i].rarity])

func _forged(ores: Array, score: float) -> void:
	for o in ores:
		inv[o] -= 1
	var w: Dictionary = Items.forge(ores, score)
	weapons.append(w)
	if equipped < 0 or w.dmg >= weapons[equipped].dmg:
		equipped = weapons.size() - 1
	player.hold("")
	_save()
	_say("Jadi! %s (%s), DMG %d" % [w.name, Items.QUALITY[w.quality][0], w.dmg])

func _save() -> void:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"inv": inv, "kills": kills, "quest": quest, "accepted": accepted, "weapons": weapons, "equipped": equipped, "outfit": outfit}))

# File bisa rusak atau dari versi lama: nilai yang tidak cocok diabaikan.
func _load() -> void:
	if not FileAccess.file_exists(save_path):
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not d is Dictionary:
		return
	for pair in [[inv, d.get("inv")], [kills, d.get("kills")]]:
		if pair[1] is Dictionary:
			for k in pair[0]:
				pair[0][k] = maxi(int(pair[1].get(k, 0)), 0)
	quest = clampi(int(d.get("quest", 0)), 0, Items.QUESTS.size())
	accepted = d.get("accepted", false) == true
	outfit = clampi(int(d.get("outfit", 0)), 0, Character.OUTFITS.size() - 1)
	if d.get("weapons") is Array:
		for w in d.weapons:
			if w is Dictionary and w.has_all(["name", "ore", "tier", "quality", "dmg"]) and Items.MATS.has(w.ore):
				weapons.append({"name": str(w.name), "ore": w.ore, "tier": clampi(int(w.tier), 0, 4), "quality": clampi(int(w.quality), 0, 2), "dmg": int(w.dmg)})
	equipped = clampi(int(d.get("equipped", -1)), -1, weapons.size() - 1)

func _say(text: String) -> void:
	toast.text = text

# Kiri = stik jalan. Jari lain: geser = putar kamera, cubit = zoom. Aksi lewat tombol.
func _input(event: InputEvent) -> void:
	if bag.visible or forge.visible:
		_release_stick()
		fingers.clear()
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if bag_button.get_global_rect().has_point(event.position):
				_release_stick()
				open_bag(bag_tab)
				return
			if action_button.visible and action_button.get_global_rect().has_point(event.position):
				act()
				return
			if stick_id == -1 and event.position.x < get_viewport().get_visible_rect().size.x / 2:
				stick_id = event.index
				stick_origin = event.position
				base.position = stick_origin - base.size / 2
				knob.position = stick_origin - knob.size / 2
				base.show()
				knob.show()
			else:
				fingers[event.index] = {"pos": event.position}
		elif event.index == stick_id:
			_release_stick()
		else:
			fingers.erase(event.index)
	elif event is InputEventScreenDrag:
		if event.index == stick_id:
			var d: Vector2 = (event.position - stick_origin).limit_length(STICK_RADIUS)
			stick = d / STICK_RADIUS
			knob.position = stick_origin + d - knob.size / 2
		elif fingers.has(event.index):
			_look(event.index, event.position)

func _release_stick() -> void:
	stick_id = -1
	stick = Vector2.ZERO
	base.hide()
	knob.hide()

func _look(id: int, pos: Vector2) -> void:
	var f: Dictionary = fingers[id]
	var d: Vector2 = pos - f.pos
	if fingers.size() == 1:
		yaw -= d.x * LOOK_SPEED
		pitch = clampf(pitch - d.y * LOOK_SPEED, -1.3, -0.08)
	else:
		for other in fingers:
			if other != id:
				var o: Vector2 = fingers[other].pos
				zoom = clampf(zoom * o.distance_to(f.pos) / maxf(o.distance_to(pos), 1.0), 4.0, 18.0)
				break
	f.pos = pos

func _camera() -> void:
	var head := player.position + Vector3(0, 2, 0)
	camera.position = head + Basis.from_euler(Vector3(pitch, yaw, 0)) * Vector3(0, 0, zoom)
	camera.rotation = Vector3(pitch, yaw, 0)
	if in_cave:
		# jangan sampai kamera tembus dinding gua
		camera.position.x = clampf(camera.position.x, CAVE.x - 9.3, CAVE.x + 9.3)
		camera.position.z = clampf(camera.position.z, CAVE.z - 33.0, CAVE.z + 9.3)

func _near(p: Vector3, r := REACH) -> bool:
	return player.position.distance_to(p) < r

func _nearest() -> Dictionary:
	var best := {}
	var best_d := INF
	for t in targets:
		var d: float = player.position.distance_to(t.node.position)
		if t.dead <= 0 and d < best_d and d < (3.6 if t.kind == "boss" else REACH):
			best = t
			best_d = d
	return best

# Apa yang akan dilakukan tombol aksi sekarang.
func context() -> String:
	# landasan dekat dengan Master Brom: yang lebih dekat yang menang
	if _near(npc.position) and player.position.distance_to(npc.position) <= player.position.distance_to(ANVIL):
		return "Bicara"
	var t := _nearest()
	if not t.is_empty():
		return "Serang" if t.enemy else ("Tebang" if t.kind == "kayu" else "Tambang")
	if _near(ANVIL):
		return "Tempa"
	if not in_cave and _near(PORTAL, 3.5):
		return "Masuk Gua"
	if in_cave and _near(CAVE_EXIT):
		return "Keluar"
	return ""

func act() -> void:
	if cooldown > 0 or player.swing >= 0:
		return
	cooldown = 0.3
	match context():
		"Bicara":
			_talk()
		"Tempa":
			if Items.ORES.reduce(func(n: int, o: String) -> int: return n + inv[o], 0) < 3:
				_say("Butuh minimal 3 bahan tambang.")
			else:
				_release_stick()
				forge.open(inv)
		"Masuk Gua":
			travel(true)
		"Keluar":
			travel(false)
		"Serang", "Tebang", "Tambang":
			var best := _nearest()
			var to: Vector3 = best.node.position - player.position
			player.rotation.y = atan2(to.x, to.z)
			pending = best
			if best.enemy and equipped >= 0:
				player.hold("pedang", Items.MATS[weapons[equipped].ore].color)
			else:
				player.hold("kapak" if best.kind == "kayu" or best.enemy else "beliung")
			player.start_swing()

func travel(to_cave: bool) -> void:
	in_cave = to_cave
	pending = {}
	player.swing = -1.0
	player.position = CAVE + Vector3(0, 0, 4) if to_cave else PORTAL + Vector3(-3, 0, 0)
	player.rotation.y = PI
	yaw = 0.0 if to_cave else PI / 2
	env.background_color = Color(0.05, 0.04, 0.07) if to_cave else Color(0.55, 0.76, 0.95)
	env.ambient_light_color = Color(0.35, 0.32, 0.45) if to_cave else Color(0.6, 0.6, 0.65)
	_say("Gua Bara. Hati-hati, ada golem." if to_cave else "Kembali ke Desa Bara.")

# Kerusakan baru dihitung saat alat benar-benar menghantam.
func _impact() -> void:
	var best := pending
	pending = {}
	if best.is_empty() or best.dead > 0 or player.position.distance_to(best.node.position) > 4.0:
		return
	best.hp -= weapons[equipped].dmg if best.enemy and equipped >= 0 else 1
	shake = 0.25
	var n: Node3D = best.node
	var color: Color = Items.MATS[best.kind].color if Items.MATS.has(best.kind) else Color(1.0, 0.8, 0.4)
	_debris(n.position.lerp(player.position, 0.35) + Vector3(0, 0.8, 0), color)
	n.scale = best.size * Vector3(1.15, 0.8, 1.15)
	create_tween().tween_property(n, "scale", best.size, 0.25).set_trans(Tween.TRANS_BACK)
	if best.hp > 0:
		if best.enemy:
			_say("%s %d/%d" % [Items.ENEMIES[best.kind].name, best.hp, best.max])
		return
	best.dead = Items.ENEMIES[best.kind].respawn if best.enemy else 8.0
	n.hide()
	if Items.MATS.has(best.kind):
		inv[best.kind] += 1
		_say("+1 %s" % Items.MATS[best.kind].name)
	elif best.kind == "boss":
		inv.inti += 1
		_count_kill("boss")
		_say("Golem Bara tumbang! +1 Inti Bara")
	else:
		_count_kill(best.kind)
		_say("%s kalah" % Items.ENEMIES[best.kind].name)
	_save()

# musuh hanya dihitung selama quest-nya aktif
func _count_kill(kind: String) -> void:
	if accepted and quest < Items.QUESTS.size() and Items.QUESTS[quest][0] == kind:
		kills[kind] += 1

func count(key: String) -> int:
	if key == "pedang":
		return weapons.size()
	return inv[key] if inv.has(key) else kills.get(key, 0)

func _debris(pos: Vector3, color: Color) -> void:
	for i in 8:
		var bit := _box(self, Vector3.ONE * randf_range(0.1, 0.22), pos, color)
		var fly := pos + Vector3(randf_range(-1.2, 1.2), randf_range(-0.6, 1.0), randf_range(-1.2, 1.2))
		var tw := bit.create_tween()
		tw.tween_property(bit, "position", fly, 0.3).set_ease(Tween.EASE_OUT)
		tw.tween_property(bit, "scale", Vector3.ZERO, 0.2)
		tw.tween_callback(bit.queue_free)

func _talk() -> void:
	if quest >= Items.QUESTS.size():
		_say("Master Brom: Kau sudah jadi pandai besi sejati, Nak.")
		return
	var q: Array = Items.QUESTS[quest]
	if not accepted:
		accepted = true
		_say("Master Brom: %s" % q[3])
	elif count(q[0]) >= q[1]:
		if inv.has(q[0]):
			inv[q[0]] -= q[1]
		quest += 1
		accepted = false
		hp = 10
		_say("Master Brom: Hmph, lumayan juga. Bicara lagi kalau siap.")
	else:
		_say("Master Brom: Apa ini? Belum cukup!")
	_save()

func _blocked(pos: Vector3) -> bool:
	if pos.distance_to(npc.position) < 0.9:
		return true
	for c in solids:
		if pos.distance_to(c[0]) < c[1]:
			return true
	for t in targets:
		if t.dead <= 0 and not t.enemy and pos.distance_to(t.node.position) < 1.1:
			return true
	return false

func _process(delta: float) -> void:
	cooldown -= delta
	var dir := Vector3(stick.x, 0, stick.y).rotated(Vector3.UP, yaw)
	# berhenti di tempat selama mengayun
	var move := dir * SPEED * delta if player.swing < 0 else Vector3.ZERO
	# per sumbu supaya bisa meluncur di samping rintangan
	for step in [Vector3(move.x, 0, 0), Vector3(0, 0, move.z)]:
		var low := CAVE + Vector3(-9, 0, -32) if in_cave else Vector3(-BOUND, 0, -BOUND)
		var high := CAVE + Vector3(9, 0, 9) if in_cave else Vector3(BOUND, 0, BOUND)
		var next: Vector3 = (player.position + step).clamp(low, high)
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
				t.hp = t.max
				n.position = t.home
				n.show()
			continue
		if not t.enemy:
			continue
		var e: Dictionary = Items.ENEMIES[t.kind]
		var boss: bool = t.kind == "boss"
		var to: Vector3 = player.position - n.position
		var goal: Vector3 = player.position if to.length() < 7.0 else t.home
		var gap := 2.0 if boss else 1.2
		if n.position.distance_to(goal) > gap:
			n.position = n.position.move_toward(goal, e.speed * delta)
			n.rotation.y = atan2(goal.x - n.position.x, goal.z - n.position.z)
		t.bite -= delta
		if to.length() < gap + 0.3 and t.bite <= 0 and not bag.visible and not forge.visible:
			t.bite = 1.4
			hp -= e.dmg
			shake = 0.2
			if hp <= 0:
				hp = 10
				travel(false)
				player.position = Vector3(0, 0, 2)
				yaw = 0.0
				_say("Kamu pingsan. Kembali ke desa.")

	_camera()
	shake = maxf(shake - delta, 0.0)
	camera.position += Vector3(randf() - 0.5, randf() - 0.5, 0) * shake * 0.6
	var task := "Semua quest selesai"
	if quest < Items.QUESTS.size():
		var q: Array = Items.QUESTS[quest]
		task = "%s: %d/%d" % [q[2], mini(count(q[0]), q[1]), q[1]] if accepted else "Temui Master Brom"
	info.text = "HP %d/10\n%s" % [hp, task]
	var what := context()
	action_button.text = what
	action_button.visible = what != "" and not bag.visible and not forge.visible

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
