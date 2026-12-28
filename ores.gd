extends RefCounted
# Bentuk 3D tiap ore (tinggi kira-kira 1, berpusat di nol). Gua 1 sudah punya desain
# sendiri; ore lain masih memakai gugusan kristal.

const Items := preload("res://items.gd")
const Rock := preload("res://rock.gd")
const Tex := preload("res://tex.gd")

# tekstur permukaan per ore gua 1
const SURFACE := ["batu", "lempung", "kilap", "logam", "logam", "logam", "logam", "halus", "batu"]

static func node(key: int) -> Node3D:
	var n := Node3D.new()
	var c := Items.ore_color(key)
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + key
	match key:
		0:  # Gravel: tumpukan kerikil
			for p in [[-0.34, -0.3, 0.1, 0.24], [0.3, -0.32, 0.2, 0.22], [0.02, -0.3, -0.3, 0.26], [0.0, -0.33, 0.34, 0.2], [-0.16, -0.02, 0.02, 0.23], [0.2, 0.0, -0.05, 0.2], [0.02, 0.26, 0.03, 0.18], [0.48, -0.38, -0.2, 0.12], [-0.5, -0.38, -0.2, 0.11]]:
				_stone(n, rng, Vector3(p[0], p[1], p[2]), Vector3(1.0, 0.75, 0.9) * p[3], c.darkened(rng.randf() * 0.3).lerp(Color(0.6, 0.5, 0.4), rng.randf() * 0.35))
			for i in 28:  # serpihan kecil dan butir kuarsa
				var a := rng.randf() * TAU
				var at := Vector3(sin(a) * rng.randf_range(0.25, 0.62), -0.44, cos(a) * rng.randf_range(0.2, 0.55))
				_stone(n, rng, at, Vector3.ONE * rng.randf_range(0.03, 0.07), c.darkened(rng.randf() * 0.4))
			for i in 9:
				_part(n, _box(0.035, 0.035, 0.035), Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.25, 0.3), rng.randf_range(0.15, 0.38)), Color(0.95, 0.95, 1.0), 0.3, 0.1, Vector3(0.7, 0.7, 0))
		1:  # Clay: gumpalan berlapis
			for i in 5:
				var w: float = [0.55, 0.62, 0.52, 0.4, 0.24][i]
				_part(n, _ball(w, 0.24, 14), Vector3(rng.randf_range(-0.05, 0.05), -0.36 + i * 0.17, 0), c.darkened(0.25) if i % 2 else c, 0.0, 1.0)
			for i in 4:  # alur jari melingkar
				var groove := TorusMesh.new()
				groove.outer_radius = [0.6, 0.6, 0.5, 0.37][i]
				groove.inner_radius = groove.outer_radius - 0.022
				_part(n, groove, Vector3(0, -0.32 + i * 0.17, 0), c.darkened(0.45), 0.0, 1.0)
			for i in 14:  # kerikil terjebak dan remah
				var a := rng.randf_range(-1.4, 1.4)
				var y := rng.randf_range(-0.38, 0.2)
				_stone(n, rng, Vector3(sin(a) * 0.55, y, cos(a) * 0.55), Vector3.ONE * rng.randf_range(0.025, 0.055), Color(0.55, 0.45, 0.38))
		2:  # Coal: bongkahan hitam mengkilap
			_stone(n, rng, Vector3(0, -0.05, 0), Vector3(0.48, 0.42, 0.44), Color(0.24, 0.24, 0.29), 0.6, 0.12)
			_stone(n, rng, Vector3(0.38, -0.27, 0.2), Vector3.ONE * 0.22, Color(0.3, 0.3, 0.36), 0.6, 0.12)
			_stone(n, rng, Vector3(-0.36, -0.28, 0.16), Vector3.ONE * 0.2, Color(0.2, 0.2, 0.25), 0.6, 0.12)
			for i in 5:  # kilatan
				_part(n, _box(0.035, 0.008, 0.035), Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0.0, 0.3), 0.4), Color(0.8, 0.85, 1.0), 0.0, 1.0, Vector3(PI / 2, 0, PI / 4), true)
			for i in 26:  # pecahan arang dan serbuk
				var a := rng.randf() * TAU
				_stone(n, rng, Vector3(sin(a) * rng.randf_range(0.3, 0.64), -0.44, cos(a) * rng.randf_range(0.25, 0.55)), Vector3.ONE * rng.randf_range(0.025, 0.07), Color(0.2, 0.2, 0.24), 0.6, 0.15)
		3:  # Copper: nugget berbintik patina hijau
			_stone(n, rng, Vector3(-0.08, -0.05, 0), Vector3(0.46, 0.4, 0.4), c, 0.85, 0.3)
			_stone(n, rng, Vector3(0.3, 0.14, 0.04), Vector3.ONE * 0.26, c.lightened(0.15), 0.85, 0.3)
			_stone(n, rng, Vector3(0.22, -0.3, 0.2), Vector3.ONE * 0.2, c.darkened(0.15), 0.85, 0.3)
			for p in [Vector3(-0.3, 0.18, 0.32), Vector3(0.05, -0.2, 0.42), Vector3(0.4, 0.2, 0.24), Vector3(-0.18, 0.34, 0.1)]:
				_part(n, _ball(0.09, 0.1, 6), p, Color(0.25, 0.72, 0.6), 0.0, 1.0)
			for i in 34:  # butiran tembaga murni dan bercak patina
				var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.5, 1), rng.randf_range(0, 1)).normalized()
				var at := Vector3(-0.08, -0.05, 0) + dir * Vector3(0.47, 0.41, 0.41)
				if i % 3 == 0:
					_part(n, _ball(rng.randf_range(0.02, 0.04), 0.03, 6), at, Color(0.3, 0.8, 0.66), 0.0, 1.0)
				else:
					_part(n, _box(0.03, 0.03, 0.03), at, c.lightened(0.55), 1.0, 0.1, Vector3(rng.randf() * 3, rng.randf() * 3, 0))
		4:  # Tin: batang logam pucat disusun piramida
			for p in [Vector3(-0.34, -0.32, 0), Vector3(0.34, -0.32, 0), Vector3(0, -0.04, 0)]:
				_part(n, _box(0.36, 0.24, 0.62), p, c, 0.9, 0.35, Vector3(0, 0.12, 0))
				_part(n, _box(0.3, 0.02, 0.5), p + Vector3(0, 0.125, 0), c.lightened(0.5), 0.9, 0.2, Vector3(0, 0.12, 0))
				var turn := Basis(Vector3.UP, 0.12)
				_part(n, _box(0.16, 0.012, 0.22), p + Vector3(0, 0.138, 0), c.darkened(0.3), 0.9, 0.4, Vector3(0, 0.12, 0))  # cap cetak
				_part(n, _box(0.07, 0.012, 0.09), p + Vector3(0, 0.147, 0), c.lightened(0.55), 0.9, 0.2, Vector3(0, 0.12, 0))
				for x in [-0.13, 0.13]:
					for z in [-0.23, 0.23]:
						_part(n, _ball(0.022, 0.03, 8), p + turn * Vector3(x, 0.13, z), c.lightened(0.6), 1.0, 0.1)
		5:  # Zinc: lempengan segi enam bertumpuk
			for i in 6:
				_part(n, _tube(0.5 - i * 0.035, 0.5 - i * 0.035, 0.11, 6), Vector3(rng.randf_range(-0.07, 0.07), -0.38 + i * 0.145, rng.randf_range(-0.05, 0.05)), c.lightened(0.12) if i % 2 else c.darkened(0.12), 0.8, 0.4, Vector3(0, i * 0.35, 0))
			for i in 16:  # kristal seng kecil di puncak
				var a := rng.randf() * TAU
				var r := rng.randf_range(0.0, 0.24)
				var h := rng.randf_range(0.05, 0.16)
				_part(n, _tube(0.0, 0.03, h, 6), Vector3(sin(a) * r, 0.4 + h / 2, cos(a) * r), c.lightened(0.45), 0.8, 0.15, Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4)))
		6:  # Brass: ikatan pipa kuningan beda tinggi
			var gold := Color(1.0, 0.8, 0.3)
			for p in [[-0.3, 0.6, 0.06], [-0.04, 0.92, -0.14], [0.24, 0.74, 0.0], [-0.1, 0.46, 0.22], [0.34, 0.36, 0.24]]:
				var h: float = p[1]
				var at := Vector3(p[0], -0.45 + h / 2, p[2])
				_part(n, _tube(0.13, 0.13, h, 14), at, gold, 0.7, 0.25)
				var lip := TorusMesh.new()
				lip.inner_radius = 0.09
				lip.outer_radius = 0.175
				_part(n, lip, at + Vector3(0, h / 2, 0), gold.lightened(0.35), 0.7, 0.2)
				_part(n, _tube(0.09, 0.09, 0.02, 14), at + Vector3(0, h / 2 + 0.01, 0), Color(0.18, 0.11, 0.03), 0.0, 1.0)
				for y in [-h / 2 + 0.14, h / 2 - 0.1]:  # cincin pengikat + paku keling
					_part(n, _tube(0.142, 0.142, 0.035, 16), at + Vector3(0, y, 0), gold.darkened(0.3), 0.8, 0.3)
					_part(n, _ball(0.018, 0.028, 8), at + Vector3(0, y, 0.145), gold.lightened(0.6), 1.0, 0.1)
			_part(n, _tube(0.5, 0.5, 0.12, 8), Vector3(0.02, -0.4, 0.04), Color(0.55, 0.4, 0.16), 0.7, 0.4)
			for i in 8:
				var a := TAU * i / 8 + PI / 8
				_part(n, _ball(0.028, 0.04, 8), Vector3(0.02 + sin(a) * 0.43, -0.33, 0.04 + cos(a) * 0.43), Color(1.0, 0.85, 0.45), 0.9, 0.2)
		7:  # River Jade: batu sungai oval mulus
			_part(n, _ball(0.46, 0.62, 20), Vector3(-0.04, -0.08, 0), c.darkened(0.1), 0.2, 0.1)
			var band := TorusMesh.new()
			band.inner_radius = 0.425
			band.outer_radius = 0.47
			_part(n, band, Vector3(-0.04, -0.06, 0), c.lightened(0.6), 0.0, 0.15, Vector3(0.45, 0, 0.3))
			_part(n, _ball(0.24, 0.28, 14), Vector3(0.42, -0.3, 0.16), c.lightened(0.2), 0.2, 0.1)
			_part(n, _ball(0.17, 0.2, 12), Vector3(-0.46, -0.34, 0.18), c, 0.2, 0.1)
			for i in 2:  # riak air
				var wave := TorusMesh.new()
				wave.outer_radius = 0.62 + i * 0.13
				wave.inner_radius = wave.outer_radius - 0.018
				_part(n, wave, Vector3(0, -0.44, 0), Color(0.55, 0.85, 1.0), 0.0, 0.3)
			for i in 14:  # lumut dan kerikil sungai
				var a := rng.randf() * TAU
				var at := Vector3(sin(a) * rng.randf_range(0.3, 0.6), -0.43, cos(a) * rng.randf_range(0.3, 0.55))
				_stone(n, rng, at, Vector3.ONE * rng.randf_range(0.025, 0.06), Color(0.3, 0.55, 0.2) if i % 2 else Color(0.55, 0.58, 0.6))
		8:  # Mountain Heart: jantung batu retak yang berdenyut
			var heart := Node3D.new()
			n.add_child(heart)
			var stone := Color(0.3, 0.14, 0.13)
			for x in [-0.22, 0.22]:
				_part(heart, _ball(0.3, 0.6, 9), Vector3(x, 0.14, 0), stone, 0.2, 0.7)
			_part(heart, _tube(0.47, 0.02, 0.58, 9), Vector3(0, -0.2, 0), stone, 0.2, 0.7, Vector3.ZERO, false, Vector3(1, 1, 0.64))
			for s in [[0, 0.22, 0.45], [-0.08, 0.06, -0.55], [0.03, -0.1, 0.5], [-0.03, -0.26, -0.4], [-0.25, 0.2, 0.9], [0.24, 0.2, -0.9]]:
				_part(heart, _box(0.028, 0.2, 0.02), Vector3(s[0], s[1], 0.3 if absf(s[0]) > 0.2 else 0.31), c.lightened(0.2), 0.0, 1.0, Vector3(0, 0, s[2]), true)
			for p in [Vector3(-0.55, 0.3, 0), Vector3(0.55, 0.05, 0.1), Vector3(0.3, 0.55, -0.1)]:
				_part(n, _box(0.09, 0.09, 0.09), p, Color(1.0, 0.75, 0.25), 0.0, 1.0, Vector3(0.6, 0.6, 0), true)
			heart.ready.connect(func() -> void:
				var tw := heart.create_tween().set_loops()
				tw.tween_property(heart, "scale", Vector3.ONE * 1.14, 0.18)
				tw.tween_property(heart, "scale", Vector3.ONE, 0.5))
			for i in 26:  # urat bercabang halus
				var side := rng.randf_range(-0.42, 0.42)
				var y := rng.randf_range(-0.22, 0.34) if absf(side) < 0.2 else rng.randf_range(0.0, 0.34)
				_part(heart, _box(0.01, rng.randf_range(0.06, 0.12), 0.012), Vector3(side, y, 0.315), Color(1.0, 0.6, 0.2), 0.0, 1.0, Vector3(0, 0, rng.randf_range(-1.3, 1.3)), true)
			for i in 12:  # batu kaki dan bara
				var a := TAU * i / 12
				_stone(n, rng, Vector3(sin(a) * 0.46, -0.46, cos(a) * 0.36), Vector3.ONE * rng.randf_range(0.05, 0.1), Color(0.2, 0.12, 0.11))
				_part(n, _box(0.022, 0.022, 0.022), Vector3(rng.randf_range(-0.62, 0.62), rng.randf_range(-0.2, 0.62), rng.randf_range(-0.2, 0.3)), Color(1.0, 0.7, 0.25), 0.0, 1.0, Vector3(0.7, 0.7, 0), true)
		_:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for s in [[Vector3(0, 1, 0), 0.9, 0.2], [Vector3(0.6, 0.8, 0.3), 0.6, 0.14], [Vector3(-0.6, 0.8, 0.2), 0.6, 0.14], [Vector3(0.1, 0.8, -0.6), 0.55, 0.13]]:
				Rock._crystal(st, Vector3(0, -0.4, 0), (s[0] as Vector3).normalized(), s[1], s[2], c)
			_part(n, st.commit(), Vector3.ZERO, Color.WHITE, 0.0, 1.0, Vector3.ZERO, true, Vector3.ONE, true)
	if key < SURFACE.size():
		_skin(n, Tex.ore_textures(SURFACE[key]))
	return n

# tempel tekstur 512px ke semua bagian yang kena cahaya (yang menyala dibiarkan polos)
static func _skin(node: Node, maps: Array) -> void:
	if node is MeshInstance3D:
		var m: StandardMaterial3D = node.material_override
		if m.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED:
			m.albedo_texture = maps[0]
			m.normal_enabled = true
			m.normal_texture = maps[1]
			m.uv1_triplanar = true
			m.uv1_scale = Vector3.ONE * 1.3
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	for c in node.get_children():
		_skin(c, maps)

static func _part(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color, metal: float, rough: float, rot := Vector3.ZERO, unshaded := false, size := Vector3.ONE, vertex := false) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	# logam penuh jadi gelap tanpa pantulan langit, jadi dibatasi
	m.metallic = metal * 0.55
	m.roughness = rough
	m.vertex_color_use_as_albedo = vertex
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.position = pos
	n.rotation = rot
	n.scale = size
	parent.add_child(n)

static func _stone(parent: Node3D, rng: RandomNumberGenerator, at: Vector3, size: Vector3, color: Color, metal := 0.0, rough := 0.9) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Rock._boulder(st, rng, Vector3.ZERO, size, Color.WHITE)
	_part(parent, st.commit(), at, color, metal, rough, Vector3.ZERO, false, Vector3.ONE, true)

static func _ball(radius: float, height: float, sides: int) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = height
	m.radial_segments = sides
	m.rings = maxi(sides / 2, 4)
	return m

static func _box(x: float, y: float, z: float) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = Vector3(x, y, z)
	return m

static func _tube(top: float, bottom: float, height: float, sides: int) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = sides
	m.rings = 1
	return m
