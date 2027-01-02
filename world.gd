extends RefCounted
# Lobby salju + 10 biome gua berderet ke timur, disambung lorong (tanpa portal).
# Benda diam digabung jadi MultiMesh. Biome dibuat saat didekati dan dibuang saat jauh.

const Tex := preload("res://tex.gd")
const Items := preload("res://items.gd")
const Caves := preload("res://caves.gd")

const CELL := 4.0
const FIRST := 40.0  # x awal biome pertama
const SPAN := 200.0  # panjang satu biome termasuk lorong
const COLS := 50  # SPAN / CELL
const CHUNK := 8  # sel per potongan gambar
const CAVE_X := 36.0
const LOBBY := Rect2(-96, -48, 130, 96)
# [x, z] toko di jalan pertokoan; rumahnya dibangun di sini, penjualnya di main.gd
const STALLS := [[-34, -9.6], [-34, 9.4], [-43, -9.0], [-43, 10.0], [-57, -10.2], [-57, 9.2]]
const BRIDGES := [0.0, -50.0]
const ENTRY := Rect2(32, -4, 10, 8)
const SNOW := Color(0.93, 0.95, 1.0)
const ISLE := Rect2(-232, -32, 64, 64)  # Pulau Langit, didatangi lewat menu
const RIVER := Rect2(-97, 19.5, 131, 4.0)

const WOOD := Color(0.6, 0.4, 0.22)
const DARKWOOD := Color(0.38, 0.24, 0.13)
const STONE := Color(0.62, 0.6, 0.62)
const LEAF := Color(0.24, 0.55, 0.22)

var root: Node3D
var solids: Array = []
var buildings: Array[AABB] = []  # rumah dan menara, supaya kamera tidak masuk ke dalamnya
var _xf := Transform3D()  # memutar satu rumah utuh
var _batch := {}  # "tex|bentuk" -> [[transform, warna]]
var _roads: Array = []  # [a, b, lebar], supaya rumput tidak tumbuh di jalan
var rng := RandomNumberGenerator.new()

func _init(parent: Node3D) -> void:
	root = parent
	rng.seed = 7

func build_lobby() -> Node3D:
	_batch = {}
	var node := _flush(func() -> void:
		put("dirt", Vector3(140, 1, 108), Vector3(-30, -0.5, 0), SNOW)
		_village()
		_district()
		_forge()
		_river()
		_forge_grand()
		_lobby_border()
		_lobby_scatter())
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
		elif parts[1] == "cone" or parts[1] == "drum":  # limas segi empat / silinder segi delapan
			var round_mesh := CylinderMesh.new()
			round_mesh.radial_segments = 4 if parts[1] == "cone" else 8
			round_mesh.rings = 0
			round_mesh.height = 1.0
			round_mesh.bottom_radius = 0.707 if parts[1] == "cone" else 0.5
			round_mesh.top_radius = 0.0 if parts[1] == "cone" else 0.5
			mesh = round_mesh
		else:
			mesh = BoxMesh.new()
		var tex := "plain" if parts[0] == "deco" else parts[0]
		mesh.material = Tex.effect(tex) if Tex.EFFECTS.has(tex) else Tex.material(tex, Color.WHITE, true)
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
		if parts[0] == "deco":
			mi.add_to_group("deco")  # disembunyikan di mode hemat
		node.add_child(mi)
	return node

var _parent: Node3D

func put(tex: String, size: Vector3, pos: Vector3, color: Color, yrot := 0.0, shape := "box", tilt := 0.0) -> void:
	var key := ("shine" if tex == "glow" and shape == "prism" else tex) + "|" + shape  # prisma menyala = kristal
	if not _batch.has(key):
		_batch[key] = []
	var b := Basis.from_euler(Vector3(tilt, yrot, 0)) * Basis.from_scale(size)
	_batch[key].append([_xf * Transform3D(b, pos), color])

func solid(x: float, z: float, r: float) -> void:
	solids.append([_xf * Vector3(x, 0, z), r])

func _shade(c: Color, amount := 0.12) -> Color:
	return c.darkened(rng.randf() * amount)

# hiasan kecil disebar sekaligus (MultiMesh): kerikil, rumpun rumput, bunga
func pebble(at: Vector3, color: Color, r: RandomNumberGenerator) -> void:
	for i in r.randi_range(1, 3):
		var s := r.randf_range(0.14, 0.36)
		put("deco", Vector3(s, s * 0.7, s), at + Vector3(r.randf_range(-0.4, 0.4), s * 0.25, r.randf_range(-0.4, 0.4)), color.darkened(r.randf() * 0.25), r.randf() * TAU, "cone")

func tuft(at: Vector3, color: Color, r: RandomNumberGenerator) -> void:
	for i in r.randi_range(4, 6):
		var h := r.randf_range(0.25, 0.55)
		put("deco", Vector3(0.09, h, 0.09), at + Vector3(r.randf_range(-0.25, 0.25), h * 0.45, r.randf_range(-0.25, 0.25)), color.lightened(r.randf() * 0.2), r.randf() * TAU, "cone", r.randf_range(-0.25, 0.25))

func flower(at: Vector3, color: Color, r: RandomNumberGenerator) -> void:
	tuft(at, Color(0.28, 0.5, 0.24), r)
	for i in 3:
		var p := at + Vector3(r.randf_range(-0.3, 0.3), r.randf_range(0.3, 0.45), r.randf_range(-0.3, 0.3))
		put("deco", Vector3(0.16, 0.1, 0.16), p, color, r.randf() * TAU)

func _lobby_scatter() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 41
	var petals := [Color(1.0, 0.45, 0.6), Color(1.0, 0.85, 0.3), Color(0.55, 0.7, 1.0)]
	var made := 0
	for attempt in 4000:
		var at := Vector3(r.randf_range(LOBBY.position.x + 2, LOBBY.end.x - 2), 0, r.randf_range(LOBBY.position.y + 2, LOBBY.end.y - 2))
		var flat := Vector2(at.x, at.z)
		if RIVER.grow(0.8).has_point(flat) or Rect2(-10, -15, 22, 23).has_point(flat) or Rect2(-58, -6, 16, 12).has_point(flat):
			continue
		if _roads.any(func(road: Array) -> bool: return Geometry2D.get_closest_point_to_segment(flat, road[0], road[1]).distance_to(flat) < road[2] / 2.0 + 0.7):
			continue
		var pick := r.randf()
		if pick < 0.45:
			tuft(at, Color(0.45, 0.55, 0.35), r)
		elif pick < 0.88:
			pebble(at, Color(0.6, 0.62, 0.68), r)
		else:
			flower(at, petals[r.randi() % 3], r)
		made += 1
		if made >= 1300:
			break

# jalan batu dengan batu pinggir
func _road(a: Vector2, b: Vector2, w: float, tex := "cobble", color := Color(0.78, 0.7, 0.56)) -> void:
	_roads.append([a, b, w])
	var d := b - a
	var mid := (a + b) / 2
	var yr := atan2(d.x, d.y)
	put(tex, Vector3(w, 0.06, d.length()), Vector3(mid.x, 0.02 + rng.randf() * 0.012, mid.y), color, yr)
	var side := Vector2(d.y, -d.x).normalized() * (w / 2 + 0.15)
	for i in int(d.length() / 1.4):
		for s in [-1.0, 1.0]:
			var p: Vector2 = a + d * ((i + 0.5) * 1.4 / d.length()) + side * s
			put("rock", Vector3(0.35, 0.22, 0.55) * rng.randf_range(0.7, 1.2), Vector3(p.x, 0.08, p.y), _shade(STONE, 0.25), yr + rng.randf_range(-0.4, 0.4))

# jalan berkelok: kurva halus lewat semua titik
func _curve(points: Array, w: float) -> void:
	var last: Vector2 = points[0]
	for i in points.size() - 1:
		var a: Vector2 = points[maxi(i - 1, 0)]
		var d: Vector2 = points[mini(i + 2, points.size() - 1)]
		var n := maxi(1, int(points[i].distance_to(points[i + 1]) / 3.5))
		for k in range(1, n + 1):
			var p: Vector2 = points[i].cubic_interpolate(points[i + 1], a, d, float(k) / n)
			var over := (p - last).normalized() * 0.25  # tutup celah di tikungan
			_road(last - over, p + over, w)
			last = p

func _free_spot(x: float, z: float) -> bool:
	return not buildings.any(func(b: AABB) -> bool: return b.grow(1.5).has_point(Vector3(x, 1, z)))

# pohon besar: akar, batang bersegi, dahan, tajuk bergerombol, salju di puncak, lampion
func _tree(x: float, z: float, s := 1.0, leaf := LEAF) -> void:
	s *= 1.15
	var at := Vector3(x, 0, z)
	for i in 5:
		var a := TAU * i / 5 + rng.randf()
		put("plank", Vector3(0.35, 0.3, 1.3) * s, at + Vector3(sin(a) * 0.7, 0.14, cos(a) * 0.7) * s, DARKWOOD, a, "box", 0.22)
	put("plank", Vector3(1.0, 2.2, 1.0) * s, at + Vector3(0, 1.1 * s, 0), DARKWOOD, 0.0, "drum")
	put("plank", Vector3(0.7, 2.4, 0.7) * s, at + Vector3(0, 3.2 * s, 0), DARKWOOD.lightened(0.08), 0.4, "drum")
	for side in [-1.0, 1.0]:
		put("plank", Vector3(0.28, 1.9, 0.28) * s, at + Vector3(side * 0.75, 3.2, 0) * s, DARKWOOD, 0.0, "box", 0.0)
		put("plank", Vector3(1.7, 0.24, 0.24) * s, at + Vector3(side * 0.8, 2.5, 0) * s, DARKWOOD)
	var c := _shade(leaf, 0.2)
	for blob in [[0, 4.6, 0, 3.6, 1.6], [-1.6, 4.0, 0.5, 2.0, 1.3], [1.7, 4.2, -0.4, 2.2, 1.3], [0.5, 4.3, 1.5, 1.9, 1.1], [-0.5, 4.5, -1.5, 2.0, 1.2], [0, 5.9, 0, 2.5, 1.3], [0, 6.9, 0, 1.4, 0.9]]:
		var p: Vector3 = at + Vector3(blob[0], blob[1], blob[2]) * s
		put("grass", Vector3(blob[3], blob[4], blob[3]) * s, p, c.lightened((blob[1] - 4.0) * 0.07), rng.randf())
		put("grass", Vector3(blob[3] * 0.72, blob[4] * 1.3, blob[3] * 0.72) * s, p, c.darkened(0.08), rng.randf() + PI / 4)
	put("dirt", Vector3(1.1, 0.25, 1.1) * s, at + Vector3(0, 7.45 * s, 0), SNOW, 0.5)
	for off in [Vector3(-1.9, 2.9, 0.6), Vector3(1.9, 3.1, -0.3)]:
		put("plank", Vector3(0.05, 0.6, 0.05), at + off * s + Vector3(0, 0.35, 0), DARKWOOD)
		put("glow", Vector3(0.3, 0.38, 0.3) * s, at + off * s, Color(1.0, 0.75, 0.3))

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

func _window(at: Vector3, f: float, flowers := true) -> void:
	put("plank", Vector3(1.15, 1.25, 0.1), at, DARKWOOD)
	put("glow", Vector3(0.9, 1.0, 0.12), at + Vector3(0, 0, f * 0.01), Color(1.0, 0.82, 0.45))
	put("plank", Vector3(0.08, 1.05, 0.14), at + Vector3(0, 0, f * 0.02), DARKWOOD)
	put("plank", Vector3(0.95, 0.08, 0.14), at + Vector3(0, 0, f * 0.02), DARKWOOD)
	put("rock", Vector3(1.35, 0.16, 0.2), at + Vector3(0, 0.72, f * 0.04), STONE.lightened(0.3))
	for side in [-0.8, 0.8]:  # daun jendela
		put("plank", Vector3(0.38, 1.2, 0.1), at + Vector3(side, 0, f * 0.04), WOOD)
	if flowers:
		put("plank", Vector3(1.2, 0.3, 0.35), at + Vector3(0, -0.76, f * 0.15), WOOD)
		for k in 4:
			put("plain", Vector3(0.18, 0.2, 0.18), at + Vector3(-0.4 + k * 0.27, -0.53, f * 0.18), [Color(1, 0.4, 0.45), Color(1, 0.85, 0.25)][k % 2])

# rumah dua lantai: batu di bawah, rangka kayu menjorok di atas, atap curam, jendela loteng, cerobong.
# tower = menara sudut berbendera (untuk toko)
func _house(x: float, z: float, wall: Color, roof: Color, tower := false, yaw := 0.0) -> void:
	var mid := Vector3(x, 0, z)
	_xf = Transform3D(Basis(Vector3.UP, yaw), mid) * Transform3D(Basis(), -mid)
	var f := 1.0 if z < 0 else -1.0  # sisi depan menghadap alun-alun
	put("rock", Vector3(5.8, 0.6, 5.2), Vector3(x, 0.3, z), STONE)
	put("brick", Vector3(5.2, 3.0, 4.6), Vector3(x, 2.0, z), STONE.lightened(0.35).lerp(wall, 0.35))
	for dx in [-2.62, 2.62]:  # batu sudut
		for dz in [-2.32, 2.32]:
			for k in 5:
				put("rock", Vector3(0.6 if k % 2 == 0 else 0.45, 0.55, 0.6 if k % 2 == 0 else 0.45), Vector3(x + dx, 0.8 + k * 0.6, z + dz), STONE.lightened(0.15))
	put("plank", Vector3(6.1, 0.35, 5.4), Vector3(x, 3.65, z), DARKWOOD)
	for k in 7:  # ujung balok penyangga
		put("plank", Vector3(0.24, 0.3, 0.45), Vector3(x - 2.7 + k * 0.9, 3.4, z + f * 2.5), DARKWOOD)
	put("brick", Vector3(5.7, 2.6, 5.0), Vector3(x, 5.1, z), wall)
	var up := z + f * 2.53
	for dx in [-2.82, -0.95, 0.95, 2.82]:
		put("plank", Vector3(0.22, 2.6, 0.12), Vector3(x + dx, 5.1, up), DARKWOOD)
	for side in [-1.0, 1.0]:  # silang rangka di dinding samping
		for k in [-1.0, 1.0]:
			put("plank", Vector3(0.12, 3.1, 0.2), Vector3(x + side * 2.86, 5.1, z), DARKWOOD, 0.0, "box", k * 1.02)
		put("plank", Vector3(0.14, 2.6, 0.24), Vector3(x + side * 2.86, 5.1, z + 2.4), DARKWOOD)
		put("plank", Vector3(0.14, 2.6, 0.24), Vector3(x + side * 2.86, 5.1, z - 2.4), DARKWOOD)
		_window(Vector3(x + side * 1.88, 5.15, up), f)
	_window(Vector3(x, 5.15, up), f, false)
	put("plank", Vector3(6.1, 0.28, 5.4), Vector3(x, 6.5, z), DARKWOOD)
	put("tile", Vector3(7.0, 3.7, 6.0), Vector3(x, 8.45, z), roof, 0.0, "prism")
	put("tile", Vector3(7.3, 0.3, 6.3), Vector3(x, 6.72, z), roof.darkened(0.25))
	put("plank", Vector3(0.3, 0.3, 6.3), Vector3(x, 10.32, z), DARKWOOD)
	for dz in [-3.05, 3.05]:  # hiasan ujung bubungan
		put("glow", Vector3(0.3, 0.55, 0.3), Vector3(x, 10.7, z + dz), Color(1.0, 0.78, 0.25), PI / 4)
	put("plank", Vector3(1.1, 1.1, 0.14), Vector3(x, 7.7, z + f * 3.02), DARKWOOD)
	put("glow", Vector3(0.75, 0.75, 0.16), Vector3(x, 7.7, z + f * 3.03), Color(1.0, 0.82, 0.45))
	put("brick", Vector3(0.8, 3.6, 0.8), Vector3(x + 2.0, 8.4, z - 0.9), Color(0.7, 0.45, 0.38))
	put("rock", Vector3(1.1, 0.25, 1.1), Vector3(x + 2.0, 10.3, z - 0.9), STONE)
	var front := z + f * 2.34
	put("rock", Vector3(2.1, 2.7, 0.14), Vector3(x, 1.85, front), STONE.lightened(0.25))
	put("plank", Vector3(1.5, 2.4, 0.16), Vector3(x, 1.7, front + f * 0.02), WOOD)
	put("plank", Vector3(0.08, 2.4, 0.2), Vector3(x, 1.7, front + f * 0.03), DARKWOOD)
	for dx in [-0.18, 0.18]:
		put("glow", Vector3(0.12, 0.12, 0.08), Vector3(x + dx, 1.7, front + f * 0.13), Color(1, 0.8, 0.3))
	for k in 2:  # tangga teras
		put("rock", Vector3(2.4 + k * 0.6, 0.18, 0.5), Vector3(x, 0.3 - k * 0.2, front + f * (0.45 + k * 0.45)), STONE.lightened(0.1))
	for dx in [-1.85, 1.85]:
		_window(Vector3(x + dx, 2.15, front), f)
		put("glow", Vector3(0.26, 0.36, 0.26), Vector3(x + dx * 0.68, 2.8, front + f * 0.3), Color(1.0, 0.75, 0.3))
	solid(x - 1.3, z, 2.6)
	solid(x + 1.3, z, 2.6)
	buildings.append(_xf * AABB(Vector3(x - 3.7, 0, z - 3.3), Vector3(7.4, 10.8, 6.6)))
	if tower:
		var t := Vector3(x - 3.2, 0, z - f * 1.2)
		put("rock", Vector3(2.7, 0.7, 2.7), t + Vector3(0, 0.35, 0), STONE, 0.0, "drum")
		put("brick", Vector3(2.3, 8.6, 2.3), t + Vector3(0, 4.7, 0), STONE.lightened(0.4).lerp(wall, 0.3), 0.0, "drum")
		put("plank", Vector3(2.6, 0.3, 2.6), t + Vector3(0, 9.1, 0), DARKWOOD, 0.0, "drum")
		put("tile", Vector3(3.0, 3.8, 3.0), t + Vector3(0, 11.1, 0), roof, PI / 4, "cone")
		put("plank", Vector3(0.12, 1.8, 0.12), t + Vector3(0, 13.6, 0), DARKWOOD)
		put("plain", Vector3(1.3, 0.7, 0.08), t + Vector3(0.7, 14.1, 0), roof.lightened(0.15))
		for y in [3.0, 5.6, 7.8]:
			put("glow", Vector3(0.45, 0.8, 0.16), t + Vector3(0, y, f * 1.14), Color(1.0, 0.82, 0.45))
		solid(t.x, t.z, 1.3)
		buildings.append(_xf * AABB(t + Vector3(-1.7, 0, -1.7), Vector3(3.4, 13.0, 3.4)))
	_xf = Transform3D()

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
	_curve([Vector2(-9, 0), Vector2(-18, -1.2), Vector2(-28, 0)], 3.6)
	_curve([Vector2(9, 0), Vector2(17, 1.4), Vector2(27, -0.8), Vector2(36, 0)], 3.2)
	_curve([Vector2(0, 6), Vector2(1.5, 11), Vector2(0, 16), Vector2(0, 26), Vector2(4, 32), Vector2(0, 38)], 3.0)
	_house(-15, 9, Color(0.93, 0.83, 0.66), Color(0.75, 0.28, 0.22), false, 0.3)
	_house(-7.5, 14, Color(0.8, 0.84, 0.9), Color(0.25, 0.42, 0.7), false, -0.25)
	_house(8.5, 14, Color(0.92, 0.72, 0.6), Color(0.3, 0.55, 0.32), false, 0.2)
	_house(16.5, 10, Color(0.86, 0.86, 0.78), Color(0.55, 0.35, 0.62), false, -0.35)
	_house(-16, -10, Color(0.85, 0.7, 0.55), Color(0.3, 0.5, 0.55), false, -0.3)
	_house(16, -10, Color(0.95, 0.9, 0.75), Color(0.8, 0.5, 0.2), false, 0.3)
	# sumur
	for i in 8:
		var a := TAU * i / 8
		put("rock", Vector3(0.75, 0.9, 0.35), Vector3(-6 + sin(a) * 1.05, 0.45, 4 + cos(a) * 1.05), _shade(STONE), a)
	put("flow", Vector3(1.6, 0.1, 1.6), Vector3(-6, 0.55, 4), Color(0.25, 0.55, 0.85))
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
	for p in [[-24, 17], [-12, 26], [13, 26], [25, 17], [-24, -9], [-23, -21], [23, -21], [-26, 17], [27, -4], [-10, -21], [10, -22], [-6, 26], [21, 26], [-21, 26], [28, 10], [-27, -14]]:
		if _free_spot(p[0], p[1]):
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
	put("flow", Vector3(1.4, 0.45, 0.14), Vector3(-5, 0.65, -11.76), Color(1.0, 0.45, 0.08))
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
	put("flow", Vector3(1.55, 0.1, 0.85), Vector3(5.6, 0.79, -11.5), Color(0.3, 0.6, 0.9))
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
	var spots: Array = []  # [titik, arah keluar]
	for x in range(-96, 35, 7):
		spots.append([Vector3(x, 0, -52), Vector3(0, 0, -1)])
		spots.append([Vector3(x, 0, 52), Vector3(0, 0, 1)])
	for z in range(-48, 49, 7):
		spots.append([Vector3(-100, 0, z), Vector3(-1, 0, 0)])
		if absi(z) >= 8:
			spots.append([Vector3(37, 0, z), Vector3(1, 0, 0)])
	for e in spots:
			var spot: Vector3 = e[0]
			var h := rng.randf_range(7, 15)
			var back: Vector3 = spot + e[1] * 6.0
			var tall := h + rng.randf_range(6, 12)
			put("rock", Vector3(8, tall, 8), back + Vector3(0, tall / 2 - 1, 0), _shade(Color(0.5, 0.55, 0.68), 0.2), rng.randf_range(-0.3, 0.3))
			put("dirt", Vector3(8.3, 0.9, 8.3), back + Vector3(0, tall - 0.8, 0), SNOW)
			for k in 3:
				put("rock", Vector3(2.5, rng.randf_range(2, 5), 2.5), spot + Vector3(rng.randf_range(-3, 3), 1.2, rng.randf_range(-3, 3)) - e[1] * 1.5, _shade(Color(0.55, 0.58, 0.66), 0.3), rng.randf() * 3, "box", rng.randf_range(-0.3, 0.3))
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

func _river() -> void:
	var z := RIVER.position.y + RIVER.size.y / 2
	put("flow", Vector3(RIVER.size.x, 0.05, RIVER.size.y), Vector3(RIVER.get_center().x, 0.04, z), Color(0.22, 0.5, 0.78))
	for i in 190:  # batu tepi dan kilau air
		var x := rng.randf_range(RIVER.position.x + 1, RIVER.end.x - 1)
		if BRIDGES.any(func(bx: float) -> bool: return absf(x - bx) < 2.6):
			continue
		var side := -1.0 if i % 2 == 0 else 1.0
		put("rock", Vector3(1.1, 0.55, 0.8) * rng.randf_range(0.6, 1.3), Vector3(x, 0.15, z + side * 2.15), _shade(STONE, 0.3), rng.randf() * 3)
		if i % 3 == 0:
			put("flow", Vector3(0.9, 0.02, 0.1), Vector3(x, 0.08, z + rng.randf_range(-1.4, 1.4)), Color(0.75, 0.9, 1.0))
	for bx in BRIDGES:
		for k in 12:
			put("plank", Vector3(3.8, 0.14, 0.42), Vector3(bx, 0.08, RIVER.position.y - 0.4 + k * 0.44), _shade(WOOD, 0.2))
		for x in [-1.9, 1.9]:
			put("plank", Vector3(0.16, 0.16, 5.2), Vector3(bx + x, 1.05, z), DARKWOOD)
			for dz in [-2.5, 0.0, 2.5]:
				put("plank", Vector3(0.24, 1.2, 0.24), Vector3(bx + x, 0.6, z + dz), DARKWOOD)

# jalan pertokoan ke barat dan perumahan
func _district() -> void:
	_curve([Vector2(-28, 0), Vector2(-38, 1.2), Vector2(-50, -0.6), Vector2(-63, 1.5), Vector2(-76, -2), Vector2(-92, 2.5)], 4.4)
	_curve([Vector2(-44, -46), Vector2(-54, -31), Vector2(-48, -15), Vector2(-50, 0), Vector2(-50, 16), Vector2(-50, 27), Vector2(-45, 36), Vector2(-53, 46)], 3.0)
	_curve([Vector2(-92, -20), Vector2(-80, -22), Vector2(-70, -19), Vector2(-58, -22), Vector2(-48, -16), Vector2(-32, -17.5), Vector2(-21, -17), Vector2(-10, -23), Vector2(-4, -31)], 2.4)
	_curve([Vector2(-92, -36), Vector2(-76, -36), Vector2(-62, -33.5), Vector2(-51, -35), Vector2(-33, -34), Vector2(-20, -37), Vector2(-10, -23)], 2.2)
	_curve([Vector2(-92, 40), Vector2(-78, 39.5), Vector2(-62, 37.5), Vector2(-45, 36), Vector2(-30, 39.5), Vector2(-14, 36.5), Vector2(0, 38), Vector2(16, 39.5), Vector2(30, 36)], 2.4)
	_curve([Vector2(-63, 1.5), Vector2(-68, 9), Vector2(-66, 16), Vector2(-50, 16)], 2.0)
	put("cobble", Vector3(14, 0.08, 10), Vector3(-50, 0.04, 0), Color(0.7, 0.66, 0.6))
	var walls := [Color(0.93, 0.83, 0.66), Color(0.8, 0.84, 0.9), Color(0.92, 0.72, 0.6), Color(0.86, 0.86, 0.78), Color(0.85, 0.7, 0.55)]
	var roofs := [Color(0.75, 0.28, 0.22), Color(0.25, 0.42, 0.7), Color(0.3, 0.55, 0.32), Color(0.55, 0.35, 0.62), Color(0.8, 0.5, 0.2), Color(0.3, 0.5, 0.55)]
	for i in STALLS.size():
		var x: float = STALLS[i][0]
		var z: float = STALLS[i][1]
		_house(x, z, walls[i % 5], roofs[i], true)
		var f := 1.0 if z < 0 else -1.0
		for dx in [-2.2, 2.2]:  # tiang kanopi
			put("plank", Vector3(0.18, 2.8, 0.18), Vector3(x + dx, 1.4, z + f * 4.6), DARKWOOD)
			solid(x + dx, z + f * 4.6, 0.3)
		for k in 8:
			put("plain", Vector3(0.62, 0.12, 2.5), Vector3(x - 2.17 + k * 0.62, 2.95, z + f * 3.55), roofs[i] if k % 2 == 0 else Color.WHITE, 0.0, "box", f * 0.14)
		put("plank", Vector3(3.0, 0.95, 0.7), Vector3(x, 0.48, z + f * 4.3), WOOD)
		solid(x - 0.9, z + f * 4.3, 0.7)
		solid(x + 0.9, z + f * 4.3, 0.7)
		_barrel(x + 3.6, z + f * 2.6)
		for dx in [-2.2, 2.2]:  # panji di tiang kanopi
			put("plain", Vector3(0.55, 1.3, 0.06), Vector3(x + dx, 2.0, z + f * 4.75), roofs[i])
			put("glow", Vector3(0.24, 0.24, 0.08), Vector3(x + dx, 2.2, z + f * 4.78), Color(1.0, 0.82, 0.3), 0.0, "box", 0.0)
	# [x, z, putaran]: bergerombol tiga-tiga, tidak segaris
	var homes := [[-73, -11, 0.35], [-81.5, -14, -0.3], [-90, -9, 1.35], [-68, -27, -0.2], [-77, -29, 0.25], [-86, -27, -0.45],
		[-37, -25, 0.25], [-28, -27, -0.35], [-19.5, -24, 0.15], [-63, -43, 0.3], [-38, -42, -0.25], [-29, -43.5, 0.4],
		[-73, 11, -0.3], [-81.5, 14, 0.4], [-90, 10, -1.3], [-66, 30, 0.2], [-75, 33, -0.35], [-84, 30, 0.3],
		[-38, 30, -0.25], [-29, 32, 0.3], [-20, 29.5, -0.15], [15, 31, 0.3], [23.5, 33, -0.3], [-61, 45, 0.15], [-34, 45, -0.2]]
	for i in homes.size():
		var h: Array = homes[i]
		_house(h[0], h[1], walls[i % 5], roofs[(i * 5 + 2) % 6], false, h[2])
	for x in [-90, -71, -57, -44, -32]:
		_lamp(x, 4.8)
		_lamp(x + 4, -4.8)
	for p in [[-93, 14], [-93, -16], [-57, 15], [-43, -18], [-20, -19], [-33, 28], [-81, 28], [8, 30], [20, -45], [3, -44], [-69, -19], [-21, 13]]:
		if _free_spot(p[0], p[1]):
			_tree(p[0], p[1], rng.randf_range(0.9, 1.3), [Color(0.85, 0.35, 0.65), LEAF, Color(0.2, 0.45, 0.35)][rng.randi() % 3])
			solid(p[0], p[1], 0.8)
	_sign(-30, 3.6, "< PERTOKOAN")

# bengkel sebagai pusat desa: menara cerobong, anak tangga, panji, obor
func _forge_grand() -> void:
	for i in 3:
		put("rock", Vector3(3.2 - i * 0.5, 3.4, 3.2 - i * 0.5), Vector3(-5, 8.5 + i * 3.2, -16.6), _shade(STONE, 0.2))
	put("brick", Vector3(3.0, 9.0, 3.0), Vector3(-5, 4.5, -16.6), Color(0.45, 0.38, 0.4))
	put("glow", Vector3(1.4, 0.3, 1.4), Vector3(-5, 16.6, -16.6), Color(1.0, 0.45, 0.1))
	for k in 3:
		put("cobble", Vector3(19.0 - k * 0.6, 0.06, 0.6), Vector3(0, 0.03 + k * 0.012, -5.2 + k * 0.62), Color(0.6, 0.55, 0.55).darkened(k * 0.12))
	for x in [-9.0, 9.0]:
		put("plain", Vector3(1.3, 2.6, 0.08), Vector3(x, 3.4, -5.5), Color(0.62, 0.12, 0.1))
		put("glow", Vector3(0.5, 0.5, 0.09), Vector3(x, 3.6, -5.46), Color(1.0, 0.75, 0.2), 0.0)
		put("rock", Vector3(0.9, 1.3, 0.9), Vector3(x * 1.2, 0.65, -5.4), STONE)
		put("glow", Vector3(0.55, 0.6, 0.55), Vector3(x * 1.2, 1.6, -5.4), Color(1.0, 0.55, 0.12), PI / 4)
		solid(x * 1.2, -5.4, 0.6)
	solid(-5, -16.6, 2.0)

# ---------- biome ----------

static func biome_at(x: float) -> int:
	return clampi(int(floor((x - FIRST) / SPAN)), 0, 9)

static func biome_x(b: int) -> float:
	return FIRST + b * SPAN

static var _cells := {}
static var _pits := {}
static var _path := {}  # sel garis tengah terowongan gua 1, dipasangi jalan batu
# zona gua 1, urut: mulut, warga batu, tambang tua, api unggun, ruang lonceng
static var halls0: Array[Vector2i] = []
static var zones := {}  # gua -> pusat 5 zona
static var secret0 := Vector2i.ZERO  # cabang buntu rahasia di tambang tua
static var secrets := {}  # gua -> ujung cabang rahasia

# Denah biome dalam sel 4x4 m: aula bulat disambung terowongan berkelok,
# cabang buntu, dan jurang berjembatan di tengah aula besar. Lorong di baris -1 dan 0.
static func cells(b: int) -> Dictionary:
	if _cells.has(b):
		return _cells[b]
	var r := RandomNumberGenerator.new()
	r.seed = 100 + b
	var open := {}
	var pits := {}
	var halls: Array = []  # [pusat, radius x, radius z]
	var last := Vector2i(0, 0)
	for i in 5:
		var at := Vector2i(7 + i * 9 + r.randi_range(-1, 1), r.randi_range(-9, 9))
		var wide := 2  # aula dan terowongan lega
		var rx := r.randi_range(6, 7) + wide / 2
		var rz := r.randi_range(7, 10) + wide / 2
		_trace(b, last, at)
		_tunnel(open, last, at, 0 if b == 0 and i == 1 else wide)  # lorong sempit menuju warga batu
		if not zones.has(b):
			zones[b] = []
		zones[b].append(at)
		if b == 0:
			halls0.append(at)
		_disc(open, at, rx, rz)
		halls.append([at, rx, rz])
		last = at
		# cabang buntu ke atas atau bawah
		for side in [-1, 1]:
			var end := Vector2i(at.x + r.randi_range(-4, 4), clampi(at.y + side * r.randi_range(15, 20), -24, 24))
			_tunnel(open, at, end, wide)
			_disc(open, end, r.randi_range(4, 6) + wide / 2, r.randi_range(4, 6) + wide / 2)
			if i == 2 and side == -1:
				secrets[b] = end
				if b == 0:
					secret0 = end
	if b < 9:
		_tunnel(open, last, Vector2i(COLS - 1, 0), 2)
		_trace(b, last, Vector2i(COLS - 1, 0))
	for h in halls:
		if h[1] >= 5 and h[2] >= 5 and not (h[0] in [zones[b][1], zones[b][3], zones[b][4]]):
			var c: Vector2i = h[0]
			for x in range(-2, 3):
				for z in range(-2, 3):
					if x * x + z * z <= 5 and z != 0:  # baris tengah jadi jembatan
						pits[c + Vector2i(x, z)] = true
	for k in pits:
		open.erase(k)
	_cells[b] = open
	_pits[b] = pits
	return open

static func pits(b: int) -> Dictionary:
	cells(b)
	return _pits[b]

static func _mark(open: Dictionary, c: Vector2i) -> void:
	if c.x >= 0 and c.x < COLS and absi(c.y) <= 29:
		open[c] = true

static func _disc(open: Dictionary, at: Vector2i, rx: int, rz: int) -> void:
	for x in range(-rx, rx + 1):
		for z in range(-rz, rz + 1):
			if pow(x / (rx + 0.3), 2) + pow(z / (rz + 0.3), 2) <= 1.0:
				_mark(open, at + Vector2i(x, z))

# terowongan selebar 2 sel: datar dulu setengah jalan, lalu miring, lalu datar lagi
static func _trace(cave: int, a: Vector2i, b: Vector2i) -> void:
	var p := a
	while p != b:
		_path[Vector3i(cave, p.x, p.y)] = true
		if p.x != b.x and (p.x < (a.x + b.x) / 2 or p.y == b.y):
			p.x += signi(b.x - p.x)
		else:
			p.y += signi(b.y - p.y)

static func _tunnel(open: Dictionary, a: Vector2i, b: Vector2i, wide := 0) -> void:
	var p := a
	var mid := (a.x + b.x) / 2
	var dig := func(c: Vector2i) -> void:
		for ox in 3 + wide:
			for oz in range(-2 - wide / 2, 1 + wide / 2):
				_mark(open, c + Vector2i(ox, oz))
	dig.call(p)
	while p != b:
		if p.x != b.x and (p.x < mid or p.y == b.y):
			p.x += signi(b.x - p.x)
		else:
			p.y += signi(b.y - p.y)
		dig.call(p)

static func cell_of(p: Vector3) -> Vector2i:
	var b := biome_at(p.x)
	return Vector2i(int(floor((p.x - biome_x(b)) / CELL)), int(floor(p.z / CELL)))

static func walkable(p: Vector3) -> bool:
	var at := Vector2(p.x, p.z)
	if p.x < FIRST:
		if RIVER.has_point(at) and BRIDGES.all(func(x: float) -> bool: return absf(p.x - x) > 1.8):
			return false
		return LOBBY.has_point(at) or ENTRY.has_point(at) or ISLE.grow(-3).has_point(at)
	return cells(biome_at(p.x)).has(cell_of(p))

# dinding (bukan sekadar jurang) -> kamera tidak boleh menembusnya
static func wall_at(p: Vector3) -> bool:
	if p.x < FIRST:
		return not (LOBBY.has_point(Vector2(p.x, p.z)) or ENTRY.has_point(Vector2(p.x, p.z)) or ISLE.has_point(Vector2(p.x, p.z)))
	var c := cell_of(p)
	return not cells(biome_at(p.x)).has(c) and not pits(biome_at(p.x)).has(c)

static func cell_center(b: int, c: Vector2i) -> Vector3:
	return Vector3(biome_x(b) + (c.x + 0.5) * CELL, 0, (c.y + 0.5) * CELL)

# Mengembalikan node biome; potongan-potongannya ada di meta "chunks" supaya yang jauh bisa disembunyikan.
func build_biome(b: int) -> Node3D:
	rng.seed = 200 + b
	var info: Array = Items.BIOMES[b]
	var wall: Color = info[1]
	var open := cells(b)
	var holes := pits(b)
	var x0 := biome_x(b)
	var node := Node3D.new()
	root.add_child(node)
	var groups := {}  # potongan -> [sel]
	for c in range(0, COLS):
		for r in range(-30, 31):
			var key := Vector2i(c / CHUNK, floori(r / float(CHUNK)))
			if not groups.has(key):
				groups[key] = []
			groups[key].append(Vector2i(c, r))
	var chunks: Array = []
	var keep := root
	root = node
	for key in groups:
		var chunk := _flush(func() -> void:
			for cell in groups[key]:
				_stone_cave(b, cell, open, holes, wall))
		if chunk.get_child_count() == 0:
			chunk.free()
			continue
		var mid := Vector3(x0 + (key.x + 0.5) * CHUNK * CELL, 0, (key.y + 0.5) * CHUNK * CELL)
		chunks.append([chunk, mid])
	root = keep
	node.set_meta("chunks", chunks)
	_gate(node, b, x0)
	if b == 0:
		_zones(node)
	else:
		_theme(node, b)
	var label := Label3D.new()
	label.text = info[0]
	label.position = Vector3(x0 + 3, 4.6, 0)
	label.rotation.y = -PI / 2
	label.font_size = 96
	label.outline_size = 24
	label.modulate = info[4][1]
	node.add_child(label)
	return node

# ---------- semua gua: tebing berlapis, jalan batu, jurang, penyangga, hiasan dinding ----------

const TEAL := Color(0.25, 0.95, 0.9)
const AMBER := Color(1.0, 0.62, 0.16)
const LAVA := Color(1.0, 0.36, 0.04)

const CEIL := 9.5  # tinggi atap gua

# atap batu + stalaktit; acak terpisah supaya susunan gua lama tidak berubah
func _ceiling(b: int, cell: Vector2i, wall: Color) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(Vector3i(cell.x, cell.y, b + 40))
	var p := cell_center(b, cell)
	var lift := r.randf_range(0.0, 1.1)
	put("rock", Vector3(CELL + 0.2, 1.6, CELL + 0.2), p + Vector3(0, CEIL + lift + 0.8, 0), _shade(wall.darkened(0.25), 0.2))
	if r.randf() < 0.3:
		var h := r.randf_range(0.8, 2.6)
		var at := p + Vector3(r.randf_range(-1.5, 1.5), CEIL + lift - h / 2, r.randf_range(-1.5, 1.5))
		put("rock", Vector3(h * 0.45, h, h * 0.45), at, wall.darkened(0.1), r.randf() * 3, "cone", PI)
	elif r.randf() < 0.05:
		put("glow", Vector3(0.5, 1.1, 0.5), p + Vector3(0, CEIL + lift - 0.4, 0), THEME[b][5], r.randf() * 3, "cone", PI)

# per gua: isi jurang, gumpalan terang, hamparan lantai [tekstur, warna], batu jalan, retakan, kristal, api obor
const THEME := [
	[Color(1.0, 0.36, 0.04), Color(1.0, 0.82, 0.15), ["grass", Color(0.36, 0.45, 0.26)], Color(0.8, 0.68, 0.52), Color(1.0, 0.45, 0.08), Color(0.25, 0.95, 0.9), Color(1.0, 0.36, 0.04)],
	[Color(0.05, 0.04, 0.05), Color(0.2, 0.16, 0.14), ["dirt", Color(0.2, 0.17, 0.16)], Color(0.55, 0.48, 0.44), Color(0.75, 0.4, 0.2), Color(0.4, 0.6, 1.0), Color(1.0, 0.55, 0.12)],
	[Color(0.12, 0.45, 0.2), Color(0.6, 1.0, 0.35), ["grass", Color(0.3, 0.62, 0.24)], Color(0.55, 0.6, 0.45), Color(0.55, 1.0, 0.4), Color(0.45, 1.0, 0.55), Color(0.5, 1.0, 0.45)],
	[Color(0.1, 0.45, 0.75), Color(0.75, 0.95, 1.0), ["plain", Color(0.93, 0.96, 1.0)], Color(0.7, 0.82, 0.95), Color(0.6, 0.92, 1.0), Color(0.45, 0.75, 1.0), Color(0.4, 0.85, 1.0)],
	[Color(0.5, 0.34, 0.14), Color(0.86, 0.68, 0.36), ["dirt", Color(0.95, 0.8, 0.5)], Color(0.95, 0.82, 0.58), Color(1.0, 0.78, 0.2), Color(1.0, 0.75, 0.2), Color(1.0, 0.6, 0.1)],
	[Color(0.28, 0.1, 0.5), Color(0.85, 0.6, 1.0), ["brick", Color(0.55, 0.42, 0.72)], Color(0.72, 0.62, 0.9), Color(0.85, 0.5, 1.0), Color(0.75, 0.45, 1.0), Color(0.9, 0.55, 1.0)],
	[Color(1.0, 0.3, 0.02), Color(1.0, 0.75, 0.1), ["rock", Color(0.14, 0.1, 0.1)], Color(0.45, 0.32, 0.3), Color(1.0, 0.4, 0.05), Color(1.0, 0.25, 0.25), Color(1.0, 0.36, 0.04)],
	[Color(0.04, 0.32, 0.5), Color(0.25, 0.85, 0.85), ["grass", Color(0.18, 0.55, 0.5)], Color(0.55, 0.75, 0.75), Color(0.3, 0.95, 0.9), Color(0.25, 0.9, 0.85), Color(0.3, 0.9, 1.0)],
	[Color(0.02, 0.01, 0.05), Color(0.35, 0.12, 0.6), ["plain", Color(0.06, 0.04, 0.1)], Color(0.34, 0.3, 0.48), Color(0.65, 0.3, 1.0), Color(0.8, 0.3, 1.0), Color(0.75, 0.35, 1.0)],
	[Color(0.45, 0.06, 0.04), Color(0.7, 1.0, 0.15), ["dirt", Color(0.42, 0.12, 0.12)], Color(0.55, 0.42, 0.42), Color(0.65, 1.0, 0.15), Color(1.0, 0.35, 0.1), Color(0.7, 1.0, 0.2)],
]

func _gate(node: Node3D, b: int, x0: float) -> void:
	var stone: Color = Color(0.62, 0.52, 0.42) if b == 0 else Items.BIOMES[b][1]
	var fire: Color = AMBER if b == 0 else THEME[b][6]
	var keep := root
	root = node
	_flush(func() -> void:
		for s in [-1.0, 1.0]:
			var z: float = s * 6.2
			for k in 5:
				put("brick", Vector3(2.6 - k * 0.15, 1.8, 2.6 - k * 0.15), Vector3(x0 + 4, 0.9 + k * 1.8, z), _shade(stone, 0.2), rng.randf_range(-0.08, 0.08))
			put("glow", Vector3(0.5, 1.6, 0.5), Vector3(x0 + 2.6, 4.2, z), fire)
			solid(x0 + 4, z, 1.5)
		for k in 9:  # lengkungan
			var a := PI * k / 8.0
			put("brick", Vector3(2.0, 1.5, 2.6), Vector3(x0 + 4, 8.6 + sin(a) * 3.0, cos(a) * 6.0), _shade(stone.darkened(0.12), 0.2), 0.0, "box", -cos(a) * 0.7)
		if b == 0:
			_bell(Vector3(x0 + 4, 8.8, 0), 1.0)
		else:  # batu kunci lengkungan bercahaya
			put("glow", Vector3(1.1, 1.8, 1.1), Vector3(x0 + 2.6, 10.6, 0), THEME[b][5], 0.6, "prism"))
	root = keep

# benda besar di tengah aula; -1 = sel biasa. Batu dan monster tidak muncul di sini.
static func on_path(b: int, c: Vector2i) -> bool:
	return _path.has(Vector3i(b, c.x, c.y))

static func landmark(b: int, c: Vector2i) -> int:
	var h := posmod(hash(c), 100)
	cells(b)
	if h >= 7 or on_path(b, c) or zones[b].any(func(z: Vector2i) -> bool: return (z - c).length() < 5.0):
		return -1
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			var o: Vector2i = c + Vector2i(dx, dz)
			if not cells(b).has(o) or on_path(b, o) or (o != c and posmod(hash(o), 100) < 7):
				return -1
	return 0 if h < 3 else (1 if h < 5 else 2)

func _crystals(base: Vector3, side: Vector3, out: Vector3, color := TEAL) -> void:
	var tint := color if rng.randf() < 0.7 else Color(0.75, 0.45, 1.0)
	for k in 6:
		var len := rng.randf_range(1.2, 4.6 if k == 0 else 2.6)
		var lean := side * (k - 2.5) * 0.32 + out * rng.randf_range(0.0, 0.7)
		put("glow", Vector3(len * 0.22, len, len * 0.22), base + lean + Vector3(0, len * 0.42, 0), tint.darkened(rng.randf() * 0.25), rng.randf() * 3, "prism", (k - 2.5) * 0.14)
	put("glow", Vector3(2.8, 0.03, 2.8), base + Vector3(0, 0.04, 0), tint.darkened(0.55), PI / 4)

func _mushrooms(base: Vector3, side: Vector3, out: Vector3) -> void:
	for k in 3:
		var h := rng.randf_range(0.6, 2.4)
		var at := base + out * rng.randf_range(-0.2, 0.4) + side * (k - 1) * 1.0
		put("plain", Vector3(0.22, h, 0.22), at + Vector3(0, h / 2, 0), Color(0.88, 0.82, 0.68))
		put("glow", Vector3(h * 0.9, h * 0.22, h * 0.9), at + Vector3(0, h, 0), Color(0.95, 0.4, 0.55), rng.randf())
		put("glow", Vector3(h * 0.5, h * 0.2, h * 0.5), at + Vector3(0, h * 1.18, 0), Color(1.0, 0.62, 0.7), rng.randf())

func _landmark(b: int, p: Vector3, kind: int, warm: Color) -> void:
	for i in 7:  # reruntuhan di kakinya
		var a := TAU * i / 7.0
		var s := rng.randf_range(0.5, 1.1)
		put("rock", Vector3(s, s * 0.7, s), p + Vector3(sin(a) * 1.7, s * 0.25, cos(a) * 1.7), _shade(warm, 0.35), rng.randf() * 3, "box", rng.randf_range(-0.3, 0.3))
	if kind == 0:  # pilar batu bertingkat
		var y := 0.0
		for i in 4:
			var w := 3.0 - i * 0.55
			var h := rng.randf_range(1.6, 2.8)
			put("rock", Vector3(w, h, w), p + Vector3(rng.randf_range(-0.25, 0.25), y + h / 2, rng.randf_range(-0.25, 0.25)), _shade(warm.darkened(0.1 * i), 0.2), rng.randf() * 3, "box", rng.randf_range(-0.1, 0.1))
			put("rock", Vector3(w + 0.35, 0.3, w + 0.35), p + Vector3(0, y + h, 0), warm.lightened(0.14), rng.randf() * 3)
			y += h
		put("glow", Vector3(0.7, 1.8, 0.7), p + Vector3(0, y + 0.8, 0), THEME[b][5], 0.6, "prism")
	elif kind == 1:
		_crystals(p, Vector3.RIGHT, Vector3.FORWARD, THEME[b][5])
		_crystals(p + Vector3(0, 0, 0.6), Vector3.FORWARD, Vector3.BACK, THEME[b][5])
	elif b in [0, 2]:
		_mushrooms(p, Vector3.RIGHT, Vector3.FORWARD)
		_mushrooms(p + Vector3(0, 0, 1.1), Vector3.FORWARD, Vector3.BACK)
	else:  # monumen khas gua
		Caves.prop(self, b, p, 1.7, true)
	solid(p.x, p.z, 1.9)

func _stone_cave(b: int, cell: Vector2i, open: Dictionary, holes: Dictionary, wall: Color) -> void:
	var p := cell_center(b, cell)
	var warm := wall.lerp(Color(0.56, 0.4, 0.28), 0.6) if b == 0 else wall
	var t6: Array = THEME[b]
	if holes.has(cell):
		_ceiling(b, cell, wall)
		put("flow", Vector3(CELL, 0.2, CELL), p + Vector3(0, -0.7, 0), t6[0])
		for i in 2:  # gumpalan terang dan kerak gelap
			var at := p + Vector3(rng.randf_range(-1.6, 1.6), -0.56, rng.randf_range(-1.6, 1.6))
			put("flow", Vector3(rng.randf_range(0.6, 1.4), 0.05, rng.randf_range(0.6, 1.4)), at, t6[1], rng.randf() * 3)
			put("rock", Vector3(0.9, 0.3, 0.7), at + Vector3(rng.randf_range(-1, 1), 0.05, 0.9), warm.darkened(0.75), rng.randf() * 3)
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if not holes.has(cell + d):
				put("rock", Vector3(0.6, 1.6, CELL) if d.x != 0 else Vector3(CELL, 1.6, 0.6), p + Vector3(d.x * 2.1, -0.75, d.y * 2.1), warm.darkened(0.5))
		return
	if open.has(cell):
		_ceiling(b, cell, wall)
		var tone := 0.5 + 0.5 * sin(cell.x * 0.55) * cos(cell.y * 0.4)  # bercak lantai lebar
		put("dirt", Vector3(CELL, 1.0, CELL), p + Vector3(0, -0.5, 0), _shade(warm.darkened(0.28).lerp(warm, tone), 0.07))
		var deco := RandomNumberGenerator.new()  # acak terpisah: susunan gua yang lama tidak berubah
		deco.seed = hash(Vector3i(b, cell.x, cell.y))
		if not on_path(b, cell) and not (holes.has(cell + Vector2i.UP) and holes.has(cell + Vector2i.DOWN)) and deco.randf() < 0.35:
			var spot := p + Vector3(deco.randf_range(-1.5, 1.5), 0, deco.randf_range(-1.5, 1.5))
			if tone > 0.7:
				tuft(spot, t6[2][1].lightened(0.15), deco)
			else:
				pebble(spot, warm.lightened(0.12), deco)
		if not (holes.has(cell + Vector2i.UP) and holes.has(cell + Vector2i.DOWN)):
			for k in 4:  # serakan kerikil dan rumput
				var at := p + Vector3(deco.randf_range(-1.9, 1.9), 0, deco.randf_range(-1.9, 1.9))
				if k == 0:
					tuft(at, t6[2][1].lightened(0.1), deco)
				else:
					pebble(at, warm.lightened(deco.randf() * 0.2), deco)
			for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				if open.has(cell + d) or holes.has(cell + d):
					continue
				for k in 3:  # stalagmit dan bongkahan di kaki dinding
					var side := Vector3(d.y, 0, d.x) * deco.randf_range(-1.9, 1.9)
					var h := deco.randf_range(0.4, 1.7)
					var wide := deco.randf_range(0.35, 0.8)
					put("deco", Vector3(wide, h, wide), p + Vector3(d.x, 0, d.y) * 1.75 + side + Vector3(0, h * 0.45, 0), warm.darkened(0.1 + deco.randf() * 0.25), deco.randf() * TAU, "cone")
		if holes.has(cell + Vector2i.UP) and holes.has(cell + Vector2i.DOWN):
			for k in 5:
				put("plank", Vector3(0.7, 0.14, 4.0), p + Vector3(k * 0.8 - 1.6, 0.05, 0), _shade(WOOD, 0.25))
			for z in [-2.0, 2.0]:
				put("plank", Vector3(CELL, 0.14, 0.14), p + Vector3(0, 1.0, z), DARKWOOD)
				put("plank", Vector3(0.22, 1.1, 0.22), p + Vector3(-1.8, 0.55, z), DARKWOOD)
			return
		var mark := landmark(b, cell)
		if mark >= 0:
			_landmark(b, p, mark, warm)
			return
		if tone > 0.78:  # hamparan lumut
			for k in 3:
				put(t6[2][0], Vector3(rng.randf_range(1.4, 2.8), 0.04, rng.randf_range(1.4, 2.8)), p + Vector3(rng.randf_range(-1, 1), 0.02 + k * 0.006, rng.randf_range(-1, 1)), _shade(t6[2][1], 0.2), rng.randf() * 3)
		if on_path(b, cell):
			for k in 5:  # batu jalan
				put("cobble", Vector3(rng.randf_range(1.0, 1.8), 0.07, rng.randf_range(1.0, 1.8)), p + Vector3(rng.randf_range(-1.4, 1.4), 0.03 + k * 0.004, rng.randf_range(-1.4, 1.4)), _shade(t6[3], 0.25), rng.randf() * 3)
			if cell.x % 9 == 4 and cell.y == 0:  # penyangga kayu tambang
				for z in [-5.2, 5.2]:
					put("plank", Vector3(0.6, 5.4, 0.6), p + Vector3(0, 2.7, z), DARKWOOD)
					solid(p.x, p.z + z, 0.5)
				put("plank", Vector3(0.7, 0.6, 11.4), p + Vector3(0, 5.5, 0), WOOD)
				for z in [-2.6, 2.6]:
					put("plank", Vector3(0.1, 0.7, 0.1), p + Vector3(0, 4.9, z), DARKWOOD)
					put("glow", Vector3(0.45, 0.55, 0.45), p + Vector3(0, 4.35, z), AMBER if b == 0 else t6[6])
		elif rng.randf() < 0.07:  # retakan lava
			var at := p + Vector3(0, 0.03, 0)
			var yr := rng.randf() * TAU
			for k in 4:
				yr += rng.randf_range(-0.9, 0.9)
				var step := Vector3(sin(yr), 0, cos(yr)) * 0.8
				put("glow", Vector3(0.13 - k * 0.022, 0.03, 0.9), at + step / 2, (t6[4] as Color).darkened(rng.randf() * 0.25), yr)
				at += step
		if rng.randf() < 0.5:
			for i in rng.randi_range(1, 4):
				var s := rng.randf_range(0.15, 0.55)
				put("rock", Vector3(s * 1.4, s * 0.7, s), p + Vector3(rng.randf_range(-1.8, 1.8), s * 0.25, rng.randf_range(-1.8, 1.8)), _shade(warm, 0.4), rng.randf() * 3, "box", rng.randf_range(-0.2, 0.2))
		return
	var near := false
	var edge: Array[Vector2i] = []
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			var o := cell + Vector2i(dx, dz)
			near = near or open.has(o) or holes.has(o)
			if absi(dx) + absi(dz) == 1 and open.has(o):
				edge.append(Vector2i(dx, dz))
	if not near:
		return
	_ceiling(b, cell, wall)
	# tebing: tiga lapis miring, puncak bergerigi
	var y := -1.0
	for layer in 3:
		var h := rng.randf_range(3.5, 6.5)
		var shade := warm.darkened([0.12, 0.34, 0.52][layer])
		put("rock", Vector3(CELL + rng.randf_range(0.1, 0.9), h, CELL + rng.randf_range(0.1, 0.9)), p + Vector3(rng.randf_range(-0.3, 0.3), y + h / 2, rng.randf_range(-0.3, 0.3)), _shade(shade, 0.18), rng.randf_range(-0.2, 0.2), "box", rng.randf_range(-0.07, 0.07))
		y += h - 0.3
	put("rock", Vector3(3.2, rng.randf_range(2.0, 5.0), 3.2), p + Vector3(0, y + 1.0, 0), warm.darkened(0.55), rng.randf() * 3, "prism", rng.randf_range(-0.25, 0.25))
	for d in edge:
		var out := Vector3(-d.x, 0, -d.y)  # menjauhi dinding
		var face := p + Vector3(d.x * 2.0, 0, d.y * 2.0)
		var side := Vector3(absi(d.y), 0, absi(d.x))
		put("rock", Vector3(CELL * 0.8 if d.y != 0 else 1.0, 0.7, CELL * 0.8 if d.x != 0 else 1.0), face + out * 0.25 + Vector3(0, rng.randf_range(2.6, 5.0), 0), _shade(warm.lightened(0.14), 0.15), rng.randf_range(-0.15, 0.15))  # birai batu
		for i in 3:
			var s := rng.randf_range(0.8, 2.0)
			put("rock", Vector3(s, s * rng.randf_range(0.6, 1.3), s), face + out * 0.3 + side * rng.randf_range(-1.8, 1.8) + Vector3(0, s * 0.25, 0), _shade(warm, 0.4), rng.randf() * 3, "box", rng.randf_range(-0.45, 0.45))
		var roll := rng.randf()
		if roll < 0.12:  # kristal raksasa
			_crystals(face + out * 0.5, side, out, t6[5])
		elif roll < 0.21:  # jamur menyala, atau benda khas gua
			if b in [0, 2]:
				_mushrooms(face + out * 0.6, side, out)
			else:
				Caves.prop(self, b, face + out * 0.9, rng.randf_range(0.9, 1.4), false)
		elif roll < 0.33:  # obor besar
			var t := face + out * 0.45
			put("plank", Vector3(0.22, 1.4, 0.22), t + Vector3(0, 2.2, 0), DARKWOOD)
			put("glow", Vector3(0.6, 0.8, 0.6), t + Vector3(0, 3.2, 0), t6[6])
			put("glow", Vector3(0.34, 0.6, 0.34), t + Vector3(0, 3.7, 0), (t6[6] as Color).lightened(0.55), PI / 4)
		elif roll < 0.39 and b <= 1:  # peti dan tong tambang
			var t := face + out * 0.9
			for k in [Vector3(-0.6, 0.5, 0), Vector3(0.5, 0.45, 0.1), Vector3(-0.1, 1.4, 0)]:
				put("plank", Vector3(0.95, 0.95, 0.95), t + side * k.x + Vector3(0, k.y, 0), _shade(WOOD, 0.3), rng.randf())
			solid(t.x, t.z, 1.1)
		elif roll < 0.44 and b <= 1:  # rel dan gerobak berisi ore
			var t := face + out * 1.5
			var yr := atan2(side.x, side.z)
			for k in 6:
				put("plank", Vector3(1.6, 0.08, 0.25), t + side * (k * 0.7 - 1.75) + Vector3(0, 0.05, 0), DARKWOOD, yr)
			for w in [-0.55, 0.55]:
				put("plain", Vector3(0.1, 0.1, 4.2), t + out * w + Vector3(0, 0.14, 0), Color(0.45, 0.45, 0.5), yr)
			put("plank", Vector3(1.3, 0.8, 1.7), t + Vector3(0, 0.75, 0), Color(0.42, 0.3, 0.22), yr)
			for k in 5:
				put("glow" if k % 2 == 0 else "rock", Vector3(0.5, 0.45, 0.5), t + side * rng.randf_range(-0.6, 0.6) + Vector3(0, 1.25, 0), AMBER if k % 2 == 0 else warm, rng.randf() * 3, "box", 0.5)
			solid(t.x, t.z, 1.2)
		elif roll < 0.44:
			Caves.prop(self, b, face + out * 1.0, rng.randf_range(0.8, 1.2), false)

const GOLD := Color(0.86, 0.66, 0.2)

func _bell(at: Vector3, s: float) -> void:
	put("plain", Vector3(0.2, 1.0, 0.2) * s, at + Vector3(0, 1.5 * s, 0), DARKWOOD)
	put("plain", Vector3(1.4, 1.5, 1.4) * s, at + Vector3(0, 0.25 * s, 0), GOLD, 0.0, "drum")
	put("plain", Vector3(2.1, 0.5, 2.1) * s, at + Vector3(0, -0.7 * s, 0), GOLD.darkened(0.2), 0.0, "drum")
	put("glow", Vector3(0.4, 0.4, 0.4) * s, at + Vector3(0, -1.2 * s, 0), AMBER)

# hiasan per zona gua 1
func _zones(node: Node3D) -> void:
	var keep := root
	root = node
	_flush(func() -> void:
		var stone := Color(0.55, 0.55, 0.58)
		# warga yang membatu
		var hall := cell_center(0, halls0[1])
		for i in 7:
			var a := TAU * i / 7.0 + 0.4
			var p := hall + Vector3(sin(a) * 7.0, 0, cos(a) * 7.0)
			var yr := a + PI + rng.randf_range(-0.6, 0.6)
			put("rock", Vector3(1.6, 0.4, 1.6), p + Vector3(0, 0.2, 0), stone.darkened(0.3), yr)
			for side in [-0.22, 0.22]:
				put("rock", Vector3(0.3, 0.8, 0.3), p + Vector3(cos(yr) * side, 0.8, -sin(yr) * side), stone, yr)
			put("rock", Vector3(0.8, 0.9, 0.45), p + Vector3(0, 1.65, 0), stone, yr, "box", rng.randf_range(-0.2, 0.3))
			put("rock", Vector3(0.55, 0.5, 0.5), p + Vector3(0, 2.35, 0), stone.lightened(0.12), yr)
			solid(p.x, p.z, 0.8)
		# tambang tua: rel, bantalan, gerobak
		var mine := cell_center(0, halls0[2])
		for k in 24:
			put("plank", Vector3(0.35, 0.1, 2.0), mine + Vector3(k * 1.4 - 16.0, 0.05, 6.0), DARKWOOD)
		for z in [5.35, 6.65]:
			put("plain", Vector3(33.0, 0.14, 0.14), mine + Vector3(0, 0.14, z), Color(0.45, 0.45, 0.5))
		for x in [-8.0, 9.0]:
			var c: Vector3 = mine + Vector3(x, 0, 6.0)
			put("plank", Vector3(2.0, 0.9, 1.4), c + Vector3(0, 0.9, 0), WOOD)
			put("rock", Vector3(1.5, 0.5, 1.0), c + Vector3(0, 1.5, 0), Color(0.16, 0.14, 0.16))
			for dx in [-0.7, 0.7]:
				put("plain", Vector3(0.6, 0.6, 1.6), c + Vector3(dx, 0.35, 0), Color(0.2, 0.2, 0.22))
			solid(c.x, c.z, 1.2)
		# cahaya biru menuntun ke cabang rahasia
		var end := cell_center(0, secret0)
		for k in range(1, 8):
			put("glow", Vector3(0.35, 0.5, 0.35), mine.lerp(end, k / 8.0) + Vector3(1.6, 0.25, 0), TEAL, k, "prism")
		for dx in [-6.0, 6.0]:
			_crystals(end + Vector3(dx, 0, -4.0), Vector3.RIGHT, Vector3.BACK)
		# api unggun
		var fire := cell_center(0, halls0[3])
		for k in 4:
			put("plank", Vector3(0.3, 0.3, 1.8), fire + Vector3(0, 0.15 + k * 0.02, 0), DARKWOOD, k * PI / 4)
		for k in 3:
			put("glow", Vector3(0.7 - k * 0.18, 1.1 + k * 0.3, 0.7 - k * 0.18), fire + Vector3(0, 0.7 + k * 0.1, 0), [LAVA, AMBER, Color(1.0, 0.9, 0.4)][k], k * 0.7, "prism")
		for x in [-2.6, 2.6]:
			put("plank", Vector3(0.7, 0.45, 2.4), fire + Vector3(x, 0.25, 0), WOOD)
		# ruang lonceng: lingkaran obor dan lonceng raksasa di belakang
		var arena := cell_center(0, halls0[4])
		for i in 12:
			var a := TAU * i / 12.0
			if i % 3 == 0:
				continue  # empat jalan masuk
			var p := arena + Vector3(sin(a) * 13.0, 0, cos(a) * 13.0)
			put("brick", Vector3(1.1, 3.2, 1.1), p + Vector3(0, 1.6, 0), Color(0.5, 0.42, 0.36))
			put("glow", Vector3(0.5, 0.8, 0.5), p + Vector3(0, 3.7, 0), AMBER, a, "prism")
			solid(p.x, p.z, 0.8)
		var back := arena + Vector3(15.0, 0, 0)
		for z in [-3.5, 3.5]:
			put("plank", Vector3(1.0, 11.0, 1.0), back + Vector3(0, 5.5, z), DARKWOOD)
			solid(back.x, back.z + z, 0.8)
		put("plank", Vector3(1.2, 1.0, 8.4), back + Vector3(0, 11.2, 0), WOOD)
		_bell(back + Vector3(0, 8.0, 0), 2.4))
	root = keep

func _theme(node: Node3D, b: int) -> void:
	var keep := root
	root = node
	_flush(func() -> void:
		var centers: Array = zones[b].map(func(c: Vector2i) -> Vector3: return cell_center(b, c))
		var spots: Array = []
		for c: Vector2i in cells(b):
			# tepi jalan saja, di luar aula khusus dan lorong tengah
			if posmod(hash(c + Vector2i(b, 7)), 100) < 6 and not on_path(b, c) and landmark(b, c) < 0 and c.x > 3 and c.x < COLS - 3 and not (cells(b).has(c + Vector2i.UP) and cells(b).has(c + Vector2i.DOWN)) and not zones[b].any(func(h: Vector2i) -> bool: return (h - c).length() < 5.0):
				spots.append(cell_center(b, c))
		Caves.decorate(self, b, centers, spots)
		var end := cell_center(b, secrets[b])  # cahaya penuntun ke cabang rahasia
		for k in range(1, 8):
			put("glow", Vector3(0.35, 0.5, 0.35), centers[2].lerp(end, k / 8.0) + Vector3(1.6, 0.25, 0), THEME[b][5], k, "prism")
		for dx in [-6.0, 6.0]:
			_crystals(end + Vector3(dx, 0, -4.0), Vector3.RIGHT, Vector3.BACK, THEME[b][5]))
	root = keep
