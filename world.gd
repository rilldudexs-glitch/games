extends RefCounted
# Desa Bara: bengkel, rumah, jalan, papan arah, pagar, bukit. Mengembalikan daftar rintangan.

const Character := preload("res://character.gd")

static func build(root: Node3D, bound: float) -> Array:
	var solids: Array = []
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.76, 0.95)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.6, 0.65)
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	root.add_child(sun)

	_box(root, Vector3(90, 1, 90), Vector3(0, -0.5, 0), Color(0.36, 0.64, 0.3))
	# alun-alun dan jalan ke hutan, tambang, rawa
	var dirt := Color(0.68, 0.55, 0.36)
	_box(root, Vector3(9, 0.04, 9), Vector3(0, 0.02, -1), dirt)
	_box(root, Vector3(36, 0.03, 2.4), Vector3(0, 0.015, 0), dirt)
	_box(root, Vector3(2.4, 0.035, 26), Vector3(0, 0.018, -6), dirt)
	_box(root, Vector3(14, 0.03, 9), Vector3(0, 0.022, -18), Color(0.3, 0.42, 0.25))
	_box(root, Vector3(9, 0.025, 18), Vector3(11, 0.012, 0), Color(0.55, 0.52, 0.48))

	_cave_gate(root, solids)
	_cave(root, Vector3(200, 0, 0))
	_forge(root, solids)
	_house(root, solids, Vector3(-6, 0, 10), Color(0.92, 0.85, 0.68), Color(0.7, 0.22, 0.18))
	_house(root, solids, Vector3(6, 0, 10), Color(0.8, 0.86, 0.9), Color(0.2, 0.35, 0.65))
	_house(root, solids, Vector3(-9, 0, -11), Color(0.88, 0.75, 0.6), Color(0.3, 0.5, 0.25))
	_house(root, solids, Vector3(9, 0, -11), Color(0.9, 0.9, 0.82), Color(0.55, 0.3, 0.6))
	_sign(root, solids, Vector3(-4, 0, 2), "< Hutan Barat")
	_sign(root, solids, Vector3(4, 0, 2), "Tambang Timur >")
	_sign(root, solids, Vector3(2.2, 0, -11), "Rawa Utara")
	_sign(root, solids, Vector3(2.5, 0, 7), "DESA BARA")

	var fence := Color(0.55, 0.38, 0.2)
	for i in range(-22, 23, 2):
		for p in [Vector3(i, 0, bound + 0.8), Vector3(i, 0, -bound - 0.8), Vector3(bound + 0.8, 0, i), Vector3(-bound - 0.8, 0, i)]:
			_box(root, Vector3(0.25, 1.0, 0.25), p + Vector3(0, 0.5, 0), fence)
	for i in range(-22, 22, 2):
		for side in [-bound - 0.8, bound + 0.8]:
			_box(root, Vector3(2, 0.15, 0.1), Vector3(i + 1, 0.7, side), fence)
			_box(root, Vector3(0.1, 0.15, 2), Vector3(side, 0.7, i + 1), fence)

	# bukit di luar pagar, bunga dan rumput
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 26:
		var a := TAU * i / 26.0
		var h := rng.randf_range(4, 11)
		var p := Vector3(sin(a) * 34, 0, cos(a) * 34)
		_box(root, Vector3(9, h, 9), p + Vector3(0, h / 2, 0), Color(0.35, 0.5, 0.3).darkened(rng.randf() * 0.25))
		_box(root, Vector3(5, 2, 5), p + Vector3(0, h + 1, 0), Color(0.42, 0.6, 0.35))
	for i in 140:
		var p := Vector3(rng.randf_range(-21, 21), 0, rng.randf_range(-21, 21))
		if absf(p.x) < 6 or absf(p.z) < 2:
			continue
		if i % 4 == 0:
			_box(root, Vector3(0.18, 0.18, 0.18), p + Vector3(0, 0.25, 0), [Color(1, 0.85, 0.2), Color(1, 0.45, 0.6), Color.WHITE][i % 3])
		else:
			_box(root, Vector3(0.12, 0.35, 0.12), p + Vector3(0, 0.17, 0), Color(0.25, 0.55, 0.2))
	return solids

# pintu gua di ujung tambang timur
static func _cave_gate(root: Node3D, solids: Array) -> void:
	var rock := Color(0.3, 0.27, 0.3)
	for z in [-2.4, 2.4]:
		_box(root, Vector3(3, 4.5, 2), Vector3(20, 2.25, z), rock)
		solids.append([Vector3(20, 0, z), 1.8])
	_box(root, Vector3(3.2, 1.4, 6.8), Vector3(20, 5.1, 0), rock.darkened(0.15))
	_box(root, Vector3(0.2, 4.4, 2.8), Vector3(20.6, 2.2, 0), Color(0.04, 0.03, 0.05), true)
	var label := Label3D.new()
	label.text = "GUA BARA"
	label.position = Vector3(18.2, 5.2, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	label.font_size = 80
	label.outline_size = 24
	label.modulate = Color(1.0, 0.5, 0.2)
	root.add_child(label)

static func _cave(root: Node3D, o: Vector3) -> void:
	var rock := Color(0.2, 0.17, 0.22)
	_box(root, Vector3(22, 1, 46), o + Vector3(0, -0.5, -12), Color(0.24, 0.2, 0.24))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in range(-34, 12, 3):
		for x in [-11.0, 11.0]:
			_box(root, Vector3(2.4, rng.randf_range(4, 7), 3.2), o + Vector3(x, 2.5, i), rock.lightened(rng.randf() * 0.12))
		_box(root, Vector3(0.3, 0.5, 0.3), o + Vector3((1 if i % 2 else -1) * 9.6, 2.2, i), Color(1.0, 0.6, 0.15), true)
	for i in range(-9, 12, 3):
		for z in [-34.5, 10.8]:
			_box(root, Vector3(3.2, rng.randf_range(4, 6), 2), o + Vector3(i, 2.5, z), rock.lightened(rng.randf() * 0.12))
	# arena boss dan pintu keluar
	_box(root, Vector3(12, 0.04, 9), o + Vector3(0, 0.02, -27), Color(0.4, 0.14, 0.1))
	_box(root, Vector3(2.6, 0.06, 2.6), o + Vector3(0, 0.03, 7), Color(0.55, 0.8, 1.0), true)

static func _box(root: Node3D, size: Vector3, pos: Vector3, color: Color, glow := false) -> MeshInstance3D:
	return Character.box(root, size, pos, color, glow)

static func _forge(root: Node3D, solids: Array) -> void:
	var stone := Color(0.4, 0.38, 0.4)
	var wood := Color(0.42, 0.27, 0.14)
	# landasan
	_box(root, Vector3(0.5, 0.6, 0.4), Vector3(1.4, 0.3, -4), Color(0.2, 0.2, 0.23))
	_box(root, Vector3(1.0, 0.25, 0.5), Vector3(1.4, 0.72, -4), Color(0.32, 0.32, 0.36))
	solids.append([Vector3(1.4, 0, -4), 0.8])
	# tungku menyala + cerobong
	_box(root, Vector3(2.0, 1.6, 1.2), Vector3(-1.6, 0.8, -6), stone)
	_box(root, Vector3(1.0, 0.7, 0.1), Vector3(-1.6, 0.65, -5.38), Color(1.0, 0.5, 0.1), true)
	_box(root, Vector3(0.7, 2.8, 0.7), Vector3(-1.6, 3.0, -6.2), stone.darkened(0.2))
	solids.append([Vector3(-1.6, 0, -6), 1.3])
	for x in [-3.2, 3.2]:
		for z in [-6.8, -2.8]:
			_box(root, Vector3(0.3, 3.6, 0.3), Vector3(x, 1.8, z), wood)
			solids.append([Vector3(x, 0, z), 0.45])
	_box(root, Vector3(7.2, 0.25, 2.4), Vector3(0, 3.7, -6), Color(0.6, 0.2, 0.15))

static func _house(root: Node3D, solids: Array, p: Vector3, wall: Color, roof: Color) -> void:
	_box(root, Vector3(4, 2.8, 3.6), p + Vector3(0, 1.4, 0), wall)
	var prism := PrismMesh.new()
	prism.size = Vector3(4.6, 1.8, 4.2)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = roof
	prism.material = mat
	var m := MeshInstance3D.new()
	m.mesh = prism
	m.position = p + Vector3(0, 3.7, 0)
	root.add_child(m)
	# pintu dan jendela di sisi yang menghadap alun-alun
	var f := -signf(p.z) * 1.82
	_box(root, Vector3(0.9, 1.7, 0.06), p + Vector3(0, 0.85, f), Color(0.4, 0.25, 0.12))
	for x in [-1.3, 1.3]:
		_box(root, Vector3(0.7, 0.7, 0.06), p + Vector3(x, 1.6, f), Color(0.45, 0.75, 0.95))
	for x in [-1.0, 1.0]:
		solids.append([p + Vector3(x, 0, 0), 2.0])

static func _sign(root: Node3D, solids: Array, p: Vector3, text: String) -> void:
	_box(root, Vector3(0.15, 1.3, 0.15), p + Vector3(0, 0.65, 0), Color(0.4, 0.27, 0.14))
	var label := Label3D.new()
	label.text = text
	label.position = p + Vector3(0, 1.6, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	label.font_size = 72
	label.outline_size = 24
	root.add_child(label)
	solids.append([p, 0.35])
