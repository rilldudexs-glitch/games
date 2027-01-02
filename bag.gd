extends RefCounted
# Tas futuristik: kotak item, panel detail dengan model 3D, ava, dan status.

const Items := preload("res://items.gd")
const Character := preload("res://character.gd")
const Weapons := preload("res://weapons.gd")
const UI := preload("res://ui.gd")
const CYAN := Color(0.25, 0.9, 1.0)
const GOLD := Color(1.0, 0.82, 0.35)
const RED := Color(1.0, 0.5, 0.5)
const Ores := preload("res://ores.gd")
const COLUMNS := 3

var main: Node3D
var tab := ""
var selected := 0
var armed := ""  # tombol yang menunggu ketukan kedua (jual, acak ras)
var scroll: ScrollContainer

func _init(main_: Node3D) -> void:
	main = main_
	main.bag.add_theme_stylebox_override("panel", box(Color(0.03, 0.07, 0.12, 0.94), CYAN, 24, 16))
	main.bag.custom_minimum_size.x = 960

# sudut terpotong miring
static func box(fill: Color, border: Color, cut := 14, margin := 8, width := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(cut)
	s.corner_detail = 1
	s.set_content_margin_all(margin)
	s.shadow_color = Color(border, 0.25)
	s.shadow_size = 4
	return s

func _button(parent: Node, text: String, color := CYAN, font := 24, active := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = 58
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font)
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(state, Color.WHITE if active else color)
	for state in ["normal", "hover", "disabled"]:
		b.add_theme_stylebox_override(state, box(Color(color, 0.3 if active else 0.08), color if state != "disabled" else Color(color, 0.3), 12, 8, 3 if active else 2))
	b.add_theme_stylebox_override("pressed", box(Color(color, 0.45), color, 12))
	parent.add_child(b)
	return b

func _text(parent: Node, text: String, font := 22, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(l)
	return l

func open(name: String) -> void:
	var keep := 0
	if name != tab:
		selected = 0
		armed = ""
	elif is_instance_valid(scroll):
		keep = scroll.scroll_vertical
	tab = name
	var list: VBoxContainer = main.bag_list
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()
	var row := HBoxContainer.new()
	list.add_child(row)
	var tabs := ["Ore", "Senjata", "Armor", "Pickaxe", "Rune", "Ava", "Status"]
	if name == "Toko":
		tabs = ["Toko", "Ore", "Senjata", "Armor"]
	for t in tabs:
		var b := _button(row, t, CYAN, 22, t == name)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(main.open_bag.bind(t))
	var close := _button(row, "X", RED)
	close.custom_minimum_size.x = 64
	close.pressed.connect(main.bag.hide)

	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 14)
	list.add_child(split)
	scroll = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(560, 500)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 24
	split.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	var side_scroll := ScrollContainer.new()  # detail panjang digulung, tombol tidak terpotong
	side_scroll.custom_minimum_size = Vector2(362, 500)
	side_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side_scroll.scroll_deadzone = 24
	split.add_child(side_scroll)
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 350
	side_scroll.add_child(side)
	match name:
		"Ore": _ores(rows, side)
		"Senjata":
			for m in Items.MODELS.size():
				var points := int(main.combat.mastery.get(str(m), 0))
				if points > 0:
					_text(side, "%s: mastery %d (%d/4)" % [Items.MODELS[m], main.combat.level(m), points % 4], 20, Color(1.0, 0.82, 0.35))
			_gear(rows, side, false)
		"Armor": _gear(rows, side, true)
		"Pickaxe", "Toko": _picks(rows, side, name == "Toko")
		"Rune": _runes(rows, side)
		"Ava": _ava(rows, side)
		"Status": _status(rows, side)
	for c in side.get_children():  # garis pemisah di bawah tiap teks
		if c is Label:
			var line := HSeparator.new()
			side.add_child(line)
			side.move_child(line, c.get_index() + 1)
	# geser jari di atas kotak/tombol tetap menggulung daftar
	_pass_touch(rows)
	scroll.set_deferred("scroll_vertical", keep)
	if not main.bag.visible:
		main.bag.modulate.a = 0.0
		main.bag.create_tween().tween_property(main.bag, "modulate:a", 1.0, 0.18)
	main.bag.show()
	main.bag.reset_size()

func _pass_touch(node: Node) -> void:
	if node is Control and node.mouse_filter == Control.MOUSE_FILTER_STOP:
		node.mouse_filter = Control.MOUSE_FILTER_PASS
	for c in node.get_children():
		_pass_touch(c)

func _grid(parent: Node) -> GridContainer:
	var g := GridContainer.new()
	g.columns = COLUMNS
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	parent.add_child(g)
	return g

# satu kotak item berbingkai warna rarity
func _slot(grid: GridContainer, i: int, icon: String, color: Color, caption: String, badge := "") -> void:
	var b := Button.new()
	b.custom_minimum_size = Vector2(176, 150)
	b.focus_mode = Control.FOCUS_NONE
	var on := i == selected
	for state in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, box(Color(color, 0.28 if on else 0.09), color, 18, 4, 5 if on else 2))
	grid.add_child(b)
	var art := UI.make(icon, 70, color)
	b.add_child(art)
	art.position = Vector2(53, 14)
	var name := _text(b, caption, 18, color.lightened(0.35))
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.position = Vector2(4, 90)
	name.size = Vector2(168, 56)
	if badge != "":
		var mark := _text(b, badge, 18, GOLD)
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.position = Vector2(10, 4)
		mark.size = Vector2(156, 24)
	b.pressed.connect(func() -> void:
		selected = i
		armed = ""
		open(tab))

# model 3D yang berputar di panel detail
func _preview(parent: Node, model: Node3D, distance: float, height := 0.0, spin := true) -> void:
	var holder := SubViewportContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.custom_minimum_size = Vector2(350, 150)
	parent.add_child(holder)
	var view := SubViewport.new()
	view.size = Vector2i(350, 150)
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_2X
	holder.add_child(view)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.75, 0.85)
	view.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -40, 0)
	view.add_child(sun)
	var camera := Camera3D.new()
	camera.position = Vector3(0, height, distance)
	camera.fov = 45
	view.add_child(camera)
	var pivot := Node3D.new()
	view.add_child(pivot)
	pivot.add_child(model)
	if spin:
		pivot.create_tween().set_loops().tween_property(pivot, "rotation:y", TAU, 5.0).from(0.0)

func _confirm(parent: Node, key: String, text: String, color: Color, action: Callable) -> Button:
	var b := _button(parent, "Ketuk lagi untuk yakin" if armed == key else text, color)
	b.pressed.connect(func() -> void:
		if armed == key:
			armed = ""
			action.call()
		else:
			armed = key
			open(tab))
	return b

# ikon kotak ore = model 3D-nya, digambar sekali
func _ore_art(slot: Button, key: int) -> void:
	var view := SubViewport.new()
	view.size = Vector2i(220, 164)
	view.msaa_3d = Viewport.MSAA_4X
	view.own_world_3d = true
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.75, 0.85)
	view.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -40, 0)
	view.add_child(sun)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 0.55, 2.0)
	camera.rotation.x = -0.27
	camera.fov = 40
	view.add_child(camera)
	view.add_child(Ores.node(key))
	slot.add_child(view)
	var art := TextureRect.new()
	art.texture = view.get_texture()
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.size = Vector2(110, 82)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.position = Vector2(33, 8)
	slot.add_child(art)
	slot.get_child(0).hide()  # ikon datar bawaan

func _ores(rows: Node, side: Node) -> void:
	var keys: Array = main.ores.keys().filter(func(k: int) -> bool: return main.ores[k] > 0)
	if keys.is_empty():
		_text(rows, "Kosong. Tambang ore di gua.")
		return
	selected = clampi(selected, 0, keys.size() - 1)
	var grid := _grid(rows)
	for i in keys.size():
		var k: int = keys[i]
		_slot(grid, i, "bahan", Items.ore_color(k), "%s x%d" % [Items.ore_name(k), main.ores[k]])
		_ore_art(grid.get_child(i), k)
	var k: int = keys[selected]
	_text(side, Items.ore_name(k), 30, Items.ore_color(k))
	_preview(side, Ores.node(k), 2.3, 0.0)
	_text(side, Items.RARITY[Items.ore_rarity(k)] + "\nJumlah: %d\nMultiplier: x%.2f\nHarga jual: %d koin/biji\nAsal: %s" % [main.ores[k], Items.ore_mult(k), Items.ore_price(k), Items.BIOMES[Items.ore_tier(k)][0]])
	if Items.TRAITS.has(k):
		var t: Array = Items.TRAITS[k]
		_text(side, "Trait %s\nSenjata: %s\nArmor: %s" % [t[0], Items.bonus_text(t[1]), Items.bonus_text(t[2])], 22, CYAN)
	else:
		_text(side, "Tanpa trait", 22, Color(0.6, 0.65, 0.7))

func _gear(rows: Node, side: Node, armor: bool) -> void:
	var list: Array = main.armors if armor else main.weapons
	if list.is_empty():
		_text(rows, "Belum ada. Tempa di landasan Master Brom.")
		return
	selected = clampi(selected, 0, list.size() - 1)
	var grid := _grid(rows)
	for i in list.size():
		var it: Dictionary = list[i]
		var used: bool = i in main.worn if armor else i == main.equipped
		var icon: String = ["helm", "zirah", "sepatu"][it.slot] if armor else ("palu" if it.model == 7 else "pedang")
		_slot(grid, i, icon, Items.COLOR[Items.rarity(it.variant)], Items.item_name(it), ("DIPAKAI" if used else "") + ("  R" if not it.get("rune", {}).is_empty() else ""))
	var it: Dictionary = list[selected]
	var color: Color = Items.COLOR[Items.rarity(it.variant)]
	if armor:
		var piece := Character.armor_piece(it.slot, it.variant, Items.look_ore(it))
		piece.position.y = [-0.62, -0.52, 0.28][it.slot]
		_preview(side, piece, 2.1)
	else:
		var holder := Node3D.new()
		var w := Weapons.build(it.model, it.variant, Items.look_ore(it))
		w.rotation.x = -PI / 2
		w.position.y = -0.75 if it.model in [2, 3, 4, 5, 7] else -0.45
		holder.add_child(w)
		holder.rotation.y = PI / 2  # sisi lebar bilah menghadap kamera
		_preview(side, holder, 3.4 if it.model in [2, 3, 4, 5, 7] else 2.4)
	_text(side, Items.item_name(it), 28, color)
	var stat := "DEF %d  HP +%d" % [Items.armor_def(it), Items.armor_hp(it)] if armor else "DMG %d" % Items.weapon_damage(it)
	_text(side, "%s, %s\n%s" % [Items.RARITY[Items.rarity(it.variant)], Items.QUALITY[it.quality], stat])
	if it.get("f", 1) == 2:
		_text(side, "%d ore, multiplier x%.2f" % [it.ores.size(), Items.mix_mult(it.ores)], 20)
	var special := Items.bonus_text(Items.trait_bonus(it))
	if special != "":
		_text(side, "Trait: " + special, 20, CYAN)
	var rune: Dictionary = it.get("rune", {})
	if not rune.is_empty():
		_text(side, "%s: %s" % [Items.RUNES[rune.id][0], Items.bonus_text(Items.rune_bonus(rune))], 20, GOLD)
	var plus: int = it.get("plus", 0)
	if plus < Items.ENCHANT_CHANCE.size():
		var forge_up := _button(side, "Enchant +%d  %d koin (%d%%)" % [plus + 1, Items.enchant_price(plus), Items.ENCHANT_CHANCE[plus]], CYAN, 20)
		forge_up.disabled = main.money < Items.enchant_price(plus)
		forge_up.pressed.connect(main.enchant.bind(armor, selected))
		if Items.ENCHANT_CHANCE[plus] < 100:
			var lucky := _button(side, "+%d%% pakai %d essence (punya %d)" % [Village.ESSENCE_BOOST, Village.ESSENCE_COST, main.village.essence], GOLD, 20)
			lucky.disabled = forge_up.disabled or main.village.essence < Village.ESSENCE_COST
			lucky.pressed.connect(main.enchant.bind(armor, selected, true))
	if main.enchant_msg != "":
		_text(side, main.enchant_msg, 22, GOLD)
		main.enchant_msg = ""
	var used: bool = selected in main.worn if armor else selected == main.equipped
	if armor:
		_button(side, "Lepas" if used else "Pakai").pressed.connect(main.toggle_armor.bind(selected))
	else:
		var b := _button(side, "Dipakai" if used else "Pakai")
		b.disabled = used
		b.pressed.connect(main.equip.bind(selected))
	if not used:
		_confirm(side, "jual%d" % selected, "Jual  +%d koin" % Items.sell_price(it), RED, main.sell_item.bind(armor, selected))

func _picks(rows: Node, side: Node, shop: bool) -> void:
	if shop:
		var total := 0
		for k in main.ores:
			total += main.ores[k] * Items.ore_price(k)
		var s := _button(rows, "Jual semua ore  (+%d koin)" % total, GOLD)
		s.disabled = total == 0
		s.pressed.connect(main.sell)
	var count: int = Items.PICK_PRICE.size() if shop else main.pick + 1
	var ember: bool = main.excl  # slot tambahan di ujung daftar
	selected = clampi(selected, 0, count - (0 if ember else 1))
	var grid := _grid(rows)
	for i in count:
		var note := "DIPAKAI" if i == main.pick else ("" if i < main.pick else "%d koin" % Items.PICK_PRICE[i])
		_slot(grid, i, "beliung", Items.COLOR[Items.rarity(i)], Items.pick_name(i), note)
	if ember:
		_slot(grid, count, "beliung", GOLD, "Ember Pickaxe", "AKTIF")
	var is_ember := selected == count
	var holder := Node3D.new()
	var model := Weapons.pickaxe(9 if is_ember else selected)
	model.rotation.x = -PI / 2
	model.position.y = -0.55
	holder.add_child(model)
	holder.rotation.y = PI / 2
	_preview(side, holder, 2.6)
	if is_ember:
		_text(side, "Ember Pickaxe", 28, GOLD)
		_text(side, "Eksklusif: +25% tambang, +25% hoki.\nSelalu aktif. Daya tambang dasar ikut pickaxe biasa.")
		return
	_text(side, Items.pick_name(selected), 28, Items.COLOR[Items.rarity(selected)])
	var area: String = "\nBuka ore: %s" % Items.BIOMES[selected][0] if selected < Items.BIOMES.size() else ""
	_text(side, "Daya tambang %.1f%s" % [Items.pick_power(selected), area])
	if selected == main.pick and not main.pick_rune.is_empty():
		_text(side, "%s: %s" % [Items.RUNES[main.pick_rune.id][0], Items.bonus_text(Items.rune_bonus(main.pick_rune))], 20, GOLD)
	if shop and selected > main.pick:
		var b := _button(side, "Beli  %d koin" % Items.PICK_PRICE[selected], GOLD)
		b.disabled = main.money < Items.PICK_PRICE[selected]
		b.pressed.connect(main.buy.bind(selected))

func _runes(rows: Node, side: Node) -> void:
	if main.runes.is_empty():
		_text(rows, "Belum punya rune. Kalahkan monster untuk dapat rune.")
		return
	selected = clampi(selected, 0, main.runes.size() - 1)
	var grid := _grid(rows)
	for i in main.runes.size():
		var r: Dictionary = main.runes[i]
		_slot(grid, i, "rune", Items.COLOR[1 + r.level * 2], Items.RUNES[r.id][0])
	var r: Dictionary = main.runes[selected]
	var kind: String = Items.RUNES[r.id][1]
	_text(side, Items.RUNES[r.id][0], 28, Items.COLOR[1 + r.level * 2])
	_text(side, "Untuk %s\n%s" % [kind, Items.bonus_text(Items.rune_bonus(r))])
	_text(side, "Rune lama di item kembali ke tas.", 18, Color(0.6, 0.65, 0.7))
	var targets := []  # [indeks, nama]
	if kind == "pickaxe":
		targets.append([0, Items.pick_name(main.pick)])
	elif kind == "senjata" and main.equipped >= 0:
		targets.append([main.equipped, Items.item_name(main.weapons[main.equipped])])
	elif kind == "armor":
		for i in main.worn:
			if i >= 0:
				targets.append([i, Items.item_name(main.armors[i])])
	if targets.is_empty():
		_text(side, "Pakai %s dulu." % kind, 22, RED)
	for t in targets:
		_button(side, "Pasang di %s" % t[1], CYAN, 20).pressed.connect(main.attach_rune.bind(selected, kind, t[0]))

func _ava(rows: Node, side: Node) -> void:
	var labels := {"skin": "Kulit", "face": "Muka", "hair": "Rambut", "hair_color": "Warna rambut", "shirt": "Baju"}
	for key in labels:
		var line := HBoxContainer.new()
		rows.add_child(line)
		_text(line, labels[key], 24)
		var choices: Array = Character.AVA[key]
		var now: int = main.ava[key]
		var value: Variant = choices[now]
		var back := _button(line, "<")
		back.custom_minimum_size.x = 64
		back.pressed.connect(main.set_ava.bind(key, posmod(now - 1, choices.size())))
		var show := _button(line, value if value is String else "Warna %d" % (now + 1), value.lightened(0.35) if value is Color else CYAN, 20)
		show.custom_minimum_size.x = 190
		if value is Color:  # tombol jadi contoh warnanya
			show.text = ""
			show.add_theme_stylebox_override("normal", box(value, Color.WHITE, 12))
			show.add_theme_stylebox_override("hover", box(value, Color.WHITE, 12))
		var next := _button(line, ">")
		next.custom_minimum_size.x = 64
		next.pressed.connect(main.set_ava.bind(key, posmod(now + 1, choices.size())))
	_text(rows, "Kostum", 24, CYAN)
	var grid := _grid(rows)
	for i in Character.OUTFITS.size():
		var o: Dictionary = Character.OUTFITS[i]
		var b := _button(grid, o.name, o.color, 18, i == main.outfit)
		b.custom_minimum_size = Vector2(176, 70)
		b.pressed.connect(main.wear.bind(i))
	var doll: Node3D = Character.new()
	doll.dress(Character.OUTFITS[main.outfit], Character.SKIN, main.ava, main.race, main.worn_items())
	doll.position.y = -1.2
	var holder := Node3D.new()
	holder.add_child(doll)
	_preview(side, holder, 3.9, 0.1)
	_text(side, "Ras: %s" % Items.RACES[main.race][0], 26, Items.COLOR[Items.RACES[main.race][2]])

func _status(rows: Node, side: Node) -> void:
	_text(rows, "LEVEL %d     XP %d/%d" % [main.player_level, main.player_xp, main._xp_needed()], 26, CYAN)
	_text(rows, "POIN STATUS: %d" % main.stat_points, 30, GOLD)
	for entry in [["str", "STR", "Damage +1", "pedang", Color(1.0, 0.45, 0.35)], ["vit", "VIT", "HP +2", "hati", Color(0.35, 1.0, 0.55)], ["agi", "AGI", "Gerak lebih cepat", "bahan", CYAN]]:
		var color: Color = entry[4]
		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel", box(Color(color, 0.08), color, 20, 12))
		rows.add_child(panel)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 14)
		panel.add_child(line)
		var icon := UI.make(entry[3], 54, color)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(icon)
		var mid := VBoxContainer.new()
		mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(mid)
		_text(mid, "%s  %d     %s" % [entry[1], main.stats[entry[0]], entry[2]], 24, color.lightened(0.3))
		var bar := ProgressBar.new()
		bar.custom_minimum_size.y = 18
		bar.show_percentage = false
		bar.max_value = maxi(50, main.stats[entry[0]])
		bar.value = main.stats[entry[0]]
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.add_theme_stylebox_override("background", box(Color(0, 0, 0, 0.6), Color(color, 0.35), 8, 0, 1))
		bar.add_theme_stylebox_override("fill", box(color, color.lightened(0.4), 8, 0, 1))
		mid.add_child(bar)
		var add := _button(line, "+", color, 38, main.stat_points > 0)
		add.custom_minimum_size = Vector2(76, 70)
		add.disabled = main.stat_points <= 0
		add.pressed.connect(main.allocate_stat.bind(entry[0]))
		if main.stat_points > 0:
			var tw := add.create_tween().set_loops()
			tw.tween_property(add, "modulate", Color(1.5, 1.5, 1.5), 0.5)
			tw.tween_property(add, "modulate", Color.WHITE, 0.5)
	var race: Array = Items.RACES[main.race]
	_text(side, "Ras: %s" % race[0], 30, Items.COLOR[race[2]])
	_text(side, Items.bonus_text(race[3]), 20)
	var reroll := _confirm(side, "ras", "Acak ras  %d koin" % Items.REROLL_PRICE, GOLD, main.reroll_race)
	reroll.disabled = main.money < Items.REROLL_PRICE
	_text(side, "HP %d\nPertahanan %d" % [main.hp_max(), main.defense()], 26, CYAN)
	for k in Items.STAT_NAME:
		if main.bonus(k) > 0:
			_text(side, "%s +%d%%" % [Items.STAT_NAME[k], roundi(main.bonus(k))], 20)
	var odds := []
	for r in Items.RACES:
		odds.append("%s %d%%" % [r[0], r[1]])
	_text(side, "Peluang: " + ", ".join(odds), 16, Color(0.6, 0.65, 0.7))
