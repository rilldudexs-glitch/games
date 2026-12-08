extends Control
# Menu utama (pilih mode + jumlah komputer) dan layar hasil. Menutup seluruh layar supaya tombol di belakang tidak kepencet.

signal start_pressed(mode: String, bots: int)
signal retry_pressed
signal menu_pressed
signal costume_done

const Store = preload("res://store.gd")

# [id, nama, keterangan, pakai komputer?, aktif?]
const LIST := [
	["campaign", "RONDE 1-5", "Rangkaian 5 ronde: lawan musuh, obstacle race, lawan musuh, bertahan hidup, boss ayam raksasa.", false, true],
	["pvp", "PvP", "Kamu lawan semua komputer. Habisi semuanya!", true, true],
	["ffa", "FREE FOR ALL", "Semua lawan semua, komputer juga saling hajar. Sisakan kamu sendiri.", true, true],
	["dynamite", "PEGANG DINAMIT", "Satu orang pegang dinamit. Sentuh orang lain buat oper. Yang pegang pas meledak kalah!", true, true],
	["koth_cars", "BUKIT: MOBIL", "Raja bukit di tumpukan mobil. Mulai dari bawah, panjat sampai puncak dan jaga lingkaran kuning. 30 poin menang.", true, true],
	["koth_hill", "BUKIT: BOLA", "Raja bukit di bukit asli. Mulai dari bawah, hindari bola menggelinding dari puncak. 30 poin menang.", true, true],
	["gravity", "GRAVITASI GILA", "Free for all di kota modern, tapi gravitasi bergantian kuat dan lemah.", true, true],
	["race", "OBSTACLE RACE", "Lari sampai garis finis lewat palang, bola, dan lava dalam 75 detik.", false, true],
	["survive", "BERTAHAN HIDUP", "Selamat 35 detik dari serbuan musuh.", false, true],
	["boss", "BOSS AYAM", "Kalahkan ayam raksasa dan pasukannya.", false, true],
	["chickens", "TANGKAP AYAM", "Tebas 25 ayam yang lari berhamburan dalam 45 detik.", false, true],
	["balloon", "PECAH BALON", "Pecahkan 30 balon warna-warni dalam 45 detik.", false, true],
	["bomb", "HUJAN BOM", "Bom jatuh dari langit. Hindari lingkaran merah selama 40 detik!", false, true],
	["football", "SEPAK BOLA", "Tendang bola raksasa ke gawang lawan (utara). Dulu-duluan 3 gol, atau terbanyak dalam 100 detik.", true, true],
	["horse", "BALAP KUDA", "Balap lari naik kuda lawan komputer. Garis finis di ujung, siapa duluan menang!", true, true],
	["ice", "LANTAI LICIN", "Arena es licin dan makin mengecil. Dorong lawan sampai jatuh dari tepi!", true, true],
	["box", "KARDUS KABUR", "Komputer menyamar jadi kardus di antara kardus palsu. Tebas yang asli (palsu = kena denda)! Waktu 90 detik.", true, true],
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
var _missions: Label
var _panel: VBoxContainer
var _scroll: ScrollContainer
var _rows := {}
var _sel := 0
var _bots := 4
var _state := "menu"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.05, 0.8)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var box := VBoxContainer.new()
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
	var gc := CenterContainer.new()
	gc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(gc)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(1200, 196)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	gc.add_child(_scroll)
	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	_scroll.add_child(_grid)
	var group := ButtonGroup.new()
	for i in LIST.size():
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = group
		b.text = String(LIST[i][1])
		b.custom_minimum_size = Vector2(290, 54)
		b.add_theme_font_size_override("font_size", 23)
		b.disabled = not bool(LIST[i][4])
		b.pressed.connect(_pick.bind(i))
		_grid.add_child(b)
		if i == 0:
			b.button_pressed = true

	_desc = _label(26, Color(0.85, 0.9, 1.0))
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.custom_minimum_size = Vector2(1000, 76)
	var dc := CenterContainer.new()
	dc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dc.add_child(_desc)
	box.add_child(dc)

	var bc := CenterContainer.new()
	bc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(bc)
	_bots_row = HBoxContainer.new()
	_bots_row.add_theme_constant_override("separation", 20)
	bc.add_child(_bots_row)
	var l1 := _label(30, Color(1, 1, 1))
	l1.text = "KOMPUTER:"
	_bots_row.add_child(l1)
	_bots_row.add_child(_step_button("-", -1))
	_bots_label = _label(40, Color(1.0, 0.85, 0.3))
	_bots_label.custom_minimum_size = Vector2(70, 0)
	_bots_row.add_child(_bots_label)
	_bots_row.add_child(_step_button("+", 1))

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(center)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 20)
	center.add_child(hb)
	_button = Button.new()
	_button.custom_minimum_size = Vector2(340, 84)
	_button.add_theme_font_size_override("font_size", 40)
	_button.pressed.connect(_on_pressed)
	hb.add_child(_button)
	_button2 = Button.new()
	_button2.custom_minimum_size = Vector2(240, 84)
	_button2.add_theme_font_size_override("font_size", 34)
	_button2.text = "MENU"
	_button2.pressed.connect(func(): visible = false; menu_pressed.emit())
	hb.add_child(_button2)
	_button3 = Button.new()
	_button3.custom_minimum_size = Vector2(240, 84)
	_button3.add_theme_font_size_override("font_size", 34)
	_button3.text = "KOSTUM"
	_button3.pressed.connect(_open_costume)
	hb.add_child(_button3)
	_build_panel(box)
	_refresh()


func _step_button(t: String, d: int) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(80, 64)
	b.add_theme_font_size_override("font_size", 40)
	b.pressed.connect(func():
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


func _pick(i: int) -> void:
	_sel = i
	_refresh()


func _refresh() -> void:
	_desc.text = String(LIST[_sel][2])
	_bots_row.visible = bool(LIST[_sel][3]) and _state == "menu"
	_bots_label.text = str(_bots)


func show_menu(best: int, mode: String = "campaign", bots: int = 4) -> void:
	_state = "menu"
	for i in LIST.size():
		if String(LIST[i][0]) == mode:
			_sel = i
			(_grid.get_child(i) as Button).button_pressed = true
	_bots = bots
	_title.text = "SLASHING WORLD"
	_info.text = "Pilih mode"
	_best.text = "SKOR TERTINGGI: %d     KOIN: %d" % [best, Store.coins]
	_scroll.get_parent().visible = true
	_desc.get_parent().visible = true
	_button.text = "MULAI"
	_button2.visible = false
	_button3.visible = true
	_button.get_parent().get_parent().visible = true
	_panel.visible = false
	_missions.visible = true
	_update_info()
	_refresh()
	visible = true


# Layar hasil: menang atau kalah
func show_result(title: String, info: String, best: int, record: bool, win: bool) -> void:
	_state = "over"
	_title.text = title
	_title.add_theme_color_override("font_color", Color(0.4, 1.0, 0.5) if win else Color(0.95, 0.25, 0.2))
	_info.text = info
	_best.text = ("REKOR BARU! %d" % best) if record else ("SKOR TERTINGGI: %d" % best)
	_scroll.get_parent().visible = false
	_desc.get_parent().visible = false
	_button.text = "MAIN LAGI"
	_button2.visible = true
	_button3.visible = false
	_missions.visible = false
	_refresh()
	visible = true


func _on_pressed() -> void:
	visible = false
	if _state == "menu":
		_title.add_theme_color_override("font_color", Color(0.95, 0.25, 0.2))
		start_pressed.emit(String(LIST[_sel][0]), _bots)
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
	_panel.add_theme_constant_override("separation", 10)
	_panel.visible = false
	box.add_child(_panel)
	var cats := [["hat", "TOPI", Store.HATS], ["color", "JAKET", Store.COLORS], ["weapon", "SENJATA", Store.WEAPONS], ["mount", "TUNGGANGAN", Store.MOUNTS]]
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
		prev.custom_minimum_size = Vector2(80, 64)
		prev.add_theme_font_size_override("font_size", 34)
		row.add_child(prev)
		var val := _label(30, Color(1, 1, 1))
		val.custom_minimum_size = Vector2(380, 0)
		row.add_child(val)
		var nxt := Button.new()
		nxt.text = ">"
		nxt.custom_minimum_size = Vector2(80, 64)
		nxt.add_theme_font_size_override("font_size", 34)
		row.add_child(nxt)
		var act := Button.new()
		act.custom_minimum_size = Vector2(240, 64)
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
	done.custom_minimum_size = Vector2(300, 74)
	done.add_theme_font_size_override("font_size", 36)
	done.pressed.connect(func(): visible = false; costume_done.emit())
	var cc := CenterContainer.new()
	cc.add_child(done)
	_panel.add_child(cc)


func _open_costume() -> void:
	_scroll.get_parent().visible = false
	_desc.get_parent().visible = false
	_bots_row.visible = false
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
