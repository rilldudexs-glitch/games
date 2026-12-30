class_name Title
extends Control
# Layar judul: gambar pulau melayang, judul emas, tombol emas berpermata.

const BG := preload("res://assets/menu_bg.jpg")
const FONT := preload("res://assets/CinzelDecorative-Black.ttf")
const SETTINGS := "user://settings.cfg"
const GOLD := Color(1.0, 0.82, 0.38)
const SAPPHIRE := Color(0.2, 0.55, 1.0)
const RUBY := Color(0.95, 0.16, 0.3)
const EMERALD := Color(0.1, 0.8, 0.5)
static var skip := false  # sesudah "START GAME" adegan dimuat ulang tanpa layar judul

var game: Node
var bg := TextureRect.new()
var box := Control.new()  # panggung 1280x720 di tengah layar
var popup: Control
var time := 0.0
var sparks: Array = []

class GemButton extends Button:
	var caption := ""
	var gem := Color.WHITE
	var font_size := 34

	func _init(label: String, color: Color, size_px: Vector2, fs: int) -> void:
		caption = label
		gem = color
		font_size = fs
		size = size_px
		focus_mode = Control.FOCUS_NONE
		for state in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		button_down.connect(queue_redraw)
		button_up.connect(queue_redraw)

	func _plate(r: Rect2, cut: float) -> PackedVector2Array:
		return PackedVector2Array([r.position + Vector2(cut, 0), Vector2(r.end.x - cut, r.position.y), Vector2(r.end.x, r.get_center().y), Vector2(r.end.x - cut, r.end.y), Vector2(r.position.x + cut, r.end.y), Vector2(r.position.x, r.get_center().y)])

	func _fill(points: PackedVector2Array, top: Color, bottom: Color, r: Rect2) -> void:
		var colors := PackedColorArray()
		for p in points:
			colors.append(top.lerp(bottom, clampf((p.y - r.position.y) / r.size.y, 0, 1)))
		draw_polygon(points, colors)

	func _gem(at: Vector2, w: float, h: float, color: Color) -> void:
		var p := [at + Vector2(0, -h), at + Vector2(w, 0), at + Vector2(0, h), at + Vector2(-w, 0)]
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -h - 5), at + Vector2(w + 5, 0), at + Vector2(0, h + 5), at + Vector2(-w - 5, 0)]), Color(1.0, 0.8, 0.3))
		var shade := [color.lightened(0.55), color, color.darkened(0.45), color.lightened(0.2)]
		for i in 4:  # empat faset
			draw_colored_polygon(PackedVector2Array([at, p[i], p[(i + 1) % 4]]), shade[(i + 3) % 4])
		draw_circle(at + Vector2(-w * 0.25, -h * 0.35), w * 0.13, Color(1, 1, 1, 0.9))

	func _draw() -> void:
		var down := button_pressed or is_pressed()
		var r := Rect2(Vector2(0, 3 if down else 0), size)
		var cut := size.y * 0.42
		draw_colored_polygon(_plate(Rect2(r.position + Vector2(0, 7), r.size), cut), Color(0, 0, 0, 0.45))
		_fill(_plate(r, cut), Color(1.0, 0.95, 0.68), Color(0.55, 0.32, 0.06), r)
		var mid := r.grow(-5)
		_fill(_plate(mid, cut - 3), Color(0.45, 0.26, 0.05), Color(0.98, 0.76, 0.28), mid)
		var inner := r.grow(-9)
		_fill(_plate(inner, cut - 6), Color(0.13, 0.17, 0.38), Color(0.03, 0.04, 0.12), inner)
		var line := _plate(r.grow(-13), cut - 9)
		line.append(line[0])
		draw_polyline(line, Color(1.0, 0.84, 0.42, 0.55), 1.5, true)
		var y := r.get_center().y
		_gem(Vector2(r.position.x + 4, y), size.y * 0.17, size.y * 0.25, gem)
		_gem(Vector2(r.end.x - 4, y), size.y * 0.17, size.y * 0.25, gem)
		_gem(Vector2(r.get_center().x, r.position.y + 2), size.y * 0.13, size.y * 0.13, gem)
		var f: Font = FONT
		var base := Vector2(0, y + font_size * 0.36)
		draw_string_outline(f, base, caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, 8, Color(0.12, 0.06, 0))
		draw_string(f, base, caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, Color(0.5, 0.48, 0.45) if disabled else Color(1.0, 0.9, 0.6))

func _init(main: Node, has_save: bool) -> void:
	game = main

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
	_title("WORLD FORGE", 224, 104)

	var go := GemButton.new("CONTINUE", SAPPHIRE, Vector2(372, 86), 34)
	go.position = Vector2(250, 472)
	go.disabled = not has_save
	go.pressed.connect(_click.bind(_continue))
	box.add_child(go)
	var start := GemButton.new("START GAME", RUBY, Vector2(372, 86), 34)
	start.position = Vector2(658, 472)
	start.pressed.connect(_click.bind(_start.bind(has_save)))
	box.add_child(start)
	var small := [["SETTINGS", _settings], ["CREDITS", _credits]]
	if not OS.has_feature("web"):  # di browser game tidak bisa menutup dirinya sendiri
		small.append(["QUIT", _quit])
	var left := 640.0 - (small.size() * 250 + (small.size() - 1) * 30) / 2.0
	for i in small.size():
		var b := GemButton.new(small[i][0], EMERALD, Vector2(250, 62), 23)
		b.position = Vector2(left + i * 280, 594)
		b.pressed.connect(_click.bind(small[i][1]))
		box.add_child(b)

	modulate.a = 0.0

func _ready() -> void:
	create_tween().tween_property(self, "modulate:a", 1.0, 0.7)

func _title(text: String, center_y: float, fs: int) -> void:
	for layer in 2:
		var l := Label.new()
		l.text = text
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.position = Vector2(-160, center_y - 90)
		l.size = Vector2(1600, 180)
		var spaced := FontVariation.new()  # tanpa jarak, huruf L tertimpa D
		spaced.base_font = FONT
		spaced.spacing_glyph = 10
		l.add_theme_font_override("font", spaced)
		l.add_theme_font_size_override("font_size", fs)
		if layer == 0:  # bayangan dan garis tepi
			l.add_theme_color_override("font_color", Color(0.3, 0.16, 0.02))
			l.add_theme_color_override("font_outline_color", Color(0.09, 0.04, 0.02, 0.96))
			l.add_theme_constant_override("outline_size", 22)
			l.add_theme_color_override("font_shadow_color", Color(1.0, 0.62, 0.12, 0.28))
			l.add_theme_constant_override("shadow_outline_size", 52)
			l.add_theme_constant_override("shadow_offset_x", 0)
			l.add_theme_constant_override("shadow_offset_y", 6)
		else:  # isi emas bergradasi dengan kilau lewat
			var shader := Shader.new()
			shader.code = """shader_type canvas_item;
varying vec2 p;
void vertex() { p = VERTEX; }
void fragment() {
	float t = clamp((p.y - 50.0) / 80.0, 0.0, 1.0);
	vec3 c = mix(vec3(1.0, 0.98, 0.78), vec3(1.0, 0.76, 0.22), smoothstep(0.0, 0.5, t));
	c = mix(c, vec3(0.68, 0.38, 0.06), smoothstep(0.5, 0.6, t));
	c = mix(c, vec3(1.0, 0.85, 0.4), smoothstep(0.62, 1.0, t));
	float s = 1.0 - smoothstep(0.0, 45.0, abs(p.x + p.y * 0.6 - mod(TIME * 520.0, 2800.0)));
	COLOR = vec4(mix(c, vec3(1.0), s * 0.85), COLOR.a);
}"""
			var m := ShaderMaterial.new()
			m.shader = shader
			l.material = m
		box.add_child(l)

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

func _start(has_save: bool) -> void:
	if not has_save:
		game.close_journal()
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
	game.get_tree().reload_current_scene()

func _settings() -> void:
	_popup("SETTINGS", "Volume suara", [["TUTUP", SAPPHIRE, _close]])
	var slider := HSlider.new()
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = db_to_linear(AudioServer.get_bus_volume_db(0))
	slider.position = Vector2(420, 370)
	slider.size = Vector2(440, 48)
	slider.value_changed.connect(set_volume)
	slider.drag_ended.connect(func(_changed: bool) -> void:
		var cfg := ConfigFile.new()
		cfg.set_value("audio", "volume", slider.value)
		cfg.save(SETTINGS)
		game.sfx.play("pickup"))
	popup.add_child(slider)

static func set_volume(v: float) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v, 0.0001)))

static func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS) == OK:
		set_volume(float(cfg.get_value("audio", "volume", 1.0)))

func _credits() -> void:
	_popup("CREDITS", "World Forge\nIde & arahan: rilldudexs\nDibuat dengan Godot Engine\nFont: Cinzel Decorative (OFL)", [["TUTUP", SAPPHIRE, _close]])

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
	for row in [[head, 190.0, 40, GOLD, FONT], [body, 270.0, 26, Color.WHITE, null]]:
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
		var b := GemButton.new(buttons[i][0], buttons[i][1], Vector2(240, 66), 22)
		b.position = Vector2(left + i * 280, 478)
		var action: Callable = buttons[i][2]
		b.pressed.connect(func() -> void:
			game.sfx.play("click")
			action.call())
		popup.add_child(b)

func _close() -> void:
	popup.queue_free()
	popup = null
