extends Control
# Layar "Main Berdua": jadi host atau gabung lewat IP (WiFi/hotspot yang sama)

signal host_pressed
signal join_pressed(ip: String)
signal mode_pressed(mode: String)
signal cancel_pressed

var _status: Label
var _ip: LineEdit
var _modes: HBoxContainer
var _start_row: HBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.1, 0.2, 0.94)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	vb.custom_minimum_size = Vector2(760, 0)
	center.add_child(vb)
	var t := _label("MAIN BERDUA", 52, Color(1, 0.85, 0.3))
	vb.add_child(t)
	var hint := _label("Dua HP harus di WiFi / hotspot yang sama", 26, Color(0.85, 0.95, 1))
	vb.add_child(hint)
	_status = _label("", 30, Color(1, 1, 1))
	_status.custom_minimum_size = Vector2(0, 80)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_status)
	_start_row = HBoxContainer.new()
	_start_row.add_theme_constant_override("separation", 20)
	_start_row.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(_start_row)
	_start_row.add_child(_btn("JADI HOST", Color(0.98, 0.7, 0.1), func(): host_pressed.emit()))
	_ip = LineEdit.new()
	_ip.placeholder_text = "IP host (mis. 192.168.1.5)"
	_ip.custom_minimum_size = Vector2(330, 60)
	_ip.add_theme_font_size_override("font_size", 28)
	_ip.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_URL
	_start_row.add_child(_ip)
	_start_row.add_child(_btn("GABUNG", Color(0.3, 0.8, 0.45), func(): join_pressed.emit(_ip.text.strip_edges())))
	_modes = HBoxContainer.new()
	_modes.add_theme_constant_override("separation", 20)
	_modes.alignment = BoxContainer.ALIGNMENT_CENTER
	_modes.visible = false
	vb.add_child(_modes)
	_modes.add_child(_btn("KOOP (lawan komputer)", Color(0.35, 0.6, 0.98), func(): mode_pressed.emit("pvp")))
	_modes.add_child(_btn("VS (saling serang)", Color(0.95, 0.35, 0.35), func(): mode_pressed.emit("ffa")))
	vb.add_child(_btn("BATAL", Color(0.5, 0.5, 0.55), func(): cancel_pressed.emit()))


func set_status(text: String) -> void:
	_status.text = text


# host sudah tersambung -> pilih mode; tamu -> tunggu host
func set_connected(is_host: bool) -> void:
	_start_row.visible = false
	_modes.visible = is_host


func reset() -> void:
	_start_row.visible = true
	_modes.visible = false
	_status.text = ""


func _label(text: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 8)
	return l


func _btn(text: String, col: Color, fn: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(250, 60)
	b.add_theme_font_size_override("font_size", 28)
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(14)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_stylebox_override("pressed", sb)
	b.pressed.connect(fn)
	return b
