extends Control
# Tempa sinematik 3D: senjata/armor -> racik 3-30 ore (maks 4 jenis) -> pompa -> tuang -> pecah cetakan -> pukul -> celup -> hasil.
# Kamera pindah tiap tahap; main.gd memakai cam_pos/cam_look selama layar ini tampil.

signal done(ores: Array, weapon: Dictionary)
signal hammered

const Items := preload("res://items.gd")
const Tex := preload("res://tex.gd")
const Weapons := preload("res://weapons.gd")
const Character := preload("res://character.gd")
const HITS := 6
const MAX_TYPES := 4
const HIT_RADIUS := 95.0  # piksel
const IDEAL := 0.72  # posisi cincin yang pas saat memukul
const FURNACE := Vector3(-5, 1.0, -11.6)
const TABLE := Vector3(-1.4, 1.05, -12.4)
const ANVIL := Vector3(2.4, 1.1, -9)
const TROUGH := Vector3(5.6, 0.85, -11.5)
const BLADE := Vector3(2.2, 0.16, 0.32)

var world: Node3D
var inv: Dictionary
var ores: Array = []
var armor := false
var rng := RandomNumberGenerator.new()
var weapon := {}
var shown: Node3D  # senjata jadi yang diputar
var step := ""  # "model", "pilih", "lebur", "tuang", "pecah", "tempa", "celup", "hasil"
var held := false
var amount := 1  # ore yang ditambah sekali ketuk: 1 atau 5
var handle := 0.0  # gagang pompa: 0 atas, 1 bawah
var heat := 0.0
var marker := 0.0  # penanda tuang, 0 bawah 1 atas
var zone := 0.5
var cracks := 0
var dip := 0.0
var steam := -1.0  # detik sejak senjata masuk air
var touch_id := -1
var value := 0.0
var progress := 0.0
var elapsed := 0.0
var hits := 0
var scores: Array[float] = []
var _finish_emitted := false
var cam_pos := Vector3.ZERO
var cam_look := Vector3.ZERO
var spot := Vector2.ZERO  # geseran lingkaran dari tengah, piksel
var color := Color.WHITE

var stage: Node3D
var flame: Node3D
var crucible: Node3D
var stream: MeshInstance3D
var liquid: MeshInstance3D
var blade: MeshInstance3D
var blade_mat: StandardMaterial3D
var light: OmniLight3D

var title: Label
var verdict: Label
var bar: Control
var slots: HBoxContainer
var chances: VBoxContainer
var amount_button: Button
var bellows: Node3D
var mold: Node3D
var picker: PanelContainer
var list: GridContainer
var scroll: ScrollContainer
var info: Label
var smelt_button: Button
var side: VBoxContainer
var cancel: Button

func setup(world_: Node3D, style: StyleBox) -> void:
	world = world_
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title = _label(36, 30)
	verdict = _label(44, 130)
	bar = Control.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.draw.connect(_draw_overlay)
	add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picker = PanelContainer.new()
	picker.add_theme_stylebox_override("panel", style)
	center.add_child(picker)
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 18)
	picker.add_child(split)
	side = VBoxContainer.new()
	side.custom_minimum_size.x = 300
	split.add_child(side)
	chances = VBoxContainer.new()
	chances.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(chances)
	info = Label.new()
	info.add_theme_font_size_override("font_size", 20)
	side.add_child(info)
	var main_col := VBoxContainer.new()
	split.add_child(main_col)
	slots = HBoxContainer.new()
	slots.alignment = BoxContainer.ALIGNMENT_CENTER
	slots.add_theme_constant_override("separation", 14)
	main_col.add_child(slots)
	# 90 jenis ore tidak muat satu layar: daftar bisa digulung
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.scroll_deadzone = 24
	main_col.add_child(scroll)
	list = GridContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 14)
	main_col.add_child(actions)
	amount_button = _button("x1")
	amount_button.custom_minimum_size.x = 120
	amount_button.pressed.connect(func() -> void:
		amount = 5 if amount == 1 else 1
		amount_button.text = "x%d" % amount)
	actions.add_child(amount_button)
	smelt_button = _button("LEBUR")
	smelt_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	smelt_button.pressed.connect(smelt)
	actions.add_child(smelt_button)
	rng.randomize()
	cancel = _button("X")
	add_child(cancel)
	cancel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	cancel.offset_left = -114
	cancel.offset_right = -24
	cancel.offset_top = 24
	cancel.offset_bottom = 114
	cancel.pressed.connect(close)
	hide()

func _label(font: int, y: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_constant_override("outline_size", 10)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	l.offset_top = y
	l.offset_bottom = y + font + 20
	return l

func _button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = 64
	b.add_theme_font_size_override("font_size", 32)
	b.focus_mode = Control.FOCUS_NONE
	return b

func open(materials: Dictionary) -> void:
	inv = materials
	ores = []
	scores = []
	_finish_emitted = false
	held = false
	step = "model"
	amount = 1
	amount_button.text = "x1"
	touch_id = -1
	_build_stage()
	_view(Vector3(0, 3.8, -2.0), Vector3(0, 1.2, -11))
	_camera_jump = true
	show()
	_refresh()

var _camera_jump := false

func close() -> void:
	step = ""
	held = false
	hide()
	if stage:
		stage.queue_free()
		stage = null

func _view(pos: Vector3, look: Vector3) -> void:
	cam_pos = pos
	cam_look = look

# properti sementara yang hanya ada selama menempa
func _build_stage() -> void:
	stage = Node3D.new()
	world.add_child(stage)
	flame = Node3D.new()
	flame.position = FURNACE + Vector3(0, -0.45, 0)
	stage.add_child(flame)
	for i in 5:
		Tex.box(flame, "glow", Vector3(0.22, 0.6 + 0.2 * (i % 3), 0.18), Vector3(-0.56 + i * 0.28, 0.3, 0), [Color(1.0, 0.45, 0.05), Color(1.0, 0.75, 0.1)][i % 2])
	light = OmniLight3D.new()
	light.position = FURNACE + Vector3(0, 0, 1.0)
	light.light_color = Color(1.0, 0.5, 0.15)
	light.omni_range = 7.0
	light.light_energy = 0.0
	stage.add_child(light)
	# cetakan di meja
	Tex.box(stage, "rock", Vector3(1.5, 0.2, 0.6), TABLE + Vector3(0, 0.1, 0), Color(0.4, 0.36, 0.34))
	liquid = Tex.box(stage, "glow", Vector3(1.2, 0.06, 0.28), TABLE + Vector3(0, 0.22, 0), Color(1.0, 0.55, 0.1))
	liquid.scale.x = 0.01
	crucible = Node3D.new()
	crucible.position = TABLE + Vector3(-0.75, 1.0, 0)
	stage.add_child(crucible)
	Tex.box(crucible, "rock", Vector3(0.55, 0.5, 0.55), Vector3(0, 0, 0), Color(0.3, 0.28, 0.3))
	Tex.box(crucible, "glow", Vector3(0.45, 0.06, 0.45), Vector3(0, 0.26, 0), Color(1.0, 0.6, 0.15))
	stream = Tex.box(stage, "glow", Vector3(0.1, 0.75, 0.1), TABLE + Vector3(-0.35, 0.6, 0), Color(1.0, 0.65, 0.2))
	stream.hide()
	var mesh := BoxMesh.new()
	mesh.size = BLADE
	blade_mat = StandardMaterial3D.new()
	blade_mat.emission_enabled = true
	mesh.material = blade_mat
	blade = MeshInstance3D.new()
	blade.mesh = mesh
	stage.add_child(blade)
	blade.hide()
	# pompa angin di samping tungku
	bellows = Node3D.new()
	bellows.position = FURNACE + Vector3(-1.55, -0.6, 0.9)
	stage.add_child(bellows)
	Tex.box(bellows, "plank", Vector3(0.9, 0.14, 0.7), Vector3.ZERO, Color(0.4, 0.25, 0.14))
	Tex.box(bellows, "plain", Vector3(0.7, 0.5, 0.55), Vector3(0, 0.32, 0), Color(0.55, 0.24, 0.16))
	Tex.box(bellows, "plank", Vector3(0.9, 0.14, 0.7), Vector3(0, 0.64, 0), Color(0.55, 0.36, 0.2))
	Tex.box(bellows, "plain", Vector3(0.6, 0.14, 0.14), Vector3(0.7, 0.05, 0), Color(0.2, 0.2, 0.22))
	mold = Node3D.new()
	mold.position = ANVIL + Vector3(0, 0.12, 0)
	stage.add_child(mold)
	for x in [-0.6, 0.0, 0.6]:
		Tex.box(mold, "rock", Vector3(0.58, 0.34, 0.52), Vector3(x, 0.05, 0), Color(0.42, 0.37, 0.34))
	mold.hide()

func _refresh() -> void:
	for box in [list, slots, chances]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	picker.visible = step in ["model", "pilih", "hasil"]
	for c in [side, slots, amount_button.get_parent()]:
		c.visible = step == "pilih"
	cancel.visible = step != "hasil"
	verdict.text = ""
	var keep := scroll.scroll_vertical
	match step:
		"model":
			list.columns = 2
			title.text = "Mau nempa apa?"
			for i in 2:
				var b := _button(["Senjata", "Armor"][i])
				b.custom_minimum_size = Vector2(300, 110)
				b.pressed.connect(pick_model.bind(i))
				list.add_child(b)
		"pilih":
			list.columns = 5
			title.text = "Racik %s  %d/%d ore" % ["armor" if armor else "senjata", ores.size(), Items.MAX_ORE]
			var types := _types()
			for i in MAX_TYPES:
				if i < types.size():
					var o: int = types[i]
					var slot := _card(o, "%d" % ores.count(o), 112)
					slot.pressed.connect(unpick.bind(o))
					slots.add_child(slot)
				else:
					var empty := _button("+")
					empty.custom_minimum_size = Vector2(112, 112)
					empty.disabled = true
					slots.add_child(empty)
			for o in inv:
				var left: int = inv[o] - ores.count(o)
				if inv[o] <= 0:
					continue
				var card := _card(o, "%s\nx%d" % [Items.ore_name(o), left], 122)
				card.disabled = left == 0 or ores.size() >= Items.MAX_ORE or (not o in ores and types.size() >= MAX_TYPES)
				card.pressed.connect(add.bind(o))
				list.add_child(card)
			_fill_chances()
			info.text = _summary()
			smelt_button.disabled = ores.size() < Items.MIN_ORE
		"lebur":
			title.text = "PANASKAN"
			verdict.text = "Geser gagang pompa naik turun!"
		"tuang":
			title.text = "TUANG"
			verdict.text = "Tahan layar, jaga garis di kotak kuning"
		"pecah":
			title.text = "PECAHKAN CETAKAN"
			verdict.text = "Ketuk 3 kali"
		"tempa":
			title.text = "TEMPA  %d/%d" % [hits, HITS]
			verdict.text = "Ketuk lingkaran pas cincinnya nempel"
		"celup":
			title.text = "CELUP"
			verdict.text = "Geser ke bawah, celupkan pelan"
	verdict.modulate = Color.WHITE
	_fit(keep if step == "pilih" else 0)


# kartu ore: gambar 3D, nama/jumlah, bingkai warna rarity
func _card(o: int, text: String, size: int) -> Button:
	var b := _button(text)
	b.icon = world._ore_icon(o)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.custom_minimum_size = Vector2(size, size)
	b.clip_text = true
	b.add_theme_font_size_override("font_size", 16)
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color(0.14, 0.13, 0.17)
	frame.border_color = Items.ore_color(o)
	frame.set_border_width_all(3)
	frame.set_corner_radius_all(14)
	frame.set_content_margin_all(5)
	for state in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, frame)
	return b

func _types() -> Array:
	var types: Array = []
	for o in ores:
		if not o in types:
			types.append(o)
	return types

# peluang jenis barang sebagai batang, seperti panel kiri The Forge
func _fill_chances() -> void:
	var head := Label.new()
	head.text = "PELUANG"
	head.add_theme_font_size_override("font_size", 24)
	chances.add_child(head)
	var names: Array = Items.ARMOR if armor else Items.MODELS
	if ores.size() < Items.MIN_ORE:
		return
	for e in Items.odds(armor, ores.size()).slice(0, 5):
		var row := ProgressBar.new()
		row.custom_minimum_size = Vector2(290, 30)
		row.show_percentage = false
		row.max_value = 1.0
		row.value = e[1]
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color(0.85, 0.5, 0.12)
		fill.set_corner_radius_all(6)
		row.add_theme_stylebox_override("fill", fill)
		var l := Label.new()
		l.text = "  %s  %d%%" % [names[e[0]], roundi(e[1] * 100)]
		l.add_theme_font_size_override("font_size", 20)
		row.add_child(l)
		chances.add_child(row)

# peluang, multiplier, dan trait untuk racikan sekarang

# multiplier dan trait untuk racikan sekarang
func _summary() -> String:
	if ores.size() < Items.MIN_ORE:
		return "Minimal %d ore.\nKetuk ore untuk memasukkan,\nketuk slot untuk mengeluarkan." % Items.MIN_ORE
	var lines := ["Multiplier  x%.2f" % Items.mix_mult(ores)]
	for o in _types():
		if Items.TRAITS.has(o):
			var power := Items.trait_share(ores, o, true)
			var state := "kurang (min 10%)" if power == 0 else ("PENUH" if power >= 1.0 else "%d%%" % roundi(power * 100))
			lines.append("Trait %s: %s" % [Items.TRAITS[o][0], state])
	return "\n".join(lines)


func pick_model(category: int) -> void:
	if step != "model":
		return
	armor = category == 1
	step = "pilih"
	_refresh()

func add(o: int) -> void:
	for i in amount:
		pick(o)

func pick(o: int) -> void:
	if step != "pilih" or inv[o] - ores.count(o) <= 0 or ores.size() >= Items.MAX_ORE or (not o in ores and _types().size() >= MAX_TYPES):
		return
	ores.append(o)
	# bongkahan dilempar ke tungku
	var chunk := Tex.box(stage, "rock", Vector3.ONE * 0.4, FURNACE + Vector3(2.0, 0.8, 2.0), Items.ore_color(o))
	var tw := chunk.create_tween()
	tw.tween_property(chunk, "position", FURNACE + Vector3(0, 0.9, 0.2), 0.25)
	tw.tween_property(chunk, "position", FURNACE + Vector3(0, -0.2, -0.4), 0.25)
	tw.parallel().tween_property(chunk, "rotation", Vector3(3, 2, 1), 0.25)
	tw.tween_callback(chunk.queue_free)
	_refresh()


func unpick(o: int) -> void:
	if step == "pilih" and o in ores:
		ores.remove_at(ores.rfind(o))
		_refresh()

func smelt() -> void:
	if step != "pilih" or ores.size() < Items.MIN_ORE:
		return
	step = "lebur"
	value = 0.0
	progress = 0.0
	elapsed = 0.0
	heat = 0.0
	handle = 0.0
	var sum := Color(0, 0, 0)
	for k in ores:
		sum += Items.ore_color(k)
	color = Color(sum.r / ores.size(), sum.g / ores.size(), sum.b / ores.size())
	_view(FURNACE + Vector3(-0.2, 1.0, 3.6), FURNACE + Vector3(-0.6, -0.3, 0))
	_refresh()

# gagang pompa dipindah ke posisi baru; hanya dorongan ke bawah yang meniup
func pump(to: float) -> void:
	if step != "lebur":
		return
	to = clampf(to, 0.0, 1.0)
	heat = minf(heat + maxf(to - handle, 0.0) * 0.28, 1.0)
	handle = to

# at = titik ketuk; Vector2.INF dianggap tepat di sasaran
func press(at := Vector2.INF) -> void:
	held = true
	if step == "pecah":
		_crack()
		return
	if step != "tempa" or (at != Vector2.INF and at.distance_to(target()) > HIT_RADIUS):
		return
	_strike(clampf(1.25 - absf(value - IDEAL) * 5.0, 0.0, 1.0))

func release() -> void:
	held = false

func _strike(score: float) -> void:
	scores.append(score)
	hits += 1
	verdict.text = "SEMPURNA!" if score >= 0.85 else ("Bagus" if score >= 0.45 else "Meleset")
	verdict.modulate = Color(1.0, 0.85, 0.2) if score >= 0.85 else (Color(0.5, 1.0, 0.5) if score >= 0.45 else Color(1.0, 0.4, 0.4))
	if score > 0:
		hammered.emit()
		_sparks(ANVIL + Vector3(spot.x / 260.0, 0.2, 0), 6 + int(score * 16), Color(1.0, 0.75, 0.2))
	blade.scale = Vector3(1.0 + hits * 0.03, 1.0 - hits * 0.06, 1.0)
	value = 0.0
	if hits < HITS:
		title.text = "TEMPA  %d/%d" % [hits, HITS]
		_new_spot()
	else:
		_quench()

func _poured(score: float) -> void:
	scores.append(score)
	step = "pecah"
	held = false
	cracks = 0
	stream.hide()
	crucible.rotation.z = 0.0
	liquid.hide()
	mold.show()
	blade.position = ANVIL + Vector3(0, 0.08, 0)
	_view(ANVIL + Vector3(0.1, 1.7, 2.1), ANVIL)
	_refresh()

func _crack() -> void:
	cracks += 1
	hammered.emit()
	_sparks(ANVIL + Vector3(0, 0.3, 0), 10, Color(0.6, 0.55, 0.5))
	var i := 0
	for piece in mold.get_children():
		piece.position.x += (i - 1) * 0.07
		piece.rotation.z += (i - 1) * 0.1 + 0.05
		i += 1
	verdict.text = "Retak %d/3" % cracks
	if cracks < 3:
		return
	_sparks(ANVIL + Vector3(0, 0.3, 0), 40, Color(0.5, 0.45, 0.4), 1.5)
	mold.hide()
	blade.show()
	blade_mat.albedo_color = Color(1.0, 0.45, 0.1)
	blade_mat.emission = Color(1.0, 0.35, 0.05)
	step = "tempa"
	held = false
	hits = 0
	value = 0.0
	_refresh()
	_new_spot()

# posisi lingkaran di layar: di sekitar bilah
func target() -> Vector2:
	var camera := get_viewport().get_camera_3d()
	var mid := camera.unproject_position(ANVIL) if camera else get_viewport_rect().size / 2
	return mid + spot

func _new_spot() -> void:
	var sides := [-1.0, 1.0, -1.0, 1.0, -1.0, 1.0]
	spot = Vector2(sides[hits % 6] * rng.randf_range(60, 260), rng.randf_range(-110, 90))


func _quench() -> void:
	step = "celup"
	dip = 0.0
	steam = -1.0
	_refresh()
	_view(TROUGH + Vector3(-0.3, 1.5, 2.5), TROUGH + Vector3(0, 0.3, 0))
	blade.position = TROUGH + Vector3(0, 1.4, 0)
	blade.rotation.z = -PI / 2
	blade.scale = Vector3.ONE

func dip_by(amount_: float) -> void:
	if step != "celup" or steam >= 0.0:
		return
	dip = clampf(dip + amount_, 0.0, 1.0)
	blade.position = TROUGH + Vector3(0, 1.4 - dip * 1.6, 0)
	if dip >= 1.0:
		steam = 0.0
		verdict.text = "CSSSS!"
		_sparks(TROUGH + Vector3(0, 0.2, 0), 40, Color(0.92, 0.95, 1.0), 1.8)
		blade_mat.albedo_color = color
		blade_mat.emission = color * 0.25


func _total() -> float:
	var hammer := 0.0
	for i in range(2, scores.size()):
		hammer += scores[i]
	return scores[0] * 0.25 + scores[1] * 0.25 + hammer / HITS * 0.5

func _result() -> void:
	step = "hasil"
	_refresh()
	weapon = Items.forge_item(armor, ores, _total(), rng)
	var r := Items.rarity(weapon.variant)
	title.text = Items.item_name(weapon)
	title.modulate = Items.COLOR[r]
	var stat := "DEF %d  HP +%d" % [Items.armor_def(weapon), Items.armor_hp(weapon)] if armor else "DMG %d" % Items.weapon_damage(weapon)
	verdict.text = "%s  -  %s  -  %s" % [Items.RARITY[r], Items.QUALITY[weapon.quality], stat]
	var special := Items.bonus_text(Items.trait_bonus(weapon))
	if special != "":
		verdict.text += "\n" + special
	verdict.modulate = Items.COLOR[r]
	_view(TROUGH + Vector3(0, 2.6, 5.0), TROUGH + Vector3(0, 1.7, 0))
	blade.hide()
	shown = Node3D.new()
	shown.position = TROUGH + Vector3(0, 1.0, 0)
	stage.add_child(shown)
	var made: Node3D
	if armor:
		made = Character.armor_piece(weapon.slot, weapon.variant, Items.look_ore(weapon))
		made.scale = Vector3.ONE * 1.5
		made.position.y = [-0.6, 0.1, 1.0][weapon.slot]
	else:
		made = Weapons.build(weapon.model, weapon.variant, Items.look_ore(weapon))
		made.rotation.x = -PI / 2  # bilah menghadap ke atas
	shown.add_child(made)
	_sparks(TROUGH + Vector3(0, 1.8, 0), 20 + r * 16, Items.COLOR[r], 1.6)
	list.columns = 1
	var take := _button("Ambil")
	take.custom_minimum_size.x = 420
	take.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	take.pressed.connect(finish)
	list.add_child(take)
	_fit(0)  # tombol ditambah setelah _refresh, ukur ulang supaya tidak terpotong
	picker.get_parent().offset_top = 420

func finish() -> void:
	if step != "hasil" or _finish_emitted:
		return
	_finish_emitted = true
	picker.get_parent().offset_top = 0
	title.modulate = Color.WHITE
	verdict.modulate = Color.WHITE
	var used := ores.duplicate()
	var made := weapon
	close()
	done.emit(used, made)

func _sparks(at: Vector3, n: int, c: Color, spread := 1.0) -> void:
	for i in n:
		var bit := Tex.box(stage, "glow", Vector3.ONE * randf_range(0.04, 0.1), at, c)
		var to := at + Vector3(randf_range(-1, 1), randf_range(0.1, 1.3), randf_range(-1, 1)) * spread
		var tw := bit.create_tween()
		tw.tween_property(bit, "position", to, randf_range(0.2, 0.5)).set_ease(Tween.EASE_OUT)
		tw.tween_property(bit, "scale", Vector3.ZERO, 0.25)
		tw.tween_callback(bit.queue_free)

func _process(delta: float) -> void:
	if not visible:
		return
	elapsed += delta
	match step:
		"lebur":
			heat = maxf(heat - 0.2 * delta, 0.0)
			value = heat
			if heat > 0.5:
				progress += delta
			flame.scale = Vector3(1, 0.25 + heat * 1.5 + randf() * 0.1, 1)
			light.light_energy = heat * 4.0
			bellows.get_child(1).scale.y = 1.0 - handle * 0.75
			bellows.get_child(1).position.y = 0.32 - handle * 0.19
			bellows.get_child(2).position.y = 0.64 - handle * 0.38
			if progress >= 3.0:
				scores.append(clampf(6.0 / elapsed, 0.0, 1.0))
				step = "tuang"
				held = false
				progress = 0.0
				elapsed = 0.0
				value = 0.0
				marker = 0.0
				light.light_energy = 0.6
				_view(TABLE + Vector3(-0.2, 2.2, 1.7), TABLE + Vector3(-0.2, 0.2, 0))
				_refresh()
		"tuang":
			marker = clampf(marker + (0.8 if held else -0.65) * delta, 0.0, 1.0)
			zone = 0.5 + 0.28 * sin(elapsed * 1.2)
			var inside := absf(marker - zone) < 0.14
			if inside:
				progress += delta
			value = progress / 3.0
			crucible.rotation.z = move_toward(crucible.rotation.z, -0.4 - marker * 0.9 if held else 0.0, delta * 5.0)
			stream.visible = held
			liquid.scale.x = clampf(value, 0.01, 1.0)
			if progress >= 3.0:
				_poured(clampf(1.0 - (elapsed - 4.0) / 8.0, 0.0, 1.0))
		"tempa":
			# cincin mengecil; kalau habis dianggap meleset
			value += delta * 0.75
			if value > 1.0:
				_strike(0.0)
		"celup":
			if steam >= 0.0:
				steam += delta
				if randf() < delta * 14.0:
					_sparks(TROUGH + Vector3(randf_range(-0.6, 0.6), 0.1, 0), 3, Color(0.8, 0.84, 0.9), 0.5)
				if steam > 1.3:
					_result()
		"hasil":
			shown.rotate_y(delta * 1.6)
	bar.queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible or not step in ["lebur", "tuang", "pecah", "tempa", "celup"]:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if cancel.get_global_rect().has_point(event.position):
				return
			touch_id = event.index
			press(event.position)
		elif event.index == touch_id:
			touch_id = -1
			release()
	elif event is InputEventScreenDrag and event.index == touch_id:
		if step == "lebur":
			pump(handle + event.relative.y / 220.0)
		elif step == "celup":
			dip_by(event.relative.y / 320.0)


func _draw_overlay() -> void:
	var view := bar.size
	var dark := Color(0, 0, 0, 0.7)
	var orange := Color(1.0, 0.5, 0.1)
	var done_bar := func(part: float) -> void:
		var at := Vector2(view.x / 2 - 260, view.y - 110)
		bar.draw_rect(Rect2(at - Vector2(5, 5), Vector2(530, 40)), dark)
		bar.draw_rect(Rect2(at, Vector2(520 * clampf(part, 0.0, 1.0), 30)), Color(1.0, 0.82, 0.2))
	match step:
		"lebur":
			# lintasan gagang di kiri, panas di kanan
			var top := Vector2(190, view.y / 2 - 110)
			bar.draw_rect(Rect2(top + Vector2(-14, -10), Vector2(28, 240)), dark)
			var at := top + Vector2(0, handle * 220)
			bar.draw_circle(at, 46, Color(0.25, 0.75, 0.35))
			for d in [-1.0, 1.0]:
				bar.draw_colored_polygon(PackedVector2Array([at + Vector2(-16, d * 12), at + Vector2(16, d * 12), at + Vector2(0, d * 32)]), Color.WHITE)
			var hot := Rect2(view.x - 200, view.y / 2 - 150, 44, 300)
			bar.draw_rect(hot.grow(6), dark)
			bar.draw_rect(Rect2(hot.position + Vector2(0, 300 * (1.0 - heat)), Vector2(44, 300 * heat)), orange)
			bar.draw_line(hot.position + Vector2(-8, 150), hot.position + Vector2(52, 150), Color.WHITE, 4)
			done_bar.call(progress / 3.0)
		"tuang":
			var r := Rect2(view.x - 210, view.y / 2 - 180, 60, 360)
			bar.draw_rect(r.grow(6), dark)
			bar.draw_rect(Rect2(r.position + Vector2(0, 360 * (1.0 - zone - 0.14)), Vector2(60, 360 * 0.28)), Color(0.95, 0.78, 0.15))
			bar.draw_rect(Rect2(r.position + Vector2(-10, 360 * (1.0 - marker) - 6), Vector2(80, 12)), Color.WHITE)
			done_bar.call(progress / 3.0)
		"pecah":
			done_bar.call(cracks / 3.0)
		"tempa":
			var p := target()
			bar.draw_circle(p, 40, Color(1.0, 0.9, 0.3, 0.85))
			bar.draw_arc(p, 54, 0, TAU, 40, Color.WHITE, 6, true)
			# cincin luar menyentuh lingkaran dalam tepat saat value = IDEAL
			bar.draw_arc(p, maxf(54 + (IDEAL - value) * 190, 4), 0, TAU, 48, orange, 10, true)
		"celup":
			done_bar.call(dip)


func _fit(at: int) -> void:
	# ukuran gulungan: pas isinya, paling tinggi 360 (racik) atau 440
	for c in list.get_children():
		if c is Button:
			c.mouse_filter = Control.MOUSE_FILTER_PASS
	var need := list.get_combined_minimum_size()
	var top := 270.0 if step == "pilih" else 440.0
	var wide := maxf(need.x, 650.0) if step == "pilih" else need.x
	scroll.custom_minimum_size = Vector2(wide + (16 if need.y > top else 0), minf(need.y, top))
	scroll.set_deferred("scroll_vertical", at)
	picker.reset_size()
