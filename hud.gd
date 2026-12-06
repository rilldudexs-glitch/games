extends Control
# HUD: bar HP pemain (kiri atas) dan peringkat gaya (kanan atas).

const StyleMeter = preload("res://style_meter.gd")

var player = null
var style = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if player != null:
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
