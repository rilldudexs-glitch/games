extends Node
# Efek suara dibuat lewat kode (tanpa file audio) dan jejak tebasan pedang.

const RATE := 22050
# nama -> [lama detik, nada awal, nada akhir, porsi desis 0..1, keras, lonjakan (0 = langsung keras)]
const SOUNDS := {
	"swish": [0.2, 900.0, 2600.0, 1.0, 0.5, 0.45],
	"swish_big": [0.36, 350.0, 2200.0, 1.0, 0.7, 0.5],
	"hit": [0.16, 190.0, 60.0, 0.45, 0.85, 0.0],
	"slam": [0.34, 130.0, 35.0, 0.4, 1.0, 0.0],
	"clink": [0.14, 1900.0, 1500.0, 0.12, 0.45, 0.0],
	"crumble": [0.4, 500.0, 90.0, 0.85, 0.7, 0.0],
	"kill": [0.34, 620.0, 110.0, 0.2, 0.6, 0.0],
	"hurt": [0.22, 260.0, 90.0, 0.3, 0.7, 0.0],
	"dash": [0.2, 1400.0, 300.0, 1.0, 0.4, 0.2],
	"pickup": [0.18, 700.0, 1400.0, 0.0, 0.35, 0.1],
	"click": [0.06, 900.0, 700.0, 0.0, 0.3, 0.0],
	"anvil": [0.9, 1250.0, 1235.0, 0.04, 0.6, 0.004],
}

var streams := {}
var players: Array[AudioStreamPlayer] = []
var turn := 0

var _trail := MeshInstance3D.new()
var _marks: Array = []  # [pangkal, ujung, umur]

func _init() -> void:
	for id in SOUNDS:
		streams[id] = _make(id)
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	_trail.mesh = ImmediateMesh.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	_trail.material_override = m
	add_child(_trail)

func play(id: String, pitch := 1.0) -> void:
	var p := players[turn]
	turn = (turn + 1) % players.size()
	p.stream = streams[id]
	p.pitch_scale = pitch * randf_range(0.92, 1.08)  # tidak terdengar berulang persis
	p.play()

func _make(id: String) -> AudioStreamWAV:
	var d: Array = SOUNDS[id]
	var count := int(d[0] * RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = id.hash()
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	var low := 0.0
	var band := 0.0
	for i in count:
		var k := float(i) / count
		var freq: float = d[1] * pow(d[2] / d[1], k)
		phase += TAU * freq / RATE
		# desis disaring di sekitar nada, jadi terdengar seperti angin atau batu
		var f := 2.0 * sin(PI * minf(freq, 3500.0) / RATE)
		low += f * band
		band += f * (rng.randf_range(-1.0, 1.0) - low - 0.7 * band)
		var sample := lerpf(sin(phase), clampf(band, -1.0, 1.0), d[3])
		var rise: float = d[5]
		var env := k / rise if k < rise else pow(1.0 - (k - rise) / (1.0 - rise), 2.0)
		env *= minf(1.0, i / 40.0)
		data.encode_s16(i * 2, int(clampf(sample * env * d[4], -1.0, 1.0) * 32000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav

# blade: node pemegang pedang, atau null saat tidak menebas. center: posisi pemain.
func trail(blade: Node3D, center: Vector3, delta: float) -> void:
	for m in _marks:
		m[2] += delta
	_marks = _marks.filter(func(m: Array) -> bool: return m[2] < 0.16)
	if blade:
		var a := blade.global_transform * Vector3(0, 0, 0.45)
		var b := blade.global_transform * Vector3(0, 0, 1.75)
		if not _marks.is_empty() and _marks[-1][2] <= delta * 1.5:
			var last: Array = _marks[-1]
			for i in range(1, 6):  # isi celah antar frame mengikuti busur, bukan garis lurus
				var t := i / 6.0
				_marks.append([_arc(center, last[0], a, t), _arc(center, last[1], b, t), delta * (1.0 - t)])
		_marks.append([a, b, 0.0])
	var mesh: ImmediateMesh = _trail.mesh
	mesh.clear_surfaces()
	if _marks.size() < 2:
		return
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in _marks.size() - 1:
		var p := _slice(_marks[i])
		var q := _slice(_marks[i + 1])
		for j in BANDS.size() - 1:
			for v: Array in [p[j], p[j + 1], q[j], q[j], p[j + 1], q[j + 1]]:
				mesh.surface_set_color(v[1])
				mesh.surface_add_vertex(v[0])
	mesh.surface_end()

# [posisi dari pangkal ke ujung, warna]: inti hitam, pinggir luar putih
const BANDS := [[0.0, Color(0, 0, 0, 0)], [0.4, Color(0, 0, 0, 0.9)], [0.72, Color(0, 0, 0, 0.9)], [0.78, Color(1, 1, 1, 1)], [1.0, Color(1, 1, 1, 0.95)]]

# satu irisan jejak; makin tua makin sempit, jadi ekornya meruncing lalu hilang
func _slice(m: Array) -> Array:
	var k := clampf(1.0 - m[2] / 0.16, 0.0, 1.0)
	var inner: Vector3 = m[1].lerp(m[0], k)
	return BANDS.map(func(band: Array) -> Array:
		var c: Color = band[1]
		return [inner.lerp(m[1], band[0]), Color(c, c.a * minf(1.0, k * 2.0))])

static func _arc(center: Vector3, a: Vector3, b: Vector3, t: float) -> Vector3:
	var u := a - center
	var v := b - center
	var angle := lerp_angle(atan2(u.x, u.z), atan2(v.x, v.z), t)
	var r := lerpf(Vector2(u.x, u.z).length(), Vector2(v.x, v.z).length(), t)
	return center + Vector3(sin(angle) * r, lerpf(u.y, v.y, t), cos(angle) * r)

# percikan di titik kena tebas: garis-garis terang yang melesat lalu hilang
func spark(at: Vector3, color: Color, big: bool) -> void:
	for i in (12 if big else 7):
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.05, 0.05, randf_range(0.4, 0.9) * (1.5 if big else 1.0))
		var n := MeshInstance3D.new()
		n.mesh = mesh
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = color.lerp(Color.WHITE, randf())
		n.material_override = m
		add_child(n)
		var dir := Vector3(randf_range(-1, 1), randf_range(-0.6, 1), randf_range(-1, 1)).normalized()
		n.look_at_from_position(at, at + dir)
		var tw := n.create_tween().set_parallel()
		tw.tween_property(n, "position", at + dir * (2.4 if big else 1.5), 0.16).set_ease(Tween.EASE_OUT)
		tw.tween_property(n, "scale", Vector3(0.1, 0.1, 0.1), 0.16).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(n.queue_free)
