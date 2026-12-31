extends CanvasLayer
# Intro studio: palu menghantam landasan, nama muncul membara lalu mendingin jadi emas. Ketuk untuk lewati.

const FONT := preload("res://assets/LilitaOne-Regular.ttf")
const NAME := "RafsStudio"
const HIT := 0.75    # detik palu mengenai landasan
const END := 3.4
const FADE := 0.45

var sfx: Node
var time := 0.0
var struck := false
var sparks: Array = []  # [posisi, kecepatan, umur]
var art := Control.new()

func _init(sound: Node) -> void:
	sfx = sound
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.draw.connect(_paint)
	art.gui_input.connect(func(e: InputEvent) -> void:
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:
			time = maxf(time, END - FADE))
	add_child(art)

func _process(delta: float) -> void:
	time += delta
	if time >= HIT and not struck:
		struck = true
		if time < END - FADE:  # sudah dilewati = tanpa dentang
			sfx.play("anvil")
			sfx.play("anvil", 1.51)
		var at := _anvil_top()
		for i in 70:
			sparks.append([at, Vector2.from_angle(randf_range(-PI, 0.0)) * randf_range(150.0, 750.0), randf_range(0.5, 1.5)])
	for s in sparks:
		s[1].y += 900.0 * delta
		s[0] += s[1] * delta
		s[2] -= delta
	sparks = sparks.filter(func(s: Array) -> bool: return s[2] > 0.0)
	art.modulate.a = clampf((END - time) / FADE, 0.0, 1.0)
	art.queue_redraw()
	if time >= END:
		queue_free()

func _anvil_top() -> Vector2:
	return art.size * Vector2(0.5, 0.56)

func _paint() -> void:
	var size := art.size
	var top := _anvil_top()
	art.draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.025, 0.04))
	var after := time - HIT
	if after > 0.0:  # pijar hangat sesudah hantaman
		for i in 8:
			art.draw_circle(top, 60.0 + i * 45.0, Color(1.0, 0.45, 0.1, 0.035 * maxf(0.25, 1.0 - after)))
		top += Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 14.0 * maxf(0.0, 1.0 - after * 3.0)
	# landasan
	var iron := Color(0.24, 0.24, 0.3)
	art.draw_colored_polygon(PackedVector2Array([top + Vector2(-150, 0), top + Vector2(110, 0), top + Vector2(105, 38), top + Vector2(45, 48), top + Vector2(35, 100), top + Vector2(80, 135), top + Vector2(-80, 135), top + Vector2(-35, 100), top + Vector2(-45, 48), top + Vector2(-90, 38)]), iron)
	art.draw_rect(Rect2(top + Vector2(-150, 0), Vector2(260, 8)), iron.lightened(0.35))
	# palu: diangkat pelan, jatuh cepat, memantul
	var angle := lerpf(0.5, 1.15, smoothstep(0.0, 0.5, time))
	angle = lerpf(angle, 0.0, pow(clampf((time - 0.55) / (HIT - 0.55), 0.0, 1.0), 2.0))
	angle += 0.35 * smoothstep(0.0, 0.5, after)
	var grip := top + Vector2(250, -40)
	art.draw_set_transform(grip, angle, Vector2.ONE)
	art.draw_rect(Rect2(-240, -11, 260, 22), Color(0.5, 0.32, 0.16))
	art.draw_rect(Rect2(-285, -55, 80, 95), Color(0.45, 0.45, 0.52))
	art.draw_rect(Rect2(-285, -55, 80, 14), Color(0.65, 0.65, 0.72))
	art.draw_set_transform(Vector2.ZERO)
	for s in sparks:
		art.draw_line(s[0], s[0] - s[1] * 0.028, Color(1.0, 0.55 + 0.35 * minf(1.0, s[2]), 0.2, minf(1.0, s[2] * 2.0)), 3.0)
	# nama: huruf demi huruf, putih panas -> jingga -> emas
	if after <= 0.0:
		return
	var fs := 110
	var x := (size.x - FONT.get_string_size(NAME, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x) / 2.0
	for i in NAME.length():
		var age := after - 0.1 - i * 0.07
		var letter := NAME[i]
		if age > 0.0:
			var hot := Color(1.0, 0.98, 0.85).lerp(Color(1.0, 0.45, 0.08), clampf(age / 0.35, 0.0, 1.0))
			var color := hot.lerp(Color(1.0, 0.82, 0.38), clampf((age - 0.35) / 0.8, 0.0, 1.0))
			color.a = minf(1.0, age * 8.0)
			var at := Vector2(x, size.y * 0.27 - 30.0 * maxf(0.0, 1.0 - age * 5.0))
			art.draw_string_outline(FONT, at, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 14, Color(0.25, 0.1, 0.03, color.a))
			art.draw_string(FONT, at, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)
		x += FONT.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
