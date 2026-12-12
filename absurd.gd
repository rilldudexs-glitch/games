extends RefCounted
# Hal-hal absurd: topi konyol, kepala ayam, kardus. Semua dari bentuk dasar, tanpa aset luar.

# Multiplayer (host): dipanggil tiap efek/suara agar bisa dikirim ke HP tamu
static var fx_tx := Callable()
static var grav := 1.0
static var ice := false
static var spd := 1.0
static var map := ""
static var jump := 1.0
static var stat_bowl := 0
static var stat_hats := 0
const HATS := ["cone", "bucket", "tophat", "duck"]


static func _mat(c: Color, rough: float = 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


static func _add(parent: Node3D, mesh: Mesh, pos: Vector3, c: Color, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(c)
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


static func _cyl(top: float, bottom: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = 16
	return m


static func _sph(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 16
	m.rings = 8
	return m


static func _boxm(s: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = s
	return m


# Bentuk topi/penutup kepala; titik (0,0,0) = pangkal kepala
static func make_prop(kind: String) -> Node3D:
	var n := Node3D.new()
	match kind:
		"cone":
			_add(n, _cyl(0.01, 0.17, 0.42), Vector3(0, 0.32, 0), Color(1.0, 0.42, 0.05))
			_add(n, _cyl(0.07, 0.11, 0.08), Vector3(0, 0.34, 0), Color(0.95, 0.95, 0.95))
			_add(n, _cyl(0.2, 0.2, 0.03), Vector3(0, 0.12, 0), Color(1.0, 0.42, 0.05))
		"bucket":
			_add(n, _cyl(0.17, 0.12, 0.26), Vector3(0, 0.2, 0), Color(0.5, 0.52, 0.56))
			_add(n, _cyl(0.18, 0.18, 0.025), Vector3(0, 0.33, 0), Color(0.38, 0.4, 0.44))
		"tophat":
			_add(n, _cyl(0.12, 0.12, 0.55), Vector3(0, 0.4, 0), Color(0.07, 0.07, 0.08))
			_add(n, _cyl(0.21, 0.21, 0.025), Vector3(0, 0.13, 0), Color(0.07, 0.07, 0.08))
			_add(n, _cyl(0.125, 0.125, 0.08), Vector3(0, 0.2, 0), Color(0.6, 0.1, 0.12))
		"duck":
			_add(n, _sph(0.17), Vector3(0, 0.26, 0), Color(1.0, 0.85, 0.1))
			_add(n, _sph(0.1), Vector3(0, 0.46, 0.06), Color(1.0, 0.85, 0.1))
			_add(n, _boxm(Vector3(0.09, 0.03, 0.09)), Vector3(0, 0.45, 0.17), Color(1.0, 0.5, 0.05))
			_add(n, _sph(0.02), Vector3(0.05, 0.49, 0.13), Color(0.05, 0.05, 0.05))
			_add(n, _sph(0.02), Vector3(-0.05, 0.49, 0.13), Color(0.05, 0.05, 0.05))
		"chicken":
			_add(n, _sph(0.26), Vector3(0, 0.12, 0.02), Color(0.97, 0.97, 0.94))
			_add(n, _cyl(0.0, 0.07, 0.2), Vector3(0, 0.1, 0.3), Color(1.0, 0.7, 0.1), Vector3(90, 0, 0))
			_add(n, _sph(0.06), Vector3(0, 0.4, 0.02), Color(0.85, 0.08, 0.1))
			_add(n, _sph(0.05), Vector3(0, 0.38, 0.1), Color(0.85, 0.08, 0.1))
			_add(n, _sph(0.045), Vector3(0.12, 0.2, 0.2), Color(0.03, 0.03, 0.03))
			_add(n, _sph(0.045), Vector3(-0.12, 0.2, 0.2), Color(0.03, 0.03, 0.03))
			_add(n, _sph(0.05), Vector3(0, -0.02, 0.26), Color(0.85, 0.08, 0.1))
		"box":
			_add(n, _boxm(Vector3(0.46, 0.46, 0.46)), Vector3(0, 0.1, 0), Color(0.66, 0.5, 0.3))
			_add(n, _boxm(Vector3(0.1, 0.47, 0.47)), Vector3(0, 0.1, 0), Color(0.8, 0.72, 0.5))
			_add(n, _boxm(Vector3(0.2, 0.05, 0.02)), Vector3(0, 0.1, 0.235), Color(0.1, 0.1, 0.1))
	return n


# Pasang ke tulang kepala; kembalikan nodenya (atau null)
static func add_head(model: Node3D, kind: String, lift: float = 0.0, big: float = 1.0) -> Node3D:
	var found := model.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		return null
	var sk := found[0] as Skeleton3D
	var bone := ""
	for b in ["head", "Head"]:
		if sk.find_bone(b) >= 0:
			bone = b
			break
	if bone == "":
		return null
	var att := BoneAttachment3D.new()
	att.bone_name = bone
	sk.add_child(att)
	var prop := make_prop(kind)
	prop.position.y = lift
	prop.scale = Vector3(big, big, big)
	att.add_child(prop)
	return att


# Topi terlempar ke atas lalu jatuh (saat musuh mati)
# Ragdoll palsu: model berputar di udara lalu terkapar, bangun lagi kecuali stay
static func ragdoll(model: Node3D, spin: float, flips: int, hold: float, stay: bool = false) -> void:
	if model == null or not is_instance_valid(model):
		return
	if model.has_meta("rag"):
		var old = model.get_meta("rag")
		if old is Tween and old.is_valid():
			old.kill()
	var dir := 1.0 if randf() < 0.5 else -1.0
	var lie := -PI * 0.5 * dir
	var tw := model.create_tween()
	model.set_meta("rag", tw)
	tw.set_parallel(true)
	tw.tween_property(model, "rotation:x", lie - TAU * dir * float(flips), spin).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(model, "rotation:z", randf_range(-0.5, 0.5), spin)
	tw.tween_property(model, "position:y", 0.25, spin)
	if stay:
		return
	tw.set_parallel(false)
	tw.tween_interval(hold)
	tw.tween_callback(func() -> void:
		model.rotation.x = lie
	)
	tw.set_parallel(true)
	tw.tween_property(model, "rotation:x", 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(model, "rotation:z", 0.0, 0.3)
	tw.tween_property(model, "position:y", 0.0, 0.3)


static func vibe(ms: int) -> void:
	if bool(Engine.get_meta("vib_on", true)):
		Input.vibrate_handheld(ms)


static func pop_hat(att: Node3D, world: Node) -> void:
	stat_hats += 1
	if att == null or not is_instance_valid(att) or att.get_child_count() == 0:
		return
	var prop := att.get_child(0)
	if prop == null:
		return
	var gt := (prop as Node3D).global_transform
	att.remove_child(prop)
	world.add_child(prop)
	(prop as Node3D).global_transform = gt
	var p0 := (prop as Node3D).global_position
	var tw := (prop as Node3D).create_tween()
	var spin := Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))
	tw.tween_property(prop, "global_position", p0 + Vector3(randf_range(-1.5, 1.5), 3.0, randf_range(-1.5, 1.5)), 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(prop, "rotation", spin, 1.1)
	tw.tween_property(prop, "global_position:y", 0.1, 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_interval(2.0)
	tw.tween_callback(prop.queue_free)


# Kuda dari kotak: badan, leher, kepala, 4 kaki (hadap +Z)
static func make_horse() -> Node3D:
	var n := Node3D.new()
	var c: Color = [Color(0.45, 0.28, 0.14), Color(0.92, 0.9, 0.85), Color(0.12, 0.1, 0.1), Color(0.7, 0.5, 0.25)].pick_random()
	_add(n, _boxm(Vector3(0.7, 0.65, 1.6)), Vector3(0, 0.95, 0), c)
	_add(n, _boxm(Vector3(0.3, 0.7, 0.35)), Vector3(0, 1.35, 0.85), c, Vector3(25, 0, 0))
	_add(n, _boxm(Vector3(0.28, 0.3, 0.55)), Vector3(0, 1.62, 1.15), c, Vector3(15, 0, 0))
	_add(n, _boxm(Vector3(0.12, 0.12, 0.7)), Vector3(0, 1.0, -0.95), Color(0.1, 0.08, 0.08), Vector3(-35, 0, 0))
	var legs: Array = []
	for lx in [-0.22, 0.22]:
		for lz in [-0.6, 0.6]:
			var pv := Node3D.new()
			pv.position = Vector3(lx, 0.65, lz)
			n.add_child(pv)
			_add(pv, _boxm(Vector3(0.17, 0.7, 0.17)), Vector3(0, -0.35, 0), c.darkened(0.2))
			legs.append(pv)
	n.set_meta("legs", legs)
	return n


static func animate_horse(h: Node3D, t: float, moving: bool) -> void:
	var legs: Array = h.get_meta("legs")
	for i in legs.size():
		var ph := t * 14.0 + (0.0 if (i == 0 or i == 3) else PI)
		(legs[i] as Node3D).rotation.x = sin(ph) * 0.7 if moving else 0.0


# Tinggi tanah di titik (x, z) untuk peta bukit dan mobil bertumpuk
static var nodmg := false
static var lim_x0 := -25.0
static var lim_x1 := 25.0
static var lim_z0 := -25.0
static var lim_z1 := 25.0


static func reset_limits() -> void:
	lim_x0 = -25.0
	lim_x1 = 25.0
	lim_z0 = -25.0
	lim_z1 = 25.0
const HILL_TOP := 12.0
const TIER_H := 2.0


const CARS_N := 14
const CARS_CELL := 4.0
static var cars_grid := PackedInt32Array()


# Peta mobil bertumpuk: tiap sel 4 m punya tinggi sendiri (ada yang tinggi, ada yang pendek).
# Selisih tinggi sel bertetangga paling banyak 1 tingkat supaya semua bisa dipanjat.
static func build_cars_grid() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	cars_grid = PackedInt32Array()
	cars_grid.resize(CARS_N * CARS_N)
	for j in CARS_N:
		for i in CARS_N:
			var cx := (float(i) + 0.5) * CARS_CELL - CARS_N * CARS_CELL * 0.5
			var cz := (float(j) + 0.5) * CARS_CELL - CARS_N * CARS_CELL * 0.5
			var r := sqrt(cx * cx + cz * cz)
			var k := 0
			if r < 6.0:
				k = 5
			elif r < 10.0:
				k = 4
			elif r < 14.0:
				k = 3
			elif r < 18.0:
				k = 2
			elif r < 22.0:
				k = 1
			if r >= 6.0 and k > 0:
				var roll := rng.randf()
				if roll < 0.22:
					k += 1
				elif roll < 0.5:
					k -= 1
			cars_grid[j * CARS_N + i] = maxi(k, 0)
	for _it in 8:
		for j in CARS_N:
			for i in CARS_N:
				var mn := 99
				for d in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
					var ni: int = i + d[0]
					var nj: int = j + d[1]
					if ni >= 0 and ni < CARS_N and nj >= 0 and nj < CARS_N:
						mn = mini(mn, cars_grid[nj * CARS_N + ni])
					else:
						mn = mini(mn, 0)
				cars_grid[j * CARS_N + i] = mini(cars_grid[j * CARS_N + i], mn + 1)


static func cars_tier(x: float, z: float) -> int:
	if cars_grid.is_empty():
		build_cars_grid()
	var half := CARS_N * CARS_CELL * 0.5
	var i := int(floorf((x + half) / CARS_CELL))
	var j := int(floorf((z + half) / CARS_CELL))
	if i < 0 or i >= CARS_N or j < 0 or j >= CARS_N:
		return 0
	return cars_grid[j * CARS_N + i]


static func ground(x: float, z: float) -> float:
	if map == "":
		return 0.0
	var r := sqrt(x * x + z * z)
	if map == "hill":
		return clampf((26.0 - r) * 0.571, 0.0, HILL_TOP)
	if map == "cars":
		return float(cars_tier(x, z)) * TIER_H
	return 0.0


# ---------------------------------------------------------------- senjata absurd

static func _emis(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 1.6
	return m


static func _caps(r: float, h: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = h
	return m


# Bentuk memanjang ke +Y, dipegang di tangan kanan (sama seperti pedang)
static func make_weapon(kind: String, util: Script) -> Node3D:
	if kind == "pedang" or kind == "":
		return util.make_sword()
	var n := Node3D.new()
	match kind:
		"api":
			_add(n, _boxm(Vector3(0.05, 0.22, 0.05)), Vector3(0, 0, 0), Color(0.15, 0.1, 0.1))
			_add(n, _boxm(Vector3(0.3, 0.05, 0.08)), Vector3(0, 0.12, 0), Color(0.15, 0.1, 0.1))
			var bl := _add(n, _boxm(Vector3(0.09, 1.0, 0.03)), Vector3(0, 0.64, 0), Color.WHITE)
			bl.material_override = _emis(Color(1.0, 0.45, 0.05))
			var fl := _add(n, _sph(0.1), Vector3(0, 1.2, 0), Color.WHITE)
			fl.material_override = _emis(Color(1.0, 0.8, 0.2))
		"pisang":
			_add(n, _boxm(Vector3(0.14, 0.45, 0.14)), Vector3(0.0, 0.3, 0), Color(1.0, 0.88, 0.15), Vector3(0, 0, 0))
			_add(n, _boxm(Vector3(0.14, 0.45, 0.14)), Vector3(-0.1, 0.72, 0), Color(1.0, 0.88, 0.15), Vector3(0, 0, 25))
			_add(n, _boxm(Vector3(0.14, 0.4, 0.14)), Vector3(-0.3, 1.08, 0), Color(1.0, 0.88, 0.15), Vector3(0, 0, 50))
			_add(n, _boxm(Vector3(0.08, 0.08, 0.08)), Vector3(-0.42, 1.28, 0), Color(0.25, 0.15, 0.05))
		"sosis":
			_add(n, _caps(0.14, 1.5), Vector3(0, 0.7, 0), Color(0.78, 0.25, 0.2))
			_add(n, _boxm(Vector3(0.05, 1.3, 0.28)), Vector3(0, 0.7, 0), Color(0.95, 0.8, 0.15))
		"ikan":
			var body := _add(n, _sph(0.3), Vector3(0, 0.75, 0), Color(0.55, 0.7, 0.85))
			body.scale = Vector3(0.5, 1.6, 0.35)
			_add(n, _boxm(Vector3(0.05, 0.35, 0.3)), Vector3(0, 0.1, 0), Color(0.4, 0.55, 0.75), Vector3(0, 0, 0))
			_add(n, _sph(0.04), Vector3(0.1, 1.15, 0.1), Color(0.02, 0.02, 0.02))
		"palu":
			_add(n, _cyl(0.03, 0.03, 0.8), Vector3(0, 0.35, 0), Color(0.55, 0.35, 0.2))
			_add(n, _boxm(Vector3(0.7, 0.4, 0.4)), Vector3(0, 0.85, 0), Color(0.95, 0.25, 0.3))
			_add(n, _boxm(Vector3(0.72, 0.1, 0.42)), Vector3(0, 0.85, 0), Color(1.0, 0.85, 0.2))
		"eskrim":
			_add(n, _cyl(0.2, 0.03, 0.8), Vector3(0, 0.45, 0), Color(0.85, 0.6, 0.3))
			_add(n, _sph(0.26), Vector3(0, 1.0, 0), Color(1.0, 0.6, 0.75))
			_add(n, _sph(0.2), Vector3(0, 1.28, 0), Color(0.95, 0.95, 0.9))
			_add(n, _sph(0.07), Vector3(0, 1.47, 0), Color(0.85, 0.1, 0.15))
	n.rotation_degrees = Vector3(0, 0, -90)
	return n


# ---------------------------------------------------------------- tunggangan

# Tunggangan hewan asli (Quaternius, CC0): [berkas, skala, tinggi duduk]
const REAL := {
	"kuda": ["Horse", 0.22, 0.85], "zebra": ["Zebra", 0.22, 0.85], "llama": ["Llama", 0.24, 0.8],
	"babi": ["Pig", 0.17, 0.5], "sapi": ["Cow", 0.22, 0.8],
}


static func make_real(kind: String) -> Node3D:
	var d: Array = REAL[kind]
	var n := Node3D.new()
	var m: Node3D = (load("res://assets/animals/%s.fbx" % String(d[0])) as PackedScene).instantiate()
	m.scale = Vector3.ONE * float(d[1])
	n.add_child(m)
	var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap != null:
		for an in ["Idle", "Run", "Walk"]:
			if ap.has_animation(an):
				ap.get_animation(an).loop_mode = Animation.LOOP_LINEAR
		ap.play("Idle")
		n.set_meta("ap", ap)
	n.set_meta("ride", float(d[2]))
	return n


static func make_mount(kind: String) -> Node3D:
	if REAL.has(kind):
		return make_real(kind)
	if kind == "":
		return make_real("kuda")
	var n := Node3D.new()
	var legs: Array = []
	var wheels: Array = []
	match kind:
		"bebek":
			_add(n, _sph(0.55), Vector3(0, 0.8, 0), Color(1.0, 0.88, 0.15)).scale = Vector3(1.0, 0.9, 1.4)
			_add(n, _sph(0.3), Vector3(0, 1.35, 0.7), Color(1.0, 0.88, 0.15))
			_add(n, _boxm(Vector3(0.3, 0.08, 0.3)), Vector3(0, 1.3, 1.0), Color(1.0, 0.5, 0.05))
			for lx in [-0.25, 0.25]:
				var pv := Node3D.new()
				pv.position = Vector3(lx, 0.45, 0.0)
				n.add_child(pv)
				_add(pv, _boxm(Vector3(0.12, 0.45, 0.12)), Vector3(0, -0.22, 0), Color(1.0, 0.5, 0.05))
				legs.append(pv)
			n.set_meta("ride", 0.5)
		"babi":
			_add(n, _sph(0.5), Vector3(0, 0.7, 0), Color(1.0, 0.7, 0.75)).scale = Vector3(1.0, 0.9, 1.5)
			_add(n, _sph(0.28), Vector3(0, 0.8, 0.8), Color(1.0, 0.7, 0.75))
			_add(n, _cyl(0.1, 0.1, 0.12), Vector3(0, 0.75, 1.05), Color(0.9, 0.5, 0.55), Vector3(90, 0, 0))
			for lx in [-0.25, 0.25]:
				for lz in [-0.4, 0.4]:
					var pv := Node3D.new()
					pv.position = Vector3(lx, 0.4, lz)
					n.add_child(pv)
					_add(pv, _boxm(Vector3(0.15, 0.4, 0.15)), Vector3(0, -0.2, 0), Color(0.95, 0.6, 0.65))
					legs.append(pv)
			n.set_meta("ride", 0.45)
		"sapi":
			_add(n, _boxm(Vector3(0.8, 0.75, 1.7)), Vector3(0, 1.0, 0), Color(0.95, 0.95, 0.95))
			_add(n, _boxm(Vector3(0.3, 0.3, 0.35)), Vector3(0.2, 1.1, 0.1), Color(0.1, 0.1, 0.1))
			_add(n, _boxm(Vector3(0.5, 0.5, 0.5)), Vector3(0, 1.1, 1.1), Color(0.95, 0.95, 0.95))
			_add(n, _boxm(Vector3(0.1, 0.1, 0.5)), Vector3(0.35, 1.4, 1.1), Color(0.9, 0.85, 0.7))
			for lx in [-0.25, 0.25]:
				for lz in [-0.6, 0.6]:
					var pv := Node3D.new()
					pv.position = Vector3(lx, 0.65, lz)
					n.add_child(pv)
					_add(pv, _boxm(Vector3(0.17, 0.65, 0.17)), Vector3(0, -0.32, 0), Color(0.85, 0.85, 0.85))
					legs.append(pv)
			n.set_meta("ride", 0.7)
		"motor":
			_add(n, _boxm(Vector3(0.35, 0.35, 1.0)), Vector3(0, 0.6, 0), Color(0.85, 0.1, 0.1))
			_add(n, _boxm(Vector3(0.7, 0.08, 0.1)), Vector3(0, 0.95, 0.55), Color(0.1, 0.1, 0.1))
			for lz in [-0.7, 0.7]:
				var pv := Node3D.new()
				pv.position = Vector3(0, 0.35, lz)
				n.add_child(pv)
				var w := _add(pv, _cyl(0.35, 0.35, 0.15), Vector3.ZERO, Color(0.1, 0.1, 0.1), Vector3(0, 0, 90))
				_add(pv, _boxm(Vector3(0.17, 0.08, 0.5)), Vector3.ZERO, Color(0.9, 0.9, 0.9))
				wheels.append(pv)
			n.set_meta("ride", 0.4)
	n.set_meta("legs", legs)
	n.set_meta("wheels", wheels)
	return n


static func animate_mount(h: Node3D, t: float, moving: bool) -> void:
	if h.has_meta("ap"):
		var ap: AnimationPlayer = h.get_meta("ap")
		var want := "Run" if moving else "Idle"
		if ap != null and ap.has_animation(want) and ap.current_animation != want:
			ap.play(want, 0.2)
		return
	if h.has_meta("wheels") and not (h.get_meta("wheels") as Array).is_empty():
		for w in h.get_meta("wheels"):
			(w as Node3D).rotation.x = t * 12.0 if moving else 0.0
		return
	if not h.has_meta("legs"):
		return
	var legs: Array = h.get_meta("legs")
	for i in legs.size():
		var ph := t * 14.0 + (0.0 if (i % 3 == 0) else PI)
		(legs[i] as Node3D).rotation.x = sin(ph) * 0.7 if moving else 0.0
