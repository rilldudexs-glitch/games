extends RefCounted
# Musik latar (sintetis, loop). Satu pemutar di root dipakai ulang supaya tidak restart
# saat scene dimuat ulang antar ronde.

static func play(from: Node, track: String) -> void:
	var volume_db: float = float(Engine.get_meta("mus_db", -12.0))
	if from == null or not from.is_inside_tree():
		return
	var root := from.get_tree().root
	var p: AudioStreamPlayer = root.get_node_or_null("MusicPlayer")
	if p == null:
		p = AudioStreamPlayer.new()
		p.name = "MusicPlayer"
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		root.add_child(p)
	if p.has_meta("track") and String(p.get_meta("track")) == track and p.playing:
		p.volume_db = volume_db
		return
	var path := "res://assets/music/%s.ogg" % track
	if not ResourceLoader.exists(path):
		return
	var st := load(path) as AudioStreamOggVorbis
	if st == null:
		return
	st.loop = true
	p.stream = st
	p.volume_db = volume_db
	p.set_meta("track", track)
	p.play()
