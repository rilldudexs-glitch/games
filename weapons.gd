extends RefCounted
# 8 model x 16 varian senjata + 16 pickaxe, dirakit dari kotak. Pegangan di titik 0, arah +Z.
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

static func build(model: int, v: int) -> Node3D:
	var root := Node3D.new()
	var blade: Color = PALETTE[v][0]
	var grip: Color = PALETTE[v][1]
	var trim: Color = PALETTE[v][2]
	var glow := v >= 8
	match model:
		0:
			_hilt(root, v, 0.36, grip, trim)
			_blade(root, v, 0.28, 0.6, 0.16, blade, trim)
		1:
			_hilt(root, v, 0.42, grip, trim)
			_blade(root, v, 0.3, 1.05, 0.2, blade, trim)
		2:
			_hilt(root, v, 0.62, grip, trim)
			_blade(root, v, 0.4, 1.55, 0.18, blade, trim)
		3:
			_hilt(root, v, 0.7, grip, trim)
			_blade(root, v, 0.44, 1.6, 0.44, blade, trim)
		4:
			# katana: gagang lilit, bilah melengkung bertahap
			_hilt(root, v, 0.6, grip, trim, true)
			var len := 1.25 + v * 0.02
			for i in 8:
				var t := i / 7.0
				var y := t * t * (0.18 + (v % 4) * 0.07)
				var at := Vector3(0, y, 0.42 + t * len)
				_box(root, Vector3(0.05, 0.13 - t * 0.05 + (v % 3) * 0.015, len / 7.0 + 0.05), at, blade, glow, -atan(t * 0.4))
				if v >= 6:
					_box(root, Vector3(0.065, 0.03, len / 7.0 + 0.04), at + Vector3(0, -0.04, 0), trim, true, -atan(t * 0.4))
				if v >= 10 and i % 2 == 1:
					_box(root, Vector3(0.05, 0.1, 0.08), at + Vector3(0, 0.1, 0), trim, true, -0.7)
		5:
			_scythe(root, v, blade, grip, trim)
		6:
			_hilt(root, v, 0.36, grip, trim)
			_blade(root, v, 0.28, 0.85, 0.17, blade, trim)
		7:
			_hammer(root, v, blade, grip, trim)
	_extras(root, v, trim, 1.0 if model in [2, 3, 4] else 0.7)
	return root

static func _hilt(root: Node3D, v: int, length: float, grip: Color, trim: Color, plain_guard := false) -> void:
	var z := length / 2 - 0.2
	_box(root, Vector3(0.1, 0.1, length), Vector3(0, 0, z), grip)
	for i in int(length / 0.14):
		_box(root, Vector3(0.12, 0.12, 0.04), Vector3(0, 0, -0.14 + i * 0.14), trim.darkened(0.3))
	_box(root, Vector3(0.14, 0.14, 0.12) * (1.0 + (v / 4) * 0.12), Vector3(0, 0, -0.24), trim, false, PI / 4 if v % 2 else 0.0)
	var g := length - 0.18
	if plain_guard:
		_box(root, Vector3(0.14, 0.24 + (v / 4) * 0.05, 0.06), Vector3(0, 0, g), trim, false, PI / 4 if v % 4 >= 2 else 0.0)
		return
	var wide := 0.34 + (v / 4) * 0.12
	match v % 5:
		0:
			_box(root, Vector3(0.14, wide, 0.09), Vector3(0, 0, g), trim)
		1:  # ujung melengkung ke depan
			_box(root, Vector3(0.14, wide * 0.7, 0.09), Vector3(0, 0, g), trim)
			for s in [-1.0, 1.0]:
				_box(root, Vector3(0.12, 0.09, 0.22), Vector3(0, s * wide * 0.4, g + 0.08), trim, false, -s * 0.4)
		2:  # sayap
			for s in [-1.0, 1.0]:
				for k in 3:
					_box(root, Vector3(0.11, 0.14, 0.09), Vector3(0, s * (0.09 + k * wide * 0.2), g - k * 0.07), trim, false, s * 0.5)
		3:  # tanduk
			_box(root, Vector3(0.18, 0.2, 0.14), Vector3(0, 0, g), trim.darkened(0.2))
			for s in [-1.0, 1.0]:
				_box(root, Vector3(0.09, wide * 0.7, 0.08), Vector3(0, s * wide * 0.4, g + 0.12), trim, false, s * 0.9)
		4:  # cincin
			for s in [-1.0, 1.0]:
				_box(root, Vector3(0.12, 0.06, 0.28), Vector3(0, s * wide * 0.4, g + 0.02), trim)
			_box(root, Vector3(0.12, wide * 0.86, 0.07), Vector3(0, 0, g - 0.1), trim)
	if v >= 3:
		_box(root, Vector3(0.19, 0.11, 0.11), Vector3(0, 0, g), PALETTE[v][2].lightened(0.3), true, PI / 4)

# start = awal bilah, len = panjang, w = lebar dasar
static func _blade(root: Node3D, v: int, start: float, length: float, w: float, color: Color, trim: Color) -> void:
	var glow := v >= 8
	var stage := v / 4
	var len := length * (0.9 + stage * 0.08)
	var width := w * (0.9 + stage * 0.14)
	var segments := 4
	for i in segments:
		var t := i / float(segments)
		# tiap varian punya siluet: lurus, meruncing, pinggang ramping, atau melebar di ujung
		var shape: float = [1.0, 1.15 - t * 0.4, 0.75 + absf(t - 0.35) * 0.9, 0.75 + t * 0.7][(v + v / 4) % 4]
		var z := start + len * (t + 0.5 / segments)
		_box(root, Vector3(0.055, width * shape, len / segments + 0.01), Vector3(0, 0, z), color, glow)
		if v >= 2:
			_box(root, Vector3(0.07, width * shape * 0.22, len / segments), Vector3(0, 0, z), trim, v >= 6)
		if v >= 6 and i < segments - 1:
			for s in [-1.0, 1.0]:  # gerigi
				_box(root, Vector3(0.05, 0.1 + stage * 0.025, 0.1), Vector3(0, s * width * shape * 0.5, z), color if v % 2 else trim, glow, PI / 4)
	var end := start + len
	match v % 4:
		0:  # runcing
			_box(root, Vector3(0.05, width * 0.7, width * 0.7), Vector3(0, 0, end), color, glow, PI / 4)
		1:  # miring
			_box(root, Vector3(0.05, width * 0.6, 0.24), Vector3(0, width * 0.14, end + 0.08), color, glow, -0.5)
		2:  # bercabang
			for s in [-1.0, 1.0]:
				_box(root, Vector3(0.05, width * 0.34, 0.3), Vector3(0, s * width * 0.34, end + 0.12), color, glow, -s * 0.2)
		3:  # berkait
			_box(root, Vector3(0.05, width * 0.8, 0.2), Vector3(0, 0, end + 0.08), color, glow)
			_box(root, Vector3(0.05, width * 0.8, 0.14), Vector3(0, -width * 0.55, end - 0.02), color, glow, 0.6)

static func _scythe(root: Node3D, v: int, blade: Color, grip: Color, trim: Color) -> void:
	var glow := v >= 8
	var stage := v / 4
	_box(root, Vector3(0.1, 0.1, 1.9), Vector3(0, 0, 0.6), grip)
	for i in 3 + stage:
		_box(root, Vector3(0.13, 0.13, 0.05), Vector3(0, 0, -0.1 + i * 0.25), trim)
	_box(root, Vector3(0.18, 0.2, 0.2), Vector3(0, 0, 1.55), trim, false, PI / 4 if v % 2 else 0.0)
	var reach := 0.8 + stage * 0.18 + (v % 4) * 0.08
	var bend: float = [0.55, 0.35, 0.8, 0.15][v % 4]
	for i in 7:
		var t := i / 6.0
		var at := Vector3(0, -t * reach, 1.55 - t * t * bend)
		_box(root, Vector3(0.05, reach / 6.0 + 0.05, 0.3 - t * 0.22 + stage * 0.03), at, blade, glow, t * bend * 1.2)
		if v >= 6 and i % 2 == 0:
			_box(root, Vector3(0.05, 0.1, 0.1), at + Vector3(0, 0, -0.17 + t * 0.08), trim, true, PI / 4)
	if v >= 12:  # bilah kedua
		for i in 4:
			var t := i / 3.0
			_box(root, Vector3(0.05, 0.16, 0.18 - t * 0.1), Vector3(0, 0.1 + t * 0.4, 1.55 - t * t * 0.3), blade, true, -t * 0.6)

static func _hammer(root: Node3D, v: int, head: Color, grip: Color, trim: Color) -> void:
	var glow := v >= 8
	var stage := v / 4
	_box(root, Vector3(0.11, 0.11, 1.5), Vector3(0, 0, 0.45), grip)
	_box(root, Vector3(0.16, 0.16, 0.14), Vector3(0, 0, -0.32), trim)
	var s := 1.0 + stage * 0.18
	var size: Vector3 = [Vector3(0.32, 0.6, 0.34), Vector3(0.36, 0.72, 0.3), Vector3(0.44, 0.52, 0.44), Vector3(0.3, 0.64, 0.46)][v % 4] * s
	_box(root, size, Vector3(0, 0, 1.3), head, glow)
	for y in [-1.0, 1.0]:
		_box(root, Vector3(size.x * 1.14, 0.09, size.z * 1.14), Vector3(0, y * size.y * 0.5, 1.3), trim)
		if v >= 5:
			_box(root, Vector3(0.14, 0.14, 0.14) * s, Vector3(0, y * (size.y * 0.5 + 0.12), 1.3), trim, v >= 10, PI / 4)
		if v >= 10:
			for z in [-0.12, 0.12]:
				_box(root, Vector3(0.07, 0.24, 0.07), Vector3(0, y * (size.y * 0.5 + 0.2), 1.3 + z), head, true)
	_box(root, Vector3(size.x * 1.06, size.y * 0.3, size.z * 0.3), Vector3(0, 0, 1.3), trim, v >= 6)
	if v % 3 == 1 or v >= 12:
		_box(root, Vector3(0.1, 0.1, 0.34 + stage * 0.08), Vector3(0, 0, 1.3 + size.z * 0.5 + 0.14), trim, v >= 10)

# hiasan varian atas: pecahan melayang dan aura
static func _extras(root: Node3D, v: int, trim: Color, scale: float) -> void:
	if v >= 12:
		for i in 3 + (v - 12):
			var side := 1.0 if i % 2 == 0 else -1.0
			_box(root, Vector3(0.05, 0.09, 0.2), Vector3(0, side * (0.3 + (i % 3) * 0.06), 0.5 + i * 0.2 * scale), trim, true, side * 0.5)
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
	_box(root, Vector3(0.1, 0.1, 1.3), Vector3(0, 0, 0.42), grip)
	for i in 1 + stage:
		_box(root, Vector3(0.13, 0.13, 0.05), Vector3(0, 0, -0.1 + i * 0.18), trim)
	_box(root, Vector3(0.2, 0.22 + stage * 0.03, 0.22), Vector3(0, 0, 1.0), trim)
	var arm := 0.42 + stage * 0.07 + (v % 3) * 0.04
	var curve: float = [0.22, 0.38, 0.08, 0.3][v % 4]
	for s in [-1.0, 1.0]:
		if v % 4 == 2 and s < 0 and v < 12:  # satu sisi palu
			_box(root, Vector3(0.2, 0.28, 0.24), Vector3(0, -0.24, 1.0), head, glow)
			continue
		for i in 4:
			var t := (i + 1) / 4.0
			_box(root, Vector3(0.11, arm / 3.6, 0.2 - t * 0.12 + stage * 0.015), Vector3(0, s * t * arm, 1.0 - t * t * curve), head, glow, s * t * curve * 2.0)
			if v >= 6 and i == 1:
				_box(root, Vector3(0.09, 0.09, 0.22), Vector3(0, s * t * arm, 1.14 - t * t * curve), trim, v >= 9, -s * 0.4)
	if v >= 3:
		_box(root, Vector3(0.24, 0.1, 0.1), Vector3(0, 0, 1.0), trim.lightened(0.3), true, PI / 4)
	if v >= 10:
		_box(root, Vector3(0.07, 0.07, 0.34), Vector3(0, 0, 1.24), head, true)
	_extras(root, v, trim, 0.6)
	return root
