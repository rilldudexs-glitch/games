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

# noise prosedural: bercak terang-gelap lebar supaya tanah dan jalan tidak terlihat berulang
static func noise_map() -> ImageTexture:
	if _tex.has("noise"):
		return _tex["noise"]
	var noise := FastNoiseLite.new()
	noise.seed = 11
	noise.frequency = 0.02
	noise.fractal_octaves = 4
	var img := noise.get_seamless_image(256, 256)
	img.adjust_bcs(1.0, 0.7, 1.0)
	for y in 256:  # angkat ke rentang 0.7..1.0: hanya menggelapkan sedikit
		for x in 256:
			var v := clampf(0.72 + img.get_pixel(x, y).r * 0.42, 0.0, 1.0)
			img.set_pixel(x, y, Color(v, v, v))
	img.convert(Image.FORMAT_RGBA8)
	img.generate_mipmaps()
	_tex["noise"] = ImageTexture.create_from_image(img)
	return _tex["noise"]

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
		if kind in ["grass", "dirt", "cobble"]:
			m.detail_enabled = true
			m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
			m.detail_albedo = noise_map()
			m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
			m.uv2_triplanar = true
			m.uv2_world_triplanar = true
			m.uv2_scale = Vector3.ONE * 0.045
	_mat[key] = m
	return m

# Shader ringan (hanya sinus, tanpa tekstur): "flow" cairan mengalir, "shine" kristal berkilau,
# "sweep" lapisan kilau tambahan untuk ore langka.
const _WORLD := "vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;"
const EFFECTS := {
	"flow": "shader_type spatial; render_mode unshaded; void fragment() { %s float a = sin(w.x * 1.3 + TIME * 1.2) + sin(w.z * 1.7 - TIME * 0.9) + sin((w.x + w.z) * 0.9 + TIME * 1.7); ALBEDO = COLOR.rgb * (0.86 + 0.13 * a + 0.7 * smoothstep(1.5, 2.7, a)); }",
	"shine": "shader_type spatial; render_mode unshaded, cull_disabled; void fragment() { %s float band = pow(max(0.0, sin((w.x + w.y * 2.0 + w.z) * 0.9 - TIME * 2.6)), 16.0); ALBEDO = COLOR.rgb * (0.86 + 0.14 * sin(TIME * 2.2 + w.x + w.z)) + vec3(band * 0.75); }",
	"sweep": "shader_type spatial; render_mode unshaded, blend_add, fog_disabled; void fragment() { %s float band = pow(max(0.0, sin((w.x + w.y * 2.0) * 3.0 - TIME * 3.0)), 18.0); ALBEDO = vec3(band * 0.55); }",
}

static func effect(kind: String) -> ShaderMaterial:
	if not _mat.has(kind):
		var shader := Shader.new()
		shader.code = EFFECTS[kind] % _WORLD
		var m := ShaderMaterial.new()
		m.shader = shader
		_mat[kind] = m
	return _mat[kind]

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

# ---------- tekstur ore 512px: warna abu-abu + normal map dari tinggi yang sama ----------

const ORE_SIZE := 512
static var _ore_tex := {}

# kind: "batu", "logam", "lempung", "halus", "kilap"
static func ore_textures(kind: String) -> Array:
	if _ore_tex.has(kind):
		return _ore_tex[kind]
	var rng := RandomNumberGenerator.new()
	rng.seed = kind.hash()
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi() % 100000
	noise.fractal_octaves = 5
	noise.frequency = {"batu": 0.018, "logam": 0.008, "lempung": 0.012, "halus": 0.006, "kilap": 0.022}[kind]
	if kind == "halus":
		noise.domain_warp_enabled = true
		noise.domain_warp_amplitude = 60.0
	var img := noise.get_seamless_image(ORE_SIZE, ORE_SIZE)
	img.convert(Image.FORMAT_L8)
	var data := img.get_data()
	var low: float = {"batu": 0.55, "logam": 0.82, "lempung": 0.72, "halus": 0.68, "kilap": 0.45}[kind]
	for i in data.size():
		data[i] = int((low + (1.0 - low) * data[i] / 255.0) * 255.0)
	img = Image.create_from_data(ORE_SIZE, ORE_SIZE, false, Image.FORMAT_L8, data)
	var dot := func(n: int, small: int, big: int, a: float, b: float) -> void:
		for i in n:
			var v := rng.randf_range(a, b)
			var w := rng.randi_range(small, big)
			img.fill_rect(Rect2i(rng.randi_range(0, ORE_SIZE - w), rng.randi_range(0, ORE_SIZE - w), w, w), Color(v, v, v))
	var line := func(n: int, steps: int, v: float, width: int, drift: Vector2, wobble: float) -> void:
		for i in n:
			var p := Vector2(rng.randi_range(0, ORE_SIZE), rng.randi_range(0, ORE_SIZE))
			for j in steps:
				p += drift + Vector2(rng.randf_range(-wobble, wobble), rng.randf_range(-wobble, wobble))
				img.fill_rect(Rect2i(Vector2i(p.posmod(ORE_SIZE - width)), Vector2i(width, width)), Color(v, v, v))
	match kind:
		"batu":
			dot.call(2600, 2, 6, 0.4, 1.0)
			line.call(16, 70, 0.3, 2, Vector2(2, 0.5), 2.5)
		"logam":
			line.call(130, 40, 1.0, 1, Vector2(3, 0.2), 0.3)
			line.call(60, 30, 0.62, 1, Vector2(2.5, -0.4), 0.3)
			dot.call(400, 2, 5, 0.6, 0.8)
		"lempung":
			line.call(24, 260, 0.55, 3, Vector2(2, 0), 0.8)
			line.call(18, 45, 0.38, 2, Vector2(0.4, 2), 2.0)
			dot.call(1400, 2, 5, 0.55, 0.95)
		"halus":
			line.call(14, 200, 1.0, 2, Vector2(2, 0.8), 1.4)
			dot.call(500, 2, 3, 0.9, 1.0)
		"kilap":
			dot.call(900, 2, 4, 0.9, 1.0)
			line.call(30, 40, 0.95, 1, Vector2(2, -1), 0.6)
	var bump := Image.create_from_data(ORE_SIZE, ORE_SIZE, false, Image.FORMAT_L8, img.get_data())
	bump.convert(Image.FORMAT_RGBA8)
	bump.bump_map_to_normal_map(6.0)
	bump.generate_mipmaps(true)
	img.generate_mipmaps()
	_ore_tex[kind] = [ImageTexture.create_from_image(img), ImageTexture.create_from_image(bump)]
	return _ore_tex[kind]
