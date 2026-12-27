extends RefCounted
# Dunia: desa, bengkel besar, hutan, tambang, gua di dalam gunung, rawa, ladang, danau, reruntuhan.
# Benda diam digabung jadi MultiMesh per wilayah supaya ringan.

const Tex := preload("res://tex.gd")

# area yang bisa diinjak (x, z, lebar, panjang)
const WALK: Array[Rect2] = [Rect2(-58, -58, 91, 100), Rect2(32, -3.6, 4, 7.2), Rect2(35, -10, 46, 20)]
const CAVE_X := 35.0

const WOOD := Color(0.6, 0.4, 0.22)
const DARKWOOD := Color(0.38, 0.24, 0.13)
const STONE := Color(0.62, 0.6, 0.62)
const LEAF := Color(0.24, 0.55, 0.22)

var root: Node3D
var solids: Array = []
var regions: Array = []  # {node, center, radius}
var _batch := {}  # "tex|bentuk" -> [[transform, warna]]
var rng := RandomNumberGenerator.new()

func _init(parent: Node3D) -> void:
	root = parent
	rng.seed = 7

func build() -> void:
	_ground()
	_region(Vector3.ZERO, 45, _village)
	_region(Vector3(0, 0, -9), 30, _forge)
	_region(Vector3(-38, 0, 0), 30, _forest)
	_region(Vector3(22, 0, 0), 24, _mine)
	_region(Vector3(58, 0, 0), 36, _cave)
	_region(Vector3(0, 0, -38), 30, _swamp)
	_region(Vector3(-32, 0, 28), 24, _farm)
	_region(Vector3(20, 0, 28), 22, _lake)
	_region(Vector3(-36, 0, -38), 22, _ruins)
	_region(Vector3(30, 0, -34), 26, _hills_ne)
	_region(Vector3.ZERO, 500, _border)

func _region(center: Vector3, radius: float, fill: Callable) -> void:
	_batch = {}
	fill.call()
	var node := Node3D.new()
	root.add_child(node)
	for key in _batch:
		var parts: PackedStringArray = key.split("|")
		var mesh: PrimitiveMesh
		if parts[1] == "prism":
			mesh = PrismMesh.new()
		else:
			mesh = BoxMesh.new()
		mesh.material = Tex.material(parts[0], Color.WHITE, true)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh
		var list: Array = _batch[key]
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i][0])
			mm.set_instance_color(i, list[i][1])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		node.add_child(mi)
	regions.append({"node": node, "center": center, "radius": radius})

func put(tex: String, size: Vector3, pos: Vector3, color: Color, yrot := 0.0, shape := "box", tilt := 0.0) -> void:
	var key := tex + "|" + shape
	if not _batch.has(key):
		_batch[key] = []
	var b := Basis.from_euler(Vector3(tilt, yrot, 0)) * Basis.from_scale(size)
	_batch[key].append([Transform3D(b, pos), color])

func solid(x: float, z: float, r: float) -> void:
	solids.append([Vector3(x, 0, z), r])

func _shade(c: Color, amount := 0.12) -> Color:
	return c.darkened(rng.randf() * amount)

func _ground() -> void:
	_batch = {}
	_region(Vector3.ZERO, 500, func() -> void:
		put("grass", Vector3(190, 1, 170), Vector3(10, -0.5, -6), Color(0.45, 0.72, 0.34)))

# jalan batu dengan batu pinggir
func _road(a: Vector2, b: Vector2, w: float, tex := "cobble", color := Color(0.78, 0.7, 0.56)) -> void:
	var d := b - a
	var mid := (a + b) / 2
	var yr := atan2(d.x, d.y)
	put(tex, Vector3(w, 0.06, d.length()), Vector3(mid.x, 0.02 + rng.randf() * 0.012, mid.y), color, yr)
	var side := Vector2(d.y, -d.x).normalized() * (w / 2 + 0.15)
	for i in int(d.length() / 1.4):
		for s in [-1.0, 1.0]:
			var p: Vector2 = a + d * ((i + 0.5) * 1.4 / d.length()) + side * s
			put("rock", Vector3(0.35, 0.22, 0.55) * rng.randf_range(0.7, 1.2), Vector3(p.x, 0.08, p.y), _shade(STONE, 0.25), yr + rng.randf_range(-0.4, 0.4))

func _tree(x: float, z: float, s := 1.0, leaf := LEAF) -> void:
	put("plank", Vector3(0.6, 2.6, 0.6) * s, Vector3(x, 1.3 * s, z), DARKWOOD, rng.randf())
	var c := _shade(leaf, 0.25)
	put("grass", Vector3(2.8, 1.3, 2.8) * s, Vector3(x, 3.0 * s, z), c, rng.randf())
	put("grass", Vector3(2.0, 1.1, 2.0) * s, Vector3(x, 4.1 * s, z), c.lightened(0.1), rng.randf())
	put("grass", Vector3(1.0, 0.8, 1.0) * s, Vector3(x, 4.95 * s, z), c.lightened(0.18), rng.randf())

func _tufts(area: Rect2, n: int) -> void:
	for i in n:
		var p := Vector3(rng.randf_range(area.position.x, area.end.x), 0, rng.randf_range(area.position.y, area.end.y))
		if i % 5 == 0:
			put("plain", Vector3(0.06, 0.3, 0.06), p + Vector3(0, 0.15, 0), Color(0.25, 0.55, 0.2))
			put("plain", Vector3(0.2, 0.14, 0.2), p + Vector3(0, 0.34, 0), [Color(1, 0.85, 0.2), Color(1, 0.45, 0.6), Color.WHITE, Color(0.55, 0.6, 1)][i % 4])
		elif i % 11 == 0:
			put("rock", Vector3(0.5, 0.3, 0.4), p + Vector3(0, 0.12, 0), _shade(STONE), rng.randf() * 3)
		else:
			for k in 3:
				put("plain", Vector3(0.07, 0.3 + 0.12 * k, 0.07), p + Vector3(k * 0.12 - 0.12, 0.16, 0), Color(0.3, 0.62, 0.22), 0.0, "box", (k - 1) * 0.25)

func _sign(x: float, z: float, text: String) -> void:
	put("plank", Vector3(0.18, 1.6, 0.18), Vector3(x, 0.8, z), DARKWOOD)
	put("plank", Vector3(2.4, 0.7, 0.12), Vector3(x, 1.65, z), WOOD)
	var label := Label3D.new()
	label.text = text
	label.position = Vector3(x, 1.65, z + 0.09)
	label.font_size = 48
	label.outline_size = 12
	root.add_child(label)
	solid(x, z, 0.4)

# rumah: pondasi batu, dinding bata, balok kayu, atap genteng, cerobong, pintu, jendela
func _house(x: float, z: float, wall: Color, roof: Color) -> void:
	var f := 1.0 if z < 0 else -1.0  # sisi depan menghadap alun-alun
	put("rock", Vector3(5.6, 0.5, 5.0), Vector3(x, 0.25, z), STONE)
	put("brick", Vector3(5.2, 3.0, 4.6), Vector3(x, 2.0, z), wall)
	for dx in [-2.62, 2.62]:
		for dz in [-2.32, 2.32]:
			put("plank", Vector3(0.28, 3.1, 0.28), Vector3(x + dx, 2.05, z + dz), DARKWOOD)
	put("plank", Vector3(5.5, 0.24, 4.9), Vector3(x, 3.55, z), DARKWOOD)
	put("tile", Vector3(6.2, 2.4, 5.6), Vector3(x, 4.85, z), roof, 0.0, "prism")
	put("plank", Vector3(0.25, 0.2, 5.8), Vector3(x, 6.08, z), DARKWOOD)
	put("brick", Vector3(0.7, 2.2, 0.7), Vector3(x + 1.7, 5.2, z - 0.8), Color(0.7, 0.45, 0.38))
	put("rock", Vector3(0.95, 0.2, 0.95), Vector3(x + 1.7, 6.35, z - 0.8), STONE)
	var front := z + f * 2.34
	put("plank", Vector3(1.4, 2.3, 0.12), Vector3(x, 1.65, front), DARKWOOD)
	put("plank", Vector3(1.1, 2.1, 0.14), Vector3(x, 1.55, front + f * 0.02), WOOD)
	put("glow", Vector3(0.12, 0.12, 0.08), Vector3(x + 0.35, 1.55, front + f * 0.1), Color(1, 0.8, 0.3))
	put("rock", Vector3(1.8, 0.25, 0.8), Vector3(x, 0.12, front + f * 0.5), STONE)
	for dx in [-1.65, 1.65]:
		put("plank", Vector3(1.15, 1.15, 0.1), Vector3(x + dx, 2.1, front), DARKWOOD)
		put("glow", Vector3(0.9, 0.9, 0.12), Vector3(x + dx, 2.1, front + f * 0.01), Color(0.62, 0.84, 0.95))
		put("plank", Vector3(0.08, 0.95, 0.14), Vector3(x + dx, 2.1, front + f * 0.02), DARKWOOD)
		put("plank", Vector3(0.95, 0.08, 0.14), Vector3(x + dx, 2.1, front + f * 0.02), DARKWOOD)
		put("plank", Vector3(1.2, 0.3, 0.35), Vector3(x + dx, 1.35, front + f * 0.15), WOOD)
		for k in 4:
			put("plain", Vector3(0.18, 0.2, 0.18), Vector3(x + dx - 0.4 + k * 0.27, 1.58, front + f * 0.18), [Color(1, 0.4, 0.45), Color(1, 0.85, 0.25)][k % 2])
	solid(x - 1.3, z, 2.6)
	solid(x + 1.3, z, 2.6)

func _lamp(x: float, z: float) -> void:
	put("rock", Vector3(0.5, 0.3, 0.5), Vector3(x, 0.15, z), STONE)
	put("plank", Vector3(0.18, 2.6, 0.18), Vector3(x, 1.5, z), DARKWOOD)
	put("glow", Vector3(0.34, 0.42, 0.34), Vector3(x, 3.0, z), Color(1.0, 0.82, 0.4))
	put("plank", Vector3(0.55, 0.12, 0.55), Vector3(x, 3.28, z), DARKWOOD)
	solid(x, z, 0.35)

func _barrel(x: float, z: float) -> void:
	put("plank", Vector3(0.8, 1.0, 0.8), Vector3(x, 0.5, z), WOOD)
	put("plank", Vector3(0.8, 0.98, 0.8), Vector3(x, 0.5, z), WOOD, PI / 4)
	for y in [0.2, 0.8]:
		put("plain", Vector3(0.95, 0.1, 0.95), Vector3(x, y, z), Color(0.25, 0.25, 0.28), PI / 8)
	solid(x, z, 0.55)

func _village() -> void:
	put("cobble", Vector3(18, 0.08, 14), Vector3(0, 0.03, -1), Color(0.72, 0.68, 0.62))
	_road(Vector2(-9, 0), Vector2(-28, 0), 3.2)
	_road(Vector2(9, 0), Vector2(33, 0), 3.2)
	# jalan ke rawa memutari bengkel
	_road(Vector2(11, -1), Vector2(11, -18), 2.6)
	_road(Vector2(11, -18), Vector2(0, -28), 2.6)
	_road(Vector2(0, 6), Vector2(0, 26), 3.2)
	_house(-15, 9, Color(0.93, 0.83, 0.66), Color(0.75, 0.28, 0.22))
	_house(-7, 15, Color(0.8, 0.84, 0.9), Color(0.25, 0.42, 0.7))
	_house(8, 15, Color(0.92, 0.72, 0.6), Color(0.3, 0.55, 0.32))
	_house(16, 9, Color(0.86, 0.86, 0.78), Color(0.55, 0.35, 0.62))
	_house(-16, -10, Color(0.85, 0.7, 0.55), Color(0.3, 0.5, 0.55))
	_house(16, -10, Color(0.95, 0.9, 0.75), Color(0.8, 0.5, 0.2))
	# sumur
	for i in 8:
		var a := TAU * i / 8
		put("rock", Vector3(0.75, 0.9, 0.35), Vector3(-6 + sin(a) * 1.05, 0.45, 4 + cos(a) * 1.05), _shade(STONE), a)
	put("glow", Vector3(1.6, 0.1, 1.6), Vector3(-6, 0.55, 4), Color(0.25, 0.55, 0.85))
	for dx in [-1.2, 1.2]:
		put("plank", Vector3(0.18, 2.6, 0.18), Vector3(-6 + dx, 1.3, 4), DARKWOOD)
	put("tile", Vector3(3.2, 1.0, 2.4), Vector3(-6, 3.0, 4), Color(0.75, 0.3, 0.22), 0.0, "prism")
	solid(-6, 4, 1.5)
	# lapak pasar
	for s in [[6.5, 4.5, Color(0.85, 0.25, 0.2)], [10.0, 4.5, Color(0.2, 0.45, 0.8)]]:
		put("plank", Vector3(2.6, 0.9, 1.1), Vector3(s[0], 0.45, s[1]), WOOD)
		for dx in [-1.2, 1.2]:
			put("plank", Vector3(0.14, 2.6, 0.14), Vector3(s[0] + dx, 1.3, s[1] + 0.5), DARKWOOD)
		for k in 6:
			put("plain", Vector3(0.46, 0.12, 1.7), Vector3(s[0] - 1.15 + k * 0.46, 2.65, s[1]), s[2] if k % 2 == 0 else Color.WHITE, 0.0, "box", -0.15)
		for k in 7:
			put("plain", Vector3(0.26, 0.26, 0.26), Vector3(s[0] - 1.0 + k * 0.32, 1.02, s[1] - 0.15), [Color(0.9, 0.2, 0.15), Color(0.95, 0.7, 0.1), Color(0.4, 0.75, 0.2)][k % 3])
		solid(s[0] - 0.7, s[1], 0.9)
		solid(s[0] + 0.7, s[1], 0.9)
	for p in [[-8.5, -6], [8.5, -6], [-8.5, 5.5], [3.0, 5.5], [-2.2, 19], [2.2, -19]]:
		_lamp(p[0], p[1])
	for p in [[-11.5, 6], [-10.6, 6.8], [12.5, 6], [-12.5, -7], [13, -7]]:
		_barrel(p[0], p[1])
	_sign(-8, 2.6, "< HUTAN")
	_sign(8, 2.6, "TAMBANG >")
	_sign(13, -17, "RAWA")
	_sign(2.6, 9, "DESA BARA")
	for x in [-24, -12, 12, 24]:
		_tree(x, 21 + rng.randf_range(-2, 2))
		solid(x, 21, 0.8)
	_tufts(Rect2(-27, 6, 22, 20), 90)
	_tufts(Rect2(5, 6, 22, 20), 90)
	_tufts(Rect2(-27, -26, 20, 16), 70)
	_tufts(Rect2(7, -26, 20, 16), 70)

# bengkel besar: lantai batu, dinding belakang, tungku, meja cetak, landasan, bak air, rak senjata
func _forge() -> void:
	put("cobble", Vector3(18, 0.1, 9), Vector3(0, 0.05, -10), Color(0.55, 0.5, 0.5))
	put("brick", Vector3(18, 4.6, 0.6), Vector3(0, 2.3, -14.6), Color(0.66, 0.42, 0.34))
	for x in [-9.0, -3.0, 3.0, 9.0]:
		for z in [-14.2, -5.8]:
			put("plank", Vector3(0.45, 5.0, 0.45), Vector3(x, 2.5, z), DARKWOOD)
			solid(x, z, 0.5)
		put("plank", Vector3(0.35, 0.35, 9.0), Vector3(x, 5.0, -10), DARKWOOD)
	put("plank", Vector3(19, 0.35, 0.35), Vector3(0, 4.9, -5.8), DARKWOOD)
	put("tile", Vector3(20, 0.4, 6.2), Vector3(0, 5.9, -12), Color(0.68, 0.25, 0.18), 0.0, "box", 0.28)
	for x in range(-8, 9, 2):
		solid(x, -14.4, 1.2)
	# tungku
	put("brick", Vector3(3.4, 2.2, 2.0), Vector3(-5, 1.1, -12.8), Color(0.55, 0.5, 0.52))
	put("plain", Vector3(1.8, 1.1, 0.12), Vector3(-5, 0.95, -11.78), Color(0.08, 0.04, 0.03))
	put("glow", Vector3(1.4, 0.45, 0.14), Vector3(-5, 0.65, -11.76), Color(1.0, 0.45, 0.08))
	put("brick", Vector3(2.2, 1.0, 1.6), Vector3(-5, 2.7, -13), Color(0.5, 0.45, 0.48))
	put("brick", Vector3(1.1, 5.0, 1.1), Vector3(-5, 5.4, -13.2), Color(0.45, 0.4, 0.42))
	solid(-5, -12.8, 1.9)
	# meja cetak
	put("plank", Vector3(2.0, 0.2, 1.2), Vector3(-1.4, 0.95, -12.4), WOOD)
	for dx in [-0.85, 0.85]:
		put("plank", Vector3(0.2, 0.9, 1.0), Vector3(-1.4 + dx, 0.45, -12.4), DARKWOOD)
	solid(-1.4, -12.4, 1.1)
	# landasan di atas tunggul
	put("plank", Vector3(0.9, 0.6, 0.9), Vector3(2.4, 0.3, -9), DARKWOOD, 0.4)
	put("plain", Vector3(0.55, 0.3, 0.45), Vector3(2.4, 0.72, -9), Color(0.16, 0.16, 0.19))
	put("plain", Vector3(1.35, 0.24, 0.62), Vector3(2.4, 0.98, -9), Color(0.3, 0.31, 0.36))
	put("plain", Vector3(0.45, 0.16, 0.34), Vector3(3.25, 0.98, -9), Color(0.26, 0.27, 0.32))
	solid(2.4, -9, 0.9)
	# bak air
	put("plank", Vector3(1.8, 0.8, 1.1), Vector3(5.6, 0.4, -11.5), DARKWOOD)
	put("glow", Vector3(1.55, 0.1, 0.85), Vector3(5.6, 0.79, -11.5), Color(0.3, 0.6, 0.9))
	solid(5.6, -11.5, 1.1)
	# rak senjata dan peti
	put("plank", Vector3(3.4, 0.2, 0.2), Vector3(3.6, 2.6, -14.2), DARKWOOD)
	for k in 5:
		var x := 2.4 + k * 0.6
		put("plain", Vector3(0.14, 1.5, 0.06), Vector3(x, 1.8, -14.15), [Color(0.75, 0.78, 0.82), Color(0.85, 0.62, 0.48), Color(1.0, 0.82, 0.2)][k % 3])
		put("plank", Vector3(0.4, 0.14, 0.12), Vector3(x, 2.55, -14.14), WOOD)
	for p in [Vector3(7.4, 0.45, -13.4), Vector3(8.2, 0.45, -12.4), Vector3(7.6, 1.3, -13.2)]:
		put("plank", Vector3(0.9, 0.9, 0.9), p, _shade(WOOD), rng.randf())
	solid(7.8, -13, 1.1)
	_barrel(-8, -12.6)
	_barrel(-7.8, -11.4)

func _forest() -> void:
	_road(Vector2(-28, 0), Vector2(-50, 4), 2.6, "dirt", Color(0.66, 0.52, 0.34))
	for i in 130:
		var p := Vector2(rng.randf_range(-57, -24), rng.randf_range(-24, 20))
		if p.distance_to(Vector2(-35, 0)) < 9 or absf(p.y - 2) < 3.5:
			continue
		_tree(p.x, p.y, rng.randf_range(0.9, 1.6))
		solid(p.x, p.y, 0.7)
	for p in [[-31, 9], [-42, -9], [-48, 10]]:
		put("plank", Vector3(3.0, 0.7, 0.7), Vector3(p[0], 0.35, p[1]), DARKWOOD, rng.randf() * 3)
		solid(p[0], p[1], 1.0)
	for i in 30:
		var p := Vector3(rng.randf_range(-52, -26), 0, rng.randf_range(-18, 16))
		put("plain", Vector3(0.12, 0.25, 0.12), p + Vector3(0, 0.12, 0), Color(0.95, 0.92, 0.85))
		put("plain", Vector3(0.36, 0.16, 0.36), p + Vector3(0, 0.3, 0), Color(0.85, 0.2, 0.18))
	_tufts(Rect2(-56, -24, 32, 44), 220)

func _mine() -> void:
	put("dirt", Vector3(20, 0.05, 22), Vector3(22, 0.012, 0), Color(0.6, 0.55, 0.5))
	# rel dan gerobak tambang
	for i in 24:
		put("plank", Vector3(0.3, 0.08, 1.4), Vector3(12 + i * 0.9, 0.08, -5), DARKWOOD)
	for z in [-5.45, -4.55]:
		put("plain", Vector3(22, 0.1, 0.1), Vector3(22.3, 0.16, z), Color(0.35, 0.33, 0.36))
	put("plank", Vector3(1.8, 0.9, 1.2), Vector3(25, 0.85, -5), WOOD)
	put("rock", Vector3(1.5, 0.4, 0.95), Vector3(25, 1.4, -5), Color(0.75, 0.55, 0.42))
	for dx in [-0.6, 0.6]:
		for dz in [-0.65, 0.65]:
			put("plain", Vector3(0.45, 0.45, 0.14), Vector3(25 + dx, 0.38, -5 + dz), Color(0.2, 0.2, 0.22))
	solid(25, -5, 1.2)
	for i in 40:
		var side := 1.0 if i % 2 == 0 else -1.0
		var p := Vector3(rng.randf_range(11, 31), 0, side * rng.randf_range(11.5, 15))
		var s := rng.randf_range(1.2, 3.2)
		put("rock", Vector3(s, s * 0.8, s), p + Vector3(0, s * 0.3, 0), _shade(STONE, 0.3), rng.randf() * 3)
		solid(p.x, p.z, s * 0.6)

# gua di dalam gunung, langsung jalan masuk
func _cave() -> void:
	var rock := Color(0.46, 0.4, 0.46)
	put("rock", Vector3(48, 0.1, 21), Vector3(58.5, 0.0, 0), Color(0.36, 0.3, 0.36))
	put("dirt", Vector3(12, 0.08, 7), Vector3(38, 0.04, 0), Color(0.5, 0.42, 0.38))
	# dinding samping dan belakang, berlapis
	for i in range(0, 48, 3):
		var x := 36.0 + i
		for side in [-1.0, 1.0]:
			put("rock", Vector3(3.4, rng.randf_range(5, 7), 3.0), Vector3(x, 2.8, side * 12.2), _shade(rock, 0.3), rng.randf_range(-0.2, 0.2))
			put("rock", Vector3(2.0, rng.randf_range(1, 2.4), 1.6), Vector3(x + 1, 0.7, side * 10.9), _shade(rock, 0.2), rng.randf() * 3)
			put("rock", Vector3(5, rng.randf_range(8, 14), 7), Vector3(x, 4, side * 17), _shade(rock, 0.35), rng.randf_range(-0.3, 0.3))
			put("rock", Vector3(0.8, rng.randf_range(1.5, 3), 0.8), Vector3(x, 6.2, side * 10.8), _shade(rock, 0.2), rng.randf(), "prism", PI)
	for z in range(-12, 13, 4):
		put("rock", Vector3(4, rng.randf_range(7, 11), 4.6), Vector3(84, 4, z), _shade(rock, 0.3), rng.randf_range(-0.2, 0.2))
	# mulut gua: tebing kiri, kanan, dan lengkungan
	for side in [-1.0, 1.0]:
		for k in 4:
			put("rock", Vector3(3.5, 8 - k, 3.2), Vector3(34.6 + rng.randf(), 3.2, side * (5.4 + k * 2.6)), _shade(STONE, 0.35), rng.randf_range(-0.3, 0.3))
		put("plank", Vector3(0.6, 4.6, 0.6), Vector3(33.6, 2.3, side * 3.7), DARKWOOD)
		solid(33.6, side * 3.9, 0.6)
	put("plank", Vector3(0.7, 0.7, 8.4), Vector3(33.6, 4.9, 0), DARKWOOD)
	put("rock", Vector3(3.6, 3.0, 9.0), Vector3(35, 7.0, 0), _shade(STONE, 0.3))
	var label := Label3D.new()
	label.text = "GUA BARA"
	label.position = Vector3(33.2, 4.9, 0)
	label.rotation.y = -PI / 2
	label.font_size = 96
	label.outline_size = 24
	label.modulate = Color(1.0, 0.6, 0.25)
	root.add_child(label)
	# obor, kristal, stalagmit
	for x in range(38, 82, 7):
		for side in [-1.0, 1.0]:
			put("plank", Vector3(0.16, 0.9, 0.16), Vector3(x, 2.2, side * 10.4), DARKWOOD)
			put("glow", Vector3(0.3, 0.45, 0.3), Vector3(x, 2.85, side * 10.4), Color(1.0, 0.58, 0.14))
	for i in 34:
		var x := rng.randf_range(44, 81)
		var z := (1.0 if i % 2 else -1.0) * rng.randf_range(9.2, 10.4)
		var c := Color(0.55, 0.85, 1.0) if x < 66 else Color(1.0, 0.45, 0.2)
		put("glow", Vector3(0.25, rng.randf_range(0.5, 1.4), 0.25), Vector3(x, 0.4, z), c, rng.randf(), "box", rng.randf_range(-0.5, 0.5))
	for i in 26:
		var p := Vector3(rng.randf_range(38, 80), 0.6, (1.0 if i % 2 else -1.0) * rng.randf_range(8, 9.6))
		put("rock", Vector3(0.7, rng.randf_range(0.8, 2.0), 0.7), p, _shade(rock), rng.randf(), "prism")
	# arena boss
	put("brick", Vector3(13, 0.1, 15), Vector3(74, 0.08, 0), Color(0.6, 0.26, 0.2))
	for z in [-7.0, 7.0]:
		for x in [68.0, 80.0]:
			put("rock", Vector3(1.2, 4.5, 1.2), Vector3(x, 2.2, z), Color(0.35, 0.22, 0.22))
			put("glow", Vector3(0.8, 0.5, 0.8), Vector3(x, 4.7, z), Color(1.0, 0.4, 0.06))
			solid(x, z, 0.8)

func _swamp() -> void:
	put("dirt", Vector3(34, 0.05, 24), Vector3(0, 0.014, -40), Color(0.34, 0.42, 0.24))
	for i in 9:
		var p := Vector3(rng.randf_range(-15, 15), 0.05, rng.randf_range(-50, -30))
		put("glow", Vector3(rng.randf_range(2, 5), 0.04, rng.randf_range(2, 4)), p, Color(0.2, 0.42, 0.34), rng.randf() * 3)
	for i in 130:
		var p := Vector3(rng.randf_range(-18, 18), 0, rng.randf_range(-53, -28))
		put("plain", Vector3(0.08, rng.randf_range(0.6, 1.3), 0.08), p + Vector3(0, 0.4, 0), Color(0.45, 0.55, 0.2))
	for p in [[-16, -32], [15, -30], [-18, -48], [17, -46], [6, -53]]:
		put("plank", Vector3(0.6, 3.6, 0.6), Vector3(p[0], 1.8, p[1]), Color(0.3, 0.26, 0.2))
		for k in 3:
			put("plank", Vector3(1.6, 0.2, 0.2), Vector3(p[0] + 0.5, 2.0 + k * 0.6, p[1]), Color(0.3, 0.26, 0.2), k * 2.1, "box")
		solid(p[0], p[1], 0.6)

func _farm() -> void:
	for row in 7:
		var z := 18.0 + row * 3.0
		put("dirt", Vector3(18, 0.12, 1.6), Vector3(-34, 0.06, z), Color(0.55, 0.38, 0.24))
		for i in 20:
			var p := Vector3(-42.5 + i * 0.9, 0, z)
			put("plain", Vector3(0.1, 0.7, 0.1), p + Vector3(0, 0.45, 0), Color(0.85, 0.72, 0.25))
			put("plain", Vector3(0.22, 0.3, 0.22), p + Vector3(0, 0.9, 0), Color(0.95, 0.8, 0.3))
	_house(-18, 32, Color(0.9, 0.8, 0.6), Color(0.6, 0.45, 0.2))
	for p in [[-22, 24], [-20.5, 23], [-21, 25.4]]:
		put("grass", Vector3(1.6, 1.2, 1.2), Vector3(p[0], 0.6, p[1]), Color(0.92, 0.78, 0.35), rng.randf())
		solid(p[0], p[1], 0.9)
	_road(Vector2(0, 20), Vector2(-20, 27), 2.4, "dirt", Color(0.66, 0.52, 0.34))

func _lake() -> void:
	put("dirt", Vector3(24, 0.05, 20), Vector3(20, 0.016, 29), Color(0.85, 0.76, 0.52))
	put("glow", Vector3(19, 0.06, 15), Vector3(20, 0.05, 29), Color(0.24, 0.55, 0.82))
	for i in 40:
		put("glow", Vector3(rng.randf_range(0.5, 1.4), 0.02, 0.12), Vector3(rng.randf_range(12, 28), 0.09, rng.randf_range(23, 35)), Color(0.55, 0.8, 0.95))
	# dermaga
	for i in 9:
		put("plank", Vector3(2.4, 0.16, 0.8), Vector3(20, 0.25, 21 + i * 0.85), WOOD)
	for i in 30:
		var a := TAU * i / 30
		put("rock", Vector3(1.3, 0.6, 0.9), Vector3(20 + sin(a) * 10.6, 0.2, 29 + cos(a) * 8.6), _shade(STONE, 0.25), a)
	for x in range(11, 30, 3):
		solid(x, 27.5, 2.0)
		solid(x, 31.5, 2.0)
	_tree(33, 22, 1.3)
	_tree(33, 36, 1.1)

func _ruins() -> void:
	put("cobble", Vector3(16, 0.08, 16), Vector3(-36, 0.03, -38), Color(0.55, 0.58, 0.5))
	for i in 8:
		var a := TAU * i / 8
		var p := Vector3(-36 + sin(a) * 6.5, 0, -38 + cos(a) * 6.5)
		var h := rng.randf_range(1.5, 5.0)
		put("brick", Vector3(1.1, h, 1.1), p + Vector3(0, h / 2, 0), Color(0.72, 0.72, 0.66))
		put("rock", Vector3(1.5, 0.35, 1.5), p + Vector3(0, h + 0.15, 0), STONE)
		solid(p.x, p.z, 0.8)
	put("rock", Vector3(2.4, 0.8, 2.4), Vector3(-36, 0.4, -38), STONE, PI / 4)
	put("glow", Vector3(0.6, 1.6, 0.6), Vector3(-36, 1.9, -38), Color(0.55, 0.95, 0.85), PI / 4)
	solid(-36, -38, 1.5)
	_road(Vector2(0, -24), Vector2(-30, -36), 2.4, "dirt", Color(0.6, 0.5, 0.34))
	_tufts(Rect2(-50, -52, 28, 28), 120)

func _hills_ne() -> void:
	for i in 40:
		var x := rng.randf_range(20, 54)
		var z := rng.randf_range(-54, -22)
		_tree(x, z, rng.randf_range(0.8, 1.4), Color(0.2, 0.46, 0.3))
		if x < 33:
			solid(x, z, 0.7)
	_tufts(Rect2(8, -52, 24, 26), 80)

func _border() -> void:
	# gunung mengelilingi dunia
	for i in 60:
		var a := TAU * i / 60.0
		var p := Vector3(10 + sin(a) * 88, 0, -6 + cos(a) * 78)
		var h := rng.randf_range(9, 24)
		put("rock", Vector3(13, h, 13), p + Vector3(0, h / 2 - 1, 0), _shade(Color(0.52, 0.58, 0.55), 0.3), a)
		put("grass", Vector3(8, 2.5, 8), p + Vector3(0, h - 0.4, 0), _shade(Color(0.45, 0.65, 0.4)), a + 0.4)
