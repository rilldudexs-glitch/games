extends RefCounted

const Absurd = preload("res://absurd.gd")
# Efek visual: percikan saat kena dan bekas tebasan.


# Percikan. Dipanggil di posisi dunia pos.
static func spark(parent: Node, pos: Vector3, color: Color = Color(1.0, 0.75, 0.3), amount: int = 12, speed: float = 5.0) -> void:
	if Absurd.fx_tx.is_valid():
		Absurd.fx_tx.call("spark", [pos, color, amount, speed])
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = amount
	p.lifetime = 0.35
	p.direction = Vector3(0, 1, 0)
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -9.0, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.07, 0.07, 0.07)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = mat
	p.mesh = mesh
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	parent.get_tree().create_timer(0.8).timeout.connect(p.queue_free)


# Gelombang kejut melebar di lantai
static func ring(parent: Node, pos: Vector3, color: Color = Color(1.0, 0.4, 0.2), size: float = 3.0) -> void:
	if Absurd.fx_tx.is_valid():
		Absurd.fx_tx.call("ring", [pos, color, size])
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.9
	tm.outer_radius = 1.0
	tm.rings = 24
	tm.ring_segments = 4
	mi.mesh = tm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = color
	mi.material_override = mat
	mi.scale = Vector3(0.3, 0.05, 0.3)
	parent.add_child(mi)
	mi.global_position = Vector3(pos.x, 0.08, pos.z)
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(size, 0.05, size), 0.4).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.4)
	tw.chain().tween_callback(mi.queue_free)


static var _arc_mesh: ArrayMesh


# Bentuk bulan sabit di bidang XZ, tengah menghadap +Z
static func _make_arc() -> ArrayMesh:
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var steps := 18
	var half := deg_to_rad(80.0)
	var radius := 1.7
	var width := 0.5
	for i in steps + 1:
		var f := float(i) / steps
		var a := lerpf(-half, half, f)
		var edge := absf(a) / half
		var r_in := radius - width * cos(edge * PI * 0.5)
		verts.append(Vector3(sin(a), 0.0, cos(a)) * radius)
		verts.append(Vector3(sin(a), 0.0, cos(a)) * r_in)
		var alpha := 1.0 - edge * edge
		cols.append(Color(1, 1, 1, alpha))
		cols.append(Color(1, 1, 1, alpha * 0.1))
		if i < steps:
			var b := i * 2
			idx.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


# Bekas tebasan di depan pemain. tilt: 0 = mendatar, 90 = tegak (dari atas ke bawah)
static func slash(parent: Node, pos: Vector3, facing: Vector3, tilt_deg: float, size: float = 1.0, color: Color = Color(0.85, 0.9, 1.0)) -> void:
	if Absurd.fx_tx.is_valid():
		Absurd.fx_tx.call("slash", [pos, facing, tilt_deg, size, color])
	if _arc_mesh == null:
		_arc_mesh = _make_arc()
	var mi := MeshInstance3D.new()
	mi.mesh = _arc_mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = color
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	var yaw := atan2(facing.x, facing.z)
	mi.global_position = pos + Vector3(0.0, 1.1, 0.0)
	mi.basis = Basis(Vector3.UP, yaw) * Basis(Vector3(0, 0, 1), deg_to_rad(tilt_deg)) * Basis.from_scale(Vector3(size, size, size) * 0.8)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(size, size, size) * 1.1, 0.16)
	tw.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.16)
	tw.tween_callback(mi.queue_free)


# Lidah api yang naik (untuk pukulan/tebasan ke atas)
static func flame(parent: Node, pos: Vector3, color: Color = Color(1.0, 0.55, 0.2)) -> void:
	if Absurd.fx_tx.is_valid():
		Absurd.fx_tx.call("flame", [pos, color])
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = 26
	p.lifetime = 0.45
	p.direction = Vector3(0, 1, 0)
	p.spread = 22.0
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 8.0
	p.gravity = Vector3(0, 3.0, 0)
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.8
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.09, 0.09, 0.09)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = mat
	p.mesh = mesh
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	parent.get_tree().create_timer(1.0).timeout.connect(p.queue_free)


# Ledakan confetti warna-warni
static func confetti(parent: Node, pos: Vector3) -> void:
	if Absurd.fx_tx.is_valid():
		Absurd.fx_tx.call("confetti", [pos])
	for c in [Color(1, 0.2, 0.3), Color(0.2, 0.8, 1), Color(1, 0.9, 0.1), Color(0.4, 1, 0.3), Color(1, 0.4, 0.9)]:
		spark(parent, pos, c, 10, randf_range(6.0, 10.0))
