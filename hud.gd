extends Control
# Bar HP pemain di pojok kiri atas.

var player = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if player == null:
		return
	var ratio := clampf(float(player.hp) / float(player.max_hp), 0.0, 1.0)
	var pos := Vector2(30, 30)
	var size := Vector2(300, 26)
	draw_rect(Rect2(pos, size), Color(0.1, 0.1, 0.1, 0.8))
	draw_rect(Rect2(pos, Vector2(size.x * ratio, size.y)), Color(0.3, 0.9, 0.4))
	draw_rect(Rect2(pos, size), Color(1, 1, 1, 0.7), false, 2.0)
