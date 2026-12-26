extends PanelContainer
# Minigame tempa: pilih 3 bahan, lebur, tuang, pukul. Semua pakai satu tombol.

signal done(ores: Array, score: float)
signal closed

const Items := preload("res://items.gd")
const HITS := 5

var inv: Dictionary
var ores: Array = []
var step := ""  # "pilih", "lebur", "tuang", "tempa"
var held := false
var value := 0.0  # suhu / isi cetakan / posisi penanda
var progress := 0.0
var elapsed := 0.0
var hits := 0
var scores: Array[float] = []
var title: Label
var list: VBoxContainer
var bar: Control
var button: Button

func _ready() -> void:
	custom_minimum_size = Vector2(820, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	add_child(box)
	title = Label.new()
	title.add_theme_font_size_override("font_size", 32)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title)
	list = VBoxContainer.new()
	box.add_child(list)
	bar = Control.new()
	bar.custom_minimum_size = Vector2(780, 70)
	bar.draw.connect(_draw_bar)
	box.add_child(bar)
	button = _button("", Color.WHITE)
	button.custom_minimum_size.y = 130
	button.button_down.connect(press)
	button.button_up.connect(release)
	box.add_child(button)
	var cancel := _button("Batal", Color(1, 0.6, 0.6))
	cancel.pressed.connect(func() -> void:
		step = ""
		held = false
		hide()
		closed.emit())
	box.add_child(cancel)
	hide()

func _button(text: String, color: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = 64
	b.add_theme_font_size_override("font_size", 30)
	b.add_theme_color_override("font_color", color)
	b.focus_mode = Control.FOCUS_NONE
	return b

func open(materials: Dictionary) -> void:
	inv = materials
	ores = []
	scores = []
	held = false
	step = "pilih"
	show()
	_refresh()

func _refresh() -> void:
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()
	list.visible = step == "pilih"
	bar.visible = step != "pilih"
	button.visible = step != "pilih"
	match step:
		"pilih":
			title.text = "Pilih 3 bahan (%d/3)" % ores.size()
			for o in Items.ORES:
				var m: Dictionary = Items.MATS[o]
				var left: int = inv[o] - ores.count(o)
				var b := _button("+ %s  x%d  [%s]" % [m.name, left, Items.RARITY[m.tier]], Items.COLOR[m.tier])
				b.disabled = left <= 0
				b.pressed.connect(pick.bind(o))
				list.add_child(b)
		"lebur":
			title.text = "LEBUR: tahan tombol, jaga suhu di zona hijau"
			button.text = "POMPA (tahan)"
		"tuang":
			title.text = "TUANG: tahan, lalu lepas di zona hijau"
			button.text = "TUANG (tahan)"
		"tempa":
			title.text = "TEMPA: pukul saat garis di zona hijau (%d/%d)" % [hits, HITS]
			button.text = "PUKUL!"

func pick(o: String) -> void:
	if step != "pilih" or inv[o] - ores.count(o) <= 0:
		return
	ores.append(o)
	if ores.size() == 3:
		step = "lebur"
		value = 0.0
		progress = 0.0
		elapsed = 0.0
	_refresh()

func press() -> void:
	held = true
	if step != "tempa":
		return
	held = false
	scores.append(clampf(1.3 - absf(value - 0.5) * 5.0, 0.0, 1.0))
	hits += 1
	if hits < HITS:
		_refresh()
		return
	step = ""
	hide()
	var total := 0.0
	for s in scores:
		total += s
	# lebur dan tuang masing-masing 25%, lima pukulan 50%
	var hammer := (total - scores[0] - scores[1]) / HITS
	done.emit(ores, scores[0] * 0.25 + scores[1] * 0.25 + hammer * 0.5)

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
	elapsed = 0.0
	_refresh()

func _process(delta: float) -> void:
	if not visible or step == "pilih":
		return
	elapsed += delta
	match step:
		"lebur":
			value = clampf(value + (0.55 if held else -0.35) * delta, 0.0, 1.0)
			if value > 0.55 and value < 0.8:
				progress += delta
			if progress >= 3.0:
				scores.append(clampf(5.0 / elapsed, 0.0, 1.0))
				step = "tuang"
				held = false
				value = 0.0
				_refresh()
		"tuang":
			if held:
				value += 0.45 * delta
				if value >= 1.0:
					_poured(0.2)
		"tempa":
			value = pingpong(elapsed * 0.8, 1.0)
	bar.queue_redraw()

func _draw_bar() -> void:
	var w := bar.size.x
	var zone: Vector2 = {"lebur": Vector2(0.55, 0.8), "tuang": Vector2(0.8, 0.9), "tempa": Vector2(0.4, 0.6)}.get(step, Vector2.ZERO)
	bar.draw_rect(Rect2(0, 0, w, 46), Color(0.15, 0.15, 0.18))
	bar.draw_rect(Rect2(w * zone.x, 0, w * (zone.y - zone.x), 46), Color(0.2, 0.65, 0.3))
	if step == "tempa":
		bar.draw_rect(Rect2(w * value - 6, -4, 12, 54), Color.WHITE)
	else:
		bar.draw_rect(Rect2(0, 10, w * value, 26), Color(1.0, 0.5, 0.1))
	if step == "lebur":
		bar.draw_rect(Rect2(0, 56, w * progress / 3.0, 12), Color(1.0, 0.85, 0.2))
