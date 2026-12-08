extends RefCounted
# Pakaian dibuat dari mesh badan itu sendiri: segitiga tiap bagian disalin,
# digeser sedikit keluar (searah normal), diberi warna. Ikut tulang, jadi ikut animasi.

static var jacket_col := Color(0.36, 0.15, 0.09)
const BROWN := Color(0.36, 0.15, 0.09)
const CREAM := Color(0.86, 0.80, 0.66)
const SHIRT := Color(0.32, 0.06, 0.09)
const PANTS := Color(0.07, 0.07, 0.08)
const METAL := Color(0.55, 0.56, 0.60)
const BOOT := Color(0.045, 0.045, 0.05)

const SPINE := ["spine_01", "spine_02", "spine_03"]
const ARM := ["clavicle_l", "clavicle_r", "upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r"]
const LEG := ["pelvis", "thigh_l", "thigh_r", "calf_l", "calf_r"]
const FOOT := ["foot_l", "foot_r", "ball_l", "ball_r", "ball_leaf_l", "ball_leaf_r"]


static func dress(model: Node3D) -> void:
	var body: MeshInstance3D = null
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name).to_lower().begins_with("super"):
			body = mi
	if body == null:
		return
	var sk := body.get_node(body.skeleton) as Skeleton3D
	var src: ArrayMesh = body.mesh
	var a := src.surface_get_arrays(0)
	var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var index: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var n := verts.size()

	# tulang dominan tiap titik
	var dom: Array[String] = []
	dom.resize(n)
	for i in n:
		var best := 0
		var bw := -1.0
		for k in 4:
			var w := weights[i * 4 + k]
			if w > bw:
				bw = w
				best = bones[i * 4 + k]
		dom[i] = sk.get_bone_name(best)

	# titik masuk kategori (true/false)
	var jacket := PackedByteArray(); jacket.resize(n)
	var shirt := PackedByteArray(); shirt.resize(n)
	var pants := PackedByteArray(); pants.resize(n)
	var boots := PackedByteArray(); boots.resize(n)
	var collar := PackedByteArray(); collar.resize(n)
	for i in n:
		var b := dom[i]
		var p := verts[i]
		var is_spine := SPINE.has(b)
		var is_arm := ARM.has(b)
		if is_spine or is_arm or (b == "pelvis" and p.y > 0.86):
			jacket[i] = 1
		if is_spine or b == "clavicle_l" or b == "clavicle_r" or b.begins_with("upperarm"):
			shirt[i] = 1
		if LEG.has(b) and not (b.begins_with("calf") and p.y < 0.36):
			pants[i] = 1
		if FOOT.has(b) or (b.begins_with("calf") and p.y < 0.40):
			boots[i] = 1
		if (b == "neck_01" and p.y < 1.58 and absf(p.x) < 0.12) or (b == "spine_03" and p.y > 1.46 and absf(p.x) < 0.13):
			collar[i] = 1

	var tris := index.size() / 3
	# bagian depan terbuka (garis tengah dada) tidak ditutup jaket
	var open_front := func(t: int) -> bool:
		var cnt := 0
		for k in 3:
			var p := verts[index[t * 3 + k]]
			if absf(p.x) < 0.03 and p.z > 0.0 and p.y > 0.90 and p.y < 1.34:
				cnt += 1
		return cnt == 3

	var layers := [
		{"sel": jacket, "off": 0.040, "col": 0, "skip_front": true},
		{"sel": shirt, "off": 0.008, "col": 1},
		{"sel": pants, "off": 0.022, "col": 2},
		{"sel": boots, "off": 0.016, "col": 3},
	]
	var out := ArrayMesh.new()
	for L in layers:
		var sel: PackedByteArray = L["sel"]
		var idx := PackedInt32Array()
		for t in tris:
			var i0 := index[t * 3]
			var i1 := index[t * 3 + 1]
			var i2 := index[t * 3 + 2]
			if sel[i0] == 1 and sel[i1] == 1 and sel[i2] == 1:
				if L.get("skip_front", false) and open_front.call(t):
					continue
				idx.append_array([i0, i1, i2])
		if idx.is_empty():
			continue
		var v2 := PackedVector3Array(); v2.resize(n)
		var cols := PackedColorArray(); cols.resize(n)
		for i in n:
			var off := float(L["off"])
			var col := _color(int(L["col"]), verts[i], dom[i])
			# kantong cargo: tonjolan di sisi paha
			if int(L["col"]) == 2 and dom[i].begins_with("thigh") and absf(norms[i].x) > 0.55 and verts[i].y > 0.48 and verts[i].y < 0.78:
				off += 0.028
				col = PANTS.lightened(0.07)
			# jaket longgar: jauh dari badan, nanti dihaluskan supaya otot tidak tercetak
			if int(L["col"]) == 0:
				if dom[i].begins_with("lowerarm"):
					var wx := absf(verts[i].x)
					off = lerpf(0.075, 0.025, clampf((wx - 0.50) / 0.14, 0.0, 1.0))
				elif dom[i].begins_with("upperarm") or dom[i].begins_with("clavicle"):
					off = 0.06
				else:
					off = 0.085 + clampf((1.12 - verts[i].y) * 0.15, 0.0, 0.05)
			v2[i] = verts[i] + norms[i] * off
			cols[i] = col
		if int(L["col"]) == 0:
			v2 = _loosen(verts, v2, dom, jacket)
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		if int(L["col"]) == 0:
			# jaket: simpul dipisah per segitiga supaya warna krem bertepi tegas
			var fv := PackedVector3Array(); var fn := PackedVector3Array()
			var fc := PackedColorArray(); var fb := PackedInt32Array(); var fw := PackedFloat32Array()
			for k in idx.size():
				var vi := idx[k]
				fv.append(v2[vi]); fn.append(norms[vi])
				for j in 4:
					fb.append(bones[vi * 4 + j]); fw.append(weights[vi * 4 + j])
			for t in idx.size() / 3:
				var c := (verts[idx[t * 3]] + verts[idx[t * 3 + 1]] + verts[idx[t * 3 + 2]]) / 3.0
				var col := jacket_col
				if absf(c.x) < 0.075 and c.z > 0.0 and c.y > 0.95 and absf(verts[idx[t * 3]].x) < 0.11 and absf(verts[idx[t * 3 + 1]].x) < 0.11 and absf(verts[idx[t * 3 + 2]].x) < 0.11:
					col = CREAM
				elif dom[idx[t * 3]].begins_with("lowerarm") and absf(c.x) > 0.60:
					col = CREAM
				for j in 3:
					fc.append(col)
			arr[Mesh.ARRAY_VERTEX] = fv
			arr[Mesh.ARRAY_NORMAL] = fn
			arr[Mesh.ARRAY_COLOR] = fc
			arr[Mesh.ARRAY_BONES] = fb
			arr[Mesh.ARRAY_WEIGHTS] = fw
		else:
			arr[Mesh.ARRAY_VERTEX] = v2
			arr[Mesh.ARRAY_NORMAL] = norms
			arr[Mesh.ARRAY_COLOR] = cols
			arr[Mesh.ARRAY_BONES] = bones
			arr[Mesh.ARRAY_WEIGHTS] = weights
			arr[Mesh.ARRAY_INDEX] = idx
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.roughness = 0.95
		out.surface_set_material(out.get_surface_count() - 1, m)

	var cloth := body.duplicate() as MeshInstance3D
	cloth.name = "Pakaian"
	cloth.mesh = out
	body.get_parent().add_child(cloth)
	_add_collar(sk)
	_add_flaps(sk, verts, dom)


# Tiga segitiga kain menjuntai di pinggang jaket: kiri, kanan, belakang
static func _add_flaps(sk: Skeleton3D, verts: PackedVector3Array, dom: Array[String]) -> void:
	var pelvis := sk.find_bone("pelvis")
	if pelvis < 0:
		return
	# ukur lebar dan kedalaman badan di tinggi pinggang
	var half_w := 0.0
	var back_z := 0.0
	var mid_z := 0.0
	var cnt := 0
	for i in verts.size():
		var p := verts[i]
		if p.y > 0.88 and p.y < 0.96 and not ARM.has(dom[i]) and not dom[i].begins_with("thigh"):
			half_w = maxf(half_w, absf(p.x))
			back_z = minf(back_z, p.z)
			mid_z += p.z
			cnt += 1
	if cnt > 0:
		mid_z /= float(cnt)
	var pad := 0.06
	var top := 1.0
	var inv := sk.get_bone_global_rest(pelvis).affine_inverse()
	var ba := BoneAttachment3D.new()
	ba.bone_name = "pelvis"
	sk.add_child(ba)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# (pusat atas, arah lebar, arah keluar)
	var flaps := [
		[Vector3(-(half_w + pad), top, mid_z), Vector3(0, 0, 1), Vector3(-1, 0, 0)],
		[Vector3(half_w + pad, top, mid_z), Vector3(0, 0, 1), Vector3(1, 0, 0)],
		[Vector3(0, top, back_z - pad), Vector3(1, 0, 0), Vector3(0, 0, -1)],
	]
	for f in flaps:
		var c: Vector3 = f[0]
		var wd: Vector3 = f[1]
		var ot: Vector3 = f[2]
		var hw := 0.125
		var drop := 0.40
		var a := c - wd * hw
		var b := c + wd * hw
		var tip := c + Vector3(0, -drop, 0) + ot * 0.09
		# krem (lebih besar) di belakang, coklat sedikit lebih kecil di depannya
		_tri(st, a, b, tip, CREAM, Vector3.ZERO)
		var ctr := (a + b + tip) / 3.0
		var k := 0.78
		var a2 := ctr + (a - ctr) * k
		var b2 := ctr + (b - ctr) * k
		var t2 := ctr + (tip - ctr) * k
		_tri(st, a2, b2, t2, jacket_col, ot * 0.004)
		_tri(st, a2, b2, t2, jacket_col, -ot * 0.004)
	st.generate_normals()
	var mesh := st.commit()
	var arrays := mesh.surface_get_arrays(0)
	var vv: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in vv.size():
		vv[i] = inv * vv[i]
	arrays[Mesh.ARRAY_VERTEX] = vv
	var m2 := ArrayMesh.new()
	m2.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = m2
	mi.material_override = mat
	ba.add_child(mi)


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color, shift: Vector3) -> void:
	st.set_color(col)
	st.add_vertex(a + shift)
	st.set_color(col)
	st.add_vertex(b + shift)
	st.set_color(col)
	st.add_vertex(c + shift)


# Kerah bulu: ratusan helai bulu runcing di pangkal leher, menempel ke tulang punggung atas
static func _add_collar(sk: Skeleton3D) -> void:
	var neck := sk.find_bone("neck_01")
	var spine := sk.find_bone("spine_03")
	if neck < 0 or spine < 0:
		return
	var center := sk.get_bone_global_rest(neck).origin + Vector3(0, 0.005, 0.0)
	var inv := sk.get_bone_global_rest(spine).affine_inverse()
	var ba := BoneAttachment3D.new()
	ba.bone_name = "spine_03"
	sk.add_child(ba)

	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tufts := 600
	for i in tufts:
		var ang := rng.randf() * TAU
		var back := (1.0 - cos(ang)) * 0.5   # 0 depan, 1 belakang
		# depan jarang dan pendek
		if back < 0.12:
			continue
		var out := Vector3(sin(ang), 0.0, cos(ang))
		var r := rng.randf_range(0.075, 0.10) + 0.012 * back
		var base := center + out * r + Vector3(0, rng.randf_range(-0.02, 0.035) + 0.01 * back, 0)
		var dir := (out * rng.randf_range(0.6, 1.0) + Vector3(0, rng.randf_range(0.5, 0.8), 0) + Vector3(rng.randf_range(-0.15, 0.15), 0, rng.randf_range(-0.15, 0.15))).normalized()
		var length := rng.randf_range(0.028, 0.05) * (0.6 + 0.4 * back)
		var w := rng.randf_range(0.006, 0.010)
		var u := dir.cross(Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))).normalized()
		var v := dir.cross(u)
		var p0 := base + u * w
		var p1 := base + (-u * 0.5 + v * 0.87) * w
		var p2 := base + (-u * 0.5 - v * 0.87) * w
		var tip := base + dir * length
		# warna: pangkal lebih gelap, ujung krem terang, tiap helai sedikit beda
		var shade := rng.randf_range(0.9, 1.05)
		var c_base := Color(0.66, 0.58, 0.44) * shade
		var c_tip := CREAM * shade
		c_base.a = 1.0
		c_tip.a = 1.0
		for tri in [[p0, p1], [p1, p2], [p2, p0]]:
			st.set_color(c_base); st.add_vertex(inv * tri[0])
			st.set_color(c_base); st.add_vertex(inv * tri[1])
			st.set_color(c_tip); st.add_vertex(inv * tip)
	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	ba.add_child(mi)

	# alas bulu tipis supaya tidak ada celah ke kulit (terbuka di depan)
	var torus := TorusMesh.new()
	torus.inner_radius = 0.07
	torus.outer_radius = 0.105
	torus.rings = 20
	torus.ring_segments = 6
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color(0.62, 0.54, 0.41)
	tmat.roughness = 1.0
	var tm := MeshInstance3D.new()
	tm.mesh = torus
	tm.material_override = tmat
	tm.transform = Transform3D(inv.basis, inv * center) * Transform3D(Basis().scaled(Vector3(1, 0.7, 1)), Vector3.ZERO)
	ba.add_child(tm)


# Jaket longgar: badan dan lengan diproyeksikan ke tabung/elips halus di sekitar tubuh,
# jadi otot tidak tercetak. Tiap tinggi (badan) atau jarak (lengan) punya ukuran sendiri.
static func _loosen(orig: PackedVector3Array, cur: PackedVector3Array, dom: Array[String], sel: PackedByteArray) -> PackedVector3Array:
	var out := cur.duplicate()
	var step := 0.03
	# --- badan: bin menurut y ---
	var tmin := {}   # bin -> [xmax, zmax, zmin]
	for i in orig.size():
		if sel[i] == 0 or _is_arm(dom[i]):
			continue
		var p := orig[i]
		var bi := int(floorf(p.y / step))
		if not tmin.has(bi):
			tmin[bi] = [absf(p.x), p.z, p.z]
		else:
			var e: Array = tmin[bi]
			e[0] = maxf(e[0], absf(p.x))
			e[1] = maxf(e[1], p.z)
			e[2] = minf(e[2], p.z)
	var torso := _smooth_bins(tmin, 3)
	for i in orig.size():
		if sel[i] == 0 or _is_arm(dom[i]):
			continue
		var p := orig[i]
		var bi := int(floorf(p.y / step))
		if not torso.has(bi):
			continue
		var e: Array = torso[bi]
		var flare := clampf((1.12 - p.y) * 0.15, 0.0, 0.05)
		var m := 0.075 + flare
		var a := maxf(e[0] + m, 0.05)
		var zc: float = (e[1] + e[2]) * 0.5
		var zh := maxf((e[1] - e[2]) * 0.5 + m, 0.05)
		var dx := p.x
		var dz := p.z - zc
		var rv := sqrt((dx / a) * (dx / a) + (dz / zh) * (dz / zh))
		if rv < 0.25:
			continue
		# arahkan ke elips; titik yang sudah di luar elips tetap di luar
		var f := 1.0 / rv
		var tgt := Vector3(dx * f, p.y, zc + dz * f)
		out[i] = tgt
	# --- lengan: bin menurut |x| per sisi ---
	var armb := {}   # (sisi*100 + bin) -> [ymin, ymax, zmin, zmax]
	var bin_x := 0.04
	for i in orig.size():
		if sel[i] == 0 or not _is_arm(dom[i]):
			continue
		var p := orig[i]
		var key := (1 if p.x >= 0.0 else -1) * 1000 + int(floorf(absf(p.x) / bin_x))
		if not armb.has(key):
			armb[key] = [p.y, p.y, p.z, p.z]
		else:
			var e: Array = armb[key]
			e[0] = minf(e[0], p.y)
			e[1] = maxf(e[1], p.y)
			e[2] = minf(e[2], p.z)
			e[3] = maxf(e[3], p.z)
	var armsm := _smooth_arm(armb, 2)
	for i in orig.size():
		if sel[i] == 0 or not _is_arm(dom[i]):
			continue
		var p := orig[i]
		var key := (1 if p.x >= 0.0 else -1) * 1000 + int(floorf(absf(p.x) / bin_x))
		if not armsm.has(key):
			continue
		var e: Array = armsm[key]
		var yc: float = (e[0] + e[1]) * 0.5
		var zc: float = (e[2] + e[3]) * 0.5
		var wx := absf(p.x)
		# lengan atas longgar, lengan bawah menyempit ke manset
		var m := lerpf(0.05, 0.03, clampf((wx - 0.42) / 0.22, 0.0, 1.0))
		var ry := maxf((e[1] - e[0]) * 0.5 + m, 0.03)
		var rz := maxf((e[3] - e[2]) * 0.5 + m, 0.03)
		var dy := p.y - yc
		var dz := p.z - zc
		var rv := sqrt((dy / ry) * (dy / ry) + (dz / rz) * (dz / rz))
		if rv < 0.25:
			continue
		var f := 1.0 / rv
		out[i] = Vector3(p.x, yc + dy * f, zc + dz * f)
	return out


static func _is_arm(b: String) -> bool:
	return b.begins_with("upperarm") or b.begins_with("lowerarm")


static func _smooth_bins(d: Dictionary, w: int) -> Dictionary:
	var res := {}
	for k in d.keys():
		var sx := 0.0
		var sz1 := 0.0
		var sz2 := 0.0
		var c := 0
		for o in range(-w, w + 1):
			if d.has(k + o):
				var e: Array = d[k + o]
				sx += e[0]
				sz1 += e[1]
				sz2 += e[2]
				c += 1
		res[k] = [sx / c, sz1 / c, sz2 / c]
	return res


static func _smooth_arm(d: Dictionary, w: int) -> Dictionary:
	var res := {}
	for k in d.keys():
		var acc := [0.0, 0.0, 0.0, 0.0]
		var c := 0
		for o in range(-w, w + 1):
			if d.has(k + o):
				var e: Array = d[k + o]
				for j in 4:
					acc[j] += e[j]
				c += 1
		res[k] = [acc[0] / c, acc[1] / c, acc[2] / c, acc[3] / c]
	return res


static func _color(kind: int, p: Vector3, bone: String) -> Color:
	match kind:
		0:
			# jaket coklat; bulu krem di manset, ujung bawah, dan tepi depan
			if bone.begins_with("lowerarm") and absf(p.x) > 0.60:
				return CREAM
			if absf(p.x) < 0.13 and p.z > 0.0 and p.y > 0.95:
				return CREAM
			return jacket_col
		1:
			return SHIRT
		2:
			return PANTS
		3:
			# tali logam di boots
			if p.y > 0.30 and p.y < 0.335:
				return METAL
			return BOOT
		_:
			return CREAM
