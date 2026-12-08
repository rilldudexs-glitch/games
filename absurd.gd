extends RefCounted
# Hal-hal absurd: topi konyol, kepala ayam, kardus. Semua dari bentuk dasar, tanpa aset luar.

static var grav := 1.0
static var ice := false
static var spd := 1.0
static var map := ""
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
static func pop_hat(att: Node3D, world: Node) -> void:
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
static func ground(x: float, z: float) -> float:
	if map == "":
		return 0.0
	var r := sqrt(x * x + z * z)
	if map == "hill":
		return clampf((26.0 - r) * 0.28, 0.0, 6.0)
	if map == "cars":
		if r < 6.0:
			return 5.0
		if r < 10.0:
			return 4.0
		if r < 14.0:
			return 3.0
		if r < 18.0:
			return 2.0
		if r < 22.0:
			return 1.0
	return 0.0
