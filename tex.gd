extends RefCounted
# Tekstur 1024px dibuat lewat kode (abu-abu, diwarnai per benda), dan penggabung kotak per wilayah.

const SIZE := 1024
static var _tex := {}
static var _mat := {}

static func texture(kind: String) -> ImageTexture:
	if _tex.has(kind):
		return _tex[kind]
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_L8)
	var rng := RandomNumberGenerator.new()
	rng.seed = kind.hash()
	var gray := func(v: float) -> Color: return Color(v, v, v)
	img.fill(gray.call(0.86))
	match kind:
		"grass":
			for i in 90:
				img.fill_rect(Rect2i(rng.randi_range(0, SIZE), rng.randi_range(0, SIZE), rng.randi_range(40, 130), rng.randi_range(40, 130)), gray.call(rng.randf_range(0.8, 0.92)))
			for i in 9000:
				img.fill_rect(Rect2i(rng.randi_range(0, SIZE), rng.randi_range(0, SIZE), rng.randi_range(3, 7), rng.randi_range(8, 22)), gray.call(rng.randf_range(0.66, 1.0)))
		"dirt":
			for i in 7000:
				var s := rng.randi_range(3, 14)
				img.fill_rect(Rect2i(rng.randi_range(0, SIZE), rng.randi_range(0, SIZE), s, s), gray.call(rng.randf_range(0.68, 1.0)))
		"rock":
			for i in 700:
				img.fill_rect(Rect2i(rng.randi_range(-40, SIZE), rng.randi_range(-40, SIZE), rng.randi_range(30, 150), rng.randi_range(24, 110)), gray.call(rng.randf_range(0.68, 0.98)))
			for i in 70:  # retakan
				var p := Vector2(rng.randi_range(0, SIZE), rng.randi_range(0, SIZE))
				for j in 40:
					p += Vector2(rng.randf_range(-3, 7), rng.randf_range(-6, 6))
					img.fill_rect(Rect2i(Vector2i(p), Vector2i(6, 6)), gray.call(0.45))
		"brick", "cobble", "tile", "plank":
			var cell: Vector2i = {"brick": Vector2i(256, 128), "cobble": Vector2i(170, 170), "tile": Vector2i(128, 128), "plank": Vector2i(512, 128)}[kind]
			img.fill(gray.call(0.5))
			for row in SIZE / cell.y + 1:
				var shift: int = (row % 2) * cell.x / 2
				for col in range(-1, SIZE / cell.x + 1):
					var r := Rect2i(col * cell.x + shift + 5, row * cell.y + 5, cell.x - 10, cell.y - 10)
					var v := rng.randf_range(0.74, 1.0)
					img.fill_rect(r, gray.call(v))
					img.fill_rect(Rect2i(r.position, Vector2i(r.size.x, 8)), gray.call(minf(v + 0.12, 1.0)))
					img.fill_rect(Rect2i(r.position + Vector2i(0, r.size.y - 10), Vector2i(r.size.x, 10)), gray.call(v - 0.16))
					for i in 24:
						var at := r.position + Vector2i(rng.randi_range(0, r.size.x - 20), rng.randi_range(0, r.size.y - 8))
						img.fill_rect(Rect2i(at, Vector2i(rng.randi_range(5, 20), 4)), gray.call(v - 0.1))
	img.generate_mipmaps()
	_tex[kind] = ImageTexture.create_from_image(img)
	return _tex[kind]

# Material triplanar: tekstur tidak melar walau kotaknya panjang.
static func material(kind: String, color := Color.WHITE, per_instance := false) -> StandardMaterial3D:
	var key := "%s %s %s" % [kind, color, per_instance]
	if _mat.has(key):
		return _mat[key]
	var m := StandardMaterial3D.new()
	# pencahayaan per titik jauh lebih ringan di HP
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.albedo_color = color
	m.vertex_color_use_as_albedo = per_instance
	if kind == "glow":
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	elif kind != "plain":
		m.albedo_texture = texture(kind)
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * (0.12 if kind in ["grass", "dirt"] else 0.4)
	_mat[key] = m
	return m

# Kotak bertekstur untuk benda yang bisa bergerak.
static func box(parent: Node3D, kind: String, size: Vector3, pos: Vector3, color: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material(kind, color)
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.position = pos
	n.rotation = rot
	parent.add_child(n)
	return n
