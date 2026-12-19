extends Control
# HUD: bar HP pemain (kiri atas) dan peringkat gaya (kanan atas).

const StyleMeter = preload("res://style_meter.gd")
const Absurd = preload("res://absurd.gd")

var player = null
var style = null
var wave := 0
var round_text := ""
var score := 0
var banner := ""
var banner_alpha := 0.0
var banner_age := 1.0
var flash := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	flash = maxf(flash - delta * 2.2, 0.0)
	queue_redraw()


func _draw() -> void:
	if player != null and not Absurd.nodmg:
		var ratio := clampf(float(player.hp) / float(player.max_hp), 0.0, 1.0)
		var hp_pos := Vector2(30, 30)
		var hp_size := Vector2(300, 26)
		draw_rect(Rect2(hp_pos, hp_size), Color(0.1, 0.1, 0.1, 0.8))
		draw_rect(Rect2(hp_pos, Vector2(hp_size.x * ratio, hp_size.y)), Color(0.3, 0.9, 0.4))
		draw_rect(Rect2(hp_pos, hp_size), Color(1, 1, 1, 0.7), false, 2.0)

	if player != null:
		var f := get_theme_default_font()
		var names: Array = player.STYLE_NAMES
		draw_string(f, Vector2(30, 82), "GAYA: " + String(names[player.style_idx]), HORIZONTAL_ALIGNMENT_LEFT, 300.0, 26, Color(1, 1, 1, 0.9))

	if style != null:
		var idx: int = style.rank_index()
		if idx >= 0:
			var vp := get_viewport_rect().size
			var col: Color = StyleMeter.COLORS[idx]
			var text: String = StyleMeter.RANKS[idx]
			var font := get_theme_default_font()
			draw_string(font, Vector2(vp.x - 250.0, 100.0), text, HORIZONTAL_ALIGNMENT_RIGHT, 220.0, 80, col)
			var bar_pos := Vector2(vp.x - 250.0, 115.0)
			var bar_size := Vector2(220, 10)
			var progress: float = style.rank_progress()
			draw_rect(Rect2(bar_pos, bar_size), Color(0.1, 0.1, 0.1, 0.8))
			draw_rect(Rect2(bar_pos, Vector2(bar_size.x * progress, bar_size.y)), col)

	# Gelombang dan skor di tengah atas
	var vp2 := get_viewport_rect().size
	var f2 := get_theme_default_font()
	if wave > 0:
		draw_string(f2, Vector2(0, 50), round_text if round_text != "" else "GELOMBANG %d" % wave, HORIZONTAL_ALIGNMENT_CENTER, vp2.x, 30, Color(1, 1, 1, 0.9))
		draw_string(f2, Vector2(0, 86), "SKOR %d" % score, HORIZONTAL_ALIGNMENT_CENTER, vp2.x, 26, Color(1.0, 0.85, 0.4, 0.95))
	if banner != "" and banner_alpha > 0.0:
		var ln := banner.split("\n")
		for i in ln.size():
			draw_string(f2, Vector2(0, vp2.y * 0.34 + i * (76.0 if i == 0 else 56.0)), ln[i], HORIZONTAL_ALIGNMENT_CENTER, vp2.x, int(float(mini(72 if i == 0 else 44, int(vp2.x * 0.92 / (maxf(float(ln[i].length()), 1.0) * 0.52)))) * (1.0 + maxf(0.0, 0.25 - banner_age) * 1.6)), Color(1.0, 0.9, 0.7, banner_alpha))

	# Layar berkedip merah saat terkena serangan
	if flash > 0.0:
		var vp3 := get_viewport_rect().size
		var c := Color(0.9, 0.05, 0.05, flash * 0.35)
		var t := 60.0
		draw_rect(Rect2(0, 0, vp3.x, t), c)
		draw_rect(Rect2(0, vp3.y - t, vp3.x, t), c)
		draw_rect(Rect2(0, 0, t, vp3.y), c)
		draw_rect(Rect2(vp3.x - t, 0, t, vp3.y), c)
