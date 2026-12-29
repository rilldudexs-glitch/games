extends CanvasLayer
# Animasi acak ras. Hasil sudah ditentukan dan disimpan sebelum animasi jalan; ini tampilan saja.

const Items := preload("res://items.gd")
const CARD := 220.0
const STOP := 34  # kartu ke berapa yang berhenti di tengah
const TIME := 3.4

var reel: Array[int] = []
var result := 0
var t := 0.0
var jitter := 0.0
var last_card := -1
var flash := 0.0
var shade: Control
var close_button: Button

func _init() -> void:
	layer = 2
	shade = Control.new()
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.draw.connect(_paint)
	shade.gui_input.connect(func(e: InputEvent) -> void:
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:
			skip())
	add_child(shade)
	close_button = Button.new()
	close_button.text = "Lanjut"
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.add_theme_font_size_override("font_size", 32)
	close_button.pressed.connect(hide)
	shade.add_child(close_button)
	visible = false

func play(race: int, rng: RandomNumberGenerator) -> void:
	result = race
	reel.clear()
	for i in STOP + 4:
		reel.append(Items.roll_race(rng))
	reel[STOP] = race
	# kartu langka di sebelahnya supaya terasa nyaris
	reel[STOP + 1] = rng.randi_range(4, Items.RACES.size() - 1)
	t = 0.0
	jitter = rng.randf_range(-0.38, 0.38)
	flash = 0.0
	close_button.hide()
	show()

func done() -> bool:
	return t >= TIME

func skip() -> void:
	if visible and not done():
		t = TIME - 0.01

func _process(delta: float) -> void:
	if not visible:
		return
	var view := get_viewport().get_visible_rect().size
	shade.size = view
	close_button.size = Vector2(320, 80)
	close_button.position = Vector2(view.x / 2 - 160, view.y - 130)
	var before := done()
	t = minf(t + delta, TIME)
	if done() and not before:
		flash = 1.0
		close_button.show()
	flash = maxf(flash - delta * 2.0, 0.0)
	shade.queue_redraw()

func _write(text: String, at: Vector2, size: int, color: Color, width: float) -> void:
	var font := ThemeDB.fallback_font
	var pos := at - Vector2(width / 2, 0)
	shade.draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, width, size, 8, Color.BLACK)
	shade.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, width, size, color)

func _paint() -> void:
	var view := shade.size
	var mid := view / 2
	var race: Array = Items.RACES[result]
	var color: Color = Items.COLOR[race[2]]
	shade.draw_rect(Rect2(Vector2.ZERO, view), Color(0.03, 0.02, 0.06, 0.92))
	_write("MENGACAK RAS..." if not done() else "RAS BARU", Vector2(mid.x, 90), 40, Color.WHITE, 800)
	# sinar berputar di belakang hasil
	if done():
		var spin := Time.get_ticks_msec() * 0.0004
		for i in 12:
			var a := spin + TAU * i / 12.0
			shade.draw_colored_polygon(PackedVector2Array([mid, mid + Vector2.from_angle(a) * 700, mid + Vector2.from_angle(a + 0.2) * 700]), Color(color, 0.14))
	var k := 1.0 - pow(1.0 - t / TIME, 4.0)
	var scroll := (STOP + jitter * (1.0 - smoothstep(0.85, 1.0, t / TIME))) * CARD * k
	for i in reel.size():
		var x := mid.x + i * CARD - scroll
		if x < -CARD or x > view.x + CARD or (done() and i != STOP):
			continue
		var r: Array = Items.RACES[reel[i]]
		var c: Color = Items.COLOR[r[2]]
		var grow := 1.25 if done() else 1.0
		var box := Rect2(Vector2(x, mid.y) - Vector2(100, 120) * grow, Vector2(200, 240) * grow)
		shade.draw_rect(box, c.darkened(0.7))
		shade.draw_rect(box, c, false, 6.0)
		shade.draw_circle(Vector2(x, mid.y - 30 * grow), 52 * grow, c)
		_write(r[0].left(1), Vector2(x, mid.y - 30 * grow + 22), 60, Color.WHITE, 120)
		_write(r[0], Vector2(x, mid.y + 62 * grow), 34, Color.WHITE, 220)
		_write("%d%%" % r[1], Vector2(x, mid.y + 96 * grow), 24, c.lightened(0.3), 200)
	if done():
		_write(Items.RARITY[race[2]], Vector2(mid.x, mid.y + 185), 32, color, 600)
		_write(Items.bonus_text(race[3]), Vector2(mid.x, mid.y + 222), 24, Color.WHITE, view.x - 80)
	else:
		# penunjuk tengah
		for d in [-1.0, 1.0]:
			var tip := Vector2(mid.x, mid.y + d * 130)
			shade.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-18, d * 30), tip + Vector2(18, d * 30)]), Color(1.0, 0.85, 0.25))
	if flash > 0:
		shade.draw_rect(Rect2(Vector2.ZERO, view), Color(color.lightened(0.5), flash * 0.8))
