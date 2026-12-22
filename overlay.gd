extends Control
# Menu utama (pilih mode + jumlah komputer) dan layar hasil. Menutup seluruh layar supaya tombol di belakang tidak kepencet.

signal start_pressed(mode: String, bots: int, rounds: int)
signal retry_pressed
signal menu_pressed
signal costume_done
signal net_pressed

const Store = preload("res://store.gd")
const Mods = preload("res://mods.gd")

# [id, nama, keterangan, pakai komputer?, aktif?]
const LIST := [
	["pvp", "PvP", "Kamu lawan semua komputer. Habisi semuanya!", true, true],
	["ffa", "FREE FOR ALL", "Semua lawan semua, komputer juga saling hajar. Sisakan kamu sendiri.", true, true],
	["dynamite", "PEGANG DINAMIT", "Satu orang pegang dinamit. Sentuh orang lain buat oper. Yang pegang pas meledak kalah!", true, true],
	["koth_cars", "BUKIT: MOBIL", "Raja bukit di tumpukan mobil. Mulai dari bawah, panjat sampai puncak dan jaga lingkaran kuning. 30 poin menang.", true, true],
	["koth_hill", "BUKIT: BOLA", "Raja bukit di bukit asli. Mulai dari bawah, hindari bola menggelinding dari puncak. 30 poin menang.", true, true],
	["gravity", "GRAVITASI GILA", "Free for all di kota modern, tapi gravitasi bergantian kuat dan lemah.", true, true],
	["race", "OBSTACLE RACE", "Lintasan warna-warni 200 m ala Stumble Guys, air di sisi kanan! Lewati bola, palang, palu, ubin jatuh, titian, lava, dan dinding geser dalam 170 detik. Jatuh = balik ke checkpoint.", false, true],
	["survive", "BERTAHAN HIDUP", "Selamat 35 detik dari serbuan musuh.", false, true],
	["boss", "BOSS AYAM", "Kalahkan ayam raksasa dan pasukannya.", false, true],
	["bowling", "BOWLING MANUSIA", "10 pin manusia berdiri segitiga. Hajar sampai terlempar dan lempar satu ke yang lain biar strike. 60 detik!", false, true],
	["chickens", "TANGKAP AYAM", "Pukul 25 ayam yang lari berhamburan dalam 45 detik.", false, true],
	["balloon", "PECAH BALON", "Pecahkan 30 balon warna-warni dalam 45 detik.", false, true],
	["bomb", "HUJAN BOM", "Bom jatuh dari langit. Hindari lingkaran merah selama 40 detik!", false, true],
	["football", "SEPAK BOLA", "Tendang bola raksasa ke gawang lawan (utara). Dulu-duluan 3 gol, atau terbanyak dalam 100 detik.", true, true],
	["horse", "BALAP KUDA", "Balap lari naik kuda lawan komputer. Garis finis di ujung, siapa duluan menang!", true, true],
	["ice", "LANTAI LICIN", "Arena es licin dan makin mengecil. Dorong lawan sampai jatuh dari tepi!", true, true],
	["box", "KARDUS KABUR", "Komputer menyamar jadi kardus di antara kardus palsu. Pukul yang asli (palsu = kena denda)! Waktu 90 detik.", true, true],
]

var _title: Label
var _info: Label
var _best: Label
var _button: Button
var _button2: Button
var _grid: GridContainer
var _desc: Label
var _bots_row: HBoxContainer
var _bots_label: Label
var _button3: Button
var _button_net: Button
var _missions: Label
var _panel: VBoxContainer
var _scroll: ScrollContainer
var _rows := {}
var _box: VBoxContainer
var _mbg: Control
var _pbg: Panel
var _bgdim: ColorRect
var _home: Control
var _sub: Control
var _sub_label: Label
var _toast: Label
var _pending_best := 0
var _pending_mode := "pvp"
var _pending_rounds := 1
var _rounds := 1
var _rounds_row: HBoxContainer
var _rounds_label: Label
var _pending_bots := 4
var _sel := 0
var _list: Array = []
var _filter := 0
var _chips: Array = []
var _bots := 4
var _state := "menu"


func _ready() -> void:
	_list = LIST.duplicate()
	Mods.init()
	for id in Mods.ORDER:
		var d: Dictionary = Mods.DEFS[id]
		_list.append([id, d["n"], d["d"], false, true, int(d["c"])])
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.05, 0.8)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_bgdim = bg

	var box := VBoxContainer.new()
	_box = box
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 10)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)

	_title = _label(64, Color(0.95, 0.25, 0.2))
	box.add_child(_title)
	_info = _label(32, Color(0.92, 0.92, 0.95))
	box.add_child(_info)
	_best = _label(26, Color(1.0, 0.8, 0.3))
	box.add_child(_best)

	_missions = _label(20, Color(0.7, 1.0, 0.8))
	box.add_child(_missions)
	var chip_c := CenterContainer.new()
	chip_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(chip_c)
	var chip_row := HBoxContainer.new()
	chip_row.add_theme_constant_override("separation", 5)
	chip_c.add_child(chip_row)
	var chip_names := ["KLASIK", "TUJUAN", "FISIKA", "LOMBA", "SENJATA", "SOSIAL", "TEMA"]
	for ci in chip_names.size():
		var cb := Button.new()
		cb.text = chip_names[ci]
		cb.custom_minimum_size = Vector2(88, 34)
		cb.add_theme_font_size_override("font_size", 17)
		_style_btn(cb, Color(0.3, 0.45, 0.75))
		cb.pressed.connect(_set_filter.bind(ci, true))
		chip_row.add_child(cb)
		_chips.append(cb)
	var gc := CenterContainer.new()
	gc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(gc)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(640, 200)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	gc.add_child(_scroll)
	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	_scroll.add_child(_grid)
	var group := ButtonGroup.new()
	for i in _list.size():
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = group
		b.text = String(_list[i][1])
		b.custom_minimum_size = Vector2(312, 54)
		b.add_theme_font_size_override("font_size", 24)
		b.disabled = not bool(_list[i][4])
		var pal := [Color(0.98, 0.7, 0.1), Color(0.2, 0.5, 0.95), Color(0.6, 0.3, 0.9), Color(0.2, 0.7, 0.3), Color(0.9, 0.25, 0.25)]
		_style_btn(b, pal[i % pal.size()])
		b.pressed.connect(_pick.bind(i))
		_grid.add_child(b)
		if i == 0:
			b.button_pressed = true
	_set_filter(0, false)

	_desc = _label(26, Color(0.85, 0.9, 1.0))
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.custom_minimum_size = Vector2(620, 44)
	_desc.add_theme_font_size_override("font_size", 20)
	var dc := CenterContainer.new()
	dc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dc.add_child(_desc)
	box.add_child(dc)

	var bc := CenterContainer.new()
	bc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(bc)
	var opts := HBoxContainer.new()
	opts.add_theme_constant_override("separation", 30)
	bc.add_child(opts)
	_bots_row = HBoxContainer.new()
	_bots_row.add_theme_constant_override("separation", 8)
	opts.add_child(_bots_row)
	var l1 := _label(22, Color(1, 1, 1))
	l1.text = "KOMPUTER"
	_bots_row.add_child(l1)
	_bots_row.add_child(_step_button("-", -1, "bots"))
	_bots_label = _label(32, Color(1.0, 0.85, 0.3))
	_bots_label.custom_minimum_size = Vector2(36, 0)
	_bots_row.add_child(_bots_label)
	_bots_row.add_child(_step_button("+", 1, "bots"))

	_rounds_row = HBoxContainer.new()
	_rounds_row.add_theme_constant_override("separation", 8)
	opts.add_child(_rounds_row)
	var l2 := _label(22, Color(1, 1, 1))
	l2.text = "RONDE"
	_rounds_row.add_child(l2)
	_rounds_row.add_child(_step_button("-", -1, "rounds"))
	_rounds_label = _label(32, Color(1.0, 0.85, 0.3))
	_rounds_label.custom_minimum_size = Vector2(36, 0)
	_rounds_row.add_child(_rounds_label)
	_rounds_row.add_child(_step_button("+", 1, "rounds"))

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(center)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 20)
	center.add_child(hb)
	_button = Button.new()
	_button.custom_minimum_size = Vector2(300, 56)
	_button.add_theme_font_size_override("font_size", 40)
	_button.pressed.connect(_on_pressed)
	_style_btn(_button, Color(0.98, 0.7, 0.1))
	hb.add_child(_button)
	_button2 = Button.new()
	_button2.custom_minimum_size = Vector2(220, 56)
	_button2.add_theme_font_size_override("font_size", 34)
	_button2.text = "MENU"
	_button2.pressed.connect(_on_back)
	_style_btn(_button2, Color(0.2, 0.5, 0.95))
	hb.add_child(_button2)
	_button3 = Button.new()
	_button3.custom_minimum_size = Vector2(240, 84)
	_button3.add_theme_font_size_override("font_size", 34)
	_button3.text = "KOSTUM"
	_button3.pressed.connect(_open_costume)
	hb.add_child(_button3)
	_button_net = Button.new()
	_button_net.custom_minimum_size = Vector2(240, 56)
	_button_net.add_theme_font_size_override("font_size", 30)
	_button_net.text = "BERDUA"
	_button_net.visible = false
	_button_net.pressed.connect(func(): net_pressed.emit())
	_style_btn(_button_net, Color(0.35, 0.8, 0.45))
	hb.add_child(_button_net)
	_build_panel(box)
	_build_mbg()
	_build_home()
	_refresh()


func _step_button(t: String, d: int, which: String) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(52, 46)
	b.add_theme_font_size_override("font_size", 30)
	b.pressed.connect(func():
		if which == "rounds":
			_rounds = clampi(_rounds + d, 1, 5)
		else:
			_bots = clampi(_bots + d, 1, 12)
		_refresh())
	return b


func _label(size: int, col: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


# Latar yang memenuhi layar HP lebar (gambar tengah tetap tajam, sisi diisi salinan melar)
func _wide_bg(parent: Control, path: String) -> void:
	var w := TextureRect.new()
	w.texture = load(path)
	w.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	w.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	w.stretch_mode = TextureRect.STRETCH_SCALE
	w.modulate = Color(0.85, 0.85, 0.9)
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(w)


func _cat_of(i: int) -> int:
	var e: Array = _list[i]
	return int(e[5]) if e.size() > 5 else -1


func _set_filter(f: int, pick_first: bool) -> void:
	_filter = f
	var first := -1
	for i in _list.size():
		var vis := _cat_of(i) == f - 1
		(_grid.get_child(i) as Control).visible = vis
		if vis and first < 0:
			first = i
	for ci in _chips.size():
		(_chips[ci] as Button).modulate = Color(1, 1, 1) if ci == f else Color(0.7, 0.7, 0.8)
	_scroll.scroll_vertical = 0
	if pick_first and first >= 0:
		(_grid.get_child(first) as Button).button_pressed = true
		_pick(first)


func _pick(i: int) -> void:
	_sel = i
	_refresh()


func _refresh() -> void:
	_desc.text = String(_list[_sel][2])
	_bots_row.visible = bool(_list[_sel][3]) and _state == "menu"
	_bots_label.text = str(_bots)
	_rounds_row.visible = _state == "menu"
	_rounds_label.text = str(_rounds)


func show_menu(best: int, mode: String = "pvp", bots: int = 4, rounds: int = 1) -> void:
	_pending_rounds = rounds
	_pending_best = best
	_pending_mode = mode
	_pending_bots = bots
	_show_home()


func _show_modes() -> void:
	var best := _pending_best
	var mode := _pending_mode
	var bots := _pending_bots
	_home.visible = false
	_box.visible = true
	_set_layout(true)
	_state = "menu"
	for i in _list.size():
		if String(_list[i][0]) == mode:
			_sel = i
			_set_filter(_cat_of(i) + 1, false)
			(_grid.get_child(i) as Button).button_pressed = true
	_bots = bots
	_rounds = _pending_rounds
	_title.text = "SLASHING WORLD"
	_info.text = "Pilih mode"
	_best.text = "SKOR TERTINGGI: %d     KOIN: %d" % [best, Store.coins]
	_scroll.get_parent().visible = true
	_desc.get_parent().visible = true
	_button.text = "MULAI"
	_button2.text = "KEMBALI"
	_button2.visible = true
	_button3.visible = false
	_button_net.visible = true
	_button.get_parent().get_parent().visible = true
	_panel.visible = false
	_update_info()
	_missions.visible = false
	_best.visible = false
	_info.text = "PILIH MODE      KOIN: %d" % Store.coins
	_info.add_theme_font_size_override("font_size", 28)
	_refresh()
	visible = true


# Layar hasil: menang atau kalah
func show_result(title: String, info: String, best: int, record: bool, win: bool) -> void:
	_state = "over"
	_home.visible = false
	_box.visible = true
	_set_layout(false)
	_button2.text = "MENU"
	_title.text = title
	_title.add_theme_color_override("font_color", Color(0.4, 1.0, 0.5) if win else Color(0.95, 0.25, 0.2))
	_info.text = info
	_best.text = ("REKOR BARU! %d" % best) if record else ("SKOR TERTINGGI: %d" % best)
	_scroll.get_parent().visible = false
	_desc.get_parent().visible = false
	_button.text = "MAIN LAGI"
	_button2.visible = true
	_button3.visible = false
	_button_net.visible = false
	_missions.visible = false
	_refresh()
	visible = true
	_title.pivot_offset = _title.size * 0.5
	_title.scale = Vector2(0.2, 0.2)
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_title, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if win or record:
		_confetti()


func _confetti() -> void:
	var cols := [Color(1, 0.4, 0.4), Color(1, 0.85, 0.3), Color(0.4, 0.9, 0.5), Color(0.4, 0.7, 1), Color(0.8, 0.5, 1)]
	var w := size.x if size.x > 100.0 else 1280.0
	for i in 60:
		var c := ColorRect.new()
		c.color = cols[randi() % cols.size()]
		c.size = Vector2(randf_range(8, 16), randf_range(8, 16))
		c.position = Vector2(randf() * w, -30.0 - randf() * 200.0)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.rotation = randf() * TAU
		add_child(c)
		var tw := create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.set_parallel(true)
		var dur := randf_range(1.8, 3.2)
		tw.tween_property(c, "position:y", 780.0, dur).set_delay(randf() * 0.8)
		tw.tween_property(c, "position:x", c.position.x + randf_range(-120, 120), dur).set_delay(0.0)
		tw.tween_property(c, "rotation", c.rotation + randf_range(-8, 8), dur)
		tw.chain().tween_callback(c.queue_free)


func _on_pressed() -> void:
	visible = false
	if _state == "menu":
		_title.add_theme_color_override("font_color", Color(0.95, 0.25, 0.2))
		start_pressed.emit(String(_list[_sel][0]), _bots, _rounds)
	else:
		retry_pressed.emit()


func _update_info() -> void:
	Store.check_day()
	var t := "MISI HARI INI:  "
	for ms in Store.missions():
		var key: String = ms[0]
		var done := Store.m_done.has(key)
		t += "%s (%d/%d)%s    " % [String(ms[3]) % int(ms[1]), mini(int(Store.m_prog.get(key, 0)), int(ms[1])), int(ms[1]), " OK" if done else ""]
	_missions.text = t
	_best.text = "SKOR TERTINGGI: %d     KOIN: %d" % [Store.best, Store.coins]


func _build_panel(box: VBoxContainer) -> void:
	_panel = VBoxContainer.new()
	_panel.add_theme_constant_override("separation", 4)
	_panel.visible = false
	box.add_child(_panel)
	var cats := [["hat", "TOPI", Store.HATS], ["color", "JAKET", Store.COLORS], ["weapon", "SENJATA", Store.WEAPONS], ["mount", "TUNGGANGAN", Store.MOUNTS], ["style", "GAYA", Store.STYLES], ["hp", "DARAH", Store.HPS], ["spd", "LARI", Store.SPDS]]
	for c in cats:
		var kind: String = c[0]
		var list: Array = c[2]
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 12)
		_panel.add_child(row)
		var name_l := _label(28, Color(1.0, 0.85, 0.4))
		name_l.text = String(c[1])
		name_l.custom_minimum_size = Vector2(220, 0)
		row.add_child(name_l)
		var prev := Button.new()
		prev.text = "<"
		prev.custom_minimum_size = Vector2(80, 52)
		prev.add_theme_font_size_override("font_size", 34)
		row.add_child(prev)
		var val := _label(30, Color(1, 1, 1))
		val.custom_minimum_size = Vector2(380, 0)
		row.add_child(val)
		var nxt := Button.new()
		nxt.text = ">"
		nxt.custom_minimum_size = Vector2(80, 52)
		nxt.add_theme_font_size_override("font_size", 34)
		row.add_child(nxt)
		var act := Button.new()
		act.custom_minimum_size = Vector2(240, 52)
		act.add_theme_font_size_override("font_size", 26)
		row.add_child(act)
		var idx := 0
		for i in list.size():
			if String(list[i][0]) == String(Store.sel[kind]):
				idx = i
		_rows[kind] = {"list": list, "i": idx, "val": val, "act": act}
		prev.pressed.connect(_step.bind(kind, -1))
		nxt.pressed.connect(_step.bind(kind, 1))
		act.pressed.connect(_buy.bind(kind))
	var done := Button.new()
	done.text = "SELESAI"
	done.custom_minimum_size = Vector2(300, 60)
	done.add_theme_font_size_override("font_size", 36)
	done.pressed.connect(func(): visible = false; costume_done.emit())
	var cc := CenterContainer.new()
	cc.add_child(done)
	_panel.add_child(cc)


func _open_costume() -> void:
	_set_layout(false)
	_scroll.get_parent().visible = false
	_desc.get_parent().visible = false
	_bots_row.visible = false
	_rounds_row.visible = false
	_missions.visible = false
	_button.get_parent().get_parent().visible = false
	_panel.visible = true
	_info.text = "Kostum"
	for k in _rows.keys():
		_refresh_row(k)


func _step(kind: String, d: int) -> void:
	var r: Dictionary = _rows[kind]
	var n: int = (r["list"] as Array).size()
	r["i"] = (int(r["i"]) + d + n) % n
	var it: Array = (r["list"] as Array)[int(r["i"])]
	if Store.has(kind, String(it[0])):
		Store.sel[kind] = String(it[0])
		Store.save_all()
	_refresh_row(kind)


func _buy(kind: String) -> void:
	var r: Dictionary = _rows[kind]
	var it: Array = (r["list"] as Array)[int(r["i"])]
	if Store.buy(kind, String(it[0]), int(it[2])):
		Store.sel[kind] = String(it[0])
		Store.save_all()
	for k in _rows.keys():
		_refresh_row(k)


func _refresh_row(kind: String) -> void:
	var r: Dictionary = _rows[kind]
	var it: Array = (r["list"] as Array)[int(r["i"])]
	var own := Store.has(kind, String(it[0]))
	var used: bool = own and String(Store.sel[kind]) == String(it[0])
	(r["val"] as Label).text = String(it[1]) + ("  (dipakai)" if used else "")
	var act: Button = r["act"]
	act.visible = not own
	act.text = "BELI %d" % int(it[2])
	act.disabled = Store.coins < int(it[2])
	_best.text = "KOIN: %d" % Store.coins


func _on_back() -> void:
	if _state == "menu":
		_show_home()
	else:
		visible = false
		menu_pressed.emit()


# ---------------------------------------------------------------- layar depan bergambar

func _hit(parent: Control, r: Rect2, cb: Callable) -> void:
	var s := 1280.0 / 1672.0
	var b := Button.new()
	b.position = r.position * s
	b.size = r.size * s
	b.focus_mode = Control.FOCUS_NONE
	var clear := StyleBoxEmpty.new()
	var press := StyleBoxFlat.new()
	press.bg_color = Color(1, 1, 1, 0.28)
	press.set_corner_radius_all(18)
	b.add_theme_stylebox_override("normal", clear)
	b.add_theme_stylebox_override("hover", clear)
	b.add_theme_stylebox_override("focus", clear)
	b.add_theme_stylebox_override("pressed", press)
	b.pressed.connect(cb)
	parent.add_child(b)


func _build_home() -> void:
	_home = Control.new()
	_home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_home)
	var fill := ColorRect.new()
	fill.color = Color(0.28, 0.6, 0.98)
	fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_home.add_child(fill)
	var stage := Control.new()
	stage.custom_minimum_size = Vector2(1280, 720)
	stage.size = Vector2(1280, 720)
	stage.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	stage.offset_left = -640
	stage.offset_right = 640
	stage.offset_top = -360
	stage.offset_bottom = 360
	_wide_bg(_home, "res://assets/ui/menu_clean.jpg")
	_home.add_child(stage)
	var tr := TextureRect.new()
	tr.texture = load("res://assets/ui/menu_bg.jpg")
	tr.size = Vector2(1280, 720)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(tr)
	_hit(stage, Rect2(100, 368, 412, 102), _show_modes)
	_hit(stage, Rect2(102, 477, 400, 93), func(): _open_sub("settings"))
	_hit(stage, Rect2(102, 575, 390, 93), func(): _open_costume_home())
	_hit(stage, Rect2(102, 663, 384, 85), func(): _open_sub("rekor"))
	_hit(stage, Rect2(102, 742, 376, 90), func(): get_tree().quit())
	_hit(stage, Rect2(1560, 115, 80, 75), func(): _open_sub("misi"))
	_hit(stage, Rect2(1560, 25, 80, 75), func(): _flash("Belum tersedia"))
	_toast = _label(30, Color(1, 1, 1))
	_toast.position = Vector2(340, 640)
	_toast.size = Vector2(600, 50)
	_toast.modulate.a = 0.0
	stage.add_child(_toast)
	# panel kecil (pengaturan, rekor, misi)
	_sub = Control.new()
	_sub.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sub.visible = false
	_home.add_child(_sub)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sub.add_child(dim)
	var vb := VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 20)
	_sub.add_child(vb)
	_sub_label = _label(34, Color(1, 1, 1))
	_sub_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_label.custom_minimum_size = Vector2(900, 0)
	var lc := CenterContainer.new()
	lc.add_child(_sub_label)
	vb.add_child(lc)
	for spec in [["gfx", _cycle_gfx], ["vol", _cycle_vol], ["mus", _cycle_mus], ["vib", _cycle_vib], ["sens", _cycle_sens]]:
		var sb := Button.new()
		sb.name = String(spec[0])
		sb.custom_minimum_size = Vector2(560, 60)
		sb.add_theme_font_size_override("font_size", 28)
		sb.pressed.connect(spec[1])
		var sc := CenterContainer.new()
		sc.add_child(sb)
		vb.add_child(sc)
	var back := Button.new()
	back.text = "KEMBALI"
	back.custom_minimum_size = Vector2(320, 74)
	back.add_theme_font_size_override("font_size", 34)
	back.pressed.connect(func(): _sub.visible = false)
	var bc2 := CenterContainer.new()
	bc2.add_child(back)
	vb.add_child(bc2)


func _show_home() -> void:
	_button_net.visible = false
	_set_layout(false)
	_mbg.visible = false
	_state = "home"
	_box.visible = false
	_home.visible = true
	_sub.visible = false
	visible = true


func _flash(t: String) -> void:
	_toast.text = t
	_toast.modulate.a = 1.0
	create_tween().tween_property(_toast, "modulate:a", 0.0, 1.6)


func _open_costume_home() -> void:
	_home.visible = false
	_box.visible = true
	_state = "menu"
	_open_costume()


func _open_sub(kind: String) -> void:
	Store.check_day()
	_sub.visible = true
	for bn in ["gfx", "vol", "mus", "vib", "sens"]:
		(_sub.find_child(bn, true, false) as Button).visible = kind == "settings"
	match kind:
		"settings":
			_sub_label.text = "PENGATURAN"
			_set_texts()
		"rekor":
			_sub_label.text = "REKOR\nSkor tertinggi: %d\nKoin: %d" % [Store.best, Store.coins]
		"misi":
			var t := "MISI HARI INI\n"
			for ms in Store.missions():
				var key: String = ms[0]
				t += "%s: %d/%d%s  (hadiah %d koin)\n" % [String(ms[3]) % int(ms[1]), mini(int(Store.m_prog.get(key, 0)), int(ms[1])), int(ms[1]), "  SELESAI" if Store.m_done.has(key) else "", int(ms[2])]
			_sub_label.text = t


func _set_texts() -> void:
	_gfx_text(_sub.find_child("gfx", true, false))
	_vol_text(_sub.find_child("vol", true, false))
	(_sub.find_child("mus", true, false) as Button).text = "MUSIK: " + ["MATI", "PELAN", "NORMAL"][Store.mus]
	(_sub.find_child("vib", true, false) as Button).text = "GETAR: " + ["MATI", "HIDUP"][Store.vib]
	(_sub.find_child("sens", true, false) as Button).text = "KAMERA: " + ["PELAN", "NORMAL", "CEPAT"][Store.sens]


func _cycle_mus() -> void:
	Store.mus = (Store.mus + 1) % 3
	_after_set()


func _cycle_vib() -> void:
	Store.vib = (Store.vib + 1) % 2
	_after_set()
	if Store.vib == 1:
		Input.vibrate_handheld(80)


func _cycle_sens() -> void:
	Store.sens = (Store.sens + 1) % 3
	_after_set()


func _after_set() -> void:
	Store.save_all()
	Store.apply_settings(get_viewport())
	_set_texts()


func _gfx_text(b: Button) -> void:
	b.text = "GRAFIS: " + ["RENDAH (paling ringan)", "SEDANG", "TINGGI"][Store.gfx]


func _vol_text(b: Button) -> void:
	b.text = "SUARA: " + ["MATI", "PELAN", "NORMAL"][Store.vol]


func _cycle_gfx() -> void:
	Store.gfx = (Store.gfx + 1) % 3
	Store.save_all()
	Store.apply_settings(get_viewport())
	_gfx_text(_sub.find_child("gfx", true, false))


func _cycle_vol() -> void:
	Store.vol = (Store.vol + 1) % 3
	Store.save_all()
	Store.apply_settings(get_viewport())
	_vol_text(_sub.find_child("vol", true, false))


func _build_mbg() -> void:
	_mbg = Control.new()
	_mbg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mbg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mbg.visible = false
	add_child(_mbg)
	move_child(_mbg, 1)
	var fill := ColorRect.new()
	fill.color = Color(0.28, 0.6, 0.98)
	fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mbg.add_child(fill)
	var stage := Control.new()
	stage.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	stage.offset_left = -640
	stage.offset_right = 640
	stage.offset_top = -360
	stage.offset_bottom = 360
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wide_bg(_mbg, "res://assets/ui/menu_clean.jpg")
	_mbg.add_child(stage)
	var tr := TextureRect.new()
	tr.texture = load("res://assets/ui/menu_clean.jpg")
	tr.size = Vector2(1280, 720)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(tr)
	# panel gelap di kiri untuk daftar mode (menutupi tombol bawaan gambar)
	_pbg = Panel.new()
	_pbg.position = Vector2(14, 214)
	_pbg.size = Vector2(668, 496)
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color(0.04, 0.1, 0.25, 0.5)
	ps.border_color = Color(1.0, 0.8, 0.25)
	ps.set_border_width_all(4)
	ps.set_corner_radius_all(26)
	_pbg.add_theme_stylebox_override("panel", ps)
	_pbg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(_pbg)


# Tata letak: daftar mode di kiri (latar gambar tetap tampil) atau di tengah (layar lain)
func _set_layout(modes: bool) -> void:
	_mbg.visible = modes
	_bgdim.visible = not modes
	_title.visible = not modes
	if modes:
		var margin := maxf((size.x - 1280.0) * 0.5, 0.0)
		_box.anchor_left = 0.0
		_box.anchor_right = 0.0
		_box.anchor_top = 0.0
		_box.anchor_bottom = 0.0
		_box.offset_left = margin + 24.0
		_box.offset_right = margin + 672.0
		_box.offset_top = 222.0
		_box.offset_bottom = 704.0
	else:
		_best.visible = true
		_info.add_theme_font_size_override("font_size", 32)
		_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


# Tombol berwarna ala desain: warna penuh, tepi gelap; terpilih = tepi putih
func _style_btn(b: Button, col: Color) -> void:
	var mk := func(c: Color, border: Color, bw: int) -> StyleBoxFlat:
		var s := StyleBoxFlat.new()
		s.bg_color = c
		s.border_color = border
		s.set_border_width_all(bw)
		s.set_corner_radius_all(16)
		s.shadow_color = Color(0, 0, 0, 0.35)
		s.shadow_size = 3
		return s
	b.add_theme_stylebox_override("normal", mk.call(col, col.darkened(0.45), 3))
	b.add_theme_stylebox_override("hover", mk.call(col.lightened(0.1), col.darkened(0.45), 3))
	b.add_theme_stylebox_override("pressed", mk.call(col.lightened(0.2), Color(1, 1, 1), 5))
	b.add_theme_stylebox_override("disabled", mk.call(Color(0.35, 0.37, 0.42), Color(0.2, 0.2, 0.25), 3))
	b.add_theme_color_override("font_color", Color(1, 1, 1))
	b.add_theme_color_override("font_pressed_color", Color(1, 1, 1))
	b.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	b.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	b.add_theme_constant_override("outline_size", 6)
