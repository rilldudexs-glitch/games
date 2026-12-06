extends RefCounted
# Fungsi bantu untuk model 3D dan animasi.

const Slimmer = preload("res://slimmer.gd")

# Seberapa ramping model (x, z) dan seberapa tinggi (y)
const SLIM_WIDTH := 0.93
const SLIM_HEIGHT := 1.06
# Naikkan sedikit karena kaki jadi lebih panjang
const SLIM_LIFT := 0.06


# Bikin karakter KayKit lebih ramping dan tidak chibi
static func slim(model: Node3D) -> void:
	var skels := model.find_children("*", "Skeleton3D", true, false)
	if skels.is_empty():
		return
	skels[0].add_child(Slimmer.new())
	model.scale *= Vector3(SLIM_WIDTH, SLIM_HEIGHT, SLIM_WIDTH)
	model.position.y = SLIM_LIFT


static func find_anim_player(root: Node) -> AnimationPlayer:
	return root.find_child("AnimationPlayer", true, false) as AnimationPlayer


static func loop_anims(ap: AnimationPlayer, names: Array) -> void:
	if ap == null:
		return
	for n in names:
		if ap.has_animation(n):
			ap.get_animation(n).loop_mode = Animation.LOOP_LINEAR


static func hide_nodes(root: Node, names: Array) -> void:
	for n in names:
		var node = root.find_child(n, true, false)
		if node != null and "visible" in node:
			node.visible = false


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
static func restart(ap: AnimationPlayer, anim: String, speed: float = 1.0) -> void:
	if ap == null or not ap.has_animation(anim):
		return
	ap.stop()
	ap.play(anim, 0.08, speed)
