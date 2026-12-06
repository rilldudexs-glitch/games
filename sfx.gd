extends RefCounted
# Pemutar suara sederhana. Suara dibuat sendiri (assets/sfx).

static var _cache := {}


static func play(from: Node, sfx_name: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if from == null or not from.is_inside_tree():
		return
	if not _cache.has(sfx_name):
		_cache[sfx_name] = load("res://assets/sfx/%s.wav" % sfx_name)
	var p := AudioStreamPlayer.new()
	p.stream = _cache[sfx_name]
	p.volume_db = volume_db
	p.pitch_scale = pitch * randf_range(0.94, 1.06)
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	from.get_tree().root.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
