extends RefCounted
# Tampilan batu tambang (mesh digabung per jenis), bar HP di atasnya, retakan, dan ore yang mencelat.

const Tex := preload("res://tex.gd")

const NAMES := ["Batu Biasa", "Urat Ore", "Batu Kristal"]
const BAR_W := 120
static var _mesh := {}
static var _white: ImageTexture

# 0 = bongkahan polos, 1 = bongkahan berurat kristal, 2 = gugusan kristal besar
static func mesh(stone: Color, ore: Color, kind: int) -> ArrayMesh:
	var key := "%s %s %d" % [stone, ore, kind]
	if _mesh.has(key):
		return _mesh[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = key.hash()
	var rocks := SurfaceTool.new()
	rocks.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gems := SurfaceTool.new()
	gems.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base: Color = [stone, stone.darkened(0.3), stone.darkened(0.5)][kind]
	_boulder(rocks, rng, Vector3(0, 0.62, 0), Vector3(1.0, 0.9, 0.95), base)
	_boulder(rocks, rng, Vector3(-0.85, 0.32, 0.3), Vector3(0.55, 0.5, 0.55), base.darkened(0.1))
	_boulder(rocks, rng, Vector3(0.8, 0.28, 0.35), Vector3(0.5, 0.45, 0.5), base.lightened(0.08))
	_boulder(rocks, rng, Vector3(0.3, 0.25, -0.75), Vector3(0.55, 0.4, 0.5), base.darkened(0.05))
	var spikes: Array = []  # [arah, panjang, tebal]
	match kind:
		0:
			for i in 7:
				spikes.append([Vector3(rng.randf_range(-1, 1), rng.randf_range(0.1, 1), rng.randf_range(-1, 1)), 0.16, 0.13])
		1:
			for i in 12:
				spikes.append([Vector3(rng.randf_range(-1, 1), rng.randf_range(0.0, 1), rng.randf_range(-1, 1)), rng.randf_range(0.3, 0.55), 0.15])
		2:
			spikes.append([Vector3(0, 1, 0), 1.5, 0.34])
			for i in 8:
				var a := TAU * i / 8
				spikes.append([Vector3(sin(a), rng.randf_range(0.4, 1.2), cos(a)), rng.randf_range(0.6, 1.1), 0.22])
	for s in spikes:
		var dir: Vector3 = s[0].normalized()
		_crystal(gems, Vector3(0, 0.62, 0) + dir * Vector3(0.82, 0.74, 0.78), dir, s[1], s[2], ore)
	var out := rocks.commit()
	gems.commit(out)
	out.surface_set_material(0, Tex.material("rock", Color.WHITE, true))
	out.surface_set_material(1, Tex.material("glow", Color.WHITE, true))
	_mesh[key] = out
	return out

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
	s.pixel_size = 0.018
	s.modulate = color
	s.centered = false
	s.offset = Vector2(-BAR_W / 2.0, -6)
	s.region_enabled = true
	s.region_rect = Rect2(0, 0, BAR_W, 12)
	return s

# bar HP + nama, disembunyikan sampai batunya dipukul
static func bar(parent: Node3D, kind: int, color: Color) -> Node3D:
	var node := Node3D.new()
	node.position.y = 3.0 if kind == 2 else 2.3
	node.add_child(_strip(Color(0.05, 0.05, 0.08, 0.85), 1))
	var fill := _strip(color, 2)
	node.add_child(fill)
	var text := Label3D.new()
	text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	text.no_depth_test = true
	text.render_priority = 3
	text.outline_render_priority = 2
	text.pixel_size = 0.004
	text.font_size = 64
	text.outline_size = 12
	text.position.y = 0.4
	node.add_child(text)
	node.set_meta("fill", fill)
	node.set_meta("text", text)
	node.hide()
	parent.add_child(node)
	return node

static func set_bar(node: Node3D, kind: int, hp: float, full: float) -> void:
	node.visible = hp > 0 and hp < full
	var fill: Sprite3D = node.get_meta("fill")
	fill.region_rect = Rect2(0, 0, maxf(BAR_W * hp / full, 1.0), 12)
	(node.get_meta("text") as Label3D).text = "%s  %d/%d" % [NAMES[kind], ceili(hp), int(full)]

# retakan bertambah seiring HP turun
static func crack(n: Node3D, stage: int) -> void:
	var old := n.get_node_or_null("retak")
	if old:
		old.name = "lama"
		old.queue_free()
	if stage <= 0:
		return
	var node := Node3D.new()
	node.name = "retak"
	n.add_child(node)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in stage * 5:
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.1, 1), rng.randf_range(-1, 1)).normalized()
		var at := Vector3(0, 0.62, 0) + dir * Vector3(1.04, 0.95, 1.0)
		for k in 2:
			var line := Tex.box(node, "plain", Vector3(0.07, 0.5 - k * 0.2, 0.05), at + Vector3(0, -k * 0.28, 0), Color(0.04, 0.03, 0.03))
			line.basis = Basis.looking_at(dir) * Basis(Vector3.BACK, rng.randf_range(-1.2, 1.2))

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

# ore mencelat keluar, diam sebentar, lalu tersedot ke pemain
static func pop(root: Node3D, pos: Vector3, color: Color, amount: int, player: Node3D) -> void:
	for i in mini(amount * 2 + 1, 7):
		var bit := MeshInstance3D.new()
		var prism := PrismMesh.new()
		prism.size = Vector3(0.26, 0.4, 0.26)
		prism.material = Tex.material("glow", color)
		bit.mesh = prism
		bit.position = pos + Vector3(0, 0.8, 0)
		root.add_child(bit)
		var a := randf() * TAU
		var land := pos + Vector3(sin(a) * randf_range(0.8, 1.8), 0.3, cos(a) * randf_range(0.8, 1.8))
		var tw := bit.create_tween()
		tw.tween_property(bit, "position", land + Vector3(0, 1.3, 0), 0.22).set_ease(Tween.EASE_OUT)
		tw.tween_property(bit, "position", land, 0.18).set_ease(Tween.EASE_IN)
		tw.tween_interval(0.45 + i * 0.05)
		tw.tween_method(func(k: float) -> void: bit.position = land.lerp(player.position + Vector3(0, 1.2, 0), k), 0.0, 1.0, 0.25)
		tw.tween_callback(bit.queue_free)
