extends RefCounted
# Tampilan batu tambang (mesh digabung per jenis), bar HP di atasnya, retakan, dan ore yang mencelat.

const Tex := preload("res://tex.gd")

const Items := preload("res://items.gd")

const BAR_W := 120
static var _mesh := {}
static var _white: ImageTexture

# kind 0 Pebble, 1 Rock (berurat), 2 Boulder. stage 0..3 = makin terkikis.
static func mesh(stone: Color, vein: Color, kind: int, stage: int) -> ArrayMesh:
	var key := "%s %s %d %d" % [stone, vein, kind, stage]
	if _mesh.has(key):
		return _mesh[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = key.hash()
	var rocks := SurfaceTool.new()
	rocks.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base: Color = [stone, stone.darkened(0.2), stone.darkened(0.4)][kind]
	var core: float = [1.0, 0.92, 0.76, 0.56][stage]
	_boulder(rocks, rng, Vector3(0, 0.62 * core, 0), Vector3(1.0, 0.9, 0.95) * core, base)
	if stage < 2:
		_boulder(rocks, rng, Vector3(-0.85, 0.32, 0.3), Vector3(0.55, 0.5, 0.55), base.darkened(0.1))
	if stage < 1:
		_boulder(rocks, rng, Vector3(0.8, 0.28, 0.35), Vector3(0.5, 0.45, 0.5), base.lightened(0.08))
		_boulder(rocks, rng, Vector3(0.3, 0.25, -0.75), Vector3(0.55, 0.4, 0.5), base.darkened(0.05))
	for i in stage * 4:  # rontokan di kaki batu
		var a := rng.randf() * TAU
		_boulder(rocks, rng, Vector3(sin(a), 0, cos(a)) * rng.randf_range(0.9, 1.4) + Vector3(0, 0.08, 0), Vector3.ONE * rng.randf_range(0.1, 0.22), base.darkened(0.15))
	var out := rocks.commit()
	out.surface_set_material(0, Tex.material("rock", Color.WHITE, true))
	if kind > 0:  # retakan menyala seperti inti vulkanik
		var glow := SurfaceTool.new()
		glow.begin(Mesh.PRIMITIVE_TRIANGLES)
		var center := Vector3(0, 0.62 * core, 0)
		for i in (6 if kind == 1 else 10):
			var yaw := TAU * i / (6.0 if kind == 1 else 10.0) + rng.randf_range(-0.3, 0.3)
			var lat := rng.randf_range(0.0, 0.5)
			var at := Vector3(cos(lat) * sin(yaw), sin(lat), cos(lat) * cos(yaw))
			for k in 5:  # merambat ke atas sambil berkelok
				var next := (at + Vector3(rng.randf_range(-0.32, 0.32), rng.randf_range(0.08, 0.34), rng.randf_range(-0.32, 0.32))).normalized()
				var side := (next - at).cross(at).normalized() * (0.045 - k * 0.008) * (1.0 if kind == 1 else 1.3)
				var p0 := center + at * Vector3(1.09, 0.99, 1.05) * core
				var p1 := center + next * Vector3(1.09, 0.99, 1.05) * core
				var c := vein.lightened(0.35 if k < 2 else 0.1)
				_tri(glow, p0 - side, p0 + side, p1 - side, center, c)
				_tri(glow, p0 + side, p1 + side, p1 - side, center, c)
				at = next
		glow.commit(out)
		out.surface_set_material(1, Tex.material("glow", Color.WHITE, true))
	_mesh[key] = out
	return out

# ore yang nongol di puncak batu setelah HP tinggal setengah
static func reveal(n: Node3D, key: int, size: float) -> void:
	var node := Node3D.new()
	node.name = "isi"
	var body: Node3D = load("res://ores.gd").node(key)
	# ukuran dunia tetap sekitar 1.15 m, tidak ikut membesar bersama batunya
	body.scale = Vector3.ONE * (0.55 / size)  # kecil dulu, melayang di atas batu
	body.position.y = 1.15 + 0.45 / size
	node.add_child(body)
	var y := body.position.y
	var bob := node.create_tween().set_loops()  # ikut hilang bersama node
	bob.tween_property(body, "position:y", y + 0.22 / size, 0.7).set_trans(Tween.TRANS_SINE)
	bob.tween_property(body, "position:y", y, 0.7).set_trans(Tween.TRANS_SINE)
	var rarity := Items.ore_rarity(key)
	var text := Label3D.new()
	text.text = "%s\n%s" % [Items.ore_name(key), Items.RARITY[rarity]]
	text.modulate = Items.COLOR[rarity]
	text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	text.no_depth_test = true
	text.pixel_size = 0.009 / size
	text.font_size = 52
	text.outline_size = 14
	text.position.y = body.position.y + 1.25 / size
	node.add_child(text)
	n.add_child(node)

static func hide_reveal(n: Node3D) -> void:
	var old := n.get_node_or_null("isi")
	if old:
		old.name = "lama_isi"
		old.queue_free()

# segitiga sisi datar; urutan titik dibalik bila perlu supaya menghadap keluar
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, inside: Vector3, color: Color) -> void:
	var n := (b - a).cross(c - a)
	if n.dot((a + b + c) / 3.0 - inside) > 0:
		var t := b
		b = c
		c = t
		n = -n
	n = -n.normalized()
	for v in [a, b, c]:
		st.set_color(color)
		st.set_normal(n)
		st.add_vertex(v)

static func _boulder(st: SurfaceTool, rng: RandomNumberGenerator, at: Vector3, size: Vector3, color: Color) -> void:
	var rings: Array = []
	for j in 4:
		var lat := -PI / 2 + PI * (j + 0.5) / 4.0
		var ring: Array[Vector3] = []
		for i in 7:
			var lon := TAU * (i + 0.5 * (j % 2)) / 7.0
			ring.append(at + Vector3(cos(lat) * sin(lon), sin(lat), cos(lat) * cos(lon)) * size * rng.randf_range(0.78, 1.18))
		rings.append(ring)
	var top := at + Vector3(0, size.y, 0)
	var bottom := at - Vector3(0, size.y, 0)
	for i in 7:
		var k := (i + 1) % 7
		var shade := color.darkened(rng.randf() * 0.18)
		_tri(st, bottom, rings[0][i], rings[0][k], at, shade.darkened(0.2))
		_tri(st, top, rings[3][i], rings[3][k], at, shade.lightened(0.12))
		for j in 3:
			var c := color.darkened(rng.randf() * 0.2)
			_tri(st, rings[j][i], rings[j][k], rings[j + 1][i], at, c)
			_tri(st, rings[j][k], rings[j + 1][k], rings[j + 1][i], at, c.lightened(0.06))

# prisma segi enam berujung runcing
static func _crystal(st: SurfaceTool, at: Vector3, dir: Vector3, length: float, width: float, color: Color) -> void:
	var u := dir.cross(Vector3.RIGHT if absf(dir.x) < 0.9 else Vector3.UP).normalized()
	var v := dir.cross(u)
	var mid := at + dir * length * 0.65
	var tip := at + dir * length
	var inside := at + dir * length * 0.4
	for i in 6:
		var a := u * cos(TAU * i / 6) + v * sin(TAU * i / 6)
		var b := u * cos(TAU * (i + 1) / 6) + v * sin(TAU * (i + 1) / 6)
		var c := color.darkened(0.35) if i % 2 == 0 else color.darkened(0.08)
		_tri(st, at + a * width, at + b * width, mid + a * width, inside, c)
		_tri(st, at + b * width, mid + b * width, mid + a * width, inside, c)
		_tri(st, mid + a * width, mid + b * width, tip, inside, color.lightened(0.35) if i % 2 == 0 else color.lightened(0.15))

static func _strip(color: Color, order: int) -> Sprite3D:
	if _white == null:
		var img := Image.create(BAR_W, 12, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(img)
	var s := Sprite3D.new()
	s.texture = _white
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.no_depth_test = true
	s.render_priority = order
	s.pixel_size = 0.026
	s.modulate = color
	s.centered = false
	s.offset = Vector2(-BAR_W / 2.0, -6)
	s.region_enabled = true
	s.region_rect = Rect2(0, 0, BAR_W, 12)
	return s

# bar HP + nama, disembunyikan sampai batunya dipukul
static func bar(parent: Node3D, label: String, color: Color, height: float) -> Node3D:
	var node := Node3D.new()
	node.position.y = height
	node.set_meta("label", label)
	node.add_child(_strip(Color(0.05, 0.05, 0.08, 0.85), 1))
	var fill := _strip(color, 2)
	node.add_child(fill)
	var text := Label3D.new()
	text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	text.no_depth_test = true
	text.render_priority = 3
	text.outline_render_priority = 2
	text.pixel_size = 0.0065
	text.font_size = 64
	text.outline_size = 12
	text.position.y = 0.55
	node.add_child(text)
	node.set_meta("fill", fill)
	node.set_meta("text", text)
	node.hide()
	parent.add_child(node)
	return node

static func set_bar(node: Node3D, hp: float, full: float) -> void:
	node.visible = hp > 0 and hp < full
	var fill: Sprite3D = node.get_meta("fill")
	fill.region_rect = Rect2(0, 0, maxf(BAR_W * hp / full, 1.0), 12)
	(node.get_meta("text") as Label3D).text = "%s  %d/%d" % [node.get_meta("label"), ceili(hp), int(full)]

# teks melayang (angka damage, nama ore)
static func float_text(root: Node3D, pos: Vector3, text: String, color: Color, size := 56) -> void:
	var t := Label3D.new()
	t.text = text
	t.modulate = color
	t.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	t.no_depth_test = true
	t.pixel_size = 0.005
	t.font_size = size
	t.outline_size = 16
	t.position = pos
	root.add_child(t)
	var tw := t.create_tween()
	tw.tween_property(t, "position", pos + Vector3(0, 1.2, 0), 0.8).set_ease(Tween.EASE_OUT)
	tw.tween_callback(t.queue_free)

# ore kecil keluar, melayang sebentar, lalu masuk ke tas (pemain)
static func pop(root: Node3D, pos: Vector3, key: int, amount: int, player: Node3D, done := Callable()) -> void:
	var model: Node3D = load("res://ores.gd").node(key)
	var count := clampi(amount, 1, 5)
	for i in count:
		var bit: Node3D = model if i == 0 else model.duplicate()
		bit.scale = Vector3.ONE * 0.6
		bit.position = pos + Vector3(0, 0.9, 0)
		root.add_child(bit)
		var a := TAU * i / count + randf()
		var air := pos + Vector3(sin(a) * 1.1, randf_range(1.7, 2.3), cos(a) * 1.1)
		var tw := bit.create_tween()
		tw.tween_property(bit, "position", air, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		for k in 2:  # melayang
			tw.tween_property(bit, "position", air + Vector3(0, 0.22, 0), 0.22).set_trans(Tween.TRANS_SINE)
			tw.tween_property(bit, "position", air, 0.22).set_trans(Tween.TRANS_SINE)
		tw.tween_interval(i * 0.08)
		tw.tween_method(func(k: float) -> void:
			bit.position = air.lerp(player.position + Vector3(0, 1.2, 0), k)
			bit.scale = Vector3.ONE * lerpf(0.6, 0.15, k), 0.0, 1.0, 0.3)
		if i == count - 1 and done.is_valid():
			tw.tween_callback(done)
		tw.tween_callback(bit.queue_free)
