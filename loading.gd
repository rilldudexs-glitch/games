extends Control
# Layar loading: memuat game utama di latar belakang sambil menampilkan progres.

const TARGET := "res://main.tscn"
const MIN_TIME := 1.6

var _bar_w := 600.0
var _fill: ColorRect
var _pct: Label
var _shown := 0.0
var _t := 0.0
var _done := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fill := ColorRect.new()
	fill.color = Color(0.28, 0.6, 0.98)
	fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fill)
	var stage := Control.new()
	stage.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	stage.offset_left = -640
	stage.offset_right = 640
	stage.offset_top = -360
	stage.offset_bottom = 360
	add_child(stage)
	var tr := TextureRect.new()
	tr.texture = load("res://assets/ui/loading_bg.jpg")
	tr.size = Vector2(1280, 720)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	stage.add_child(tr)
	# trek bar (posisi sama dengan bar di gambar)
	var track := Panel.new()
	track.position = Vector2(337, 592)
	track.size = Vector2(606, 44)
	var ts := StyleBoxFlat.new()
	ts.bg_color = Color(0.1, 0.1, 0.12)
	ts.border_color = Color(0.95, 0.95, 0.95)
	ts.set_border_width_all(3)
	ts.set_corner_radius_all(22)
	track.add_theme_stylebox_override("panel", ts)
	stage.add_child(track)
	_fill = ColorRect.new()
	_fill.color = Color(1.0, 0.78, 0.15)
	_fill.position = Vector2(344, 599)
	_fill.size = Vector2(0, 30)
	stage.add_child(_fill)
	_bar_w = 592.0
	var l1 := _text("Loading...", 28)
	l1.position = Vector2(340, 548)
	l1.size = Vector2(600, 40)
	stage.add_child(l1)
	_pct = _text("0%", 26)
	_pct.position = Vector2(340, 640)
	_pct.size = Vector2(600, 40)
	stage.add_child(_pct)
	ResourceLoader.load_threaded_request(TARGET)


func _text(t: String, size: int) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(1, 1, 1))
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.1, 0.15))
	l.add_theme_constant_override("outline_size", 8)
	return l


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	var prog := []
	var st := ResourceLoader.load_threaded_get_status(TARGET, prog)
	var real := 1.0 if st == ResourceLoader.THREAD_LOAD_LOADED else (float(prog[0]) * 0.9 if prog.size() > 0 else 0.0)
	var goal := minf(real, _t / MIN_TIME)
	_shown = move_toward(_shown, goal, delta * 1.2)
	_fill.size.x = _bar_w * _shown
	_pct.text = "%d%%" % int(_shown * 100.0)
	if _shown >= 0.999 and st == ResourceLoader.THREAD_LOAD_LOADED:
		_done = true
		var scn := ResourceLoader.load_threaded_get(TARGET) as PackedScene
		get_tree().change_scene_to_packed(scn)
