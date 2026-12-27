extends RefCounted
# Lobby salju + 10 biome gua berderet ke timur, disambung lorong (tanpa portal).
# Benda diam digabung jadi MultiMesh. Biome dibuat saat didekati dan dibuang saat jauh.

const Tex := preload("res://tex.gd")
const Items := preload("res://items.gd")

const CELL := 4.0
const FIRST := 40.0  # x awal biome pertama
const SPAN := 100.0  # panjang satu biome termasuk lorong
const CAVE_X := 36.0
const LOBBY := Rect2(-27, -27, 61, 54)
const ENTRY := Rect2(32, -4, 10, 8)
const SNOW := Color(0.93, 0.95, 1.0)

const WOOD := Color(0.6, 0.4, 0.22)
const DARKWOOD := Color(0.38, 0.24, 0.13)
const STONE := Color(0.62, 0.6, 0.62)
const LEAF := Color(0.24, 0.55, 0.22)

var root: Node3D
var solids: Array = []
var _batch := {}  # "tex|bentuk" -> [[transform, warna]]
var rng := RandomNumberGenerator.new()

func _init(parent: Node3D) -> void:
	root = parent
	rng.seed = 7

func build_lobby() -> Node3D:
	_batch = {}
	var node := _flush(func() -> void:
		put("dirt", Vector3(78, 1, 66), Vector3(3, -0.5, 0), SNOW)
		_village()
		_forge()
		_lobby_border())
	return node

# jalankan pengisi, lalu gabungkan semua kotaknya di bawah satu node
func _flush(fill: Callable) -> Node3D:
	_batch = {}
	var node := Node3D.new()
	root.add_child(node)
	_parent = node
	fill.call()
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
	return node

var _parent: Node3D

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
	put("plain", Vector3(2.0, 0.2, 2.0) * s, Vector3(x, 5.4 * s, z), SNOW, 0.5)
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
	_parent.add_child(label)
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
	_road(Vector2(9, 0), Vector2(36, 0), 3.2)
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
	_sign(9, 2.6, "GUA >")
	_sign(2.6, 9, "DESA BARA")
	for p in [[-24, 21], [-12, 23], [13, 23], [25, 19], [-24, -4], [-23, -21], [23, -21]]:
		_tree(p[0], p[1], rng.randf_range(0.9, 1.3), [Color(0.85, 0.35, 0.65), LEAF, Color(0.2, 0.45, 0.35)][rng.randi() % 3])
		solid(p[0], p[1], 0.8)
	# pohon natal
	for i in 5:
		var w := 3.2 - i * 0.6
		put("grass", Vector3(w, 0.9, w), Vector3(-9, 0.9 + i * 0.8, -3), Color(0.16, 0.45, 0.24), i * 0.5)
		put("glow", Vector3(0.18, 0.18, 0.18), Vector3(-9 + w / 2, 0.7 + i * 0.8, -3 + w / 4), [Color(1, 0.3, 0.25), Color(1, 0.85, 0.2), Color(0.35, 0.7, 1)][i % 3])
	put("glow", Vector3(0.5, 0.5, 0.5), Vector3(-9, 5.1, -3), Color(1.0, 0.9, 0.3), PI / 4)
	solid(-9, -3, 1.6)
	# orang salju
	for p in [[-5, 11], [12, -4]]:
		put("plain", Vector3(1.1, 0.9, 1.1), Vector3(p[0], 0.45, p[1]), SNOW)
		put("plain", Vector3(0.75, 0.7, 0.75), Vector3(p[0], 1.2, p[1]), SNOW)
		put("plain", Vector3(0.5, 0.45, 0.5), Vector3(p[0], 1.75, p[1]), SNOW)
		put("plain", Vector3(0.1, 0.1, 0.3), Vector3(p[0], 1.75, p[1] + 0.35), Color(1.0, 0.55, 0.1))
		solid(p[0], p[1], 0.7)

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

func _lobby_border() -> void:
	# tebing batu bersalju mengelilingi lobby, terbuka di timur ke gua
	for i in range(-30, 31, 6):
		for spot in [Vector3(i, 0, -31), Vector3(i, 0, 31), Vector3(-31, 0, i), Vector3(37, 0, i)]:
			if spot.x == 37 and absf(spot.z) < 8:
				continue
			var h := rng.randf_range(7, 15)
			put("rock", Vector3(7, h, 7), spot + Vector3(0, h / 2 - 1, 0), _shade(Color(0.6, 0.64, 0.72), 0.25), rng.randf_range(-0.2, 0.2))
			put("dirt", Vector3(7.3, 0.8, 7.3), spot + Vector3(0, h - 0.8, 0), SNOW)
	for z in [-6.5, 6.5]:
		put("rock", Vector3(6, 9, 5), Vector3(36, 4, z), Color(0.45, 0.45, 0.52))
		put("plank", Vector3(0.6, 4.6, 0.6), Vector3(33, 2.3, signf(z) * 3.9), DARKWOOD)
		solid(33, signf(z) * 3.9, 0.6)
	put("plank", Vector3(0.7, 0.7, 8.6), Vector3(33, 4.8, 0), DARKWOOD)
	var label := Label3D.new()
	label.text = "GUA"
	label.position = Vector3(32.6, 4.8, 0)
	label.rotation.y = -PI / 2
	label.font_size = 96
	label.outline_size = 24
	_parent.add_child(label)

# ---------- biome ----------

static func biome_at(x: float) -> int:
	return clampi(int(floor((x - FIRST) / SPAN)), 0, 9)

static func biome_x(b: int) -> float:
	return FIRST + b * SPAN

static var _cells := {}

# Denah biome dalam sel 4x4 m. Kolom 0..24, lorong di baris -1 dan 0.
static func cells(b: int) -> Dictionary:
	if _cells.has(b):
		return _cells[b]
	var rects: Array
	if b % 2 == 0:  # dua cabang lalu bertemu lagi
		rects = [Rect2i(0, -1, 5, 2), Rect2i(4, -5, 3, 10), Rect2i(6, -5, 12, 3), Rect2i(6, 2, 12, 3), Rect2i(17, -5, 3, 10), Rect2i(19, -1, 6, 2), Rect2i(10, -7, 5, 3), Rect2i(11, 4, 5, 3)]
	else:  # ruang besar bercabang banyak
		rects = [Rect2i(0, -1, 25, 2), Rect2i(3, -3, 8, 6), Rect2i(7, -7, 2, 5), Rect2i(7, -7, 9, 2), Rect2i(14, -7, 2, 7), Rect2i(9, 2, 2, 5), Rect2i(9, 5, 11, 2), Rect2i(18, 0, 2, 7), Rect2i(12, -5, 4, 3), Rect2i(13, 2, 4, 3)]
	var r := RandomNumberGenerator.new()
	r.seed = 100 + b
	if b / 2 % 2 == 1:  # cerminkan
		for i in rects.size():
			var q: Rect2i = rects[i]
			rects[i] = Rect2i(q.position.x, -q.position.y - q.size.y, q.size.x, q.size.y)
	for i in b / 2:  # ruang tambahan makin banyak
		var col := r.randi_range(5, 18)
		var up := r.randi() % 2 == 0
		rects.append(Rect2i(col, -7 if up else 0, 2, 7))
		rects.append(Rect2i(col - 1, -7 if up else 4, 4, 3))
	var out := {}
	for q in rects:
		for x in range(q.position.x, q.end.x):
			for z in range(q.position.y, q.end.y):
				if b < 9 or x < 22:
					out[Vector2i(x, z)] = true
	_cells[b] = out
	return out

static func walkable(p: Vector3) -> bool:
	var at := Vector2(p.x, p.z)
	if p.x < FIRST:
		return LOBBY.has_point(at) or ENTRY.has_point(at)
	var b := biome_at(p.x)
	var c := Vector2i(int(floor((p.x - biome_x(b)) / CELL)), int(floor(p.z / CELL)))
	return cells(b).has(c)

static func cell_center(b: int, c: Vector2i) -> Vector3:
	return Vector3(biome_x(b) + (c.x + 0.5) * CELL, 0, (c.y + 0.5) * CELL)

func build_biome(b: int) -> Node3D:
	rng.seed = 200 + b
	var info: Array = Items.BIOMES[b]
	var wall: Color = info[1]
	var open := cells(b)
	var x0 := biome_x(b)
	return _flush(func() -> void:
		put("dirt", Vector3(SPAN, 1, 68), Vector3(x0 + SPAN / 2, -0.5, 0), wall.darkened(0.25))
		for c in range(0, 25):
			for r in range(-9, 10):
				var cell := Vector2i(c, r)
				if open.has(cell):
					if rng.randf() < 0.07:  # kerikil
						put("rock", Vector3(0.6, 0.3, 0.5), cell_center(b, cell) + Vector3(rng.randf_range(-1.5, 1.5), 0.12, rng.randf_range(-1.5, 1.5)), _shade(wall, 0.3), rng.randf() * 3)
					continue
				var near := false
				for dx in [-1, 0, 1]:
					for dz in [-1, 0, 1]:
						near = near or open.has(cell + Vector2i(dx, dz))
				if not near:
					continue
				var p := cell_center(b, cell)
				var h := rng.randf_range(4.5, 7.5)
				put("rock", Vector3(CELL + 0.2, h, CELL + 0.2), p + Vector3(0, h / 2 - 0.2, 0), _shade(wall, 0.28))
				put("rock", Vector3(2.4, 1.6, 2.4), p + Vector3(rng.randf_range(-1, 1), h, rng.randf_range(-1, 1)), _shade(wall, 0.35), rng.randf() * 3)
		# kristal hias, obor, dan nama biome
		var keys: Array = open.keys()
		for i in 40:
			var cell: Vector2i = keys[rng.randi() % keys.size()]
			for d in [Vector2i(0, 1), Vector2i(0, -1)]:
				if not open.has(cell + d):
					var p := cell_center(b, cell) + Vector3(rng.randf_range(-1.5, 1.5), 0, d.y * 1.8)
					var col: Color = info[4 + i % 2][1]
					if i % 5 == 0:
						put("plank", Vector3(0.16, 0.9, 0.16), p + Vector3(0, 2.0, 0), DARKWOOD)
						put("glow", Vector3(0.3, 0.45, 0.3), p + Vector3(0, 2.65, 0), Color(1.0, 0.62, 0.18))
					else:
						put("glow", Vector3(0.22, rng.randf_range(0.5, 1.3), 0.22), p + Vector3(0, 0.4, 0), col, rng.randf(), "box", rng.randf_range(-0.5, 0.5))
		var label := Label3D.new()
		label.text = info[0]
		label.position = Vector3(x0 + 3, 4.6, 0)
		label.rotation.y = -PI / 2
		label.font_size = 96
		label.outline_size = 24
		label.modulate = info[4][1]
		_parent.add_child(label))
