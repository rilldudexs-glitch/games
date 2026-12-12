extends RefCounted

const Absurd = preload("res://absurd.gd")
# Pemutar suara. Suara nyata: Kenney RPG Audio (CC0) dan StarNinjas sword (CC0).
# Suara dengan variasi: nama_1..nama_N (acak tiap main).

const VARIANTS := {
	"swing": 6,
	"swing_heavy": 4,
	"hit": 5,
	"hit_heavy": 5,
	"roll": 5,
	"jump": 4,
	"death": 3,
	"hurt": 3,
	"footstep": 6,
}

static var _cache := {}


static func _load(sfx_name: String) -> AudioStream:
	var path := ""
	if VARIANTS.has(sfx_name):
		path = "res://assets/sfx/%s_%d.ogg" % [sfx_name, randi_range(1, VARIANTS[sfx_name])]
	else:
		path = "res://assets/sfx/%s.wav" % sfx_name
	if not _cache.has(path):
		_cache[path] = load(path)
	return _cache[path]


static func play(from: Node, sfx_name: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if from == null or not from.is_inside_tree():
		return
	if Absurd.fx_tx.is_valid():
		Absurd.fx_tx.call("sfx", [sfx_name, volume_db, pitch])
	var p := AudioStreamPlayer.new()
	p.stream = _load(sfx_name)
	p.volume_db = volume_db
	p.pitch_scale = pitch * randf_range(0.94, 1.06)
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	from.get_tree().root.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
