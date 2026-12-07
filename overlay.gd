extends Control
# Layar menu awal dan layar kalah. Menutup seluruh layar supaya tombol di belakang tidak kepencet.

signal start_pressed
signal retry_pressed

var _title: Label
var _info: Label
var _best: Label
var _button: Button
var _mode := "menu"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.05, 0.72)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 18)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)

	_title = _label(86, Color(0.95, 0.25, 0.2))
	box.add_child(_title)
	_info = _label(34, Color(0.92, 0.92, 0.95))
	box.add_child(_info)
	_best = _label(30, Color(1.0, 0.8, 0.3))
	box.add_child(_best)

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(center)
	_button = Button.new()
	_button.custom_minimum_size = Vector2(380, 100)
	_button.add_theme_font_size_override("font_size", 44)
	_button.pressed.connect(_on_pressed)
	center.add_child(_button)


func _label(size: int, col: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func show_menu(best: int) -> void:
	_mode = "menu"
	_title.text = "SLASHING WORLD"
	_info.text = "Bertahan dari gelombang musuh sebanyak mungkin"
	_best.text = "SKOR TERTINGGI: %d" % best
	_button.text = "MULAI"
	visible = true


func show_gameover(score: int, best: int, wave: int, record: bool) -> void:
	_mode = "over"
	_title.text = "KAMU KALAH"
	_info.text = "Gelombang %d    Skor %d" % [wave, score]
	_best.text = ("REKOR BARU! %d" % best) if record else ("SKOR TERTINGGI: %d" % best)
	_button.text = "MAIN LAGI"
	visible = true


func _on_pressed() -> void:
	visible = false
	if _mode == "menu":
		start_pressed.emit()
	else:
		retry_pressed.emit()
