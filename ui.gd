extends Control
# Ikon gambar kode (tanpa file): dipakai tombol aksi, hotbar, tas, dan bar HP.

var kind := ""
var color := Color.WHITE

static func make(kind_: String, size_: float, color_ := Color.WHITE) -> Control:
	var c: Control = load("res://ui.gd").new()
	c.kind = kind_
	c.color = color_
	c.custom_minimum_size = Vector2(size_, size_)
	c.size = Vector2(size_, size_)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

func set_icon(kind_: String, color_ := Color.WHITE) -> void:
	if kind != kind_ or color != color_:
		kind = kind_
		color = color_
		queue_redraw()

# koordinat ikon dalam kotak 100x100
func _poly(points: Array, c: Color) -> void:
	var out := PackedVector2Array()
	for p in points:
		out.append(p * size / 100.0)
	draw_colored_polygon(out, c)

func _line(a: Vector2, b: Vector2, c: Color, w: float) -> void:
	draw_line(a * size / 100.0, b * size / 100.0, c, w * size.x / 100.0, true)

func _draw() -> void:
	var wood := Color(0.62, 0.42, 0.22)
	var iron := Color(0.85, 0.88, 0.93)
	match kind:
		"beliung":
			_line(Vector2(22, 85), Vector2(66, 34), wood, 11)
			_poly([Vector2(22, 24), Vector2(50, 12), Vector2(74, 22), Vector2(88, 48), Vector2(90, 74), Vector2(72, 46), Vector2(58, 32), Vector2(40, 26)], iron)
		"koin":
			draw_circle(size / 2, size.x * 0.44, Color(0.85, 0.6, 0.1))
			draw_circle(size / 2, size.x * 0.32, Color(1.0, 0.85, 0.3))
			_line(Vector2(50, 30), Vector2(50, 70), Color(0.75, 0.5, 0.05), 9)
		"toko":
			_poly([Vector2(8, 34), Vector2(20, 10), Vector2(80, 10), Vector2(92, 34)], Color(0.9, 0.25, 0.2))
			_poly([Vector2(16, 40), Vector2(84, 40), Vector2(84, 88), Vector2(16, 88)], Color(0.95, 0.85, 0.65))
			_poly([Vector2(40, 56), Vector2(60, 56), Vector2(60, 88), Vector2(40, 88)], wood)
		"pedang":
			_poly([Vector2(90, 8), Vector2(86, 28), Vector2(42, 72), Vector2(28, 58), Vector2(72, 14)], color)
			_line(Vector2(22, 50), Vector2(50, 78), Color(0.95, 0.75, 0.2), 10)
			_line(Vector2(34, 66), Vector2(14, 86), wood, 11)
		"palu":
			_line(Vector2(24, 86), Vector2(62, 40), wood, 11)
			_poly([Vector2(40, 22), Vector2(58, 6), Vector2(94, 40), Vector2(76, 58)], iron)
		"bicara":
			_poly([Vector2(10, 14), Vector2(90, 14), Vector2(90, 66), Vector2(48, 66), Vector2(24, 90), Vector2(28, 66), Vector2(10, 66)], Color.WHITE)
			for x in [30, 50, 70]:
				draw_circle(Vector2(x, 40) * size / 100.0, size.x * 0.06, Color(0.3, 0.2, 0.1))
		"tas":
			_line(Vector2(36, 34), Vector2(36, 16), wood, 8)
			_line(Vector2(64, 34), Vector2(64, 16), wood, 8)
			_line(Vector2(34, 16), Vector2(66, 16), wood, 8)
			_poly([Vector2(20, 30), Vector2(80, 30), Vector2(90, 90), Vector2(10, 90)], Color(0.75, 0.5, 0.26))
			_poly([Vector2(20, 30), Vector2(80, 30), Vector2(82, 52), Vector2(18, 52)], Color(0.55, 0.35, 0.18))
			_line(Vector2(50, 46), Vector2(50, 62), Color(1.0, 0.82, 0.3), 12)
		"hati":
			var red := Color(0.95, 0.25, 0.3)
			draw_circle(Vector2(31, 36) * size / 100.0, size.x * 0.23, red)
			draw_circle(Vector2(69, 36) * size / 100.0, size.x * 0.23, red)
			_poly([Vector2(10, 45), Vector2(90, 45), Vector2(50, 90)], red)
		"helm":
			_poly([Vector2(16, 62), Vector2(20, 34), Vector2(36, 16), Vector2(64, 16), Vector2(80, 34), Vector2(84, 62), Vector2(66, 62), Vector2(62, 46), Vector2(38, 46), Vector2(34, 62)], color)
			_line(Vector2(50, 10), Vector2(50, 42), color.lightened(0.4), 8)
			_line(Vector2(18, 68), Vector2(82, 68), color.darkened(0.3), 8)
		"zirah":
			_poly([Vector2(14, 18), Vector2(36, 12), Vector2(50, 24), Vector2(64, 12), Vector2(86, 18), Vector2(92, 42), Vector2(76, 46), Vector2(72, 88), Vector2(28, 88), Vector2(24, 46), Vector2(8, 42)], color)
			_line(Vector2(50, 30), Vector2(50, 82), color.darkened(0.3), 6)
		"sepatu":
			_poly([Vector2(26, 12), Vector2(56, 12), Vector2(58, 56), Vector2(90, 66), Vector2(90, 86), Vector2(24, 86)], color)
			_line(Vector2(24, 26), Vector2(58, 26), color.lightened(0.4), 7)
		"rune":
			_poly([Vector2(50, 6), Vector2(86, 28), Vector2(86, 72), Vector2(50, 94), Vector2(14, 72), Vector2(14, 28)], color.darkened(0.45))
			_line(Vector2(38, 26), Vector2(38, 74), color.lightened(0.3), 8)
			_line(Vector2(38, 30), Vector2(64, 46), color.lightened(0.3), 8)
			_line(Vector2(64, 46), Vector2(38, 58), color.lightened(0.3), 8)
		"bahan":
			_poly([Vector2(30, 14), Vector2(70, 14), Vector2(92, 42), Vector2(50, 90), Vector2(8, 42)], color)
			_poly([Vector2(30, 14), Vector2(70, 14), Vector2(60, 42), Vector2(40, 42)], color.lightened(0.4))
			_poly([Vector2(8, 42), Vector2(40, 42), Vector2(50, 90)], color.darkened(0.25))
