extends Control
# Tempa sinematik 3D: senjata/armor -> racik 3-30 ore -> lebur -> tuang -> pukul -> celup -> hasil.
# Kamera pindah tiap tahap; main.gd memakai cam_pos/cam_look selama layar ini tampil.

signal done(ores: Array, weapon: Dictionary)
signal hammered

const Items := preload("res://items.gd")
const Tex := preload("res://tex.gd")
const Weapons := preload("res://weapons.gd")
const Character := preload("res://character.gd")
const HITS := 6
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
var step := ""  # "model", "pilih", "lebur", "tuang", "tempa", "celup", "hasil"
var held := false
var value := 0.0
var progress := 0.0
var elapsed := 0.0
var hits := 0
var scores: Array[float] = []
var _finish_emitted := false
var cam_pos := Vector3.ZERO
var cam_look := Vector3.ZERO
var spot := Vector3.ZERO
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
var button: Button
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
	button = _button("")
	add_child(button)
	button.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	button.offset_left = -200
	button.offset_right = 200
	button.offset_top = -150
	button.offset_bottom = -30
	button.button_down.connect(press)
	button.button_up.connect(release)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picker = PanelContainer.new()
	picker.custom_minimum_size.x = 620
	picker.add_theme_stylebox_override("panel", style)
	center.add_child(picker)
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 18)
	picker.add_child(split)
	# 20 jenis ore tidak muat satu layar: daftar bisa digulung
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.scroll_deadzone = 24
	split.add_child(scroll)
	list = GridContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	side = VBoxContainer.new()
	side.custom_minimum_size.x = 330
	split.add_child(side)
	info = Label.new()
	info.add_theme_font_size_override("font_size", 22)
	info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(info)
	smelt_button = _button("LEBUR")
	smelt_button.pressed.connect(smelt)
	side.add_child(smelt_button)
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

func _refresh() -> void:
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()
	picker.visible = step in ["model", "pilih", "hasil"]
	side.visible = step == "pilih"
	button.visible = step in ["lebur", "tuang"]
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
			list.columns = 3
			title.text = "Racik %s  %d/%d ore" % ["armor" if armor else "senjata", ores.size(), Items.MAX_ORE]
			for o in inv:
				if inv[o] <= 0:
					continue
				var used := ores.count(o)
				list.add_child(_ore_label(o, used))
				var less := _button("-")
				less.custom_minimum_size.x = 70
				less.disabled = used == 0
				less.pressed.connect(unpick.bind(o))
				list.add_child(less)
				var more := _button("+")
				more.custom_minimum_size.x = 70
				more.disabled = used >= inv[o] or ores.size() >= Items.MAX_ORE
				more.pressed.connect(pick.bind(o))
				list.add_child(more)
			info.text = _summary()
			smelt_button.disabled = ores.size() < Items.MIN_ORE
		"lebur":
			title.text = "LEBUR"
			button.text = "POMPA"
		"tuang":
			title.text = "TUANG"
			button.text = "TUANG"
		"tempa":
			title.text = "TEMPA  %d/%d" % [hits, HITS]
		"celup":
			title.text = "CELUP"
	_fit(keep if step == "pilih" else 0)

func _ore_label(o: int, used: int) -> Label:
	var l := Label.new()
	l.text = "%s  %d/%d  (x%.2f)" % [Items.ore_name(o), used, inv[o], Items.ore_mult(o)]
	l.custom_minimum_size.x = 340
	l.add_theme_font_size_override("font_size", 26)
	l.add_theme_color_override("font_color", Items.ore_color(o))
	return l

# peluang, multiplier, dan trait untuk racikan sekarang
func _summary() -> String:
	if ores.size() < Items.MIN_ORE:
		return "Masukkan minimal %d ore.\nMakin banyak ore, makin besar\nbarang yang bisa jadi." % Items.MIN_ORE
	var lines := ["Peluang:"]
	for e in Items.odds(armor, ores.size()).slice(0, 4):
		var names: Array = Items.ARMOR if armor else Items.MODELS
		lines.append("  %s  %d%%" % [names[e[0]], roundi(e[1] * 100)])
	lines.append("Multiplier  x%.2f" % Items.mix_mult(ores))
	var seen := []
	for o in ores:
		if Items.TRAITS.has(o) and not o in seen:
			seen.append(o)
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

func pick(o: int) -> void:
	if step != "pilih" or inv[o] - ores.count(o) <= 0 or ores.size() >= Items.MAX_ORE:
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
	var sum := Color(0, 0, 0)
	for k in ores:
		sum += Items.ore_color(k)
	color = Color(sum.r / ores.size(), sum.g / ores.size(), sum.b / ores.size())
	_view(FURNACE + Vector3(1.6, 1.4, 3.8), FURNACE + Vector3(0, -0.1, 0))
	_refresh()

func press() -> void:
	held = true
	if step != "tempa":
		return
	held = false
	var score := clampf(1.25 - absf(value - IDEAL) * 5.0, 0.0, 1.0)
	scores.append(score)
	hits += 1
	verdict.text = "SEMPURNA!" if score >= 0.85 else ("Bagus" if score >= 0.45 else "Meleset")
	verdict.modulate = Color(1.0, 0.85, 0.2) if score >= 0.85 else (Color(0.5, 1.0, 0.5) if score >= 0.45 else Color(1.0, 0.4, 0.4))
	hammered.emit()
	_sparks(spot, 6 + int(score * 16), Color(1.0, 0.75, 0.2))
	blade.scale = Vector3(1.0 + hits * 0.03, 1.0 - hits * 0.06, 1.0)
	value = 0.0
	if hits < HITS:
		title.text = "TEMPA  %d/%d" % [hits, HITS]
		_new_spot()
	else:
		_quench()

func release() -> void:
	held = false
	if step == "tuang" and value > 0.05:
		_poured(clampf(1.0 - maxf(absf(value - 0.85) - 0.05, 0.0) * 3.0, 0.0, 1.0))

func _poured(score: float) -> void:
	scores.append(score)
	step = "tempa"
	held = false
	hits = 0
	value = 0.0
	stream.hide()
	crucible.rotation.z = 0.0
	liquid.hide()
	blade.position = ANVIL + Vector3(0, 0.08, 0)
	blade.show()
	blade_mat.albedo_color = Color(1.0, 0.45, 0.1)
	blade_mat.emission = Color(1.0, 0.35, 0.05)
	_view(ANVIL + Vector3(0.2, 2.3, 2.6), ANVIL)
	_refresh()
	_new_spot()

func _new_spot() -> void:
	spot = ANVIL + Vector3([-0.8, 0.4, -0.2, 0.85, -0.55, 0.15][hits % 6], 0.2, 0)

func _quench() -> void:
	step = "celup"
	elapsed = 0.0
	_refresh()
	_view(TROUGH + Vector3(-0.6, 1.8, 3.0), TROUGH)
	blade.position = TROUGH + Vector3(0, 1.4, 0)
	blade.rotation.z = -PI / 2
	blade.scale = Vector3.ONE
	var tw := blade.create_tween()
	tw.tween_interval(0.4)
	tw.tween_property(blade, "position", TROUGH + Vector3(0, -0.2, 0), 0.35)
	tw.tween_callback(func() -> void:
		_sparks(TROUGH + Vector3(0, 0.2, 0), 40, Color(0.92, 0.95, 1.0), 1.8)
		blade_mat.albedo_color = color
		blade_mat.emission = color * 0.25)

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
		made = Character.armor_piece(weapon.slot, weapon.variant)
		made.scale = Vector3.ONE * 1.5
		made.position.y = [-0.6, 0.1, 1.0][weapon.slot]
	else:
		made = Weapons.build(weapon.model, weapon.variant)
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
			value = clampf(value + (0.55 if held else -0.35) * delta, 0.0, 1.0)
			if value > 0.55 and value < 0.8:
				progress += delta
			flame.scale = Vector3(1, 0.25 + value * 1.5 + randf() * 0.1, 1)
			light.light_energy = value * 4.0
			if progress >= 3.0:
				scores.append(clampf(5.0 / elapsed, 0.0, 1.0))
				step = "tuang"
				held = false
				value = 0.0
				light.light_energy = 0.6
				_view(TABLE + Vector3(0, 3.0, 1.9), TABLE)
				_refresh()
		"tuang":
			crucible.rotation.z = move_toward(crucible.rotation.z, -1.2 if held else 0.0, delta * 5.0)
			stream.visible = held
			if held:
				value += 0.45 * delta
				liquid.scale.x = clampf(value, 0.01, 1.0)
				if value >= 1.0:
					_poured(0.2)
		"tempa":
			# cincin mengecil, pukul saat pas dengan lingkaran dalam
			value += delta * 0.85
			if value > 1.0:
				value = 0.0
		"celup":
			if elapsed > 2.0:
				_result()
		"hasil":
			shown.rotate_y(delta * 1.6)
	bar.queue_redraw()

func _input(event: InputEvent) -> void:
	# pukul: ketuk di mana saja
	if visible and step == "tempa" and event is InputEventScreenTouch and event.pressed and not cancel.get_global_rect().has_point(event.position):
		press()

func _draw_overlay() -> void:
	var view := bar.size
	if step == "lebur" or step == "tuang":
		var w := 640.0
		var at := Vector2((view.x - w) / 2, view.y - 220)
		var zone := Vector2(0.55, 0.8) if step == "lebur" else Vector2(0.8, 0.9)
		bar.draw_rect(Rect2(at - Vector2(6, 6), Vector2(w + 12, 52)), Color(0, 0, 0, 0.7))
		bar.draw_rect(Rect2(at + Vector2(w * zone.x, 0), Vector2(w * (zone.y - zone.x), 40)), Color(0.2, 0.7, 0.3))
		bar.draw_rect(Rect2(at + Vector2(0, 10), Vector2(w * value, 20)), Color(1.0, 0.5, 0.1))
		if step == "lebur":
			bar.draw_rect(Rect2(at + Vector2(0, -20), Vector2(w * progress / 3.0, 10)), Color(1.0, 0.88, 0.25))
	elif step == "tempa":
		var camera := get_viewport().get_camera_3d()
		if camera:
			var p := camera.unproject_position(spot)
			bar.draw_circle(p, 34, Color(1.0, 0.9, 0.3, 0.85))
			bar.draw_arc(p, 46, 0, TAU, 40, Color.WHITE, 6, true)
			# cincin luar menyentuh lingkaran dalam tepat saat value = IDEAL
			bar.draw_arc(p, maxf(46 + (IDEAL - value) * 170, 4), 0, TAU, 48, Color(1.0, 0.4, 0.1), 9, true)

func _fit(at: int) -> void:
	# ukuran gulungan: pas isinya, paling tinggi 440
	for c in list.get_children():
		if c is Button:
			c.mouse_filter = Control.MOUSE_FILTER_PASS
	var need := list.get_combined_minimum_size()
	scroll.custom_minimum_size = Vector2(need.x + (16 if need.y > 440 else 0), minf(need.y, 440.0))
	scroll.set_deferred("scroll_vertical", at)
	picker.reset_size()
