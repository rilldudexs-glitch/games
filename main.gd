extends Node3D
# World Forge v0.4: dunia besar, gua, quest, tas, hotbar, tempa sinematik, save.

const Character := preload("res://character.gd")
const World := preload("res://world.gd")
const Items := preload("res://items.gd")
const Forge := preload("res://forge.gd")
const Tex := preload("res://tex.gd")
const UI := preload("res://ui.gd")
const SPEED := 6.0
const REACH := 2.4
const STICK_RADIUS := 110.0
const LOOK_SPEED := 0.006  # radian per piksel geser
const ANVIL := Vector3(2.4, 0, -9)
const BROM := Vector3(0, 0, -9)
const SPAWN := Vector3(0, 0, 3)
const HP_MAX := 10
const TOOLS := ["beliung", "kapak", "pedang"]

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
var action_icon: Control
var slots: Array[Button] = []
var tool := ""  # alat yang dipegang lewat hotbar
var regions: Array = []
var hud: CanvasLayer
var hp_bar: ProgressBar
var hp_text: Label
var quest_name: Label
var quest_bar: ProgressBar
var quest_text: Label
var level_text: Label
var xp_bar: ProgressBar
var enemy_box: VBoxContainer
var enemy_name: Label
var enemy_bar: ProgressBar
var dialog: PanelContainer
var dialog_text: Label
var toast_time := 0.0
var dialog_time := 0.0
var enemy_time := 0.0
var last_enemy := {}
var cave_mix := 0.0
var action_button: Button
var forge: Forge
var camera: Camera3D
var targets: Array[Dictionary] = []  # bahan dan musuh
var inv := {"kayu": 0, "batu": 0, "besi": 0, "emas": 0, "kristal": 0, "inti": 0}
var kills := {"slime": 0, "boss": 0}
var weapons: Array = []
var equipped := -1
var save_path := "user://save.json"
var quest := 0
var accepted := false
var hp := 10
var player_level := 1
var player_xp := 0
var coins := 0
var stat_points := 0
var stats := {"str": 0, "vit": 0, "agi": 0}
var cooldown := 0.0
var stick := Vector2.ZERO
var stick_id := -1
var stick_origin := Vector2.ZERO
var toast: Label
var knob: Panel
var base: Panel
var yaw := 0.0
var pitch := -0.4
var zoom := 9.0
var fingers := {}  # jari kamera: index -> {pos, moved}

func _ready() -> void:
	_environment()
	var world := World.new(self)
	world.build()
	solids = world.solids
	regions = world.regions
	player = Character.new()
	add_child(player)
	player.position = SPAWN
	player.rotation.y = PI
	_master()
	for p in [[-30, -5], [-34, 8], [-39, -6], [-33, -12], [-44, 6], [-46, -6], [-38, 12], [-50, -2]]:
		_spawn("kayu", Vector3(p[0], 0, p[1]))
	for p in [[15, -8], [18, 6], [23, -9], [26, 8], [29, -8], [14, 8]]:
		_spawn("batu", Vector3(p[0], 0, p[1]))
	for p in [[-6, -36], [5, -39], [0, -45], [-10, -44]]:
		_spawn("slime", Vector3(p[0], 0, p[1]))
	for p in [[40, 7], [44, -7], [50, 7], [53, -6]]:
		_spawn("besi", Vector3(p[0], 0, p[1]))
	for p in [[56, 7], [60, -7], [63, 6]]:
		_spawn("emas", Vector3(p[0], 0, p[1]))
	for p in [[66, -7], [69, 8]]:
		_spawn("kristal", Vector3(p[0], 0, p[1]))
	_spawn("inti", Vector3(79, 0, -5))
	for p in [[46, 0], [58, 2], [66, 0]]:
		_spawn("golem", Vector3(p[0], 0, p[1]))
	_spawn("boss", Vector3(75, 0, 0))
	camera = Camera3D.new()
	camera.far = 160.0
	add_child(camera)
	_load()
	hp = _max_hp()
	player.dress(Character.OUTFITS[outfit])
	_hud()
	_say("Temui Master Brom di bengkel.")

func _environment() -> void:
	var node := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 45.0
	env.fog_depth_end = 140.0
	node.environment = env
	add_child(node)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -30, 0)
	sun.light_energy = 0.9
	add_child(sun)
	_sky(0.0)

# 0 = siang di luar, 1 = gelap di dalam gua
func _sky(mix: float) -> void:
	env.background_color = Color(0.56, 0.77, 0.96).lerp(Color(0.08, 0.06, 0.1), mix)
	env.fog_light_color = env.background_color
	env.ambient_light_color = Color(0.64, 0.64, 0.68).lerp(Color(0.5, 0.45, 0.6), mix)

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
	npc.position = BROM
	npc.scale = Vector3.ONE * 1.15
	var tag := Label3D.new()
	tag.text = "Master Brom\nPandai Besi Desa Bara"
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.position.y = 3.0
	tag.pixel_size = 0.004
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
			var wood := Color(0.45, 0.28, 0.15)
			Tex.box(n, "plank", Vector3(0.7, 2.6, 0.7), Vector3(0, 1.3, 0), wood)
			for k in 4:
				Tex.box(n, "plank", Vector3(0.3, 0.35, 0.7), Vector3(sin(k * PI / 2) * 0.45, 0.17, cos(k * PI / 2) * 0.45), wood, Vector3(0, k * PI / 2, 0))
			var leaf := Color(0.3, 0.66, 0.24)
			Tex.box(n, "grass", Vector3(2.6, 1.2, 2.6), Vector3(0, 3.0, 0), leaf)
			Tex.box(n, "grass", Vector3(1.9, 1.0, 1.9), Vector3(0.2, 3.95, -0.1), leaf.lightened(0.12), Vector3(0, 0.6, 0))
			Tex.box(n, "grass", Vector3(1.0, 0.8, 1.0), Vector3(-0.1, 4.7, 0.1), leaf.lightened(0.22), Vector3(0, 1.1, 0))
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
			var stone := Color(0.56, 0.54, 0.58) if kind != "inti" else Color(0.3, 0.2, 0.22)
			# gugusan batu miring
			for r in [[1.3, 1.1, 1.2, 0, 0.5, 0, 0.3], [0.9, 0.8, 0.9, -0.65, 0.35, 0.25, 1.0], [0.8, 0.65, 0.8, 0.7, 0.3, 0.2, -0.5], [0.75, 0.6, 0.75, 0.15, 1.2, -0.1, 0.8], [0.45, 0.35, 0.45, -0.3, 0.18, 0.85, 0.2], [0.35, 0.3, 0.35, 0.85, 0.15, -0.6, 1.3]]:
				Tex.box(n, "rock", Vector3(r[0], r[1], r[2]), Vector3(r[3], r[4], r[5]), stone.lightened(r[6] * 0.08), Vector3(r[6] * 0.15, r[6], -r[6] * 0.12))
			if kind != "batu":
				for q in [[-0.45, 0.85, 0.6], [0.35, 0.55, 0.66], [0.15, 1.55, 0.05], [-0.95, 0.55, 0.3], [0.85, 0.65, 0.25], [-0.2, 1.3, -0.55], [0.55, 1.05, -0.4]]:
					Tex.box(n, "glow", Vector3(0.22, 0.42, 0.22), Vector3(q[0], q[1], q[2]), c, Vector3(q[2], q[0], -q[0] * 0.6))
	var hp_max: int = Items.ENEMIES[kind].hp if enemy else Items.MATS[kind].hp
	targets.append({"kind": kind, "node": n, "home": pos, "enemy": enemy, "size": n.scale, "hp": hp_max, "max": hp_max, "dead": 0.0, "bite": 0.0})

func _panel(layer: Node, size: float, alpha: float) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", _style(Color(1, 1, 1, alpha), size / 2))
	p.size = Vector2(size, size)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.visible = false
	layer.add_child(p)
	return p

func _style(color: Color, radius: float, border := Color.TRANSPARENT, margin := 0.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(int(radius))
	s.set_content_margin_all(margin)
	if border.a > 0:
		s.set_border_width_all(4)
		s.border_color = border
	return s

func _text(parent: Node, font: int, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func _bar(parent: Node, size: Vector2, fill: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = size
	b.show_percentage = false
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_theme_stylebox_override("background", _style(Color(0, 0, 0, 0.65), size.y / 2))
	b.add_theme_stylebox_override("fill", _style(fill, size.y / 2))
	parent.add_child(b)
	return b

# Control yang menempel di satu titik layar.
func _place(c: Control, anchor: Vector2, offset: Vector2, size: Vector2) -> void:
	c.anchor_left = anchor.x
	c.anchor_right = anchor.x
	c.anchor_top = anchor.y
	c.anchor_bottom = anchor.y
	c.offset_left = offset.x
	c.offset_top = offset.y
	c.offset_right = offset.x + size.x
	c.offset_bottom = offset.y + size.y

# tombol HUD ditangani di _input supaya bisa ditekan sambil jalan
func _icon_button(parent: Node, size: Vector2, kind: String, style: StyleBox) -> Button:
	var b := Button.new()
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "disabled"]:
		b.add_theme_stylebox_override(state, style)
	parent.add_child(b)
	var icon := UI.make(kind, minf(size.x, size.y) * 0.64)
	b.add_child(icon)
	icon.position = (size - icon.size) / 2
	return b

func _hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)

	# HP
	var heart := UI.make("hati", 56)
	hud.add_child(heart)
	heart.position = Vector2(24, 20)
	hp_bar = _bar(hud, Vector2(300, 34), Color(0.9, 0.22, 0.28))
	hp_bar.position = Vector2(92, 31)
	hp_bar.max_value = _max_hp()
	hp_text = _text(hp_bar, 24)
	hp_text.position = Vector2(14, 0)
	level_text = _text(hud, 22, Color(1.0, 0.82, 0.35))
	level_text.position = Vector2(92, 66)
	xp_bar = _bar(hud, Vector2(300, 12), Color(0.3, 0.72, 1.0))
	xp_bar.position = Vector2(92, 92)

	# panel misi
	var quest_panel := PanelContainer.new()
	quest_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quest_panel.add_theme_stylebox_override("panel", _style(Color(0.1, 0.08, 0.08, 0.72), 14, Color(0.9, 0.62, 0.2), 14))
	hud.add_child(quest_panel)
	quest_panel.position = Vector2(24, 122)
	quest_panel.custom_minimum_size.x = 368
	var rows := VBoxContainer.new()
	quest_panel.add_child(rows)
	_text(rows, 22, Color(1.0, 0.78, 0.3)).text = "MISI"
	quest_name = _text(rows, 28)
	quest_bar = _bar(rows, Vector2(0, 20), Color(0.3, 0.8, 0.35))
	quest_text = _text(rows, 22, Color(0.85, 0.85, 0.85))

	# HP musuh yang sedang dilawan
	enemy_box = VBoxContainer.new()
	enemy_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(enemy_box)
	_place(enemy_box, Vector2(0.5, 0), Vector2(-200, 70), Vector2(400, 70))
	enemy_name = _text(enemy_box, 28)
	enemy_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	enemy_bar = _bar(enemy_box, Vector2(400, 24), Color(0.95, 0.45, 0.12))
	enemy_box.hide()

	toast = _text(hud, 30, Color(1.0, 0.95, 0.7))
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(toast, Vector2(0.5, 1), Vector2(-350, -200), Vector2(700, 40))

	# kotak dialog Master Brom
	dialog = PanelContainer.new()
	dialog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dialog.add_theme_stylebox_override("panel", _style(Color(0.12, 0.08, 0.07, 0.92), 18, Color(0.9, 0.62, 0.2), 18))
	hud.add_child(dialog)
	_place(dialog, Vector2(0.5, 1), Vector2(-360, -320), Vector2(720, 150))
	var talk := VBoxContainer.new()
	dialog.add_child(talk)
	_text(talk, 24, Color(1.0, 0.72, 0.3)).text = "Master Brom"
	dialog_text = _text(talk, 28)
	dialog_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialog_text.custom_minimum_size.x = 680
	dialog.hide()

	base = _panel(hud, STICK_RADIUS * 2, 0.2)
	knob = _panel(hud, 90, 0.6)

	bag_button = _icon_button(hud, Vector2(100, 100), "tas", _style(Color(0.1, 0.09, 0.1, 0.7), 20))
	_place(bag_button, Vector2(1, 0), Vector2(-124, 24), Vector2(100, 100))
	action_button = _icon_button(hud, Vector2(200, 200), "bicara", _style(Color(0.9, 0.48, 0.1, 0.85), 100, Color(1, 0.85, 0.5)))
	_place(action_button, Vector2(1, 1), Vector2(-240, -240), Vector2(200, 200))
	action_icon = action_button.get_child(0)
	for i in TOOLS.size():
		var slot := _icon_button(hud, Vector2(110, 110), TOOLS[i], _style(Color(0.1, 0.09, 0.1, 0.7), 18))
		_place(slot, Vector2(0.5, 1), Vector2(-175 + i * 120, -130), Vector2(110, 110))
		slots.append(slot)
	_slot_styles()

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var solid_style := _style(Color(0.1, 0.09, 0.12, 0.96), 18, Color(0.9, 0.62, 0.2), 16)
	bag = PanelContainer.new()
	bag.custom_minimum_size.x = 780
	bag.add_theme_stylebox_override("panel", solid_style)
	bag.hide()
	center.add_child(bag)
	bag_list = VBoxContainer.new()
	bag.add_child(bag_list)
	forge = Forge.new()
	hud.add_child(forge)
	forge.setup(self, solid_style)
	forge.done.connect(_forged)
	forge.hammered.connect(func() -> void:
		shake = 0.3
		player.start_swing()
		player.swing = Character.HIT_AT - 0.05)

# Pilih alat di hotbar; tekan lagi untuk menyimpannya.
func select(kind: String, toggle := true) -> void:
	if kind == "pedang" and equipped < 0:
		_say("Belum punya pedang. Tempa dulu.")
		return
	tool = "" if tool == kind and toggle else kind
	if player.swing < 0:
		_hold_tool()
	_slot_styles()

func _hold_tool() -> void:
	player.hold(tool, Items.MATS[weapons[equipped].ore].color if tool == "pedang" else Color.WHITE)

func _slot_styles() -> void:
	for i in slots.size():
		var on: bool = tool == TOOLS[i]
		slots[i].add_theme_stylebox_override("normal", _style(Color(0.45, 0.3, 0.1, 0.9) if on else Color(0.1, 0.09, 0.1, 0.7), 18, Color(1.0, 0.8, 0.3) if on else Color(1, 1, 1, 0.25)))
	var sword: Control = slots[2].get_child(0)
	sword.set_icon("pedang", Items.MATS[weapons[equipped].ore].color if equipped >= 0 else Color(0.45, 0.45, 0.48))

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
	for t in ["Bahan", "Senjata", "Kostum", "Status"]:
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
			var grid := GridContainer.new()
			grid.columns = 3
			rows.add_child(grid)
			for k in Items.MATS:
				var m: Dictionary = Items.MATS[k]
				var cell := PanelContainer.new()
				cell.custom_minimum_size = Vector2(245, 190)
				cell.add_theme_stylebox_override("panel", _style(Color(1, 1, 1, 0.07), 14, Items.COLOR[m.tier], 10))
				grid.add_child(cell)
				var col := VBoxContainer.new()
				col.alignment = BoxContainer.ALIGNMENT_CENTER
				cell.add_child(col)
				var icon := UI.make("bahan", 86, m.color)
				icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
				col.add_child(icon)
				var l := _text(col, 28, Items.COLOR[m.tier])
				l.text = "%s  x%d" % [m.name, inv[k]]
				l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		"Status":
			var summary := _text(rows, 30, Color(1.0, 0.82, 0.35))
			summary.text = "POIN STATUS: %d" % stat_points
			var info := _text(rows, 22, Color(0.82, 0.86, 0.92))
			info.text = "STR: +1 damage per poin  ·  VIT: +2 HP maksimal  ·  AGI: +0.08 kecepatan"
			for entry in [["str", "Strength", "Damage serangan"], ["vit", "Vitality", "HP maksimal"], ["agi", "Agility", "Kecepatan gerak"]]:
				var line := HBoxContainer.new()
				rows.add_child(line)
				var label := _text(line, 26)
				label.text = "%s  %d  — %s" % [entry[1], stats[entry[0]], entry[2]]
				label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				var add := _button("+", Color(0.45, 1.0, 0.55))
				add.custom_minimum_size = Vector2(76, 64)
				add.disabled = stat_points <= 0
				add.pressed.connect(allocate_stat.bind(entry[0]))
				line.add_child(add)
			var totals := _text(rows, 24, Color(0.7, 0.85, 1.0))
			totals.text = "Damage: %d  ·  HP Maks: %d  ·  Speed: %.2f" % [_level_damage(), _max_hp(), _move_speed()]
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
	tool = "pedang"
	player.hold("")
	_hold_tool()
	_slot_styles()
	_save()
	open_bag("Senjata")

func wear(i: int) -> void:
	outfit = i
	player.swing = -1.0
	pending = {}
	player.dress(Character.OUTFITS[i])
	_hold_tool()
	bag.hide()
	_save()
	_say("%s (%s) dipakai." % [Character.OUTFITS[i].name, Character.OUTFITS[i].rarity])

func _forged(ores: Array, score: float) -> void:
	# Validasi seluruh payload sebelum menyentuh inventory atau senjata.
	if ores.size() != 3 or not is_finite(score) or score < 0.0 or score > 1.0:
		_say("Tempaan ditolak: data bahan atau kualitas tidak valid.")
		return
	var counts: Dictionary = {}
	for ore in ores:
		if not ore is String or not Items.ORES.has(ore):
			_say("Tempaan ditolak: jenis bahan tidak valid.")
			return
		counts[ore] = int(counts.get(ore, 0)) + 1
	for ore in counts:
		var available: Variant = inv.get(ore, null)
		if not available is int or available < counts[ore]:
			_say("Tempaan ditolak: stok bahan tidak mencukupi.")
			return

	# Hitung hasil sebelum transaksi mulai mengubah state.
	var w: Dictionary = Items.forge(ores, score)
	for ore in ores:
		inv[ore] -= 1
	weapons.append(w)
	_gain_xp(20 + int(score * 20.0), "menempa senjata", false)
	if equipped < 0 or equipped >= weapons.size() - 1 or w.dmg >= weapons[equipped].dmg:
		equipped = weapons.size() - 1
	tool = "pedang"
	player.swing = -1.0
	player.hold("")
	_hold_tool()
	_slot_styles()
	_save()
	_say("Jadi! %s (%s), DMG %d" % [w.name, Items.QUALITY[w.quality][0], w.dmg])

func _save() -> void:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"inv": inv, "kills": kills, "quest": quest, "accepted": accepted, "weapons": weapons, "equipped": equipped, "outfit": outfit, "level": player_level, "xp": player_xp, "coins": coins, "stat_points": stat_points, "stats": stats}))

func _xp_needed() -> int:
	return 40 + (player_level - 1) * 25 + int(pow(player_level - 1, 1.35) * 8.0)

func _max_hp() -> int:
	return HP_MAX + int(stats.vit) * 2

func _level_damage() -> int:
	return int(stats.str)

func _move_speed() -> float:
	return SPEED + float(stats.agi) * 0.08

func allocate_stat(kind: String) -> void:
	if stat_points <= 0 or not stats.has(kind):
		return
	stats[kind] += 1
	stat_points -= 1
	if kind == "vit":
		hp += 2
		hp = mini(hp, _max_hp())
	_save()
	_say("%s naik! Sisa poin: %d" % [kind.to_upper(), stat_points])
	if bag.visible:
		open_bag("Status")

func _gain_xp(amount: int, reason: String, persist := true) -> void:
	if amount <= 0:
		return
	player_xp += amount
	var gained := 0
	while player_xp >= _xp_needed():
		player_xp -= _xp_needed()
		player_level += 1
		gained += 1
	if gained > 0:
		stat_points += gained * 3
		hp = _max_hp()
		_say("LEVEL UP! Lv.%d  +%d poin status" % [player_level, gained * 3])
	else:
		_say("+%d EXP · %s" % [amount, reason])
	if persist:
		_save()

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
	player_level = maxi(1, int(d.get("level", 1)))
	player_xp = maxi(0, int(d.get("xp", 0)))
	coins = maxi(0, int(d.get("coins", 0)))
	stat_points = maxi(0, int(d.get("stat_points", maxi(0, (player_level - 1) * 3))))
	if d.get("stats") is Dictionary:
		for k in stats:
			stats[k] = clampi(int(d.stats.get(k, 0)), 0, 999)
	outfit = clampi(int(d.get("outfit", 0)), 0, Character.OUTFITS.size() - 1)
	if d.get("weapons") is Array:
		for w in d.weapons:
			if w is Dictionary and w.has_all(["name", "ore", "tier", "quality", "dmg"]) and Items.MATS.has(w.ore):
				weapons.append({"name": str(w.name), "ore": w.ore, "tier": clampi(int(w.tier), 0, 4), "quality": clampi(int(w.quality), 0, 2), "dmg": int(w.dmg)})
	equipped = clampi(int(d.get("equipped", -1)), -1, weapons.size() - 1)

func _say(text: String) -> void:
	toast.text = text
	toast_time = 3.0

func _dialog(text: String) -> void:
	dialog_text.text = text
	dialog.show()
	dialog_time = 4.5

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
			for i in slots.size():
				if slots[i].get_global_rect().has_point(event.position):
					select(TOOLS[i])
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

func in_cave() -> bool:
	return player.position.x > World.CAVE_X

func _camera() -> void:
	var head := player.position + Vector3(0, 2, 0)
	camera.position = head + Basis.from_euler(Vector3(pitch, yaw, 0)) * Vector3(0, 0, zoom)
	camera.rotation = Vector3(pitch, yaw, 0)
	if in_cave():
		# jangan sampai kamera tembus dinding gua
		camera.position.x = minf(camera.position.x, 81.5)
		camera.position.z = clampf(camera.position.z, -10.0, 10.0)

# selama menempa, kamera meluncur ke sudut yang diminta forge
func _cinematic(delta: float) -> void:
	var k := 1.0 if forge._camera_jump else minf(delta * 4.0, 1.0)
	forge._camera_jump = false
	var want := Transform3D(Basis.IDENTITY, forge.cam_pos).looking_at(forge.cam_look)
	camera.transform = camera.transform.interpolate_with(want, k)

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
				_start_forge()
		"Serang", "Tebang", "Tambang":
			var best := _nearest()
			var to: Vector3 = best.node.position - player.position
			player.rotation.y = atan2(to.x, to.z)
			pending = best
			# alat yang cocok otomatis terpilih
			var right := "beliung"
			if best.kind == "kayu":
				right = "kapak"
			elif best.enemy:
				right = "pedang" if equipped >= 0 else "kapak"
			select(right, false)
			player.start_swing()

func _start_forge() -> void:
	_release_stick()
	fingers.clear()
	dialog_time = 0.0
	player.position = ANVIL + Vector3(1.4, 0, 0)
	player.rotation.y = -PI / 2
	player.hold("palu")
	npc.position = ANVIL + Vector3(-1.9, 0, 0.2)
	npc.rotation.y = PI / 2
	npc.swing = -1.0
	forge.open(inv)

func _end_forge() -> void:
	npc.position = BROM
	_hold_tool()
	yaw = 0.0

# Kerusakan baru dihitung saat alat benar-benar menghantam.
func _impact() -> void:
	var best := pending
	pending = {}
	if best.is_empty() or best.dead > 0 or player.position.distance_to(best.node.position) > 4.0:
		return
	var damage: int = (int(weapons[equipped].dmg) if equipped >= 0 else 1) + _level_damage() if best.enemy else 1
	best.hp -= damage
	shake = 0.25
	var n: Node3D = best.node
	var color: Color = Items.MATS[best.kind].color if Items.MATS.has(best.kind) else Color(1.0, 0.8, 0.4)
	_debris(n.position.lerp(player.position, 0.35) + Vector3(0, 0.8, 0), color)
	n.scale = best.size * Vector3(1.15, 0.8, 1.15)
	create_tween().tween_property(n, "scale", best.size, 0.25).set_trans(Tween.TRANS_BACK)
	if best.hp > 0:
		if best.enemy:
			last_enemy = best
			enemy_time = 4.0
		return
	enemy_time = 0.0
	best.dead = Items.ENEMIES[best.kind].respawn if best.enemy else 8.0
	n.hide()
	if Items.MATS.has(best.kind):
		inv[best.kind] += 1
		_gain_xp(8 + Items.MATS[best.kind].tier * 4, "mengumpulkan " + Items.MATS[best.kind].name)
	elif best.kind == "boss":
		inv.inti += 1
		_count_kill("boss")
		coins += 30
		_gain_xp(100, "mengalahkan bos")
		_say("Golem Bara tumbang! +1 Inti Bara · +30 koin")
	else:
		_count_kill(best.kind)
		var reward := 15 if best.kind == "golem" else 10
		coins += 3 if best.kind == "golem" else 1
		_gain_xp(reward, "mengalahkan " + Items.ENEMIES[best.kind].name)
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
		_dialog("Kau sudah jadi pandai besi sejati, Nak.")
		return
	var q: Array = Items.QUESTS[quest]
	if not accepted:
		accepted = true
		_dialog(q[3])
	elif count(q[0]) >= q[1]:
		if inv.has(q[0]):
			inv[q[0]] -= q[1]
		quest += 1
		accepted = false
		coins += 10 + quest * 5
		_gain_xp(30 + quest * 20, "menyelesaikan misi")
		hp = _max_hp()
		_dialog("Bagus. Hadiah misi sudah kutambahkan. Lanjutkan.")
	else:
		_dialog("Apa ini? Belum cukup!")
	_save()

func _walkable(p: Vector3) -> bool:
	return World.WALK.any(func(r: Rect2) -> bool: return r.has_point(Vector2(p.x, p.z)))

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
	var move := dir * _move_speed() * delta if player.swing < 0 else Vector3.ZERO
	# per sumbu supaya bisa meluncur di samping rintangan
	for step in [Vector3(move.x, 0, 0), Vector3(0, 0, move.z)]:
		var next: Vector3 = player.position + step
		if _walkable(next) and (not _blocked(next) or _blocked(player.position)):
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
				hp = _max_hp()
				player.position = SPAWN
				player.swing = -1.0
				pending = {}
				yaw = 0.0
				_say("Kamu pingsan. Kembali ke desa.")

	if forge.visible:
		_cinematic(delta)
	else:
		if forge.step == "" and npc.position != BROM:
			_end_forge()
		_camera()
	_stream(delta)
	shake = maxf(shake - delta, 0.0)
	camera.position += Vector3(randf() - 0.5, randf() - 0.5, 0) * shake * 0.6
	_update_hud(delta)

# Sembunyikan wilayah dan benda yang jauh; gelapkan langit di dalam gua.
func _stream(delta: float) -> void:
	for r in regions:
		r.node.visible = player.position.distance_to(r.center) < r.radius + 55.0
	for t in targets:
		if t.dead <= 0:
			t.node.visible = player.position.distance_to(t.node.position) < 45.0
	cave_mix = move_toward(cave_mix, 1.0 if in_cave() else 0.0, delta * 1.5)
	_sky(cave_mix)

func _update_hud(delta: float) -> void:
	var busy: bool = forge.visible or bag.visible
	for c in hud.get_children():
		if c == forge or c is CenterContainer or c == base or c == knob or c == action_button:
			continue
		if c == dialog:
			dialog_time -= delta
			c.visible = dialog_time > 0 and not busy
		elif c == enemy_box:
			enemy_time -= delta
			c.visible = enemy_time > 0 and not busy
		else:
			c.visible = not busy
	hp_bar.max_value = _max_hp()
	hp_bar.value = hp
	hp_text.text = "%d/%d" % [hp, _max_hp()]
	level_text.text = "LEVEL %d  ·  %d koin  ·  %d poin" % [player_level, coins, stat_points]
	xp_bar.max_value = _xp_needed()
	xp_bar.value = player_xp
	if not last_enemy.is_empty():
		enemy_name.text = Items.ENEMIES[last_enemy.kind].name
		enemy_bar.max_value = last_enemy.max
		enemy_bar.value = last_enemy.hp
	if quest < Items.QUESTS.size():
		var q: Array = Items.QUESTS[quest]
		var have := mini(count(q[0]), q[1])
		quest_name.text = q[2] if accepted else "Temui Master Brom"
		quest_bar.max_value = q[1]
		quest_bar.value = have if accepted else 0
		quest_text.text = "%d/%d" % [have, q[1]] if accepted else "%d/%d misi selesai" % [quest, Items.QUESTS.size()]
	else:
		quest_name.text = "Semua misi selesai"
		quest_bar.value = quest_bar.max_value
		quest_text.text = ""
	toast_time -= delta
	toast.modulate.a = 0.0 if dialog.visible else clampf(toast_time, 0.0, 1.0)
	var what := context()
	action_button.visible = what != "" and not busy
	if what != "":
		var icons := {"Bicara": "bicara", "Tempa": "palu", "Tebang": "kapak", "Tambang": "beliung", "Serang": "pedang"}
		action_icon.set_icon(icons[what])

# Menempa di landasan; berbalik menghadap pemain kalau didekati.
func _master_idle(delta: float) -> void:
	if forge.visible:
		npc.animate(delta, false)
		return
	var near := player.position.distance_to(npc.position) < 4.0
	npc_clock -= delta
	var to := (player.position if near else ANVIL) - npc.position
	npc.rotation.y = lerp_angle(npc.rotation.y, atan2(to.x, to.z), minf(delta * 5.0, 1.0))
	if not near and npc_clock <= 0 and npc.swing < 0:
		npc_clock = 1.8
		npc.start_swing()
	if npc.animate(delta, false) and not near:
		_debris(ANVIL + Vector3(0, 1.2, 0), Color(1.0, 0.65, 0.15))
