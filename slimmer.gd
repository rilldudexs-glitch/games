extends SkeletonModifier3D
# Mengubah proporsi karakter KayKit supaya lebih ramping (tidak chibi).
# Jalan SETELAH animasi, jadi skalanya tidak ditimpa animasi.

# Atur di sini kalau mau lebih ekstrem atau lebih ringan
var head_scale := 0.8
var limb_length := 1.1

var _searched := false
var _head := -1
var _limbs: Array = []


func _find_bones(skel: Skeleton3D) -> void:
	_searched = true
	for i in skel.get_bone_count():
		var n := skel.get_bone_name(i).to_lower()
		if n.contains("ik") or n.contains("control"):
			continue
		if n == "head":
			_head = i
		elif n.begins_with("upperleg") or n.begins_with("lowerleg") \
				or n.begins_with("upperarm") or n.begins_with("lowerarm"):
			_limbs.append(i)


func _process_modification_with_delta(_delta: float) -> void:
	var skel := get_skeleton()
	if skel == null:
		return
	if not _searched:
		_find_bones(skel)
	if _head >= 0:
		skel.set_bone_pose_scale(_head, skel.get_bone_pose_scale(_head) * head_scale)
	for i in _limbs:
		# Panjangkan sepanjang sumbu tulang (Y)
		skel.set_bone_pose_scale(i, skel.get_bone_pose_scale(i) * Vector3(1.0, limb_length, 1.0))
