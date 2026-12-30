extends RefCounted
# Combo, 3 skill per jenis senjata, mastery, lari, dan dash.

const World := preload("res://world.gd")
const Rock := preload("res://rock.gd")
const Items := preload("res://items.gd")
# urutan sama dengan Items.MODELS
const COMBO := [5, 4, 4, 3, 4, 3, 5, 3]
# [nama, jenis, pengali damage, jangkauan/radius]
const SKILLS := [
	[["Kilat Belakang", "blink", 2.0, 10.0], ["Lempar Belati", "throw", 2.2, 12.0], ["Tusukan Beruntun", "flurry", 0.9, 4.0]],
	[["Tameng", "counter", 1.6, 3.5], ["Tusuk Maju", "dash", 2.0, 6.0], ["Tebasan Cahaya", "line", 4.0, 12.0]],
	[["Gelombang", "line", 1.8, 9.0], ["Lompat Belah", "leap", 2.4, 6.0], ["Pedang Raksasa", "spin", 4.5, 6.5]],
	[["Putar 360", "spin", 1.8, 4.0], ["Hantam Bawah", "stun", 2.0, 4.5], ["Amukan", "rage", 1.5, 8.0]],
	[["Tebas Lari", "dash", 1.8, 7.0], ["Tangkis Balas", "counter", 2.2, 3.5], ["Seribu Garis", "flurry", 1.3, 5.0]],
	[["Tarik Musuh", "pull", 1.0, 10.0], ["Lempar Balik", "boomerang", 1.5, 10.0], ["Panen Nyawa", "heal", 3.0, 6.0]],
	[["Putaran Tebas", "spin", 1.6, 3.8], ["Terjang Silang", "dash", 2.0, 6.0], ["Badai Pedang", "flurry", 1.2, 5.0]],
	[["Gempa", "stun", 1.6, 5.0], ["Lempar Palu", "throw", 2.6, 12.0], ["Meteor", "meteor", 5.0, 5.5]],
]
const COOL := [5.0, 9.0, 18.0]
const UNLOCK := [1, 5, 10]

var g: Node3D  # main
var mastery := {}  # "indeks model" -> poin
var step := 0
var window := 0.0
var finisher := false
var cool := [0.0, 0.0, 0.0]
var queue: Array = []  # [sisa detik, Callable]
var invuln := 0.0
var rage := 0.0
var run := false
var dash_cool := 0.0
const STAMINA_MAX := 100.0
const DASH_COST := 25.0
const RUN_DRAIN := 15.0  # per detik
const REFILL := 25.0  # per detik, sesudah jeda singkat
var stamina := STAMINA_MAX
var rest := 0.0
var tired := false  # habis: lari terkunci sampai terisi lagi sedikit
var dash_time := 0.0
var dash_dir := Vector3.ZERO
var freeze := 0.0  # jeda sesaat waktu pukulan penutup

var panel: Control
var run_button: Button
var dash_button: Button
var skill_buttons: Array[Button] = []
var aura: CPUParticles3D

func _init(game: Node3D) -> void:
	g = game

func model() -> int:
	return g.weapons[g.equipped].model if g.equipped >= 0 else -1

func level(m: int) -> int:
	return 1 + int(mastery.get(str(m), 0)) / 4

func combo_length(m: int) -> int:
	return COMBO[m] if level(m) >= 3 else 3

func armed() -> bool:
	return g.tool == "senjata" and g.equipped >= 0

func gain(boss: bool) -> void:
	if not armed():
		return
	var m := model()
	var before := level(m)
	mastery[str(m)] = int(mastery.get(str(m), 0)) + (15 if boss else 1)
	if level(m) > before:
		var note := "Mastery %s %d!" % [Items.MODELS[m], level(m)]
		for i in 3:
			if before < UNLOCK[i] and level(m) >= UNLOCK[i] and UNLOCK[i] > 1:
				note += " Skill baru: %s" % SKILLS[m][i][0]
		g._say(note)

# dipanggil saat tombol serang ditekan dengan senjata
func swing() -> void:
	var n := combo_length(model())
	var i := step if window > 0 and step < n else 0
	finisher = i == n - 1
	step = (i + 1) % n
	g.player.start_swing(4 if finisher else i % 4)
	g.sfx.play("swish_big" if finisher else "swish", 1.0 + 0.08 * (i % 3))
	window = g.player.swing_time + 0.7

func hit_mult() -> float:
	return (1.6 if finisher else 1.0) * (1.5 if rage > 0 else 1.0)

# ---------- tombol ----------

func build(hud: CanvasLayer) -> void:
	panel = Control.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	run_button = _button("Lari", Vector2(-500, -270), 100)
	dash_button = _button("Dash", Vector2(-500, -150), 100)
	for at in [Vector2(-380, -160), Vector2(-370, -285), Vector2(-255, -375)]:
		skill_buttons.append(_button("", at, 115))

func _button(text: String, at: Vector2, size: float) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", 20)
	for state in ["normal", "disabled"]:
		b.add_theme_stylebox_override(state, g._style(Color(0.12, 0.1, 0.14, 0.78), size / 2, Color(1.0, 0.8, 0.35, 0.8 if state == "normal" else 0.2)))
	panel.add_child(b)
	g._place(b, Vector2(1, 1), at, Vector2(size, size))
	return b

# true kalau sentuhan mengenai salah satu tombol
func touch(pos: Vector2) -> bool:
	if not panel.visible:
		return false
	if run_button.get_global_rect().has_point(pos):
		run = not run
		return true
	if dash_button.get_global_rect().has_point(pos):
		dash()
		return true
	for i in 3:
		if skill_buttons[i].visible and skill_buttons[i].get_global_rect().has_point(pos):
			cast(i)
			return true
	return false

func spend(cost: float) -> void:
	stamina = maxf(stamina - cost, 0.0)
	rest = 0.7
	if stamina <= 0:
		tired = true

# true kalau frame ini benar-benar lari
func sprint(moving: bool, delta: float) -> bool:
	if not run or not moving or tired:
		return false
	spend(RUN_DRAIN * delta)
	return true

func dash() -> void:
	if dash_cool > 0 or stamina < DASH_COST:
		return
	var dir := Vector3(g.stick.x, 0, g.stick.y).rotated(Vector3.UP, g.yaw)
	dash_dir = dir.normalized() if dir.length() > 0.1 else _facing()
	g.sfx.play("dash")
	spend(DASH_COST)
	dash_time = 0.18
	dash_cool = 1.2
	invuln = maxf(invuln, 0.35)

func update(delta: float) -> void:
	window -= delta
	invuln = maxf(invuln - delta, 0.0)
	rage = maxf(rage - delta, 0.0)
	dash_cool = maxf(dash_cool - delta, 0.0)
	rest -= delta
	if rest <= 0:
		stamina = minf(stamina + REFILL * delta, STAMINA_MAX)
		if stamina >= DASH_COST:
			tired = false
	for i in 3:
		cool[i] = maxf(cool[i] - delta, 0.0)
	if dash_time > 0:
		dash_time -= delta
		_move(dash_dir * 28.0 * delta)
	for job in queue.duplicate():
		job[0] -= delta
		if job[0] <= 0:
			queue.erase(job)
			job[1].call()
	run_button.modulate = Color(1.0, 0.75, 0.3) if run else Color.WHITE
	dash_button.disabled = dash_cool > 0 or stamina < DASH_COST
	var m := model()
	for i in 3:
		var b := skill_buttons[i]
		b.visible = armed()
		if not b.visible:
			continue
		var locked: bool = level(m) < UNLOCK[i]
		b.disabled = locked or cool[i] > 0
		b.text = "Mastery %d" % UNLOCK[i] if locked else (str(ceili(cool[i])) if cool[i] > 0 else SKILLS[m][i][0])
	if aura:
		aura.emitting = armed() and level(m) >= 20
		aura.position = g.player.position + Vector3(0, 1.2, 0)
	elif armed() and level(m) >= 20:
		aura = g._particles(Vector3.ONE * 0.09, Color(1.0, 0.7, 0.2), 30, 1.0, Vector3(0.7, 0.9, 0.7))

# ---------- skill ----------

func _facing() -> Vector3:
	return Vector3(sin(g.player.rotation.y), 0, cos(g.player.rotation.y))

# geser pemain tanpa menembus dinding atau batu
func _move(by: Vector3) -> void:
	var parts := maxi(1, ceili(by.length() / 0.5))
	for k in parts:
		var next: Vector3 = g.player.position + by / parts
		if not World.walkable(next) or g._blocked(next):
			return
		g.player.position = next

func enemies(at: Vector3, radius: float) -> Array:
	var list: Array = g.targets.filter(func(t: Dictionary) -> bool: return t.enemy and t.dead <= 0 and t.node.position.distance_to(at) <= radius + (1.0 if t.boss else 0.0))
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.node.position.distance_squared_to(at) < b.node.position.distance_squared_to(at))
	return list

func _strike(t: Dictionary, mult: float) -> void:
	if t.dead <= 0:
		g._hit(t, g._power(true) * mult * (1.5 if rage > 0 else 1.0))

func _area(at: Vector3, radius: float, mult: float, stun := 0.0) -> void:
	ring(at, radius, Color(1.0, 0.75, 0.3))
	g.shake = 0.3
	for t in enemies(at, radius):
		if stun > 0 and t.state != "talk":
			g._begin(t, "stun", stun * (0.5 if t.boss else 1.0))
		_strike(t, mult)

func _line(range_: float, mult: float) -> void:
	var from: Vector3 = g.player.position
	var dir := _facing()
	beam(from, from + dir * range_, Color(0.6, 0.9, 1.0))
	for t in enemies(from, range_):
		var to: Vector3 = t.node.position - from
		if to.length() < 2.0 or to.normalized().dot(dir) > 0.85:
			_strike(t, mult)

func cast(i: int) -> void:
	var m := model()
	if not armed() or level(m) < UNLOCK[i] or cool[i] > 0 or g.player.swing >= 0:
		return
	var skill: Array = SKILLS[m][i]
	var kind: String = skill[1]
	var mult: float = skill[2]
	var reach: float = skill[3]
	var near := enemies(g.player.position, maxf(reach, 10.0))
	if kind in ["blink", "throw", "flurry", "meteor"] and (near.is_empty() or near[0].node.position.distance_to(g.player.position) > maxf(reach, 4.0)):
		g._say("%s: musuh terlalu jauh." % skill[0])
		return
	if not near.is_empty():
		var aim: Vector3 = near[0].node.position - g.player.position
		g.player.rotation.y = atan2(aim.x, aim.z)
	cool[i] = COOL[i] * (0.75 if level(m) >= 15 else 1.0)
	finisher = false
	step = 0
	g.pending = {}
	g.player.start_swing(4 if kind in ["spin", "stun", "heal", "rage"] else 2)
	g.sfx.play("swish_big")
	g._shout(g.player, skill[0], Color(0.6, 0.95, 1.0))
	match kind:
		"blink":
			var t: Dictionary = near[0]
			var behind: Vector3 = t.node.position + _facing() * 1.4
			if World.walkable(behind):
				g.player.position = behind
				g.player.rotation.y += PI
			invuln = maxf(invuln, 0.5)
			_strike(t, mult)
		"throw":
			beam(g.player.position, near[0].node.position, Color(1.0, 0.9, 0.5))
			_strike(near[0], mult)
		"flurry":
			var t: Dictionary = near[0]
			invuln = maxf(invuln, 0.7)
			for k in 6:
				queue.append([0.1 * k, func() -> void:
					if t.dead <= 0:
						beam(t.node.position + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2)), t.node.position, Color.WHITE)
						_strike(t, mult)])
		"spin":
			_area(g.player.position, reach, mult)
		"stun":
			_area(g.player.position, reach, mult, 2.5)
		"heal":
			_area(g.player.position, reach, mult)
			g.hp = mini(g.hp + maxi(2, g.hp_max() / 4), g.hp_max())
		"rage":
			rage = reach  # detik
			ring(g.player.position, 2.5, Color(1.0, 0.25, 0.15))
		"counter":
			invuln = maxf(invuln, 1.5)
			ring(g.player.position, 1.6, Color(0.4, 0.7, 1.0))
			queue.append([1.4, func() -> void: _area(g.player.position, reach, mult)])
		"line":
			_line(reach, mult)
		"boomerang":
			_line(reach, mult)
			queue.append([0.5, func() -> void: _line(reach, mult)])
		"dash":
			var from: Vector3 = g.player.position
			_move(_facing() * reach)
			invuln = maxf(invuln, 0.4)
			beam(from, g.player.position, Color(1.0, 0.9, 0.6))
			for t in enemies(from, reach + 2.0):
				var p := Geometry3D.get_closest_point_to_segment(t.node.position, from, g.player.position)
				if t.node.position.distance_to(p) < 2.0:
					_strike(t, mult)
		"leap":
			_move(_facing() * reach)
			invuln = maxf(invuln, 0.5)
			_area(g.player.position, 3.8, mult)
		"pull":
			var at: Vector3 = g.player.position + _facing() * 1.6
			for t in enemies(g.player.position, reach):
				if not t.boss and World.walkable(at):
					t.node.position = at + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6))
				_strike(t, mult)
			ring(at, 2.0, Color(0.75, 0.45, 1.0))
		"meteor":
			var at: Vector3 = near[0].node.position
			ring(at, reach, Color(1.0, 0.3, 0.1), 0.8)
			queue.append([0.8, func() -> void:
				beam(at + Vector3(0, 14, 0), at, Color(1.0, 0.5, 0.1))
				_area(at, reach, mult, 1.0)])

# ---------- efek ----------

func _fx(mesh: PrimitiveMesh, at: Vector3, color: Color) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color, 0.55)
	mesh.material = mat
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = at
	g.add_child(m)
	return m

func ring(at: Vector3, radius: float, color: Color, time := 0.35) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = 0.08
	mesh.rings = 0
	var m := _fx(mesh, Vector3(at.x, 0.12, at.z), color)
	m.scale = Vector3(0.3, 1, 0.3)
	var t: Tween = g.create_tween()
	t.tween_property(m, "scale", Vector3.ONE, time)
	t.tween_callback(m.queue_free).set_delay(0.1)

func beam(from: Vector3, to: Vector3, color: Color) -> void:
	var d := to - from
	if d.length() < 0.1:
		return
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.25, 0.25, d.length())
	var m := _fx(mesh, (from + to) / 2 + Vector3(0, 1.2, 0), color)
	m.basis = Basis.looking_at(d.normalized(), Vector3.RIGHT if absf(d.normalized().y) > 0.99 else Vector3.UP)
	var t: Tween = g.create_tween()
	t.tween_property(m, "scale", Vector3(0.1, 0.1, 1), 0.22)
	t.tween_callback(m.queue_free)
