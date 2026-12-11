extends RefCounted
# Fungsi bantu untuk model 3D dan animasi (karakter Quaternius, CC0).
const Outfit = preload("res://outfit.gd")

const UALS := [
	"res://assets/quaternius/anim/UAL1_Standard.glb",
	"res://assets/quaternius/anim/UAL2_Standard.glb",
]
const CHARS := {
	"male": "res://assets/quaternius/Superhero_Male_FullBody.gltf",
	"female": "res://assets/quaternius/Superhero_Female_FullBody.gltf",
}

static var _lib: AnimationLibrary


# Perpustakaan animasi dibagi ke semua karakter (rangka sama)
static func _get_lib() -> AnimationLibrary:
	if _lib == null:
		_lib = AnimationLibrary.new()
		for path in UALS:
			var scene := (load(path) as PackedScene).instantiate()
			var ap := find_anim_player(scene)
			var src := ap.get_animation_library(ap.get_animation_library_list()[0])
			for n in src.get_animation_list():
				if not _lib.has_animation(n):
					_lib.add_animation(n, src.get_animation(n))
			scene.free()
		_make_kicks(_lib)
		for n in ["Sword_Idle"]:
			if _lib.has_animation(n):
				_lib.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	return _lib


# Animasi tendangan buatan sendiri (kaki digerakkan lewat kunci rotasi tulang).
# Tiap kunci: [waktu, paha X, paha Z, betis X, paha kiri X, betis kiri X]  (derajat)
# Paha X negatif = angkat ke depan, betis X positif = lutut menekuk, paha Z positif = ke samping.
const KICKS := {
	"Kick_Front": [[0.0, 0, 0, 0, 0, 0], [0.16, -75, 0, 105, -8, 18], [0.27, -88, 0, 4, -10, 22], [0.4, -88, 0, 4, -10, 22], [0.58, 0, 0, 0, 0, 0]],
	"Kick_Round": [[0.0, 0, 0, 0, 0, 0], [0.16, -55, 55, 110, -8, 20], [0.27, -70, 85, 6, -10, 24], [0.4, -70, 85, 6, -10, 24], [0.58, 0, 0, 0, 0, 0]],
	"Kick_Fly": [[0.0, 0, 0, 0, 0, 0], [0.14, -60, 0, 100, 25, 70], [0.24, -90, 0, 3, 25, 80], [0.5, -90, 0, 3, 25, 80], [0.62, 0, 0, 0, 0, 0]],
}


static func _q(rest: Quaternion, ax: Vector3, deg: float) -> Quaternion:
	return rest * Quaternion(ax, deg_to_rad(deg))


static func _make_kicks(lib: AnimationLibrary) -> void:
	var tmp := (load(CHARS["male"]) as PackedScene).instantiate()
	var sk := tmp.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var bones := {}
	for b in ["thigh_r", "calf_r", "thigh_l", "calf_l"]:
		bones[b] = sk.get_bone_rest(sk.find_bone(b)).basis.get_rotation_quaternion()
	var arm_rest := {}
	for b in ["upperarm_r", "lowerarm_r", "upperarm_l", "lowerarm_l"]:
		arm_rest[b] = sk.get_bone_rest(sk.find_bone(b)).basis.get_rotation_quaternion()
	tmp.free()
	for name in KICKS:
		var keys: Array = KICKS[name]
		var a: Animation = lib.get_animation("Idle").duplicate()
		a.loop_mode = Animation.LOOP_NONE
		a.length = float(keys[keys.size() - 1][0])
		for t in range(a.get_track_count() - 1, -1, -1):
			var p := String(a.track_get_path(t))
			var bn2 := p.get_slice(":", 1)
			if a.track_get_type(t) == Animation.TYPE_ROTATION_3D and (bn2 in bones or bn2.begins_with("upperarm_") or bn2.begins_with("lowerarm_")):
				a.remove_track(t)
		for b in bones:
			var ti := a.add_track(Animation.TYPE_ROTATION_3D)
			a.track_set_path(ti, NodePath("Armature/Skeleton3D:" + b))
			for k in keys:
				var rest: Quaternion = bones[b]
				var q: Quaternion = rest
				match b:
					"thigh_r":
						q = _q(_q(rest, Vector3.BACK, float(k[2])), Vector3.RIGHT, float(k[1]))
					"calf_r":
						q = _q(rest, Vector3.RIGHT, float(k[3]))
					"thigh_l":
						q = _q(rest, Vector3.RIGHT, float(k[4]))
					"calf_l":
						q = _q(rest, Vector3.RIGHT, float(k[5]))
				a.rotation_track_insert_key(ti, float(k[0]), q)
		# Lengan: kuda-kuda kungfu, kepalan di depan dada
		for side in ["r", "l"]:
			var sg := 1.0 if side == "r" else -1.0
			for bn in ["upperarm_", "lowerarm_"]:
				var ti2 := a.add_track(Animation.TYPE_ROTATION_3D)
				a.track_set_path(ti2, NodePath("Armature/Skeleton3D:" + bn + side))
				var rq: Quaternion = arm_rest[bn + side]
				var q2: Quaternion
				if bn == "upperarm_":
					q2 = _q(_q(rq, Vector3.BACK, 75.0 * sg), Vector3.UP, 40.0)
				else:
					q2 = _q(rq, Vector3.BACK, 100.0 * sg)
				a.rotation_track_insert_key(ti2, 0.0, q2)
				a.rotation_track_insert_key(ti2, a.length, q2)
		lib.add_animation(name, a)


# Bikin karakter + AnimationPlayer berisi animasi UAL. tint mewarnai kulit/badan.
static func make_character(gender: String, tint: Color = Color.WHITE, outfit: bool = false) -> Node3D:
	var model := (load(CHARS[gender]) as PackedScene).instantiate() as Node3D
	var ap := AnimationPlayer.new()
	ap.name = "AnimationPlayer"
	model.add_child(ap)
	ap.add_animation_library("", _get_lib())
	if tint != Color.WHITE:
		for mi in model.find_children("*", "MeshInstance3D", true, false):
			if String(mi.name).to_lower().begins_with("super"):
				var m := (mi as MeshInstance3D).get_active_material(0)
				if m is StandardMaterial3D:
					var d := m.duplicate() as StandardMaterial3D
					d.albedo_color = tint
					(mi as MeshInstance3D).set_surface_override_material(0, d)
	if outfit:
		Outfit.dress(model)
	return model


static func _metal(c: Color, rough: float = 0.35) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = 0.8
	m.roughness = rough
	return m


static func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)


# Pedang sederhana: gagang di titik 0, bilah ke arah +Y
static func make_sword(blade_len: float = 1.0) -> Node3D:
	var n := Node3D.new()
	var steel := _metal(Color(0.62, 0.64, 0.7))
	var dark := _metal(Color(0.12, 0.1, 0.1), 0.6)
	_box(n, Vector3(0.05, 0.22, 0.05), Vector3(0, 0.0, 0), dark)
	_box(n, Vector3(0.3, 0.05, 0.08), Vector3(0, 0.12, 0), dark)
	_box(n, Vector3(0.075, blade_len, 0.018), Vector3(0, 0.14 + blade_len * 0.5, 0), steel)
	_box(n, Vector3(0.05, 0.1, 0.014), Vector3(0, 0.14 + blade_len + 0.04, 0), steel)
	n.rotation_degrees = Vector3(0, 0, -90)  # pas di genggaman tangan kanan
	return n


static func make_pistol() -> Node3D:
	var n := Node3D.new()
	var dark := _metal(Color(0.15, 0.15, 0.17), 0.5)
	_box(n, Vector3(0.05, 0.12, 0.05), Vector3(0, 0, 0), dark)
	_box(n, Vector3(0.05, 0.05, 0.28), Vector3(0, 0.08, 0.1), dark)
	n.rotation_degrees = Vector3(-90, 0, 0)
	return n


# Sarung tangan besi: kepalan logam gelap dengan garis menyala
static func make_gauntlet() -> Node3D:
	var n := Node3D.new()
	var dark := _metal(Color(0.14, 0.13, 0.15), 0.4)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.5, 0.15)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.45, 0.1)
	glow.emission_energy_multiplier = 2.0
	_box(n, Vector3(0.14, 0.12, 0.13), Vector3(0, 0.1, 0.0), dark)   # kepalan
	_box(n, Vector3(0.16, 0.14, 0.16), Vector3(0, -0.04, 0.0), dark)  # pergelangan
	_box(n, Vector3(0.145, 0.025, 0.135), Vector3(0, 0.1, 0.0), glow)  # garis menyala
	_box(n, Vector3(0.165, 0.02, 0.165), Vector3(0, -0.02, 0.0), glow)
	return n


# Pasang node ke tulang tangan kanan; kembalikan BoneAttachment3D
static func attach_hand(model: Node3D, item: Node3D, bone: String = "hand_r") -> Node3D:
	var skel := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var att := BoneAttachment3D.new()
	att.bone_name = bone
	skel.add_child(att)
	att.add_child(item)
	return att


static func find_anim_player(root: Node) -> AnimationPlayer:
	return root.find_child("AnimationPlayer", true, false) as AnimationPlayer


static func loop_anims(ap: AnimationPlayer, names: Array) -> void:
	if ap == null:
		return
	for n in names:
		if ap.has_animation(n):
			ap.get_animation(n).loop_mode = Animation.LOOP_LINEAR



static func length(ap: AnimationPlayer, anim: String) -> float:
	if ap != null and ap.has_animation(anim):
		return ap.get_animation(anim).length
	return 1.0


# Putar animasi kalau belum sedang diputar (untuk idle/lari)
static func play(ap: AnimationPlayer, anim: String, blend: float = 0.15) -> void:
	if ap == null or not ap.has_animation(anim):
		return
	if ap.current_animation != anim or not ap.is_playing():
		ap.play(anim, blend)


# Putar animasi dari awal (untuk serangan/kena hit/mati)
static func restart(ap: AnimationPlayer, anim: String, speed: float = 1.0, start: float = 0.0, blend: float = 0.04) -> void:
	if ap == null or not ap.has_animation(anim):
		return
	ap.stop()
	ap.play(anim, blend, speed)
	if start > 0.0:
		ap.seek(start, true)
