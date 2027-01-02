class_name Title
extends Control
# Layar judul: gambar pulau melayang, logo perak-emas, tombol emas berpermata di kiri.

const BG := preload("res://assets/menu_bg.jpg")
const CINZEL := preload("res://assets/Cinzel.ttf")
const SETTINGS := "user://settings.cfg"
const GOLD := Color(1.0, 0.82, 0.38)
const SAPPHIRE := Color(0.2, 0.55, 1.0)
const RUBY := Color(0.95, 0.16, 0.3)
const EMERALD := Color(0.1, 0.8, 0.5)
static var fresh := false  # mulai baru: putar film pembuka
static var skip := false  # sesudah "START GAME" adegan dimuat ulang tanpa layar judul

var game: Node
var bg := TextureRect.new()
var box := Control.new()  # panggung 1280x720 di tengah layar
var popup: Control
var time := 0.0
var sparks: Array = []
var font := FontVariation.new()

class GemButton extends Button:
	var caption := ""
	var gem := Color.WHITE
	var font_size := 24
	var font: Font
	var icon_name := ""  # diamond, gear, people, exit; kosong = teks di tengah
	var bright := false  # pilihan utama: menyala emas

	func _init(label: String, color: Color, size_px: Vector2, fs: int, face: Font, symbol := "", highlight := false) -> void:
		caption = label
		gem = color
		font_size = fs
		size = size_px
		font = face
		icon_name = symbol
		bright = highlight
		focus_mode = Control.FOCUS_NONE
		for state in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		button_down.connect(queue_redraw)
		button_up.connect(queue_redraw)

	func _plate(r: Rect2) -> PackedVector2Array:
		var cut := r.size.y * 0.5
		return PackedVector2Array([r.position + Vector2(cut, 0), Vector2(r.end.x - cut, r.position.y), Vector2(r.end.x, r.get_center().y), Vector2(r.end.x - cut, r.end.y), Vector2(r.position.x + cut, r.end.y), Vector2(r.position.x, r.get_center().y)])

	func _ring(r: Rect2, color: Color, width: float) -> void:
		var line := _plate(r)
		line.append(line[0])
		draw_polyline(line, color, width, true)

	func _diamond(at: Vector2, w: float, color: Color) -> void:
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -w), at + Vector2(w, 0), at + Vector2(0, w), at + Vector2(-w, 0)]), color)

	func _gem(at: Vector2, w: float) -> void:
		_diamond(at, w + 5, Color(1.0, 0.82, 0.38))
		_diamond(at, w + 2, Color(0.1, 0.07, 0.05))
		var p := [at + Vector2(0, -w), at + Vector2(w, 0), at + Vector2(0, w), at + Vector2(-w, 0)]
		var shade := [gem.lightened(0.25), gem, gem.darkened(0.45), gem.lightened(0.6)]
		for i in 4:  # empat faset
			draw_colored_polygon(PackedVector2Array([at, p[i], p[(i + 1) % 4]]), shade[i])

	func _symbol(at: Vector2, color: Color) -> void:
		match icon_name:
			"diamond":
				_diamond(at, 11, color)
				_diamond(at, 4, Color(0.08, 0.07, 0.14))
			"gear":
				for i in 8:
					var d := Vector2.from_angle(i * TAU / 8)
					draw_line(at + d * 6, at + d * 12, color, 4.5)
				draw_arc(at, 6, 0, TAU, 20, color, 4.0, true)
			"people":
				draw_circle(at + Vector2(-5, -5), 4.5, color)
				draw_circle(at + Vector2(6, -4), 3.8, color)
				draw_rect(Rect2(at + Vector2(-12, 2), Vector2(14, 8)), color)
				draw_rect(Rect2(at + Vector2(4, 3), Vector2(8, 7)), color)
			"exit":
				draw_polyline(PackedVector2Array([at + Vector2(3, -6), at + Vector2(3, -11), at + Vector2(-10, -11), at + Vector2(-10, 11), at + Vector2(3, 11), at + Vector2(3, 6)]), color, 3.0)
				draw_line(at + Vector2(-3, 0), at + Vector2(9, 0), color, 3.0)
				draw_colored_polygon(PackedVector2Array([at + Vector2(7, -6), at + Vector2(14, 0), at + Vector2(7, 6)]), color)

	func _draw() -> void:
		var r := Rect2(Vector2(0, 3 if button_pressed else 0), size)
		if bright:
			for i in 4:  # pendar emas
				draw_colored_polygon(_plate(r.grow(4 + i * 4)), Color(1.0, 0.72, 0.2, 0.11 - i * 0.022))
		draw_colored_polygon(_plate(Rect2(r.position + Vector2(0, 5), r.size)), Color(0, 0, 0, 0.4))
		draw_colored_polygon(_plate(r), Color(0.2, 0.13, 0.06, 0.95) if bright else Color(0.07, 0.06, 0.14, 0.9))
		_ring(r, Color(1.0, 0.86, 0.45) if bright else Color(0.72, 0.56, 0.26), 3.0)
		_ring(r.grow(-6), Color(1.0, 0.82, 0.4, 0.6 if bright else 0.28), 1.2)
		var y := r.get_center().y
		_gem(Vector2(r.position.x + 24, y), size.y * 0.2)
		_diamond(Vector2(r.end.x - 24, y), 7, Color(1.0, 0.82, 0.4))
		_diamond(Vector2(r.end.x - 24, y), 3.5, gem)
		var color := Color(0.5, 0.48, 0.5) if disabled else Color(1.0, 0.95, 0.78) if bright else Color(0.93, 0.86, 0.68)
		var base := Vector2(0, y + font_size * 0.36)
		var align := HORIZONTAL_ALIGNMENT_CENTER
		if icon_name != "":
			_symbol(Vector2(r.position.x + 68, y), color)
			base.x = 96
			align = HORIZONTAL_ALIGNMENT_LEFT
		draw_string_outline(font, base, caption, align, size.x - base.x, font_size, 6, Color(0.08, 0.04, 0))
		draw_string(font, base, caption, align, size.x - base.x, font_size, color)

func _init(main: Node, has_save: bool) -> void:
	game = main
	font.base_font = CINZEL
	font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 800}

	bg.texture = BG
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var fx := Control.new()
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fx)
	fx.draw.connect(_draw_sparks.bind(fx))
	set_meta("fx", fx)
	for i in 46:
		sparks.append([randf(), randf(), randf_range(1.0, 3.4), randf() * TAU, GOLD if i % 3 else Color(0.55, 0.82, 1.0)])

	box.size = Vector2(1280, 720)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	var trim := Control.new()
	trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(trim)
	trim.draw.connect(_draw_trim.bind(trim))
	_word("WORLD", 208, 96, Color(1, 1, 1), Color(0.6, 0.66, 0.8))
	_word("FORGE", 318, 124, Color(1.0, 0.94, 0.68), Color(0.78, 0.5, 0.12))
	_label("v0.36", Vector2(46, 672), 18, Color(0.8, 0.76, 0.66))

	var entries := [["Continue", SAPPHIRE, "diamond", _continue], ["New Game", RUBY, "diamond", _start.bind(has_save)], ["Settings", EMERALD, "gear", _settings], ["Credits", EMERALD, "people", _credits]]
	if not OS.has_feature("web"):  # di browser game tidak bisa menutup dirinya sendiri
		entries.append(["Quit", EMERALD, "exit", _quit])
	for i in entries.size():
		var e: Array = entries[i]
		var b := GemButton.new(e[0], e[1], Vector2(320, 56), 24, font, e[2], i == (0 if has_save else 1))
		b.position = Vector2(60, 336 + i * 66)
		b.disabled = i == 0 and not has_save
		b.pressed.connect(_click.bind(e[3]))
		box.add_child(b)

	modulate.a = 0.0

func _ready() -> void:
	create_tween().tween_property(self, "modulate:a", 1.0, 0.7)

func _label(text: String, at: Vector2, fs: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.position = at
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", color)
	box.add_child(l)
	return l

# satu kata logo: lapisan garis tepi gelap, lalu isi logam bergradasi dengan kilau lewat
func _word(text: String, center_y: float, fs: int, light: Color, dark: Color) -> void:
	for layer in 2:
		var l := _label(text, Vector2(140, center_y - 90), fs, Color(0.3, 0.2, 0.1))
		l.size = Vector2(1000, 180)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if layer == 0:
			l.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.1, 0.97))
			l.add_theme_constant_override("outline_size", 20)
			l.add_theme_color_override("font_shadow_color", Color(0.25, 0.4, 1.0, 0.3))
			l.add_theme_constant_override("shadow_outline_size", 48)
			l.add_theme_constant_override("shadow_offset_x", 0)
			l.add_theme_constant_override("shadow_offset_y", 7)
		else:
			var shader := Shader.new()
			shader.code = """shader_type canvas_item;
uniform vec4 light : source_color;
uniform vec4 dark : source_color;
uniform float half_h;
varying vec2 p;
void vertex() { p = VERTEX; }
void fragment() {
	float t = clamp((p.y - 90.0 + half_h) / (half_h * 2.0), 0.0, 1.0);
	vec3 c = mix(light.rgb, mix(light.rgb, dark.rgb, 0.35), smoothstep(0.0, 0.5, t));
	c = mix(c, dark.rgb, smoothstep(0.5, 0.58, t));
	c = mix(c, mix(dark.rgb, light.rgb, 0.7), smoothstep(0.62, 1.0, t));
	float s = 1.0 - smoothstep(0.0, 45.0, abs(p.x + p.y * 0.6 - mod(TIME * 420.0, 2400.0)));
	COLOR = vec4(mix(c, vec3(1.0), s * 0.85), COLOR.a);
}"""
			var m := ShaderMaterial.new()
			m.shader = shader
			m.set_shader_parameter("light", light)
			m.set_shader_parameter("dark", dark)
			m.set_shader_parameter("half_h", fs * 0.36)
			l.material = m

# hiasan emas: garis bermata di bawah logo, sisi WORLD, sudut layar, kompas
func _draw_trim(c: Control) -> void:
	var diamond := func(at: Vector2, w: float, h: float, color: Color) -> void:
		c.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -h), at + Vector2(w, 0), at + Vector2(0, h), at + Vector2(-w, 0)]), color)
	var rule := func(from: Vector2, to: Vector2) -> void:
		c.draw_line(from, to, Color(0.08, 0.05, 0.1), 8.0, true)
		c.draw_line(from, to, GOLD, 3.0, true)
		diamond.call(to, 9, 5, GOLD)
	for side: int in [-1, 1]:
		rule.call(Vector2(640 + side * 215, 208), Vector2(640 + side * 340, 208))
		rule.call(Vector2(640 + side * 36, 402), Vector2(640 + side * 260, 402))
	diamond.call(Vector2(640, 406), 30, 42, Color(0.1, 0.07, 0.1))
	diamond.call(Vector2(640, 406), 24, 36, GOLD)
	diamond.call(Vector2(640, 402), 15, 19, SAPPHIRE)
	diamond.call(Vector2(640, 397), 6, 8, Color(0.85, 0.96, 1.0))
	for y: float in [34.0, 684.0]:
		var x := 34.0 if y < 100 else 150.0
		rule.call(Vector2(x + 16, y), Vector2(x + 190, y))
		diamond.call(Vector2(x, y), 10, 10, GOLD)
		diamond.call(Vector2(x, y), 4, 4, Color(0.1, 0.07, 0.1))
	var at := Vector2(1224, 54)
	c.draw_circle(at, 30, Color(0.07, 0.06, 0.14, 0.8))
	c.draw_arc(at, 30, 0, TAU, 40, GOLD, 2.5, true)
	for i in 8:
		var d := Vector2.from_angle(i * TAU / 8)
		var long := 38.0 if i % 2 == 0 else 22.0
		c.draw_colored_polygon(PackedVector2Array([at + d * long, at + d.orthogonal() * 6, at - d.orthogonal() * 6]), GOLD)
	diamond.call(at, 7, 7, SAPPHIRE)

func _process(delta: float) -> void:
	time += delta
	size = get_viewport_rect().size
	var zoom := 1.03 + 0.02 * sin(time * 0.25)  # gambar pelan-pelan bernapas
	bg.size = size * zoom
	bg.position = (size - bg.size) / 2.0
	box.position = (size - box.size) / 2.0
	(get_meta("fx") as Control).queue_redraw()

func _draw_sparks(fx: Control) -> void:
	for s in sparks:
		var at := Vector2(s[0] * size.x, fposmod(s[1] - time * 0.012 * s[2], 1.0) * size.y)
		var glow: float = 0.35 + 0.65 * absf(sin(time * 1.3 + s[3]))
		var r: float = s[2] * (0.6 + glow)
		fx.draw_circle(at, r * 2.6, Color(s[4], 0.1 * glow))
		fx.draw_line(at - Vector2(r * 2, 0), at + Vector2(r * 2, 0), Color(s[4], glow * 0.8), 1.2)
		fx.draw_line(at - Vector2(0, r * 2), at + Vector2(0, r * 2), Color(s[4], glow * 0.8), 1.2)

func _click(action: Callable) -> void:
	game.sfx.play("click")
	if popup == null:
		action.call()

func _continue() -> void:
	game.close_journal()
	if not FileAccess.file_exists(game.save_path):
		game.cine.opening()

func _start(has_save: bool) -> void:
	if not has_save:
		_continue()
		return
	_popup("MULAI DARI AWAL?", "Progress sekarang akan dihapus.\nSatu cadangan disimpan di HP.", [["BATAL", SAPPHIRE, _close], ["YA, MULAI", RUBY, _wipe]])

func _wipe() -> void:
	var path: String = game.save_path
	var source := path if FileAccess.file_exists(path) else path + ".bak"
	if DirAccess.copy_absolute(source, path + ".lama") != OK:
		_close()
		_popup("GAGAL", "Cadangan tidak bisa dibuat.\nProgress tidak dihapus.", [["OK", SAPPHIRE, _close]])
		return
	for file in [path, path + ".bak", path + ".tmp"]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	skip = true
	fresh = true
	game.get_tree().reload_current_scene()

func _settings() -> void:
	var buttons := [["TUTUP", SAPPHIRE, _close]]
	if FileAccess.file_exists(game.save_path + ".lama"):
		buttons.append(["CADANGAN", RUBY, _ask_restore])
	_popup("SETTINGS", "Volume suara", buttons)
	var eco := GemButton.new("", EMERALD, Vector2(440, 50), 20, font)
	eco.caption = "MODE HEMAT: %s" % ("NYALA" if game.thrifty else "MATI")
	eco.position = Vector2(420, 420)
	eco.pressed.connect(func() -> void:
		game.sfx.play("click")
		game.set_thrifty(not game.thrifty)
		var cfg := ConfigFile.new()
		cfg.load(SETTINGS)
		cfg.set_value("video", "hemat", game.thrifty)
		cfg.save(SETTINGS)
		eco.caption = "MODE HEMAT: %s" % ("NYALA" if game.thrifty else "MATI")
		eco.queue_redraw())
	popup.add_child(eco)
	var slider := HSlider.new()
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = db_to_linear(AudioServer.get_bus_volume_db(0))
	slider.position = Vector2(420, 340)
	slider.size = Vector2(440, 48)
	slider.value_changed.connect(set_volume)
	slider.drag_ended.connect(func(_changed: bool) -> void:
		var cfg := ConfigFile.new()
		cfg.load(SETTINGS)
		cfg.set_value("audio", "volume", slider.value)
		cfg.save(SETTINGS)
		game.sfx.play("pickup"))
	popup.add_child(slider)

static func load_thrifty() -> bool:
	var cfg := ConfigFile.new()
	return cfg.load(SETTINGS) == OK and bool(cfg.get_value("video", "hemat", false))

func _ask_restore() -> void:
	_close()
	_popup("BALIKIN CADANGAN?", "Progress sekarang ditukar dengan cadangan.\nBisa ditukar lagi kapan saja.", [["BATAL", SAPPHIRE, _close], ["YA, TUKAR", RUBY, _swap_backup]])

# tukar save sekarang dengan cadangan; tidak ada yang hilang
func _swap_backup() -> void:
	var path: String = game.save_path
	var spare := path + ".tukar"
	var had := FileAccess.file_exists(path)
	if (had and DirAccess.copy_absolute(path, spare) != OK) or DirAccess.copy_absolute(path + ".lama", path) != OK:
		_close()
		_popup("GAGAL", "Cadangan tidak bisa dibaca.\nProgress tidak diubah.", [["OK", SAPPHIRE, _close]])
		return
	if had:
		DirAccess.rename_absolute(spare, path + ".lama")
	for file in [path + ".bak", path + ".tmp"]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	skip = true
	game.get_tree().reload_current_scene()

static func set_volume(v: float) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v, 0.0001)))

static func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS) == OK:
		set_volume(float(cfg.get_value("audio", "volume", 1.0)))

func _credits() -> void:
	_popup("CREDITS", "World Forge\nIde & arahan: rilldudexs\nDibuat dengan Godot Engine\nFont: Cinzel (OFL)", [["TUTUP", SAPPHIRE, _close]])

func _quit() -> void:
	game.get_tree().quit()

func _popup(head: String, body: String, buttons: Array) -> void:
	popup = Control.new()
	popup.size = box.size
	box.add_child(popup)
	var shade := ColorRect.new()  # menahan sentuhan ke tombol di belakang
	shade.color = Color(0, 0, 0, 0.7)
	shade.position = Vector2(-640, -360)
	shade.size = Vector2(2560, 1440)
	popup.add_child(shade)
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", game._style(Color(0.05, 0.07, 0.18, 0.98), 22, GOLD))
	panel.position = Vector2(340, 160)
	panel.size = Vector2(600, 420)
	popup.add_child(panel)
	for row in [[head, 190.0, 40, GOLD, font], [body, 270.0, 26, Color.WHITE, null]]:
		var l := Label.new()
		l.text = row[0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(340, row[1])
		l.size = Vector2(600, 50)
		if row[4]:
			l.add_theme_font_override("font", row[4])
		l.add_theme_font_size_override("font_size", row[2])
		l.add_theme_color_override("font_color", row[3])
		popup.add_child(l)
	var left := 640.0 - (buttons.size() * 240 + (buttons.size() - 1) * 40) / 2.0
	for i in buttons.size():
		var b := GemButton.new(buttons[i][0], buttons[i][1], Vector2(240, 66), 22, font)
		b.position = Vector2(left + i * 280, 478)
		var action: Callable = buttons[i][2]
		b.pressed.connect(func() -> void:
			game.sfx.play("click")
			action.call())
		popup.add_child(b)

func _close() -> void:
	popup.queue_free()
	popup = null
