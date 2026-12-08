extends Node3D
# Lintasan obstacle race: palang berputar, bola menggelinding, lava, garis finis.

signal finished

var player: Node3D
var plain := false
var _t := 0.0
var _spinners: Array = []   # [pivot, kecepatan]
var _rollers: Array = []    # [node, z, kecepatan, arah]
var _lavas: Array = []      # [pusat xz, setengah lebar x, setengah dalam z]
var _hit_cd := 0.0
var _lava_cd := 0.0
var _done := false
const FINISH_Z := -24.0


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


func _process(delta: float) -> void:
	if player == null or _done:
		return
	_t += delta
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
		if absf(float(r[4])) > 6.2:
			r[3] = -float(r[3])
			r[4] = clampf(float(r[4]), -6.2, 6.2)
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
	if pp.z < FINISH_Z:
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
