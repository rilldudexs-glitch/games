extends RefCounted
# Peta khusus tiap mode. Semua hiasan ada di luar area main (jarak > 27) dan memakai MultiMesh
# supaya ringan. Tidak ada tabrakan: pagar/pohon hanyalah latar.

const HAS := {
	"pvp": "colosseum", "ffa": "park", "dynamite": "desert", "survive": "camp", "boss": "barn",
	"chickens": "farm", "balloon": "carnival", "bomb": "bunker", "horse": "track",
	"ice": "arctic", "box": "harbor",
}

const NAMES := {
	"colosseum": "Kolosium", "park": "Taman Kota", "desert": "Gurun TNT", "camp": "Hutan Kemah",
	"barn": "Kandang Raksasa", "farm": "Peternakan", "carnival": "Taman Hiburan", "bunker": "Medan Bom",
	"track": "Pacuan Kuda", "arctic": "Kutub", "harbor": "Pelabuhan",
}


static func build(id: String, w: Node3D) -> bool:
	match id:
		"colosseum":
			_colosseum(w)
		"park":
			_park(w)
		"desert":
			_desert(w)
		"camp":
			_camp(w)
		"barn":
			_barn(w)
		"farm":
			_farm(w)
		"carnival":
			_carnival(w)
		"bunker":
			_bunker(w)
		"track":
			_track(w)
		"arctic":
			_arctic(w)
		"harbor":
			_harbor(w)
		_:
			return false
	return true


# ---------------------------------------------------------------- alat bantu

static func _env(w: Node3D, sky: Color, amb: Color = Color(0.78, 0.8, 0.86), sun_col: Color = Color(1.0, 0.97, 0.9)) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = amb
	env.ambient_light_energy = 0.9
	var we := WorldEnvironment.new()
	we.environment = env
	w.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.light_color = sun_col
	sun.light_energy = 0.9
	w.add_child(sun)


static func _mat(c: Color, emit: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	if emit:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 0.8
	return m


static func _plane(w: Node3D, size: Vector2, col: Color, pos: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = size
	mi.mesh = pl
	mi.material_override = _mat(col)
	mi.position = pos
	w.add_child(mi)


static func _box(w: Node3D, size: Vector3, pos: Vector3, col: Color, rot_y: float = 0.0, emit: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = _mat(col, emit)
	mi.position = pos
	mi.rotation.y = rot_y
	w.add_child(mi)
	return mi


static func _disc(w: Node3D, r: float, h: float, pos: Vector3, col: Color, emit: bool = false) -> void:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 40
	mi.mesh = c
	mi.material_override = _mat(col, emit)
	mi.position = pos
	w.add_child(mi)


# Banyak benda sejenis dalam satu MultiMesh. items = [[Transform3D, Color], ...]
static func _mm(w: Node3D, mesh: Mesh, xf: Array, cl: Array) -> void:
	if xf.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		mm.set_instance_color(i, cl[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var mt := StandardMaterial3D.new()
	mt.vertex_color_use_as_albedo = true
	mi.material_override = mt
	w.add_child(mi)


static func _ringpos(rng: RandomNumberGenerator, i: int, n: int, r0: float, r1: float) -> Vector3:
	var a := TAU * float(i) / float(n) + rng.randf() * 0.15
	var r := rng.randf_range(r0, r1)
	return Vector3(cos(a) * r, 0.0, sin(a) * r)


static func _tf(pos: Vector3, scale: Vector3, rot_y: float = 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, rot_y).scaled(scale), pos)


# Model alam Quaternius (CC0) disebar lewat MultiMesh. names = nama file di assets/nature (tanpa .fbx)
static func _nat(w: Node3D, rng: RandomNumberGenerator, names: Array, n: int, r0: float, r1: float, smin: float = 1.0, smax: float = 1.0, ypos: float = 0.0) -> void:
	var per := {}
	for i in n:
		var nm: String = names[rng.randi() % names.size()]
		if not per.has(nm):
			per[nm] = []
		var p := _ringpos(rng, i, n, r0, r1)
		var s := rng.randf_range(smin, smax)
		per[nm].append(_tf(p + Vector3(0, ypos, 0), Vector3(s, s, s), rng.randf() * TAU))
	for nm in per.keys():
		_nat_mm(w, String(nm), per[nm])


static func _nat_mm(w: Node3D, nm: String, xf: Array) -> void:
	var path := "res://assets/nature/%s.fbx" % nm
	if not ResourceLoader.exists(path):
		return
	var root: Node = load(path).instantiate()
	var mesh: Mesh = null
	var base := Transform3D.IDENTITY
	var stack: Array = [[root, Transform3D.IDENTITY]]
	while not stack.is_empty() and mesh == null:
		var it: Array = stack.pop_back()
		var nd: Node = it[0]
		var t: Transform3D = it[1]
		if nd is Node3D and nd != root:
			t = t * (nd as Node3D).transform
		if nd is MeshInstance3D:
			mesh = (nd as MeshInstance3D).mesh
			base = t
		for c in nd.get_children():
			stack.append([c, t])
	root.free()
	if mesh == null:
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, (xf[i] as Transform3D) * base)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	w.add_child(mi)


# Pohon bulat atau cemara
static func _trees(w: Node3D, rng: RandomNumberGenerator, n: int, r0: float, r1: float, pine: bool, crown_col: Color, snow: bool = false) -> void:
	var tm := CylinderMesh.new()
	tm.top_radius = 0.25
	tm.bottom_radius = 0.35
	tm.height = 3.0
	var txf: Array = []
	var tcl: Array = []
	var cxf: Array = []
	var ccl: Array = []
	var cm: Mesh
	if pine:
		var cn := CylinderMesh.new()
		cn.top_radius = 0.0
		cn.bottom_radius = 2.0
		cn.height = 6.0
		cm = cn
	else:
		var sp := SphereMesh.new()
		sp.radius = 2.2
		sp.height = 4.4
		cm = sp
	for i in n:
		var p := _ringpos(rng, i, n, r0, r1)
		var s := rng.randf_range(0.8, 1.6)
		txf.append(_tf(p + Vector3(0, 1.5 * s, 0), Vector3(s, s, s)))
		tcl.append(Color(0.4, 0.27, 0.15))
		var cy := 5.2 * s if pine else 4.2 * s
		cxf.append(_tf(p + Vector3(0, cy, 0), Vector3(s, s, s)))
		var c := crown_col
		if snow:
			c = crown_col.lerp(Color(1, 1, 1), rng.randf_range(0.3, 0.6))
		ccl.append(c.lightened(rng.randf_range(-0.08, 0.1)))
	_mm(w, tm, txf, tcl)
	_mm(w, cm, cxf, ccl)


# Pagar melingkar rendah
static func _fence(w: Node3D, r: float, n: int, col: Color, h: float = 1.4) -> void:
	var m := BoxMesh.new()
	m.size = Vector3(1, 1, 1)
	var xf: Array = []
	var cl: Array = []
	for i in n:
		var a := TAU * float(i) / float(n)
		var p := Vector3(cos(a) * r, h * 0.5, sin(a) * r)
		xf.append(_tf(p, Vector3(TAU * r / float(n) * 0.9, h, 0.25), -a + PI * 0.5))
		cl.append(col)
	_mm(w, m, xf, cl)


# ---------------------------------------------------------------- peta-peta

static func _colosseum(w: Node3D) -> void:
	_env(w, Color(0.6, 0.8, 0.97))
	_plane(w, Vector2(200, 200), Color(0.84, 0.72, 0.5))
	_disc(w, 15.0, 0.05, Vector3(0, 0.03, 0), Color(0.78, 0.64, 0.42))
	_disc(w, 4.0, 0.06, Vector3(0, 0.05, 0), Color(0.7, 0.2, 0.2))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var wall := BoxMesh.new()
	wall.size = Vector3(1, 1, 1)
	var xf: Array = []
	var cl: Array = []
	var n := 36
	for i in n:
		var a := TAU * float(i) / float(n)
		var p := Vector3(cos(a) * 33.0, 3.0, sin(a) * 33.0)
		xf.append(_tf(p, Vector3(5.6, 6.0 + float(i % 3), 2.5), -a + PI * 0.5))
		cl.append(Color(0.82, 0.78, 0.7).darkened(0.06 * float(i % 2)))
		# tribun bertingkat di belakang
		var p2 := Vector3(cos(a) * 37.0, 5.0, sin(a) * 37.0)
		xf.append(_tf(p2, Vector3(5.6, 10.0, 3.0), -a + PI * 0.5))
		cl.append(Color(0.7, 0.66, 0.6))
	_mm(w, wall, xf, cl)
	# spanduk warna-warni
	var bm := BoxMesh.new()
	bm.size = Vector3(1, 1, 1)
	var bx: Array = []
	var bc: Array = []
	var cols := [Color(0.9, 0.2, 0.2), Color(0.2, 0.4, 0.9), Color(0.95, 0.8, 0.2), Color(0.2, 0.7, 0.3)]
	for i in 24:
		var a2 := TAU * float(i) / 24.0 + 0.07
		bx.append(_tf(Vector3(cos(a2) * 31.5, 5.0, sin(a2) * 31.5), Vector3(1.4, 3.4, 0.1), -a2 + PI * 0.5))
		bc.append(cols[i % 4])
	_mm(w, bm, bx, bc)
	# penonton: titik warna di tribun
	var hm := SphereMesh.new()
	hm.radius = 0.35
	hm.height = 0.7
	var hx: Array = []
	var hc: Array = []
	for i in 90:
		var a3 := rng.randf() * TAU
		hx.append(_tf(Vector3(cos(a3) * 34.8, 6.6 + rng.randf() * 1.6, sin(a3) * 34.8), Vector3.ONE))
		hc.append(Color.from_hsv(rng.randf(), 0.6, 0.95))
	_mm(w, hm, hx, hc)


static func _park(w: Node3D) -> void:
	_env(w, Color(0.55, 0.8, 0.97))
	_plane(w, Vector2(200, 200), Color(0.35, 0.65, 0.3))
	# jalan setapak silang + kolam air mancur
	_box(w, Vector3(5.0, 0.03, 70.0), Vector3(0, 0.02, 0), Color(0.82, 0.8, 0.74))
	_box(w, Vector3(70.0, 0.03, 5.0), Vector3(0, 0.025, 0), Color(0.82, 0.8, 0.74))
	_disc(w, 4.5, 0.06, Vector3(0, 0.04, 0), Color(0.3, 0.6, 0.9), true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	_nat(w, rng, ["CommonTree_1", "CommonTree_2", "CommonTree_3", "CommonTree_4", "CommonTree_5", "BirchTree_1", "BirchTree_2", "BirchTree_3"], 46, 29.0, 52.0, 2.0, 3.0)
	_nat(w, rng, ["Bush_1", "Bush_2", "BushBerries_1", "BushBerries_2", "Flowers", "Grass", "Rock_1", "Rock_2"], 60, 26.5, 34.0, 1.5, 2.5)
	# bunga warna-warni di tepi
	var fm := SphereMesh.new()
	fm.radius = 0.35
	fm.height = 0.7
	var fx: Array = []
	var fc: Array = []
	for i in 70:
		fx.append(_tf(_ringpos(rng, i, 70, 26.5, 28.0) + Vector3(0, 0.3, 0), Vector3.ONE))
		fc.append(Color.from_hsv(rng.randf(), 0.7, 1.0))
	_mm(w, fm, fx, fc)
	# bangku
	for i in 8:
		var a := TAU * float(i) / 8.0 + 0.2
		_box(w, Vector3(2.4, 0.5, 0.7), Vector3(cos(a) * 29.0, 0.45, sin(a) * 29.0), Color(0.55, 0.35, 0.2), -a + PI * 0.5)


static func _desert(w: Node3D) -> void:
	_env(w, Color(0.98, 0.82, 0.62), Color(0.95, 0.85, 0.75), Color(1.0, 0.92, 0.75))
	_plane(w, Vector2(220, 220), Color(0.9, 0.76, 0.48))
	_disc(w, 12.0, 0.04, Vector3(0, 0.02, 0), Color(0.86, 0.7, 0.42))
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	# mesa (bukit batu) di kejauhan
	var mesa := CylinderMesh.new()
	mesa.top_radius = 7.0
	mesa.bottom_radius = 10.0
	mesa.height = 1.0
	var mx: Array = []
	var mc: Array = []
	for i in 12:
		var p := _ringpos(rng, i, 12, 42.0, 62.0)
		var h := rng.randf_range(10.0, 22.0)
		mx.append(_tf(p + Vector3(0, h * 0.5, 0), Vector3(rng.randf_range(0.7, 1.3), h, rng.randf_range(0.7, 1.3))))
		mc.append(Color(0.78, 0.45, 0.28).lightened(rng.randf_range(-0.05, 0.1)))
	_mm(w, mesa, mx, mc)
	# kaktus
	var cac := CylinderMesh.new()
	cac.top_radius = 0.45
	cac.bottom_radius = 0.55
	cac.height = 1.0
	var cx: Array = []
	var cc: Array = []
	for i in 30:
		var p2 := _ringpos(rng, i, 30, 29.0, 44.0)
		var h2 := rng.randf_range(2.5, 5.0)
		cx.append(_tf(p2 + Vector3(0, h2 * 0.5, 0), Vector3(1, h2, 1)))
		cc.append(Color(0.25, 0.55, 0.28))
		cx.append(_tf(p2 + Vector3(0.9, h2 * 0.6, 0), Vector3(0.6, h2 * 0.35, 0.6)))
		cc.append(Color(0.25, 0.55, 0.28))
	_mm(w, cac, cx, cc)
	_nat(w, rng, ["Cactus_1", "Cactus_2", "Cactus_3", "Cactus_4", "Cactus_5", "CactusFlowers_1", "CactusFlowers_2", "PalmTree_1", "PalmTree_2"], 36, 29.0, 46.0, 2.0, 3.2)
	_nat(w, rng, ["Rock_1", "Rock_2", "Rock_3", "Rock_4", "Rock_5", "Rock_6"], 30, 26.5, 40.0, 2.0, 3.5)
	# tong & peti TNT
	var bar := CylinderMesh.new()
	bar.top_radius = 0.6
	bar.bottom_radius = 0.6
	bar.height = 1.2
	var bx: Array = []
	var bc: Array = []
	for i in 16:
		var p3 := _ringpos(rng, i, 16, 27.5, 31.0)
		bx.append(_tf(p3 + Vector3(0, 0.6, 0), Vector3.ONE))
		bc.append(Color(0.85, 0.15, 0.12))
	_mm(w, bar, bx, bc)
	for i in 8:
		var p4 := _ringpos(rng, i, 8, 27.5, 31.0)
		_box(w, Vector3(1.6, 1.4, 1.6), p4 + Vector3(0, 0.7, 0), Color(0.75, 0.2, 0.15), rng.randf() * TAU)


static func _camp(w: Node3D) -> void:
	_env(w, Color(0.98, 0.78, 0.6), Color(0.85, 0.8, 0.8), Color(1.0, 0.85, 0.65))
	_plane(w, Vector2(200, 200), Color(0.4, 0.5, 0.28))
	_disc(w, 14.0, 0.04, Vector3(0, 0.02, 0), Color(0.5, 0.42, 0.28))
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	_nat(w, rng, ["PineTree_1", "PineTree_2", "PineTree_3", "PineTree_4", "PineTree_5", "PineTree_Autumn_1", "PineTree_Autumn_2"], 70, 29.0, 55.0, 2.0, 3.0)
	_nat(w, rng, ["Rock_3", "Rock_4", "Rock_Moss_1", "Rock_Moss_2", "WoodLog", "TreeStump", "Bush_1"], 30, 26.5, 36.0, 1.5, 2.5)
	# tenda
	var tent := CylinderMesh.new()
	tent.top_radius = 0.0
	tent.bottom_radius = 2.4
	tent.height = 3.2
	tent.radial_segments = 4
	var tx: Array = []
	var tc: Array = []
	var cols := [Color(0.9, 0.35, 0.25), Color(0.25, 0.5, 0.9), Color(0.95, 0.75, 0.2), Color(0.3, 0.7, 0.4)]
	for i in 7:
		var a := TAU * float(i) / 7.0 + 0.3
		tx.append(_tf(Vector3(cos(a) * 29.5, 1.6, sin(a) * 29.5), Vector3.ONE, a))
		tc.append(cols[i % 4])
	_mm(w, tent, tx, tc)
	# api unggun di tengah (rendah, hanya hiasan)
	_disc(w, 1.0, 0.25, Vector3(0, 0.12, 0), Color(0.35, 0.3, 0.3))
	_disc(w, 0.55, 0.5, Vector3(0, 0.3, 0), Color(1.0, 0.55, 0.1), true)


static func _barn(w: Node3D) -> void:
	_env(w, Color(0.6, 0.82, 0.97))
	_plane(w, Vector2(200, 200), Color(0.45, 0.7, 0.3))
	_disc(w, 22.0, 0.04, Vector3(0, 0.02, 0), Color(0.62, 0.5, 0.32))
	var rng := RandomNumberGenerator.new()
	rng.seed = 51
	# lumbung besar
	_box(w, Vector3(22, 12, 14), Vector3(0, 6.0, -42), Color(0.78, 0.2, 0.18))
	var roof := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(24, 6, 16)
	roof.mesh = pm
	roof.material_override = _mat(Color(0.35, 0.25, 0.2))
	roof.position = Vector3(0, 15.0, -42)
	w.add_child(roof)
	_box(w, Vector3(7, 8, 0.3), Vector3(0, 4.0, -34.9), Color(0.95, 0.92, 0.85))
	# silo
	_disc(w, 4.0, 18.0, Vector3(-18, 9.0, -44), Color(0.75, 0.75, 0.78))
	_fence(w, 28.0, 40, Color(0.9, 0.85, 0.75))
	# jerami
	var hay := CylinderMesh.new()
	hay.top_radius = 1.3
	hay.bottom_radius = 1.3
	hay.height = 1.4
	var hx: Array = []
	var hc: Array = []
	for i in 14:
		var p := _ringpos(rng, i, 14, 29.0, 36.0)
		hx.append(_tf(p + Vector3(0, 0.7, 0), Vector3.ONE, rng.randf() * TAU))
		hc.append(Color(0.9, 0.78, 0.3))
	_mm(w, hay, hx, hc)
	_nat(w, rng, ["CommonTree_1", "CommonTree_2", "CommonTree_3", "CommonTree_4", "BirchTree_1", "BirchTree_2"], 22, 40.0, 58.0, 2.0, 3.0)
	_nat(w, rng, ["Corn_1", "Corn_2", "Wheat", "Bush_1", "Grass", "Flowers"], 70, 29.0, 38.0, 1.5, 2.2)


static func _farm(w: Node3D) -> void:
	_env(w, Color(0.6, 0.82, 0.98))
	_plane(w, Vector2(200, 200), Color(0.5, 0.75, 0.32))
	# petak sawah bergaris di dalam arena (datar)
	for i in range(-4, 5):
		_box(w, Vector3(1.6, 0.03, 44.0), Vector3(float(i) * 5.0, 0.02, 0), Color(0.42, 0.66, 0.26))
	var rng := RandomNumberGenerator.new()
	rng.seed = 61
	_fence(w, 28.5, 48, Color(0.75, 0.55, 0.35), 1.2)
	_trees(w, rng, 26, 33.0, 55.0, false, Color(0.3, 0.62, 0.25))
	# kincir angin
	_box(w, Vector3(4.0, 14.0, 4.0), Vector3(30, 7.0, -36), Color(0.92, 0.9, 0.85))
	var blades := Node3D.new()
	blades.position = Vector3(30, 13.5, -33.5)
	w.add_child(blades)
	for k in 4:
		var bl := _box(blades, Vector3(1.0, 9.0, 0.2), Vector3.ZERO, Color(0.8, 0.5, 0.3))
		bl.rotation.z = float(k) * PI * 0.5
	# jerami
	var hay := CylinderMesh.new()
	hay.top_radius = 1.2
	hay.bottom_radius = 1.2
	hay.height = 1.3
	var hx: Array = []
	var hc: Array = []
	for i in 10:
		hx.append(_tf(_ringpos(rng, i, 10, 30.0, 34.0) + Vector3(0, 0.65, 0), Vector3.ONE, rng.randf() * TAU))
		hc.append(Color(0.92, 0.8, 0.3))
	_mm(w, hay, hx, hc)


static func _carnival(w: Node3D) -> void:
	_env(w, Color(0.72, 0.85, 1.0))
	_plane(w, Vector2(200, 200), Color(0.82, 0.78, 0.88))
	# lantai berpetak warna
	for i in range(-3, 4):
		for j in range(-3, 4):
			if (i + j) % 2 == 0:
				_box(w, Vector3(7.0, 0.02, 7.0), Vector3(float(i) * 7.0, 0.015, float(j) * 7.0), Color(0.92, 0.85, 0.95))
	var rng := RandomNumberGenerator.new()
	rng.seed = 71
	# tenda belang
	var tent := CylinderMesh.new()
	tent.top_radius = 0.0
	tent.bottom_radius = 3.4
	tent.height = 4.5
	tent.radial_segments = 8
	var tx: Array = []
	var tc: Array = []
	var cols := [Color(0.95, 0.3, 0.35), Color(0.98, 0.85, 0.25), Color(0.3, 0.6, 0.95), Color(0.5, 0.85, 0.45), Color(0.8, 0.45, 0.9)]
	for i in 14:
		var a := TAU * float(i) / 14.0
		tx.append(_tf(Vector3(cos(a) * 31.0, 2.25, sin(a) * 31.0), Vector3.ONE, a))
		tc.append(cols[i % 5])
	_mm(w, tent, tx, tc)
	# bianglala
	var wheel := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 8.6
	tm.outer_radius = 9.0
	wheel.mesh = tm
	wheel.material_override = _mat(Color(0.95, 0.95, 1.0))
	wheel.position = Vector3(0, 12.0, -44)
	wheel.rotation.x = PI * 0.5
	w.add_child(wheel)
	_box(w, Vector3(0.6, 12.0, 0.6), Vector3(-4, 6.0, -44), Color(0.85, 0.3, 0.3), 0.0).rotation.z = -0.25
	_box(w, Vector3(0.6, 12.0, 0.6), Vector3(4, 6.0, -44), Color(0.85, 0.3, 0.3), 0.0).rotation.z = 0.25
	var cab := SphereMesh.new()
	cab.radius = 0.8
	cab.height = 1.6
	var kx: Array = []
	var kc: Array = []
	for i in 10:
		var a2 := TAU * float(i) / 10.0
		kx.append(_tf(Vector3(cos(a2) * 8.8, 12.0 + sin(a2) * 8.8, -44.0), Vector3.ONE))
		kc.append(cols[i % 5])
	_mm(w, cab, kx, kc)
	# tiang balon hias
	var bal := SphereMesh.new()
	bal.radius = 0.9
	bal.height = 1.8
	var bx: Array = []
	var bc: Array = []
	for i in 22:
		var p := _ringpos(rng, i, 22, 27.5, 29.0)
		bx.append(_tf(p + Vector3(0, 6.0 + rng.randf() * 2.0, 0), Vector3.ONE))
		bc.append(Color.from_hsv(rng.randf(), 0.75, 1.0))
	_mm(w, bal, bx, bc)


static func _bunker(w: Node3D) -> void:
	_env(w, Color(0.72, 0.78, 0.84), Color(0.8, 0.8, 0.82))
	_plane(w, Vector2(200, 200), Color(0.55, 0.5, 0.42))
	var rng := RandomNumberGenerator.new()
	rng.seed = 81
	# kawah (datar) di dalam arena
	for i in 7:
		var p := Vector3(rng.randf_range(-18, 18), 0.02, rng.randf_range(-18, 18))
		_disc(w, rng.randf_range(1.5, 3.2), 0.03, p, Color(0.33, 0.29, 0.25))
	# karung pasir
	var sb := BoxMesh.new()
	sb.size = Vector3(1, 1, 1)
	var sx: Array = []
	var sc: Array = []
	var n := 42
	for i in n:
		var a := TAU * float(i) / float(n)
		sx.append(_tf(Vector3(cos(a) * 28.0, 0.7, sin(a) * 28.0), Vector3(TAU * 28.0 / float(n) * 0.95, 1.4, 1.2), -a + PI * 0.5))
		sc.append(Color(0.7, 0.62, 0.42).darkened(0.05 * float(i % 3)))
	_mm(w, sb, sx, sc)
	# menara jaga + peti
	for i in 4:
		var a2 := TAU * float(i) / 4.0 + 0.78
		var p2 := Vector3(cos(a2) * 36.0, 0.0, sin(a2) * 36.0)
		_box(w, Vector3(5.0, 1.0, 5.0), p2 + Vector3(0, 7.0, 0), Color(0.4, 0.42, 0.38))
		_box(w, Vector3(0.6, 7.0, 0.6), p2 + Vector3(-2, 3.5, -2), Color(0.35, 0.33, 0.3))
		_box(w, Vector3(0.6, 7.0, 0.6), p2 + Vector3(2, 3.5, 2), Color(0.35, 0.33, 0.3))
		_box(w, Vector3(0.6, 7.0, 0.6), p2 + Vector3(-2, 3.5, 2), Color(0.35, 0.33, 0.3))
		_box(w, Vector3(0.6, 7.0, 0.6), p2 + Vector3(2, 3.5, -2), Color(0.35, 0.33, 0.3))
	for i in 12:
		_box(w, Vector3(1.8, 1.6, 1.8), _ringpos(rng, i, 12, 31.0, 40.0) + Vector3(0, 0.8, 0), Color(0.45, 0.5, 0.35), rng.randf() * TAU)
	# garis peringatan
	_disc(w, 25.0, 0.03, Vector3(0, 0.025, 0), Color(0.62, 0.56, 0.46))


static func _track(w: Node3D) -> void:
	_env(w, Color(0.6, 0.82, 0.98))
	_plane(w, Vector2(220, 220), Color(0.38, 0.68, 0.3))
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	# pagar pembatas lintasan
	_box(w, Vector3(0.3, 1.3, 58.0), Vector3(-8.5, 0.65, 0), Color(1, 1, 1))
	_box(w, Vector3(0.3, 1.3, 58.0), Vector3(8.5, 0.65, 0), Color(1, 1, 1))
	# tribun di kedua sisi
	for side in [-1.0, 1.0]:
		for t in 4:
			_box(w, Vector3(5.0, 1.4 + float(t) * 1.4, 60.0), Vector3(side * (13.0 + float(t) * 4.5), (1.4 + float(t) * 1.4) * 0.5, 0), Color(0.7, 0.68, 0.72).darkened(0.06 * float(t)))
	# penonton
	var hm := SphereMesh.new()
	hm.radius = 0.4
	hm.height = 0.8
	var hx: Array = []
	var hc: Array = []
	for i in 160:
		var sd := -1.0 if i % 2 == 0 else 1.0
		var t2 := rng.randi_range(0, 3)
		hx.append(_tf(Vector3(sd * (13.0 + float(t2) * 4.5 + rng.randf_range(-1.5, 1.5)), 1.4 + float(t2) * 1.4 + 0.5, rng.randf_range(-28.0, 28.0)), Vector3.ONE))
		hc.append(Color.from_hsv(rng.randf(), 0.6, 0.95))
	_mm(w, hm, hx, hc)
	# bendera
	var fm := BoxMesh.new()
	fm.size = Vector3(1, 1, 1)
	var fx: Array = []
	var fc: Array = []
	for i in 12:
		var z := -26.0 + float(i) * 4.8
		fx.append(_tf(Vector3(-9.0, 2.2, z), Vector3(0.1, 4.4, 0.1)))
		fc.append(Color(0.9, 0.9, 0.9))
		fx.append(_tf(Vector3(-8.7, 3.9, z), Vector3(0.6, 0.6, 0.05)))
		fc.append(Color.from_hsv(float(i) / 12.0, 0.8, 1.0))
	_mm(w, fm, fx, fc)
	_trees(w, rng, 24, 50.0, 70.0, false, Color(0.28, 0.6, 0.25))


static func _arctic(w: Node3D) -> void:
	_env(w, Color(0.78, 0.9, 1.0), Color(0.85, 0.9, 1.0))
	_plane(w, Vector2(220, 220), Color(0.93, 0.96, 1.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 101
	# gunung salju
	var mt := CylinderMesh.new()
	mt.top_radius = 0.0
	mt.bottom_radius = 1.0
	mt.height = 1.0
	var mx: Array = []
	var mc: Array = []
	for i in 12:
		var p := _ringpos(rng, i, 12, 50.0, 72.0)
		var h := rng.randf_range(16.0, 32.0)
		mx.append(_tf(p + Vector3(0, h * 0.5, 0), Vector3(h * 0.9, h, h * 0.9)))
		mc.append(Color(0.9, 0.95, 1.0).darkened(rng.randf_range(0.0, 0.08)))
	_mm(w, mt, mx, mc)
	_nat(w, rng, ["PineTree_Snow_1", "PineTree_Snow_2", "PineTree_Snow_3", "PineTree_Snow_4", "PineTree_Snow_5", "CommonTree_Dead_Snow_1", "CommonTree_Dead_Snow_2"], 40, 30.0, 52.0, 2.0, 3.0)
	_nat(w, rng, ["Rock_Snow_1", "Rock_Snow_2", "Rock_Snow_3", "Rock_Snow_4", "Bush_Snow_1", "TreeStump_Snow"], 24, 26.5, 36.0, 1.5, 2.5)
	# balok es
	var ice := BoxMesh.new()
	ice.size = Vector3(1, 1, 1)
	var ix: Array = []
	var ic: Array = []
	for i in 22:
		var s := rng.randf_range(1.5, 3.5)
		ix.append(_tf(_ringpos(rng, i, 22, 28.0, 36.0) + Vector3(0, s * 0.5, 0), Vector3(s, s, s), rng.randf() * TAU))
		ic.append(Color(0.6, 0.85, 0.98))
	_mm(w, ice, ix, ic)
	# iglu
	var dome := SphereMesh.new()
	dome.radius = 2.6
	dome.height = 5.2
	var dx: Array = []
	var dc: Array = []
	for i in 4:
		var a := TAU * float(i) / 4.0 + 0.5
		dx.append(_tf(Vector3(cos(a) * 32.0, 0.0, sin(a) * 32.0), Vector3.ONE))
		dc.append(Color(0.97, 0.98, 1.0))
	_mm(w, dome, dx, dc)
	# manusia salju
	for i in 3:
		var a2 := TAU * float(i) / 3.0 + 1.0
		var b := Vector3(cos(a2) * 29.0, 0.0, sin(a2) * 29.0)
		for k in 3:
			var r := 1.1 - float(k) * 0.3
			var sp := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = r
			sm.height = r * 2.0
			sp.mesh = sm
			sp.material_override = _mat(Color(1, 1, 1))
			sp.position = b + Vector3(0, 0.9 + float(k) * 1.2, 0)
			w.add_child(sp)


static func _harbor(w: Node3D) -> void:
	_env(w, Color(0.62, 0.82, 0.98))
	# laut di sekeliling
	_plane(w, Vector2(300, 300), Color(0.12, 0.45, 0.8), Vector3(0, -0.4, 0))
	_plane(w, Vector2(76, 76), Color(0.62, 0.62, 0.64))
	# garis jalur di lantai
	_box(w, Vector3(0.4, 0.02, 60.0), Vector3(0, 0.02, 0), Color(0.95, 0.85, 0.2))
	_box(w, Vector3(60.0, 0.02, 0.4), Vector3(0, 0.022, 0), Color(0.95, 0.85, 0.2))
	var rng := RandomNumberGenerator.new()
	rng.seed = 111
	# kontainer bertumpuk
	var ct := BoxMesh.new()
	ct.size = Vector3(1, 1, 1)
	var cx: Array = []
	var cc: Array = []
	var cols := [Color(0.85, 0.25, 0.2), Color(0.2, 0.45, 0.85), Color(0.95, 0.7, 0.15), Color(0.25, 0.65, 0.4), Color(0.6, 0.6, 0.65)]
	for i in 26:
		var p := _ringpos(rng, i, 26, 28.5, 34.0)
		var rot := rng.randf() * TAU
		var layers := rng.randi_range(1, 3)
		for l in layers:
			cx.append(_tf(p + Vector3(0, 1.3 + float(l) * 2.6, 0), Vector3(6.0, 2.5, 2.5), rot))
			cc.append(cols[rng.randi_range(0, 4)])
	_mm(w, ct, cx, cc)
	# derek pelabuhan
	_box(w, Vector3(1.2, 22.0, 1.2), Vector3(-36, 11.0, -36), Color(0.95, 0.6, 0.15))
	_box(w, Vector3(30.0, 1.2, 1.2), Vector3(-24, 22.0, -36), Color(0.95, 0.6, 0.15))
	_box(w, Vector3(0.2, 12.0, 0.2), Vector3(-14, 16.0, -36), Color(0.2, 0.2, 0.2))
	# kapal di kejauhan
	_box(w, Vector3(34.0, 5.0, 10.0), Vector3(55, 1.5, -20), Color(0.8, 0.2, 0.2))
	_box(w, Vector3(12.0, 8.0, 8.0), Vector3(60, 7.5, -20), Color(0.95, 0.95, 0.95))
