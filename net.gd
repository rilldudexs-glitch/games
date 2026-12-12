extends Node
# Multiplayer 2 HP lewat WiFi (ENet). Host menjalankan seluruh game;
# tamu hanya mengirim tombol dan menampilkan hasil yang dikirim host.

const Enemy = preload("res://enemy.gd")
const Player = preload("res://player.gd")
const Fx = preload("res://fx.gd")
const Sfx = preload("res://sfx.gd")
const Bullet = preload("res://bullet.gd")
const Absurd = preload("res://absurd.gd")

signal connected          # host: tamu masuk, tamu: berhasil tersambung
signal lost               # sambungan putus
signal start_requested(mode: String, bots: int)   # tamu: host memulai game

const PORT := 7777
const SNAP_HZ := 20.0
const INPUT_HZ := 30.0

class Stick:
	var output := Vector2.ZERO

var main                      # node Main
var role := ""                # "host" / "client" / ""
var stick := Stick.new()      # input pemain 2 (di host)
var p2_yaw := 0.0
var other                     # tamu: puppet pemain host
var _puppets := {}            # tamu: id -> Enemy puppet
var _snap_t := 0.0
var _in_t := 0.0
var _have_peer := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_connected.connect(func(_id): _have_peer = true; connected.emit())
	multiplayer.connected_to_server.connect(func(): _have_peer = true; connected.emit())
	multiplayer.server_disconnected.connect(_gone)
	multiplayer.connection_failed.connect(_gone)
	multiplayer.peer_disconnected.connect(func(_id): _gone())


func _gone() -> void:
	Absurd.fx_tx = Callable()
	# jangan tutup peer di dalam sinyalnya sendiri (bisa crash)
	_have_peer = false
	_drop.call_deferred()
	lost.emit()


func _drop() -> void:
	_have_peer = false
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null


func close() -> void:
	Absurd.fx_tx = Callable()
	_drop()
	role = ""


func host() -> String:
	var p := ENetMultiplayerPeer.new()
	var err := p.create_server(PORT, 1)
	if err != OK:
		return "Gagal membuka server (kode %d)" % err
	multiplayer.multiplayer_peer = p
	role = "host"
	return ""


func join(ip: String) -> String:
	if ip == "":
		return "Isi IP host dulu"
	var p := ENetMultiplayerPeer.new()
	var err := p.create_client(ip, PORT)
	if err != OK:
		return "Gagal tersambung (kode %d)" % err
	multiplayer.multiplayer_peer = p
	role = "client"
	return ""


func local_ips() -> Array:
	var out: Array = []
	for a in IP.get_local_addresses():
		var s := String(a)
		if s.contains(":"):
			continue
		if s.begins_with("192.168.") or s.begins_with("10.") or s.begins_with("172."):
			out.append(s)
	return out


# ---------------------------------------------------------------- tamu -> host

@rpc("any_peer", "call_remote", "reliable")
func r_act(a: String) -> void:
	if role == "host" and main != null:
		main._remote_act(a)


@rpc("any_peer", "call_remote", "unreliable")
func r_input(v: Vector2, yaw: float) -> void:
	stick.output = v
	p2_yaw = yaw


func send_act(a: String) -> void:
	if role == "client" and _have_peer:
		r_act.rpc_id(1, a)


# ---------------------------------------------------------------- host -> tamu

@rpc("authority", "call_remote", "reliable")
func r_start(mode: String, bots: int) -> void:
	start_requested.emit(mode, bots)


@rpc("authority", "call_remote", "reliable")
func r_countdown() -> void:
	if main != null:
		main._countdown()


@rpc("authority", "call_remote", "reliable")
func r_banner(text: String, secs: float) -> void:
	if main != null:
		main._show_banner(text, secs)


@rpc("authority", "call_remote", "reliable")
func r_result(win: bool, title: String, text: String) -> void:
	if main != null:
		main._net_result(win, title, text)


@rpc("authority", "call_remote", "unreliable")
func r_snap(data: Dictionary) -> void:
	if role == "client" and main != null:
		_apply(data)


# Efek + suara dari host -> tamu
func _tx(kind: String, args: Array) -> void:
	if role == "host" and _have_peer:
		r_fx.rpc(kind, args)


@rpc("authority", "call_remote", "reliable")
func r_fx(kind: String, a: Array) -> void:
	if role != "client" or main == null:
		return
	match kind:
		"sfx":
			Sfx.play(main, String(a[0]), float(a[1]), float(a[2]))
		"spark":
			Fx.spark(main, a[0], a[1], int(a[2]), float(a[3]))
		"ring":
			Fx.ring(main, a[0], a[1], float(a[2]))
		"slash":
			Fx.slash(main, a[0], a[1], float(a[2]), float(a[3]), a[4])
		"flame":
			Fx.flame(main, a[0], a[1])
		"confetti":
			Fx.confetti(main, a[0])
		"pop":
			_pop(a[0], int(a[1]))
		"bullet":
			var b := Bullet.new()
			b.direction = a[1]
			main.add_child(b)
			b.global_position = a[0]


func _pop(pos: Vector3, amount: int) -> void:
	var label := Label3D.new()
	label.text = str(amount)
	label.font_size = 72
	label.pixel_size = 0.01
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.modulate = Color(1.0, 0.9, 0.3)
	label.outline_size = 12
	main.add_child(label)
	label.global_position = pos + Vector3(randf_range(-0.3, 0.3), 0.0, 0.0)
	var tw := label.create_tween()
	tw.tween_property(label, "position:y", label.position.y + 1.0, 0.5)
	tw.parallel().tween_property(label, "modulate:a", 0.0, 0.5)
	tw.tween_callback(label.queue_free)


func host_start(mode: String, bots: int) -> void:
	Absurd.fx_tx = Callable(self, "_tx")
	if role == "host" and _have_peer:
		r_start.rpc(mode, bots)


func host_banner(text: String, secs: float) -> void:
	if role == "host" and _have_peer:
		r_banner.rpc(text, secs)


func host_countdown() -> void:
	if role == "host" and _have_peer:
		r_countdown.rpc()


func host_result(win: bool, title: String, text: String) -> void:
	if role == "host" and _have_peer:
		r_result.rpc(win, title, text)


# ---------------------------------------------------------------- loop

func _process(delta: float) -> void:
	if main == null or not _have_peer:
		return
	if role == "host" and main._state == "play":
		_snap_t -= delta
		if _snap_t <= 0.0:
			_snap_t = 1.0 / SNAP_HZ
			r_snap.rpc(_build())
	elif role == "client":
		if main._state == "play":
			_in_t -= delta
			if _in_t <= 0.0:
				_in_t = 1.0 / INPUT_HZ
				var v := Vector2.ZERO
				if main._player.joystick != null:
					v = main._player.joystick.output
				r_input.rpc_id(1, v, main._player.cam_yaw)
		_smooth(delta)


func _anim_state(ap: AnimationPlayer) -> Array:
	if ap == null:
		return ["", 0.0, 1.0]
	return [ap.current_animation, ap.current_animation_position, ap.get_playing_speed()]


func _build() -> Dictionary:
	var ps: Array = []
	for i in 2:
		var p = main._player if i == 0 else main._player2
		if p == null or not is_instance_valid(p):
			continue
		var a := _anim_state(p._anim)
		ps.append([i, p.position, p._model.rotation, p._model.position.y, a[0], a[1], a[2], p.hp, p._dead, p.style_idx])
	var es: Array = []
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.is_queued_for_deletion():
			continue
		var a := _anim_state(e._anim)
		es.append([e.get_instance_id(), e.kind, e.position, e._model.rotation, e._model.position.y, a[0], a[1], a[2], e.hp, e.max_hp, e._model.scale.x, e.tint_override, e._dead])
	return {"p": ps, "e": es, "x": main._extra, "s": main._score}


func _sync_anim(ap: AnimationPlayer, nm: String, pos: float, spd: float) -> void:
	if ap == null or nm == "" or not ap.has_animation(nm):
		return
	if ap.current_animation != nm or not ap.is_playing():
		ap.play(nm, 0.08, spd)
		ap.seek(pos, true)
	elif absf(ap.current_animation_position - pos) > 0.3:
		ap.seek(pos, true)


func _apply(d: Dictionary) -> void:
	main._extra = String(d["x"])
	main._score = int(d["s"])
	for q in d["p"]:
		var idx := int(q[0])
		var p = main._player if idx == 1 else _get_other()
		if p == null:
			continue
		p.set_meta("tp", q[1])
		p._model.rotation = q[2]
		p._model.position.y = float(q[3])
		_sync_anim(p._anim, String(q[4]), float(q[5]), float(q[6]))
		p.hp = int(q[7])
		p._dead = bool(q[8])
		p.style_idx = int(q[9])
	var seen := {}
	for q in d["e"]:
		var id := int(q[0])
		seen[id] = true
		var e = _puppets.get(id)
		if e == null or not is_instance_valid(e):
			e = Enemy.new()
			e.kind = String(q[1])
			e.puppet = true
			e.tint_override = q[11]
			main.add_child(e)
			e.position = q[2]
			_puppets[id] = e
		e.set_meta("tp", q[2])
		e._model.rotation = q[3]
		e._model.position.y = float(q[4])
		var sc := float(q[10])
		e._model.scale = Vector3(sc, sc, sc)
		_sync_anim(e._anim, String(q[5]), float(q[6]), float(q[7]))
		e._dead = bool(q[12])
		if e.hp != int(q[8]) or e.max_hp != int(q[9]):
			e.hp = int(q[8])
			e.max_hp = int(q[9])
			e._update_bar()
	for id in _puppets.keys():
		if not seen.has(id):
			var e = _puppets[id]
			if is_instance_valid(e):
				e.queue_free()
			_puppets.erase(id)


func _get_other():
	if other == null or not is_instance_valid(other):
		other = Player.new()
		other.puppet = true
		other.jacket_override = Color(0.85, 0.2, 0.2)
		main.add_child(other)
	return other


func _smooth(delta: float) -> void:
	var nodes: Array = _puppets.values()
	nodes.append(main._player)
	if other != null and is_instance_valid(other):
		nodes.append(other)
	for n in nodes:
		if n == null or not is_instance_valid(n) or not n.has_meta("tp"):
			continue
		var tp: Vector3 = n.get_meta("tp")
		if n.position.distance_to(tp) > 6.0:
			n.position = tp
		else:
			n.position = n.position.lerp(tp, minf(1.0, 16.0 * delta))
