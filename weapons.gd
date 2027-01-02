extends RefCounted
# 8 model x 16 varian senjata + 16 pickaxe, senjata = mesh halus, beliung = kotak. Pegangan di titik 0, arah +Z.
# Lebar bilah ada di sumbu Y.

const Items := preload("res://items.gd")

# [bilah, gagang, hiasan]
const PALETTE := [
	[Color(0.66, 0.46, 0.24), Color(0.4, 0.25, 0.12), Color(0.8, 0.65, 0.4)],
	[Color(0.62, 0.62, 0.64), Color(0.42, 0.28, 0.15), Color(0.45, 0.45, 0.48)],
	[Color(0.93, 0.55, 0.3), Color(0.35, 0.2, 0.12), Color(0.6, 0.32, 0.18)],
	[Color(0.78, 0.8, 0.86), Color(0.22, 0.2, 0.22), Color(0.45, 0.47, 0.55)],
	[Color(0.95, 0.97, 1.0), Color(0.2, 0.24, 0.4), Color(0.6, 0.7, 0.95)],
	[Color(1.0, 0.82, 0.22), Color(0.5, 0.08, 0.1), Color(1.0, 0.93, 0.55)],
	[Color(0.6, 0.93, 1.0), Color(0.14, 0.28, 0.5), Color(0.9, 1.0, 1.0)],
	[Color(0.2, 0.9, 0.45), Color(0.1, 0.25, 0.16), Color(1.0, 0.85, 0.3)],
	[Color(0.25, 0.45, 1.0), Color(0.08, 0.08, 0.2), Color(0.85, 0.9, 1.0)],
	[Color(0.72, 0.38, 1.0), Color(0.16, 0.05, 0.24), Color(1.0, 0.75, 1.0)],
	[Color(1.0, 0.16, 0.25), Color(0.12, 0.05, 0.06), Color(1.0, 0.8, 0.25)],
	[Color(0.2, 0.14, 0.28), Color(0.08, 0.06, 0.1), Color(0.7, 0.3, 1.0)],
	[Color(0.94, 0.9, 0.76), Color(0.3, 0.1, 0.08), Color(0.95, 0.25, 0.15)],
	[Color(0.14, 0.05, 0.22), Color(0.05, 0.02, 0.08), Color(0.95, 0.15, 0.85)],
	[Color(1.0, 0.5, 0.06), Color(0.14, 0.05, 0.03), Color(1.0, 0.9, 0.25)],
	[Color(0.35, 0.95, 1.0), Color(0.1, 0.05, 0.22), Color(1.0, 0.55, 0.95)],
]

static var _mat := {}

static func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, glow := false, tilt := 0.0) -> MeshInstance3D:
	var key := "%s%s" % [color, glow]
	if not _mat.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.metallic_specular = 0.8
		m.roughness = 0.35
		if glow:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat[key] = m
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _mat[key]
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.position = pos
	n.rotation.x = tilt
	parent.add_child(n)
	return n

# Semua senjata = mesh halus (bilah berfaset, gagang bulat), digabung per bahan supaya ringan.
static var _cache := {}

static func metal(color: Color, glow := false, rough := 0.3, metallic := 0.6) -> StandardMaterial3D:
	var key := "m%s%s%s%s" % [color, glow, rough, metallic]
	if not _mat.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.metallic = metallic
		m.metallic_specular = 0.9
		m.roughness = rough
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.rim_enabled = true
		m.rim = 0.35
		if glow:
			m.emission_enabled = true
			m.emission = color
			m.emission_energy_multiplier = 0.9
		_mat[key] = m
	return _mat[key]

static func _part(parts: Dictionary, mat: StandardMaterial3D) -> SurfaceTool:
	if not parts.has(mat):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
		parts[mat] = st
	return parts[mat]

# sambungkan penampang berurutan, tutup kedua ujungnya
static func _loft(st: SurfaceTool, rings: Array) -> void:
	for i in rings.size() - 1:
		var a: Array = rings[i]
		var b: Array = rings[i + 1]
		for j in a.size():
			var k := (j + 1) % a.size()
			for p in [a[j], b[j], b[k], a[j], b[k], a[k]]:
				st.add_vertex(p)
	for ring in [rings[0], rings[-1]]:
		for j in range(1, ring.size() - 1):
			for p in [ring[0], ring[j], ring[j + 1]]:
				st.add_vertex(p)

# batang bulat mengikuti jalur; radii: float atau Vector2 (gepeng)
static func tube(parts: Dictionary, mat: StandardMaterial3D, path: Array, radii: Array, sides := 8) -> void:
	var rings := []
	for i in path.size():
		var dir: Vector3 = (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var u := dir.cross(Vector3.RIGHT if absf(dir.x) < 0.9 else Vector3.UP).normalized()
		var w := dir.cross(u).normalized()
		var r: Vector2 = radii[i] if radii[i] is Vector2 else Vector2(radii[i], radii[i])
		var ring := []
		for j in sides:
			var ang := TAU * (j + 0.5) / sides
			ring.append(path[i] + u * cos(ang) * r.x + w * sin(ang) * r.y)
		rings.append(ring)
	_loft(_part(parts, mat), rings)

# bilah: jalur di bidang YZ, setengah lebar per titik, penampang belah ketupat beralur tengah
static func steel(parts: Dictionary, mat: StandardMaterial3D, path: Array, half: Array, thick: float) -> void:
	var rings := []
	var base: float = maxf(half[0], 0.001)
	for i in path.size():
		var dir: Vector3 = (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var n := Vector3(0, dir.z, -dir.y)
		var w: float = half[i]
		var x := thick * 0.5 * clampf(w / base, 0.0, 1.0)
		var p: Vector3 = path[i]
		var ring := []
		for q in [[1.0, 0.0], [0.42, 1.0], [0.0, 0.45], [-0.42, 1.0], [-1.0, 0.0], [-0.42, -1.0], [0.0, -0.45], [0.42, -1.0]]:
			ring.append(p + n * w * q[0] + Vector3(x * q[1], 0, 0))
		rings.append(ring)
	_loft(_part(parts, mat), rings)

static func commit(root: Node3D, parts: Dictionary) -> void:
	for mat in parts:
		var st: SurfaceTool = parts[mat]
		st.generate_normals()
		var mesh := st.commit()
		mesh.surface_set_material(0, mat)
		var n := MeshInstance3D.new()
		n.mesh = mesh
		root.add_child(n)

# warna palet varian, digeser ke warna ore: 0 bilah, 1 gagang, 2 hiasan
static func tint(v: int, part: int, ore: int) -> Color:
	var c: Color = PALETTE[v][part]
	if ore < 0 or part == 1:
		return c
	return c.lerp(Items.ore_color(ore), 0.8 if part == 0 else 0.45)

static func build(model: int, v: int, ore := -1) -> Node3D:
	var key := (model * 16 + v) * 100 + ore + 1
	if not _cache.has(key):
		_cache[key] = _forge_mesh(model, v, ore)
	var root := Node3D.new()
	commit_cached(root, _cache[key])
	_extras(root, v, tint(v, 2, ore), 1.0 if model in [2, 3, 4] else 0.7)
	if ore >= 0:
		_ore_look(root, ore)
	return root

# hiasan tema gua di permukaan senjata + replika kecil ore di pangkal kepala senjata
static func _ore_look(root: Node3D, ore: int) -> void:
	var points: Array[Vector3] = []
	for child in root.get_children():
		if child is MeshInstance3D and child.mesh is ArrayMesh:
			points.append_array(child.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
	var tip := 0.0
	for p in points:
		tip = maxf(tip, p.z)
	var at: Array = []
	for i in 7:  # titik terluar di tiap ketinggian, selang-seling dua sisi
		var z := lerpf(0.42, 0.9, i / 6.0) * tip
		var side := 1.0 if i % 2 == 0 else -1.0
		var best := Vector3(0, -INF * side, z)
		for p in points:
			if absf(p.z - z) < tip * 0.08 and p.y * side > best.y * side:
				best = Vector3(p.x, p.y, p.z)
		if is_finite(best.y):
			at.append([best, Vector3(0, side, 0.25).normalized()])
	ore_deco(root, ore, at, 1.8)
	var head := Vector3(0, 0, minf(0.34, tip * 0.4))
	var near := INF
	for p in points:  # palu dan sabit: kepala ada di ujung, bukan di pangkal
		if p.z > tip * 0.75 and absf(p.y) > 0.25 and p.distance_to(Vector3(0, 0, p.z)) < near:
			near = p.distance_to(Vector3(0, 0, p.z))
			head = Vector3(0, 0, p.z)
	emblem(root, ore, head, Vector3(PI / 2, 0, 0), 0.46)

static func emblem(root: Node3D, ore: int, at: Vector3, rot: Vector3, size: float) -> void:
	var model: Node3D = load("res://ores.gd").node(ore)
	model.position = at
	model.rotation = rot
	model.scale = Vector3.ONE * size
	root.add_child(model)

# at: daftar [titik, arah keluar]
static func ore_deco(root: Node3D, ore: int, at: Array, size: float) -> void:
	var c := Items.ore_color(ore)
	var cave := ore / Items.PER_CAVE
	for i in at.size():
		var dir: Vector3 = at[i][1]
		var n := Node3D.new()
		n.position = at[i][0]
		n.basis = Basis(Quaternion(Vector3.UP, dir.normalized())).scaled(Vector3.ONE * size * (1.0 - (i % 3) * 0.18))
		root.add_child(n)
		match cave:
			0:  # batu
				_bit(n, _cone(0.05, 0.07, 0.08, 5), Vector3(0, 0.02, 0), c.darkened(0.15))
			1:  # tambang: paku keling dan roda
				_bit(n, _cone(0.02, 0.02, 0.09, 6), Vector3(0, 0.03, 0), c.darkened(0.3))
				_bit(n, _cone(0.05, 0.05, 0.025, 8), Vector3(0, 0.08, 0), c.lightened(0.25))
			2:  # spora: jamur
				_bit(n, _cone(0.015, 0.022, 0.09, 6), Vector3(0, 0.04, 0), Color(0.88, 0.85, 0.72))
				_bit(n, _cone(0.01, 0.065, 0.05, 8), Vector3(0, 0.11, 0), c, true)
			3:  # es: kristal tajam
				_bit(n, _cone(0.0, 0.045, 0.22, 5), Vector3(0, 0.09, 0), c.lightened(0.4), true)
				_bit(n, _cone(0.0, 0.028, 0.12, 5), Vector3(0.045, 0.05, 0), Color(0.93, 0.98, 1.0), true)
			4:  # pasir: cakar emas berpermata
				_bit(n, _cone(0.035, 0.055, 0.04, 8), Vector3(0, 0.01, 0), Color(1.0, 0.8, 0.28))
				_bit(n, _cone(0.0, 0.03, 0.09, 4), Vector3(0, 0.07, 0), c, true)
			5:  # geode: gerombol kristal
				for x in [-0.6, 0.0, 0.6]:
					var shard := _bit(n, _cone(0.0, 0.035, 0.17 - absf(x) * 0.08, 6), Vector3(x * 0.07, 0.06, 0), c.lightened(0.2), true)
					shard.rotation.z = -x
			6:  # magma: bara dan lidah api
				_bit(n, _cone(0.04, 0.05, 0.04, 5), Vector3(0, 0.0, 0), Color(0.18, 0.12, 0.12))
				_bit(n, _cone(0.0, 0.032, 0.17, 5), Vector3(0, 0.09, 0), c.lerp(Color(1.0, 0.5, 0.05), 0.5), true)
			7:  # laut: karang dan gelembung
				_bit(n, _cone(0.012, 0.025, 0.14, 6), Vector3(0, 0.06, 0), c)
				for x in [-0.04, 0.045]:
					_bit(n, _cone(0.03, 0.03, 0.05, 8), Vector3(x, 0.14, 0), c.lightened(0.45), true)
			8:  # gelap: duri hitam berujung nyala
				_bit(n, _cone(0.0, 0.045, 0.2, 4), Vector3(0, 0.08, 0), Color(0.08, 0.05, 0.11))
				_bit(n, _cone(0.022, 0.022, 0.035, 6), Vector3(0, 0.2, 0), c, true)
			_:  # wabah: bintil dan urat menyala
				_bit(n, _cone(0.03, 0.06, 0.06, 7), Vector3(0, 0.01, 0), Color(0.34, 0.26, 0.28))
				_bit(n, _cone(0.035, 0.035, 0.06, 8), Vector3(0, 0.07, 0), c, true)

static func _cone(top: float, bottom: float, height: float, sides: int) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = sides
	m.rings = 1
	return m

static func _bit(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color, glow := false) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = metal(color, glow, 0.35, 0.3)
	n.position = pos
	parent.add_child(n)
	return n

static func commit_cached(root: Node3D, meshes: Array) -> void:
	for mesh in meshes:
		var n := MeshInstance3D.new()
		n.mesh = mesh
		root.add_child(n)

static func _forge_mesh(model: int, v: int, ore: int) -> Array:
	var parts := {}
	var color := tint(v, 0, ore)
	var grip: Color = PALETTE[v][1]
	var trim := tint(v, 2, ore)
	# kayu dan batu kusam, logam mengkilap
	var edge := metal(color, false, 0.75 if v < 2 else 0.22, 0.05 if v < 2 else 0.6)
	if v >= 8:
		edge = metal(color.darkened(0.15), false, 0.2, 0.6)
	var deco := metal(trim, false, 0.35, 0.7)
	var light := metal(trim.lightened(0.15), v >= 6, 0.3, 0.5)
	var wrap := metal(grip, false, 0.85, 0.0)
	match model:
		0:
			_hilt(parts, v, 0.36, wrap, deco, light)
			_sword(parts, v, 0.28, 0.6, 0.16, edge, deco, light)
		1:
			_hilt(parts, v, 0.42, wrap, deco, light)
			_sword(parts, v, 0.3, 1.05, 0.2, edge, deco, light)
		2:
			_hilt(parts, v, 0.62, wrap, deco, light)
			_sword(parts, v, 0.4, 1.55, 0.18, edge, deco, light)
		3:
			_hilt(parts, v, 0.7, wrap, deco, light)
			_sword(parts, v, 0.44, 1.65, 0.32, edge, deco, light)
		4:
			_hilt(parts, v, 0.6, wrap, deco, light, true)
			var length := 1.25 + v * 0.02
			var path := []
			var half := []
			for i in 14:
				var t := i / 13.0
				path.append(Vector3(0, t * t * (0.18 + (v % 4) * 0.07), 0.42 + t * length))
				half.append(0.0 if i == 13 else (0.065 + (v % 3) * 0.008 - t * 0.022) * (0.7 if i == 12 else 1.0))
			steel(parts, edge, path, half, 0.045)
			if v >= 6:  # garis tempa di mata bilah
				tube(parts, light, path.slice(1, 12).map(func(p: Vector3) -> Vector3: return p + Vector3(0.022, -0.02, 0)), range(11).map(func(_i: int) -> float: return 0.008), 4)
			if v >= 10:
				for i in [3, 6, 9]:
					var at: Vector3 = path[i] + Vector3(0, half[i] * 0.8, 0)
					steel(parts, light, [at, at + Vector3(0, 0.09, -0.05), at + Vector3(0, 0.14, -0.14)], [0.045, 0.025, 0.0], 0.025)
		5:
			_scythe(parts, v, edge, wrap, deco, light)
		6:
			_hilt(parts, v, 0.36, wrap, deco, light)
			_sword(parts, v, 0.28, 0.85, 0.17, edge, deco, light)
		7:
			_hammer(parts, v, edge, wrap, deco, light)
	var out := []
	for mat in parts:
		var st: SurfaceTool = parts[mat]
		st.generate_normals()
		var mesh := st.commit()
		mesh.surface_set_material(0, mat)
		out.append(mesh)
	return out

# gagang berlilit, pommel, dan pelindung
static func _hilt(parts: Dictionary, v: int, length: float, wrap: StandardMaterial3D, deco: StandardMaterial3D, light: StandardMaterial3D, plain_guard := false) -> void:
	var g := length - 0.18
	var path := []
	var radii := []
	var turns := int((g + 0.18) / 0.045)
	for i in turns + 1:
		path.append(Vector3(0, 0, -0.18 + (g + 0.18) * i / turns))
		radii.append(0.052 if i % 2 == 0 else 0.062)
	tube(parts, wrap, path, radii, 10)
	var r := 0.075 * (1.0 + (v / 4) * 0.12)
	tube(parts, deco, [Vector3(0, 0, -0.34), Vector3(0, 0, -0.30), Vector3(0, 0, -0.22), Vector3(0, 0, -0.17)], [0.0, r, r * (1.2 if v % 2 else 0.9), 0.055], 6 if v % 2 else 10)
	if plain_guard:
		var size := 0.12 + (v / 4) * 0.025
		tube(parts, deco, [Vector3(0, 0, g - 0.025), Vector3(0, 0, g + 0.025)], [Vector2(size, size * 0.8), Vector2(size, size * 0.8)], 6 if v % 4 >= 2 else 14)
		return
	var half := 0.17 + (v / 4) * 0.06
	tube(parts, deco, [Vector3(0, -0.07, g), Vector3(0, 0, g), Vector3(0, 0.07, g)], [Vector2(0.05, 0.065), Vector2(0.08, 0.1), Vector2(0.05, 0.065)], 8)
	for s in [-1.0, 1.0]:
		match v % 5:
			0:
				tube(parts, deco, [Vector3(0, 0, g), Vector3(0, s * half * 0.8, g), Vector3(0, s * half, g)], [0.045, 0.028, 0.045])
			1:  # melengkung ke depan
				tube(parts, deco, [Vector3(0, 0, g), Vector3(0, s * half * 0.55, g), Vector3(0, s * half * 0.9, g + 0.07), Vector3(0, s * half, g + 0.18)], [0.045, 0.038, 0.025, 0.0])
			2:  # sayap
				for k in 3:
					var from := Vector3(0, s * 0.05, g - k * 0.035)
					steel(parts, deco, [from, from + Vector3(0, s * half * 0.6, -0.03 - k * 0.03), from + Vector3(0, s * half * (1.15 - k * 0.22), 0.05 - k * 0.09)], [0.045, 0.035, 0.0], 0.035)
			3:  # tanduk
				tube(parts, deco, [Vector3(0, 0, g), Vector3(0, s * half * 0.75, g - 0.03), Vector3(0, s * half, g + 0.08), Vector3(0, s * half * 0.75, g + 0.24)], [0.055, 0.04, 0.026, 0.0])
			4:  # cincin
				tube(parts, deco, [Vector3(0, 0, g), Vector3(0, s * half, g), Vector3(0, s * half, g + 0.14), Vector3(0, s * 0.07, g + 0.17)], [0.035, 0.025, 0.022, 0.018])
	if v >= 3:  # permata
		tube(parts, light, [Vector3(-0.115, 0, g), Vector3(-0.07, 0, g), Vector3(0.07, 0, g), Vector3(0.115, 0, g)], [0.0, 0.05, 0.05, 0.0], 6)

static func _sword(parts: Dictionary, v: int, start: float, length: float, w: float, edge: StandardMaterial3D, deco: StandardMaterial3D, light: StandardMaterial3D) -> void:
	var stage := v / 4
	var long := length * (0.9 + stage * 0.08)
	var width := w * (0.9 + stage * 0.14) * 0.5
	var path := []
	var half := []
	var steps := 12
	for i in steps + 1:
		var t := i / float(steps)
		var shape: float = [1.0, 1.15 - t * 0.4, 0.75 + absf(t - 0.35) * 0.9, 0.75 + t * 0.7][(v + v / 4) % 4]
		if v >= 6 and i > 1 and i % 2 == 1:
			shape *= 1.0 + 0.045 * stage  # gerigi
		path.append(Vector3(0, 0, start + long * t))
		half.append(width * shape)
	var last: float = half[-1]
	var end := start + long
	match v % 4:
		0:  # runcing
			path.append(Vector3(0, 0, end + last * 1.8))
			half.append(0.0)
		1:  # miring
			path.append_array([Vector3(0, last * 0.25, end + last), Vector3(0, last * 0.8, end + last * 2.0)])
			half.append_array([last * 0.7, 0.0])
		2:  # bercabang
			for s in [-1.0, 1.0]:
				var from := Vector3(0, s * last * 0.55, end - 0.02)
				steel(parts, edge, [from, from + Vector3(0, s * last * 0.15, 0.16), from + Vector3(0, s * last * 0.5, 0.34)], [last * 0.45, last * 0.32, 0.0], 0.05)
		3:  # berkait
			path.append(Vector3(0, 0, end + last * 1.6))
			half.append(0.0)
			var from := Vector3(0, -last * 0.7, end - 0.02)
			steel(parts, edge, [from, from + Vector3(0, -last * 0.9, -0.02), from + Vector3(0, -last * 1.1, -0.16)], [last * 0.4, last * 0.28, 0.0], 0.04)
	steel(parts, edge, path, half, 0.06 + stage * 0.006)
	tube(parts, deco, [Vector3(0, 0, start - 0.05), Vector3(0, 0, start + 0.1)], [Vector2(width * 1.05, 0.05), Vector2(width * 0.6, 0.038)], 6)
	if v >= 2:  # hiasan di alur tengah, dua sisi
		for s in [-1.0, 1.0]:
			var x: float = s * (0.019 + stage * 0.002)
			tube(parts, light, [Vector3(x, 0, start + 0.05), Vector3(x, 0, start + long * 0.5), Vector3(x, 0, start + long * (0.6 + stage * 0.1))], [0.012, 0.01, 0.0], 4)

static func _scythe(parts: Dictionary, v: int, edge: StandardMaterial3D, wrap: StandardMaterial3D, deco: StandardMaterial3D, light: StandardMaterial3D) -> void:
	var stage := v / 4
	tube(parts, wrap, [Vector3(0, 0, -0.35), Vector3(0, 0, 0.2), Vector3(0, -0.03, 0.9), Vector3(0, 0, 1.55)], [0.055, 0.05, 0.05, 0.058])
	for i in 3 + stage:
		var z := -0.1 + i * 0.25
		tube(parts, deco, [Vector3(0, 0, z - 0.025), Vector3(0, 0, z + 0.025)], [0.072, 0.072])
	tube(parts, deco, [Vector3(0, 0, 1.42), Vector3(0, 0, 1.55), Vector3(0, 0, 1.7)], [0.07, 0.12, 0.0], 6 if v % 2 else 10)
	var reach := 0.8 + stage * 0.18 + (v % 4) * 0.08
	var bend: float = [0.55, 0.35, 0.8, 0.15][v % 4]
	var path := []
	var half := []
	for i in 11:
		var t := i / 10.0
		path.append(Vector3(0, -t * reach, 1.55 - t * t * bend))
		var w := (0.17 + stage * 0.015) * (1.0 - t)
		if v >= 6 and i % 2 == 1:
			w *= 1.25
		half.append(w)
	steel(parts, edge, path, half, 0.05)
	if v >= 6:
		tube(parts, light, path.slice(0, 8).map(func(p: Vector3) -> Vector3: return p + Vector3(0.025, 0, 0)), range(8).map(func(_i: int) -> float: return 0.012), 4)
	if v >= 12:  # bilah kedua
		steel(parts, edge, [Vector3(0, 0.02, 1.55), Vector3(0, 0.25, 1.53), Vector3(0, 0.45, 1.4), Vector3(0, 0.58, 1.18)], [0.1, 0.085, 0.055, 0.0], 0.045)

static func _hammer(parts: Dictionary, v: int, edge: StandardMaterial3D, wrap: StandardMaterial3D, deco: StandardMaterial3D, light: StandardMaterial3D) -> void:
	var stage := v / 4
	tube(parts, wrap, [Vector3(0, 0, -0.3), Vector3(0, 0, 0.5), Vector3(0, 0, 1.2)], [0.065, 0.055, 0.065], 10)
	tube(parts, deco, [Vector3(0, 0, -0.42), Vector3(0, 0, -0.34), Vector3(0, 0, -0.26)], [0.0, 0.1, 0.065])
	var s := 1.0 + stage * 0.18
	var size: Vector3 = [Vector3(0.32, 0.6, 0.34), Vector3(0.36, 0.72, 0.3), Vector3(0.44, 0.52, 0.44), Vector3(0.3, 0.64, 0.46)][v % 4] * s
	var r := Vector2(size.z, size.x) * 0.55
	var h := size.y * 0.5
	var c := Vector3(0, 0, 1.3)
	var up := Vector3.UP
	tube(parts, edge, [c - up * h, c - up * h * 0.82, c - up * h * 0.3, c + up * h * 0.3, c + up * h * 0.82, c + up * h], [r * 0.75, r, r * 0.86, r * 0.86, r, r * 0.75], 8)
	for y in [-1.0, 1.0]:
		tube(parts, deco, [c + up * y * h * 0.62, c + up * y * h * 0.78], [r * 1.1, r * 1.1], 8)
		if v >= 5:
			tube(parts, deco, [c + up * y * h, c + up * y * (h + 0.1), c + up * y * (h + 0.24 * s)], [0.09 * s, 0.05 * s, 0.0], 6)
		if v >= 10:
			for z in [-0.12, 0.12]:
				var from: Vector3 = c + Vector3(0, y * h, z)
				tube(parts, light, [from, from + Vector3(0, y * 0.2, z * 0.8)], [0.035, 0.0], 5)
	tube(parts, light if v >= 6 else deco, [c - up * h * 0.14, c + up * h * 0.14], [r * 1.02, r * 1.02], 8)
	if v % 3 == 1 or v >= 12:
		tube(parts, deco, [c + Vector3(0, 0, r.x), c + Vector3(0, 0, r.x + 0.2 + stage * 0.08)], [0.09, 0.0], 6)

# hiasan varian atas: pecahan melayang dan aura
static func _extras(root: Node3D, v: int, trim: Color, scale: float) -> void:
	if v >= 12:
		var parts := {}
		var shard := metal(trim, true)
		for i in 3 + (v - 12):  # serpihan kristal melayang
			var side := 1.0 if i % 2 == 0 else -1.0
			var c := Vector3(0, side * (0.3 + (i % 3) * 0.06), 0.5 + i * 0.2 * scale)
			var d := Vector3(0, side * 0.06, 0.12)
			tube(parts, shard, [c - d, c, c + d * 0.7], [0.0, 0.045, 0.0], 5)
		commit(root, parts)
	if v >= 13:
		var p := CPUParticles3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3.ONE * 0.05
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = trim
		mesh.material = m
		p.mesh = mesh
		p.amount = 6 + (v - 13) * 4
		p.lifetime = 0.7
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(0.08, 0.16, 0.6 * scale)
		p.position.z = 0.9 * scale
		p.direction = Vector3.UP
		p.gravity = Vector3(0, 1.0, 0)
		p.initial_velocity_min = 0.1
		p.initial_velocity_max = 0.4
		root.add_child(p)

static func pickaxe(v: int) -> Node3D:
	var root := Node3D.new()
	var head: Color = PALETTE[v][0]
	var grip: Color = PALETTE[v][1]
	var trim: Color = PALETTE[v][2]
	var glow := v >= 8
	var stage := v / 4
	# semua bagian bulat dan meruncing (tube), tidak disusun dari kotak
	var parts := {}
	var wood := metal(grip, false, 0.8, 0.0)
	var edge := metal(head, glow, 0.75 if v < 2 else 0.28, 0.05 if v < 2 else 0.6)
	var deco := metal(trim, false, 0.35, 0.5)
	tube(parts, wood, [Vector3(0, 0, -0.25), Vector3(0, 0, -0.18), Vector3(0, 0, 0.35), Vector3(0, 0, 1.05)], [0.07, 0.065, 0.05, 0.062])
	for i in 1 + stage:  # lilitan gagang
		var z := -0.12 + i * 0.16
		tube(parts, deco, [Vector3(0, 0, z - 0.03), Vector3(0, 0, z), Vector3(0, 0, z + 0.03)], [0.062, 0.082, 0.062])
	var r := 0.12 + stage * 0.012
	tube(parts, deco, [Vector3(0, 0, 0.84), Vector3(0, 0, 0.9), Vector3(0, 0, 1.08), Vector3(0, 0, 1.15)], [r * 0.7, r, r, r * 0.6])
	var arm := 0.5 + stage * 0.08 + (v % 3) * 0.04
	var curve: float = [0.26, 0.42, 0.14, 0.34][v % 4]
	for s in [-1.0, 1.0]:
		if v % 4 == 2 and s < 0 and v < 12:  # satu sisi palu
			tube(parts, edge, [Vector3(0, -0.06, 1.0), Vector3(0, -0.2, 1.0), Vector3(0, -0.24, 1.0), Vector3(0, -0.36, 1.0), Vector3(0, -0.39, 1.0)], [0.08, 0.085, 0.14, 0.135, 0.0])
			continue
		var path := []
		var radii := []
		for i in 7:
			var t := i / 6.0
			path.append(Vector3(0, s * (0.04 + t * arm), 1.0 - t * t * curve))
			radii.append(Vector2(0.1 + stage * 0.008, 0.075) * (1.0 - pow(t, 1.6)))
		tube(parts, edge, path, radii)
		if v >= 6:  # duri kecil di punggung mata
			var at: Vector3 = path[2]
			tube(parts, deco, [at, at + Vector3(0, s * 0.06, 0.14), at + Vector3(0, s * 0.14, 0.24)], [0.05, 0.028, 0.0], 6)
	if v >= 3:  # permata di kedua sisi
		var gem := metal(trim.lightened(0.3), true)
		tube(parts, gem, [Vector3(-r - 0.04, 0, 1.0), Vector3(-r, 0, 1.0), Vector3(r, 0, 1.0), Vector3(r + 0.04, 0, 1.0)], [0.0, 0.062, 0.062, 0.0], 6)
	if v >= 10:
		tube(parts, edge, [Vector3(0, 0, 1.12), Vector3(0, 0, 1.22), Vector3(0, 0, 1.46)], [0.07, 0.055, 0.0])
	commit(root, parts)
	_extras(root, v, trim, 0.6)
	return root
