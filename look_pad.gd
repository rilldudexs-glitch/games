extends Control
# Geser jari di separuh kanan layar (di luar tombol) untuk memutar kamera.

signal dragged(relative: Vector2)

# Diisi oleh main.gd: daftar tombol yang tidak boleh memutar kamera
var buttons: Array = []

var _finger := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _finger == -1:
			var vp := get_viewport_rect().size
			var on_button := false
			for b in buttons:
				if b.hit(event.position):
					on_button = true
			if event.position.x >= vp.x * 0.5 and not on_button:
				_finger = event.index
		elif not event.pressed and event.index == _finger:
			_finger = -1
	elif event is InputEventScreenDrag and event.index == _finger:
		dragged.emit(event.relative)
