extends Node3D
# Lintasan obstacle race: palang berputar, bola menggelinding, lava, garis finis.

const Fx = preload("res://fx.gd")

signal finished
signal checkpoint(n: int)
signal fell

var player: Node3D
var plain := false
var _t := 0.0
var _spinners: Array = []   # [pivot, kecepatan]
var _rollers: Array = []    # [node, z, kecepatan, arah]
var _lavas: Array = []      # [pusat xz, setengah lebar x, setengah dalam z]
var _hit_cd := 0.0
var _lava_cd := 0.0
var _done := false
var finish_z := -24.0
const FINISH_Z := -24.0
const LANE := 8.0            # setengah lebar jalur (kanan = air)
const WATER_X := 8.6
const LONG_FINISH := -205.0
var _walls: Array = []       # [node, pusat z, kecepatan, fase, lebar]
var _pits: Array = []        # [z0, z1] (z0 > z1) air di seluruh lebar jalur
var _stones: Array = []      # Vector2 pusat batu pijakan
var _cps := [22.0, -32.0, -66.0, -104.0, -146.0, -172.0]
var _cp := 0
var _fall_cd := 0.0


func _mat(c: Color, emit: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	if emit:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 1.5
	return m


func _box(size: Vector3, pos: Vector3, c: Color, emit: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = _mat(c, emit)
	mi.position = pos
	add_child(mi)
	return mi


func _ready() -> void:
	if not plain:
		_build_long()
		return
	# lantai jalur + garis finis
	_box(Vector3(14.0, 0.05, 50.0), Vector3(0, 0.03, 0), Color(0.18, 0.16, 0.22))
	_box(Vector3(0.5, 3.5, 0.5), Vector3(-5, 1.75, FINISH_Z), Color(0.2, 1.0, 0.4), true)
	_box(Vector3(0.5, 3.5, 0.5), Vector3(5, 1.75, FINISH_Z), Color(0.2, 1.0, 0.4), true)
	_box(Vector3(10.5, 0.5, 0.5), Vector3(0, 3.6, FINISH_Z), Color(0.2, 1.0, 0.4), true)
	var lbl := Label3D.new()
	lbl.text = "FINIS"
	lbl.font_size = 200
	lbl.pixel_size = 0.01
	lbl.position = Vector3(0, 4.6, FINISH_Z)
	lbl.modulate = Color(0.4, 1.0, 0.5)
	add_child(lbl)
	if plain:
		return
	# palang berputar
	for sp in [[0.0, 15.0, 1.6], [-8.0, -4.0, -1.9], [8.0, -4.0, 1.9], [0.0, -20.0, 2.4]]:
		var pivot := Node3D.new()
		pivot.position = Vector3(float(sp[0]), 0.0, float(sp[1]))
		add_child(pivot)
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(9.0, 0.6, 0.5)
		bar.mesh = bm
		bar.material_override = _mat(Color(0.9, 0.2, 0.2))
		bar.position.y = 0.55
		pivot.add_child(bar)
		var post := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.3
		pm.bottom_radius = 0.3
		pm.height = 1.2
		post.mesh = pm
		post.material_override = _mat(Color(0.3, 0.3, 0.35))
		post.position.y = 0.6
		pivot.add_child(post)
		_spinners.append([pivot, float(sp[2])])
	# bola raksasa menggelinding
	for r in [[8.0, 5.0, 1.0], [2.5, 6.5, -1.0], [-11.0, 8.5, 1.0]]:
		var ball := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 1.0
		sm.height = 2.0
		ball.mesh = sm
		ball.material_override = _mat(Color(0.45, 0.4, 0.38))
		ball.position = Vector3(-6.0, 1.0, float(r[0]))
		add_child(ball)
		_rollers.append([ball, float(r[0]), float(r[1]), float(r[2]) * 1.0, -6.0 if float(r[2]) > 0 else 6.0])
		_rollers[-1][4] = randf_range(-6.0, 6.0)
	# lava
	for lv in [[-3.5, 1.0, 3.0, 2.0], [3.5, 1.0, 3.0, 2.0], [-4.0, -12.0, 3.0, 2.5], [4.0, -12.0, 3.0, 2.5], [0.0, -16.0, 1.5, 1.2]]:
		_box(Vector3(float(lv[2]) * 2.0, 0.08, float(lv[3]) * 2.0), Vector3(float(lv[0]), 0.06, float(lv[1])), Color(1.0, 0.3, 0.05), true)
		_lavas.append([Vector2(float(lv[0]), float(lv[1])), float(lv[2]), float(lv[3])])


func _build_long() -> void:
	finish_z = LONG_FINISH
	# lantai jalur panjang + tepi pantai di sisi air
	_box(Vector3(LANE * 2.0, 0.05, 240.0), Vector3(0, 0.03, -92.0), Color(0.2, 0.18, 0.25))
	_box(Vector3(1.2, 0.06, 240.0), Vector3(LANE + 0.5, 0.035, -92.0), Color(0.85, 0.78, 0.5))
	_box(Vector3(0.4, 1.0, 240.0), Vector3(-LANE - 0.9, 0.5, -92.0), Color(0.45, 0.32, 0.2))
	# garis start
	_box(Vector3(LANE * 2.0, 0.07, 0.8), Vector3(0, 0.06, 20.0), Color(1, 1, 1))
	# penanda jarak
	for d in range(25, 200, 25):
		var z := 22.0 - float(d)
		_box(Vector3(0.3, 2.4, 0.3), Vector3(-LANE - 0.9, 1.5, z), Color(1.0, 0.85, 0.2))
		var ml := Label3D.new()
		ml.text = "%d m" % d
		ml.font_size = 120
		ml.pixel_size = 0.01
		ml.position = Vector3(-LANE - 0.9, 3.2, z)
		ml.modulate = Color(1.0, 0.9, 0.3)
		add_child(ml)
	# garis finis
	_box(Vector3(0.5, 3.5, 0.5), Vector3(-LANE + 0.5, 1.75, finish_z), Color(0.2, 1.0, 0.4), true)
	_box(Vector3(0.5, 3.5, 0.5), Vector3(LANE - 0.5, 1.75, finish_z), Color(0.2, 1.0, 0.4), true)
	_box(Vector3(LANE * 2.0, 0.5, 0.5), Vector3(0, 3.6, finish_z), Color(0.2, 1.0, 0.4), true)
	var lbl := Label3D.new()
	lbl.text = "FINIS"
	lbl.font_size = 200
	lbl.pixel_size = 0.01
	lbl.position = Vector3(0, 4.6, finish_z)
	lbl.modulate = Color(0.4, 1.0, 0.5)
	add_child(lbl)
	# titik checkpoint (gerbang biru)
	for i in range(1, _cps.size()):
		var cz: float = _cps[i]
		_box(Vector3(0.3, 2.6, 0.3), Vector3(-LANE + 0.4, 1.3, cz), Color(0.3, 0.6, 1.0), true)
		_box(Vector3(0.3, 2.6, 0.3), Vector3(LANE - 0.4, 1.3, cz), Color(0.3, 0.6, 1.0), true)
		_box(Vector3(LANE * 2.0, 0.25, 0.25), Vector3(0, 2.6, cz), Color(0.3, 0.6, 1.0), true)
	# BAGIAN 1 (z 8 .. -26): bola menggelinding bolak-balik
	var rz := [8.0, 3.0, -2.0, -7.0, -12.0, -17.0, -22.0]
	for i in rz.size():
		_add_roller(rz[i], 5.0 + float(i % 3) * 1.6, 1.0 if i % 2 == 0 else -1.0)
	# BAGIAN 2 (z -38 .. -62): palang berputar bergantian
	var sp := [[-38.0, -4.0, 1.8], [-46.0, 4.0, -2.1], [-54.0, -4.0, 2.4], [-62.0, 4.0, -2.7]]
	for q in sp:
		_add_spinner(q[1], q[0], q[2])
	# BAGIAN 3 (z -72 .. -100): ladang lava dengan celah zig-zag
	var lr := [[-72.0, -4.0], [-79.0, 4.0], [-86.0, -4.0], [-93.0, 4.0], [-100.0, 0.0]]
	for q in lr:
		var lz: float = q[0]
		var sx: float = q[1]
		var left := (sx - 1.8) - (-LANE)
		var right := LANE - (sx + 1.8)
		if left > 0.1:
			_add_lava(-LANE + left * 0.5, lz, left * 0.5, 2.2)
		if right > 0.1:
			_add_lava(LANE - right * 0.5, lz, right * 0.5, 2.2)
	# BAGIAN 4 (z -108 .. -142): kolam air, loncat antar batu
	_add_pit(-108.0, -116.0, [Vector2(-3, -110.2), Vector2(1, -112.8), Vector2(4, -115.0)])
	_add_pit(-120.0, -132.0, [Vector2(4, -122.0), Vector2(0, -125.0), Vector2(-4, -128.0), Vector2(0, -131.0)])
	_add_pit(-136.0, -143.0, [Vector2(2, -138.2), Vector2(-2, -140.8)])
	# BAGIAN 5 (z -150 .. -168): dinding geser, cari celahnya
	_add_wall(-151.0, 2.4, 0.0, 10.0)
	_add_wall(-158.0, -2.9, 1.5, 10.0)
	_add_wall(-165.0, 3.3, 3.0, 10.0)
	# BAGIAN 6 (z -176 .. -200): ujian terakhir
	_add_spinner(-4.0, -178.0, 2.6)
	_add_spinner(4.0, -184.0, -3.0)
	_add_wall(-190.0, 3.6, 0.5, 11.0)
	_add_spinner(0.0, -196.0, 3.3)
	for i in 3:
		_add_roller(-181.0 - float(i) * 6.0, 7.5 + float(i), 1.0 if i % 2 == 0 else -1.0)


func _add_roller(z: float, speed: float, dir: float) -> void:
	var ball := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	ball.mesh = sm
	ball.material_override = _mat(Color(0.45, 0.4, 0.38))
	ball.position = Vector3(0.0, 1.0, z)
	add_child(ball)
	_rollers.append([ball, z, speed, dir, randf_range(-6.5, 6.5)])


func _add_spinner(x: float, z: float, speed: float) -> void:
	var pivot := Node3D.new()
	pivot.position = Vector3(x, 0.0, z)
	add_child(pivot)
	var bar := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(9.0, 0.6, 0.5)
	bar.mesh = bm
	bar.material_override = _mat(Color(0.9, 0.2, 0.2))
	bar.position.y = 0.55
	pivot.add_child(bar)
	var post := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.3
	pm.bottom_radius = 0.3
	pm.height = 1.2
	post.mesh = pm
	post.material_override = _mat(Color(0.3, 0.3, 0.35))
	post.position.y = 0.6
	pivot.add_child(post)
	_spinners.append([pivot, speed])


func _add_lava(x: float, z: float, hx: float, hz: float) -> void:
	_box(Vector3(hx * 2.0, 0.08, hz * 2.0), Vector3(x, 0.06, z), Color(1.0, 0.3, 0.05), true)
	_lavas.append([Vector2(x, z), hx, hz])


func _add_pit(z0: float, z1: float, stones: Array) -> void:
	var depth := absf(z0 - z1)
	_box(Vector3(LANE * 2.0, 0.07, depth), Vector3(0, 0.07, (z0 + z1) * 0.5), Color(0.1, 0.45, 0.85), true)
	_pits.append([z0, z1])
	for st in stones:
		_box(Vector3(2.6, 0.12, 2.6), Vector3(st.x, 0.1, st.y), Color(0.5, 0.5, 0.55))
		_stones.append(st)


func _add_wall(z: float, speed: float, phase: float, width: float) -> void:
	var w := _box(Vector3(width, 2.4, 0.9), Vector3(0.0, 1.2, z), Color(0.95, 0.55, 0.15))
	_walls.append([w, z, speed, phase, width])


func _fall(msg_cp: float) -> void:
	if _fall_cd > 0.0:
		return
	_fall_cd = 0.8
	Fx.ring(self, player.position, Color(0.4, 0.7, 1.0), 3.0)
	Fx.spark(self, player.position + Vector3(0, 0.5, 0), Color(0.5, 0.8, 1.0), 20, 5.0)
	player.position = Vector3(0.0, 0.0, msg_cp)
	if "_slide" in player:
		player._slide = Vector3.ZERO
	if "_kv" in player:
		player._kv = Vector3.ZERO
	fell.emit()


func _long_tick(delta: float) -> void:
	_fall_cd = maxf(_fall_cd - delta, 0.0)
	var pp: Vector3 = player.position
	# checkpoint
	for i in range(_cp + 1, _cps.size()):
		if pp.z < float(_cps[i]):
			_cp = i
			checkpoint.emit(i)
	# air di sisi kanan
	if pp.x > WATER_X and pp.y < 0.4:
		_fall(float(_cps[_cp]))
		return
	# kolam
	if pp.y < 0.35:
		for pt in _pits:
			if pp.z < float(pt[0]) and pp.z > float(pt[1]):
				var safe := false
				for st in _stones:
					if absf(pp.x - st.x) < 1.35 and absf(pp.z - st.y) < 1.35:
						safe = true
						break
				if not safe:
					_fall(float(_cps[_cp]))
					return
	# dinding geser
	for w in _walls:
		var node: Node3D = w[0]
		var half: float = (LANE - float(w[4]) * 0.5)
		node.position.x = sin(_t * float(w[2]) * 0.5 + float(w[3])) * half
		if absf(pp.z - float(w[1])) < 1.0 and absf(pp.x - node.position.x) < float(w[4]) * 0.5 and pp.y < 2.2:
			_hurt(12, Vector3(0, 0, 1))
			player.position.z = float(w[1]) + 1.6


func _process(delta: float) -> void:
	if player == null or _done:
		return
	_t += delta
	if not plain:
		_long_tick(delta)
	_hit_cd = maxf(_hit_cd - delta, 0.0)
	_lava_cd = maxf(_lava_cd - delta, 0.0)
	var pp: Vector3 = player.position
	for s in _spinners:
		var pv: Node3D = s[0]
		pv.rotation.y += float(s[1]) * delta
		var lp: Vector3 = pv.global_transform.affine_inverse() * pp
		if absf(lp.x) < 4.6 and absf(lp.z) < 0.6 and pp.y < 1.3:
			_hurt(10, pp - pv.global_position)
	for r in _rollers:
		var ball: Node3D = r[0]
		r[4] = float(r[4]) + float(r[2]) * float(r[3]) * delta
		var lim := 7.0 if not plain else 6.2
		if absf(float(r[4])) > lim:
			r[3] = -float(r[3])
			r[4] = clampf(float(r[4]), -lim, lim)
		ball.position.x = float(r[4])
		ball.rotation.z -= float(r[2]) * float(r[3]) * delta
		var d := Vector2(pp.x - ball.position.x, pp.z - ball.position.z)
		if d.length() < 1.5 and pp.y < 1.6:
			_hurt(12, Vector3(d.x, 0, d.y))
	if _lava_cd <= 0.0 and pp.y < 0.3:
		for lv in _lavas:
			var c: Vector2 = lv[0]
			if absf(pp.x - c.x) < float(lv[1]) and absf(pp.z - c.y) < float(lv[2]):
				_lava_cd = 0.5
				player.take_damage(5)
				break
	if pp.z < finish_z:
		_done = true
		finished.emit()


func _hurt(dmg: int, away: Vector3) -> void:
	if _hit_cd > 0.0:
		return
	_hit_cd = 0.9
	player.take_damage(dmg)
	away.y = 0.0
	if away.length() > 0.01:
		player.position += away.normalized() * 1.5
