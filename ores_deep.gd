extends RefCounted
# Bentuk 3D ore gua 2-10. Tiap ore punya bentuk sendiri sesuai namanya.

const Rock := preload("res://rock.gd")

# tekstur permukaan per gua (gua 2 sampai 10)
const SURFACE := ["logam", "batu", "halus", "batu", "halus", "batu", "halus", "batu", "batu"]
const UP := Vector3.UP

static func _o() -> GDScript:
	return load("res://ores.gd")

static func build(n: Node3D, key: int, c: Color, rng: RandomNumberGenerator) -> void:
	var i := key % 9
	match key / 9:
		1: _mine(n, i, c, rng)
		2: _spore(n, i, c, rng)
		3: _ice(n, i, c, rng)
		4: _sand(n, i, c, rng)
		5: _geode(n, i, c, rng)
		6: _magma(n, i, c, rng)
		7: _sea(n, i, c, rng)
		8: _dark(n, i, c, rng)
		9: _plague(n, i, c, rng)

# ---------- bahan bentuk ----------

static func rock(n: Node3D, rng: RandomNumberGenerator, at: Vector3, size: Vector3, c: Color, metal := 0.0, rough := 0.9) -> void:
	_o()._stone(n, rng, at, size, c, metal, rough)

static func box(n: Node3D, at: Vector3, size: Vector3, c: Color, rot := Vector3.ZERO, metal := 0.0, rough := 0.7) -> void:
	_o()._part(n, _o()._box(size.x, size.y, size.z), at, c, metal, rough, rot)

static func glow(n: Node3D, at: Vector3, size: Vector3, c: Color, rot := Vector3.ZERO) -> void:
	_o()._part(n, _o()._box(size.x, size.y, size.z), at, c, 0.0, 1.0, rot, true)

static func ball(n: Node3D, at: Vector3, r: float, c: Color, size := Vector3.ONE, metal := 0.0, rough := 0.5, sides := 12, lit := true) -> void:
	_o()._part(n, _o()._ball(r, r * 2.0, sides), at, c, metal, rough, Vector3.ZERO, not lit, size)

static func tube(n: Node3D, at: Vector3, top: float, bottom: float, h: float, c: Color, sides := 10, rot := Vector3.ZERO, metal := 0.0, rough := 0.6, lit := true, size := Vector3.ONE) -> void:
	_o()._part(n, _o()._tube(top, bottom, h, sides), at, c, metal, rough, rot, not lit, size)

static func ring(n: Node3D, at: Vector3, r: float, thick: float, c: Color, rot := Vector3.ZERO, metal := 0.0, rough := 0.4, lit := true) -> void:
	var m := TorusMesh.new()
	m.outer_radius = r
	m.inner_radius = r - thick
	m.rings = 24
	m.ring_segments = 8
	_o()._part(n, m, at, c, metal, rough, rot, not lit)

# kristal: daftar [arah, panjang, lebar], semua digabung jadi satu mesh
static func crystals(n: Node3D, at: Vector3, list: Array, c: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in list:
		Rock._crystal(st, at, (s[0] as Vector3).normalized(), s[1], s[2], c)
	_o()._part(n, st.commit(), Vector3.ZERO, Color.WHITE, 0.0, 1.0, Vector3.ZERO, true, Vector3.ONE, true)

# duri/kerucut dari titik `at` ke arah `dir`
static func spike(n: Node3D, at: Vector3, dir: Vector3, length: float, width: float, c: Color, sides := 6, metal := 0.0, rough := 0.6, lit := true) -> void:
	var d := dir.normalized()
	var turn := Basis(Quaternion(UP, d)).get_euler()
	tube(n, at + d * length / 2, 0.0, width, length, c, sides, turn, metal, rough, lit)

# batang/urat dari a ke b
static func rod(n: Node3D, a: Vector3, b: Vector3, r: float, c: Color, lit := true, metal := 0.0) -> void:
	var d := b - a
	tube(n, (a + b) / 2, r * 0.7, r, d.length(), c, 6, Basis(Quaternion(UP, d.normalized())).get_euler(), metal, 0.6, lit)

static func base(n: Node3D, rng: RandomNumberGenerator, c: Color, w := 0.46) -> void:
	rock(n, rng, Vector3(0, -0.33, 0), Vector3(w, 0.18, w * 0.8), c)

static func scatter(n: Node3D, rng: RandomNumberGenerator, c: Color, count: int, size := 0.05, lit := true) -> void:
	for i in count:
		var a := rng.randf() * TAU
		var at := Vector3(sin(a) * rng.randf_range(0.3, 0.62), -0.43, cos(a) * rng.randf_range(0.25, 0.52))
		if lit:
			rock(n, rng, at, Vector3.ONE * rng.randf_range(size * 0.6, size * 1.3), c)
		else:
			glow(n, at + Vector3(0, rng.randf_range(0.0, 0.9), 0), Vector3.ONE * size * 0.6, c, Vector3(0.7, 0.7, 0))

# ---------- gua 2: tambang terbengkalai ----------

static func _mine(n: Node3D, i: int, c: Color, rng: RandomNumberGenerator) -> void:
	var dark := c.darkened(0.45)
	match i:
		0:  # Rust: pelat karatan miring berpaku
			for k in 4:
				box(n, Vector3(rng.randf_range(-0.12, 0.12), -0.36 + k * 0.19, 0), Vector3(0.72 - k * 0.09, 0.09, 0.56 - k * 0.07), c.darkened(rng.randf() * 0.4), Vector3(rng.randf_range(-0.2, 0.2), rng.randf(), rng.randf_range(-0.2, 0.2)), 0.5, 0.9)
			for k in 8:
				ball(n, Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3), 0.3), 0.035, Color(0.35, 0.18, 0.1))
			scatter(n, rng, c.darkened(0.2), 14)
		1:  # Iron: bijih besi kotak bertumpuk
			for p in [[0.0, -0.18, 0.0, 0.46], [0.3, -0.28, 0.16, 0.28], [-0.3, -0.3, 0.14, 0.24], [0.04, 0.18, 0.02, 0.3]]:
				box(n, Vector3(p[0], p[1], p[2]), Vector3.ONE * p[3], c.darkened(rng.randf() * 0.25), Vector3(rng.randf() * 0.5, rng.randf(), rng.randf() * 0.3), 0.8, 0.45)
			scatter(n, rng, dark, 10)
		2:  # Nickel: butiran bulat mengkilap
			for p in [[0.0, -0.12, 0.0, 0.32], [0.34, -0.26, 0.1, 0.19], [-0.33, -0.27, 0.08, 0.18], [0.08, 0.24, 0.06, 0.18], [-0.18, 0.12, 0.2, 0.13], [0.2, -0.34, 0.34, 0.11], [-0.14, -0.35, 0.34, 0.1]]:
				ball(n, Vector3(p[0], p[1], p[2]), p[3], c.darkened(rng.randf() * 0.2), Vector3.ONE, 0.8, 0.15, 16)
		3:  # Old Steel: potongan rel tua
			for x in [-0.2, 0.22]:
				box(n, Vector3(x, -0.02, 0), Vector3(0.16, 0.07, 0.95), c, Vector3(0, x * 0.5, 0), 0.9, 0.35)
				box(n, Vector3(x, -0.14, 0), Vector3(0.06, 0.18, 0.93), dark, Vector3(0, x * 0.5, 0), 0.8, 0.6)
				box(n, Vector3(x, -0.25, 0), Vector3(0.2, 0.05, 0.93), c.darkened(0.2), Vector3(0, x * 0.5, 0), 0.8, 0.5)
			for z in [-0.28, 0.24]:
				box(n, Vector3(0, -0.34, z), Vector3(0.9, 0.12, 0.17), Color(0.36, 0.23, 0.14))
				for x in [-0.34, 0.36]:
					ball(n, Vector3(x, -0.26, z), 0.04, Color(0.55, 0.38, 0.26))
		4:  # Cobalt: kristal biru tumbuh dari batu gelap
			base(n, rng, Color(0.2, 0.2, 0.26))
			crystals(n, Vector3(0, -0.3, 0), [[Vector3(0, 1, 0), 0.85, 0.17], [Vector3(0.7, 0.7, 0.2), 0.6, 0.13], [Vector3(-0.7, 0.6, 0.2), 0.55, 0.12], [Vector3(0.2, 0.5, 0.8), 0.4, 0.1], [Vector3(-0.3, 0.8, -0.5), 0.6, 0.11]], c)
		5:  # Titanium: prisma segi enam ramping
			base(n, rng, Color(0.32, 0.34, 0.38))
			for p in [[0.0, 0.0, 0.85], [0.24, 0.06, 0.6], [-0.23, 0.02, 0.68], [0.08, 0.22, 0.45], [-0.1, -0.2, 0.55]]:
				tube(n, Vector3(p[0], -0.3 + p[2] / 2, p[1]), 0.11, 0.11, p[2], c, 6, Vector3(p[1] * 0.5, 0, -p[0] * 0.5), 0.9, 0.2)
				tube(n, Vector3(p[0] * (1 + p[2] * 0.25), -0.27 + p[2], p[1] * (1 + p[2] * 0.25)), 0.02, 0.11, 0.08, c.lightened(0.5), 6, Vector3(p[1] * 0.5, 0, -p[0] * 0.5), 0.9, 0.15)
		6:  # Ghost Gear: roda gigi hantu melayang
			for g in [[Vector3(-0.08, 0.04, 0), 0.36, 10], [Vector3(0.36, -0.24, 0.1), 0.18, 7]]:
				var at: Vector3 = g[0]
				var r: float = g[1]
				ring(n, at, r, r * 0.34, c, Vector3(PI / 2, 0, 0), 0.5, 0.3)
				ring(n, at, r * 0.28, r * 0.14, c.lightened(0.4), Vector3(PI / 2, 0, 0), 0.0, 1.0, false)
				for k in g[2]:
					var a: float = TAU * k / g[2]
					box(n, at + Vector3(cos(a), sin(a), 0) * r * 1.08, Vector3(r * 0.24, r * 0.2, r * 0.22), c, Vector3(0, 0, a), 0.5, 0.3)
				for k in 3:
					box(n, at, Vector3(r * 1.5, r * 0.09, r * 0.09), c.darkened(0.25), Vector3(0, 0, TAU * k / 6), 0.5, 0.4)
			scatter(n, rng, c.lightened(0.3), 12, 0.05, false)
		7:  # Meteoric Iron: bola meteor berkawah dengan bintik menyala
			ball(n, Vector3(0, -0.02, 0), 0.4, c.darkened(0.55), Vector3(1, 0.92, 1), 0.7, 0.55, 9)
			for d in [Vector3(0.3, 0.3, 1), Vector3(-0.5, -0.1, 0.9), Vector3(0.4, -0.5, 0.8), Vector3(-0.2, 0.7, 0.7)]:
				var at: Vector3 = Vector3(0, -0.02, 0) + d.normalized() * 0.39
				ring(n, at, 0.11, 0.035, c.darkened(0.2), Basis(Quaternion(UP, d.normalized())).get_euler(), 0.6, 0.5)
				ball(n, at - d.normalized() * 0.03, 0.06, c.lightened(0.4), Vector3.ONE, 0.0, 1.0, 8, false)
			for k in 3:
				spike(n, Vector3(-0.25, 0.2, -0.1), Vector3(-1, 0.8 + k * 0.25, -0.3), 0.42 - k * 0.07, 0.09, Color(1.0, 0.55 + k * 0.15, 0.3), 6, 0.0, 1.0, false)
		8:  # Oathnail: paku sumpah merah menancap
			base(n, rng, Color(0.22, 0.14, 0.16))
			for p in [[0.0, 0.0, 1.0, 0.0], [0.28, 0.1, 0.7, -0.45], [-0.3, 0.06, 0.62, 0.5]]:
				var up := Vector3(sin(-p[3]), cos(p[3]), 0)
				var foot := Vector3(p[0], -0.3, p[1])
				rod(n, foot, foot + up * p[2], 0.065, c, true, 0.8)
				box(n, foot + up * p[2], Vector3(0.24, 0.08, 0.24), c.darkened(0.3), Vector3(0, 0.5, p[3]), 0.8, 0.3)
				ring(n, foot + up * p[2] * 0.6, 0.11, 0.035, Color(0.85, 0.7, 0.4), Vector3(0, 0, p[3]), 0.8, 0.3)
			scatter(n, rng, c.lightened(0.2), 9, 0.05, false)

# ---------- gua 3: rimba spora ----------

static func _shroom(n: Node3D, at: Vector3, h: float, r: float, cap: Color, dot: Color) -> void:
	tube(n, at + Vector3(0, h / 2, 0), r * 0.3, r * 0.45, h, Color(0.85, 0.82, 0.7))
	ball(n, at + Vector3(0, h, 0), r, cap, Vector3(1, 0.55, 1))
	for k in 4:
		var a := TAU * k / 4 + at.x * 3
		ball(n, at + Vector3(sin(a) * r * 0.55, h + r * 0.43, cos(a) * r * 0.55), r * 0.14, dot, Vector3.ONE, 0.0, 1.0, 6, false)

static func _spore(n: Node3D, i: int, c: Color, rng: RandomNumberGenerator) -> void:
	var moss := Color(0.36, 0.6, 0.24)
	var wood := Color(0.42, 0.28, 0.16)
	match i:
		0:  # Mossrock: batu berselimut lumut
			rock(n, rng, Vector3(0, -0.12, 0), Vector3(0.48, 0.34, 0.42), Color(0.45, 0.46, 0.42))
			for k in 11:
				var a := rng.randf() * TAU
				var r := rng.randf_range(0.0, 0.3)
				ball(n, Vector3(sin(a) * r, 0.2 - r * 0.4, cos(a) * r), rng.randf_range(0.09, 0.17), c.darkened(rng.randf() * 0.3), Vector3(1, 0.5, 1), 0.0, 1.0, 8)
			_shroom(n, Vector3(0.38, -0.42, 0.24), 0.2, 0.09, Color(0.85, 0.3, 0.2), Color.WHITE)
		1:  # Silver: urat perak bercabang di batu
			rock(n, rng, Vector3(0, -0.2, 0), Vector3(0.44, 0.3, 0.38), Color(0.3, 0.32, 0.33))
			var tips := [Vector3(0, 0.45, 0.1), Vector3(-0.42, 0.24, 0.12), Vector3(0.44, 0.2, 0.16), Vector3(0.18, 0.34, -0.2)]
			for t in tips:
				var mid: Vector3 = Vector3(0, -0.02, 0.1).lerp(t, 0.55) + Vector3(rng.randf_range(-0.08, 0.08), 0.04, 0.04)
				rod(n, Vector3(0, -0.1, 0.1), mid, 0.07, c, true, 0.9)
				rod(n, mid, t, 0.045, c, true, 0.9)
				ball(n, t, 0.07, c.lightened(0.3), Vector3.ONE, 0.9, 0.1)
		2:  # Amber: getah membatu berisi serangga
			ball(n, Vector3(0, -0.02, 0), 0.4, c, Vector3(0.95, 1.1, 0.7), 0.2, 0.05, 18)
			ball(n, Vector3(0.32, -0.3, 0.14), 0.16, c.darkened(0.15), Vector3(1, 0.8, 1), 0.2, 0.05)
			var bug := Color(0.2, 0.1, 0.03)
			ball(n, Vector3(0, 0, 0.29), 0.07, bug, Vector3(0.8, 1.3, 0.5))
			ball(n, Vector3(0, 0.11, 0.29), 0.045, bug)
			for k in 3:
				for x in [-1, 1]:
					box(n, Vector3(x * 0.09, -0.07 + k * 0.07, 0.29), Vector3(0.11, 0.015, 0.015), bug, Vector3(0, 0, x * (k - 1) * 0.5))
			glow(n, Vector3(-0.17, 0.2, 0.26), Vector3(0.05, 0.11, 0.01), Color(1, 0.95, 0.75), Vector3(0, 0, -0.5))
		3:  # Emerald: permata potong persegi dalam dudukan batu
			base(n, rng, Color(0.3, 0.33, 0.28))
			for p in [[Vector3(0, 0.08, 0), 0.3, 0.0], [Vector3(0.34, -0.14, 0.14), 0.15, -0.5], [Vector3(-0.33, -0.16, 0.12), 0.14, 0.55]]:
				var r: float = p[1]
				var tilt := Vector3(0, 0, p[2])
				var up := Basis.from_euler(tilt) * UP
				tube(n, p[0], r, r, r * 0.8, c, 8, tilt, 0.4, 0.08)
				tube(n, p[0] + up * r * 0.62, r * 0.55, r, r * 0.45, c.lightened(0.3), 8, tilt, 0.4, 0.08)
				tube(n, p[0] - up * r * 0.75, r, r * 0.25, r * 0.7, c.darkened(0.3), 8, tilt, 0.4, 0.1)
		4:  # Ancient Sap: tetesan getah dari tunggul tua
			tube(n, Vector3(0, -0.28, 0), 0.34, 0.42, 0.32, wood, 9)
			ring(n, Vector3(0, -0.11, 0), 0.24, 0.03, wood.lightened(0.35))
			ring(n, Vector3(0, -0.11, 0), 0.13, 0.03, wood.lightened(0.35))
			ball(n, Vector3(0, 0.12, 0), 0.23, c, Vector3.ONE, 0.2, 0.05, 16)
			spike(n, Vector3(0, 0.25, 0), UP, 0.3, 0.17, c, 16, 0.2, 0.05)
			for p in [Vector3(0.34, -0.2, 0.18), Vector3(-0.3, -0.3, 0.26), Vector3(0.12, -0.14, 0.34)]:
				rod(n, Vector3(p.x * 0.8, -0.11, p.z * 0.8), p, 0.035, c)
				ball(n, p, 0.055, c.lightened(0.15), Vector3.ONE, 0.2, 0.05)
		5:  # Sporeglass: gelembung kaca spora menyala
			for p in [[0.0, 0.3, 0.0, 0.22], [-0.3, 0.06, 0.1, 0.16], [0.3, 0.12, 0.04, 0.18]]:
				var at := Vector3(p[0], p[1], p[2])
				rod(n, Vector3(p[0] * 0.3, -0.4, 0), at, 0.035, moss)
				ball(n, at, p[3], c.darkened(0.1), Vector3.ONE, 0.3, 0.02, 16)
				ball(n, at + Vector3(0, 0, p[3] * 0.85), p[3] * 0.3, Color(0.95, 1.0, 0.85), Vector3.ONE, 0.0, 1.0, 8, false)
				ring(n, at - Vector3(0, p[3] * 0.75, 0), p[3] * 0.75, 0.03, moss.darkened(0.2))
			base(n, rng, Color(0.22, 0.3, 0.2))
			scatter(n, rng, c, 16, 0.045, false)
		6:  # Ironroot: akar besi melilit inti
			rock(n, rng, Vector3(0, -0.02, 0), Vector3(0.27, 0.3, 0.26), Color(0.34, 0.34, 0.36), 0.8, 0.4)
			for k in 7:
				var a := TAU * k / 7
				var foot := Vector3(sin(a) * 0.58, -0.45, cos(a) * 0.46)
				var knee := Vector3(sin(a + 0.4) * 0.36, -0.12, cos(a + 0.4) * 0.34)
				rod(n, foot, knee, 0.08, c)
				rod(n, knee, Vector3(sin(a + 1.0) * 0.14, 0.34 + (k % 3) * 0.06, cos(a + 1.0) * 0.14), 0.055, c.lightened(0.1))
		7:  # Fungal Eye: jamur bermata
			base(n, rng, Color(0.24, 0.2, 0.26))
			tube(n, Vector3(0, -0.14, 0), 0.16, 0.24, 0.36, Color(0.82, 0.76, 0.68))
			ball(n, Vector3(0, 0.18, 0), 0.34, Color(0.95, 0.92, 0.88), Vector3.ONE, 0.0, 0.2, 18)
			ball(n, Vector3(0, 0.18, 0.28), 0.17, c, Vector3(1, 1, 0.5), 0.0, 0.1, 16, false)
			ball(n, Vector3(0, 0.18, 0.37), 0.075, Color(0.08, 0.02, 0.06), Vector3(0.6, 1.3, 0.4))
			ball(n, Vector3(0.06, 0.25, 0.4), 0.025, Color.WHITE, Vector3.ONE, 0.0, 1.0, 6, false)
			ball(n, Vector3(0, 0.43, -0.04), 0.33, c.darkened(0.4), Vector3(1.15, 0.55, 1.1))
			_shroom(n, Vector3(-0.4, -0.42, 0.16), 0.22, 0.11, c, Color.WHITE)
			_shroom(n, Vector3(0.4, -0.42, 0.2), 0.14, 0.08, c, Color.WHITE)
		8:  # Wildheart: benih hati berdaun
			for x in [-0.14, 0.14]:
				ball(n, Vector3(x, 0.14, 0), 0.22, c, Vector3.ONE, 0.2, 0.15, 14)
			tube(n, Vector3(0, -0.12, 0), 0.33, 0.02, 0.42, c, 14, Vector3.ZERO, 0.2, 0.15, true, Vector3(1, 1, 0.65))
			rod(n, Vector3(0, -0.45, 0), Vector3(0, -0.28, 0), 0.06, wood)
			for k in 6:
				var a := TAU * k / 6
				ball(n, Vector3(sin(a) * 0.34, -0.36, cos(a) * 0.3), 0.18, moss.lightened(rng.randf() * 0.2), Vector3(0.9 + absf(sin(a)) * 0.6, 0.18, 0.9 + absf(cos(a)) * 0.6))
			for x in [-1, 1]:
				rod(n, Vector3(x * 0.1, 0.3, 0), Vector3(x * 0.34, 0.5, 0), 0.025, moss)
				ball(n, Vector3(x * 0.38, 0.52, 0), 0.1, moss, Vector3(1.3, 0.35, 0.8))
			scatter(n, rng, c.lightened(0.35), 10, 0.045, false)

# ---------- gua 4: jurang beku ----------

static func _ice(n: Node3D, i: int, c: Color, rng: RandomNumberGenerator) -> void:
	var snow := Color(0.94, 0.97, 1.0)
	match i:
		0:  # Murky Ice: balok es keruh berisi batu
			for p in [[0.0, -0.1, 0.0, 0.54], [0.34, -0.3, 0.2, 0.26], [-0.34, -0.31, 0.16, 0.24]]:
				box(n, Vector3(p[0], p[1], p[2]), Vector3.ONE * p[3], c.darkened(rng.randf() * 0.15), Vector3(rng.randf() * 0.2, rng.randf(), rng.randf() * 0.2), 0.3, 0.1)
			rock(n, rng, Vector3(0.02, 0.2, 0.02), Vector3(0.14, 0.09, 0.12), Color(0.3, 0.33, 0.38))
			box(n, Vector3(-0.05, 0.19, 0.1), Vector3(0.02, 0.02, 0.4), snow, Vector3(0, 0.8, 0))
			scatter(n, rng, snow, 12)
		1:  # Snow Quartz: kuarsa putih di gundukan salju
			ball(n, Vector3(0, -0.4, 0), 0.5, snow, Vector3(1.1, 0.32, 0.9), 0.0, 1.0)
			crystals(n, Vector3(0, -0.34, 0), [[Vector3(0.1, 1, 0), 0.75, 0.16], [Vector3(-0.5, 0.8, 0.3), 0.55, 0.13], [Vector3(0.6, 0.7, 0.1), 0.48, 0.12], [Vector3(0.1, 0.6, 0.7), 0.34, 0.09]], c)
			scatter(n, rng, snow, 10, 0.06)
		2:  # Sapphire: permata biru lancip ganda
			base(n, rng, Color(0.55, 0.65, 0.75))
			for p in [[0.0, 0.14, 0.28, 0.42], [0.34, -0.14, 0.14, 0.24], [-0.33, -0.16, 0.13, 0.22]]:
				var at := Vector3(p[0], p[1], 0.06)
				spike(n, at, UP, p[3], p[2], c, 6, 0.4, 0.05)
				spike(n, at, -UP, p[3], p[2], c.darkened(0.35), 6, 0.4, 0.08)
				ring(n, at, p[2] * 1.06, 0.025, c.lightened(0.5), Vector3.ZERO, 0.6, 0.1)
		3:  # Frostsilver: bintang salju perak
			for k in 6:
				var a := TAU * k / 6
				var d := Vector3(sin(a), cos(a), 0)
				var mid := Vector3(0, 0.08, 0) + d * 0.3
				rod(n, Vector3(0, 0.08, 0), Vector3(0, 0.08, 0) + d * 0.52, 0.045, c, true, 0.9)
				for s in [-0.8, 0.8]:
					rod(n, mid, mid + d.rotated(Vector3.BACK, s) * 0.17, 0.028, c.lightened(0.3), true, 0.9)
			tube(n, Vector3(0, 0.08, 0), 0.14, 0.14, 0.14, c, 6, Vector3(PI / 2, 0, 0), 0.9, 0.15)
			ball(n, Vector3(0, -0.45, 0), 0.34, snow, Vector3(1.2, 0.3, 1), 0.0, 1.0)
		4:  # Evergleam: obor kristal yang tak padam
			base(n, rng, Color(0.4, 0.5, 0.6))
			ball(n, Vector3(0, 0.08, 0), 0.2, c.lightened(0.6), Vector3.ONE, 0.0, 1.0, 12, false)
			for k in 5:
				var a := TAU * k / 5
				spike(n, Vector3(sin(a) * 0.28, -0.3, cos(a) * 0.26), Vector3(sin(a) * 0.15, 1, cos(a) * 0.15), 0.6, 0.09, c.darkened(0.2), 5, 0.4, 0.1)
			ring(n, Vector3(0, 0.08, 0), 0.34, 0.025, c, Vector3(0.4, 0, 0.3), 0.0, 1.0, false)
			scatter(n, rng, Color.WHITE, 14, 0.045, false)
		5:  # Frostfang: taring es melengkung
			base(n, rng, Color(0.36, 0.46, 0.58))
			for x in [-1.0, 1.0]:
				var a := Vector3(x * 0.3, -0.28, 0)
				var b := Vector3(x * 0.4, 0.12, 0.04)
				rod(n, a, b, 0.15, c)
				spike(n, b, Vector3(-x * 0.55, 1, 0.1), 0.48, 0.11, c.lightened(0.35), 7, 0.3, 0.1)
				ring(n, a + Vector3(0, 0.08, 0), 0.19, 0.05, snow)
			for k in 4:
				spike(n, Vector3(-0.15 + k * 0.1, -0.22, 0.2), Vector3(0, 1, 0.2), 0.2, 0.045, snow)
		6:  # Aurora: pita cahaya warna-warni
			base(n, rng, Color(0.2, 0.26, 0.4))
			for k in 11:
				var x := -0.45 + k * 0.09
				var h := 0.42 + sin(k * 0.8) * 0.18
				var hue := fposmod(0.33 + k * 0.035, 1.0)
				glow(n, Vector3(x, -0.12 + h / 2 + sin(k * 0.6) * 0.1, sin(k * 0.9) * 0.14), Vector3(0.075, h, 0.02), Color.from_hsv(hue, 0.55, 1.0), Vector3(0, cos(k * 0.9) * 0.6, sin(k) * 0.08))
			scatter(n, rng, c, 10, 0.045, false)
		7:  # Dragonbreath: hembusan naga membeku
			base(n, rng, Color(0.28, 0.26, 0.42))
			for k in 7:
				var t := k / 6.0
				var at := Vector3(-0.38 + t * 0.7, -0.2 + sin(t * 2.6) * 0.45, 0)
				rock(n, rng, at, Vector3.ONE * (0.09 + t * 0.14), c.lightened(t * 0.4), 0.3, 0.1)
				if k % 2 == 0:
					spike(n, at, Vector3(-0.4, 1, rng.randf_range(-0.4, 0.4)), 0.24, 0.06, snow)
			for k in 3:
				spike(n, Vector3(0.34, 0.06, 0), Vector3(1, 0.5 - k * 0.55, 0), 0.34, 0.1, c.lightened(0.3), 6, 0.0, 1.0, false)
		8:  # Winter's Tear: tetes air mata es besar
			ball(n, Vector3(0, -0.04, 0), 0.3, c, Vector3.ONE, 0.5, 0.02, 20)
			spike(n, Vector3(0, 0.12, 0), UP, 0.46, 0.245, c, 20, 0.5, 0.02)
			ball(n, Vector3(-0.11, 0.04, 0.26), 0.05, Color.WHITE, Vector3(0.7, 1.6, 0.4), 0.0, 1.0, 8, false)
			for k in 3:
				ring(n, Vector3(0, -0.42 + k * 0.012, 0), 0.34 + k * 0.13, 0.016, Color(0.6, 0.85, 1.0), Vector3.ZERO, 0.0, 1.0, false)
			for k in 8:
				var a := TAU * k / 8
				spike(n, Vector3(sin(a) * 0.46, -0.44, cos(a) * 0.4), Vector3(sin(a) * 0.3, 1, cos(a) * 0.3), 0.22, 0.05, snow)

# ---------- gua 5: makam pasir ----------

static func _sand(n: Node3D, i: int, c: Color, rng: RandomNumberGenerator) -> void:
	var sand := Color(0.85, 0.72, 0.48)
	var gold := Color(1.0, 0.8, 0.28)
	var lapis := Color(0.16, 0.26, 0.66)
	ball(n, Vector3(0, -0.46, 0), 0.52, sand, Vector3(1.15, 0.2, 0.95), 0.0, 1.0)
	match i:
		0:  # Sandstone: lapisan batu pasir
			for k in 5:
				box(n, Vector3(rng.randf_range(-0.05, 0.05), -0.33 + k * 0.15, 0), Vector3(0.8 - k * 0.11, 0.13, 0.55 - k * 0.07), c.darkened(0.22) if k % 2 else c, Vector3(0, rng.randf_range(-0.15, 0.15), 0))
			scatter(n, rng, c.darkened(0.15), 12)
		1:  # Gold: bongkah dan koin emas
			rock(n, rng, Vector3(0, -0.14, 0), Vector3(0.34, 0.3, 0.3), c, 0.35, 0.2)
			rock(n, rng, Vector3(0.14, 0.18, 0.04), Vector3.ONE * 0.19, c.lightened(0.2), 0.9, 0.15)
			for k in 14:
				var a := rng.randf() * TAU
				tube(n, Vector3(sin(a) * rng.randf_range(0.32, 0.56), -0.38 + rng.randf() * 0.04, cos(a) * rng.randf_range(0.28, 0.46)), 0.09, 0.09, 0.025, c.lightened(0.1), 12, Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4)), 0.35, 0.2)
		2:  # Topaz: permata jingga bersegi banyak
			tube(n, Vector3(0, -0.34, 0), 0.26, 0.34, 0.14, sand.darkened(0.3), 8)
			tube(n, Vector3(0, 0.14, 0), 0.24, 0.42, 0.24, c.lightened(0.3), 8, Vector3.ZERO, 0.4, 0.05)
			tube(n, Vector3(0, -0.13, 0), 0.42, 0.14, 0.3, c.darkened(0.15), 8, Vector3.ZERO, 0.4, 0.05)
			tube(n, Vector3(0, 0.27, 0), 0.2, 0.2, 0.02, c.lightened(0.6), 8, Vector3.ZERO, 0.6, 0.05)
			scatter(n, rng, c.lightened(0.4), 9, 0.045, false)
		3:  # Lapis: lempeng tablet biru berbintik emas
			box(n, Vector3(0, 0.02, 0), Vector3(0.56, 0.68, 0.18), c, Vector3(-0.12, 0, 0), 0.2, 0.3)
			tube(n, Vector3(0, 0.36, -0.04), 0.28, 0.28, 0.18, c, 16, Vector3(PI / 2 - 0.12, 0, 0), 0.2, 0.3)
			for k in 24:
				var y := rng.randf_range(-0.28, 0.3)
				glow(n, Vector3(rng.randf_range(-0.24, 0.24), y, 0.095 - y * 0.12), Vector3.ONE * rng.randf_range(0.015, 0.035), gold, Vector3(0, 0, rng.randf()))
			box(n, Vector3(0, -0.34, 0), Vector3(0.7, 0.1, 0.32), sand.darkened(0.25))
		4:  # Royal Bronze: kendi perunggu kerajaan
			ball(n, Vector3(0, -0.12, 0), 0.34, c, Vector3(1, 0.95, 1), 0.8, 0.3, 16)
			tube(n, Vector3(0, 0.24, 0), 0.13, 0.17, 0.2, c, 14, Vector3.ZERO, 0.8, 0.3)
			ring(n, Vector3(0, 0.36, 0), 0.2, 0.08, gold, Vector3.ZERO, 0.8, 0.2)
			ring(n, Vector3(0, -0.12, 0), 0.37, 0.04, gold, Vector3.ZERO, 0.8, 0.2)
			for x in [-1, 1]:
				ring(n, Vector3(x * 0.3, 0.12, 0), 0.14, 0.04, c.darkened(0.2), Vector3(PI / 2, 0, 0), 0.8, 0.3)
			for k in 8:
				var a := TAU * k / 8
				glow(n, Vector3(sin(a) * 0.33, 0.03, cos(a) * 0.33), Vector3(0.05, 0.05, 0.02), lapis.lightened(0.3), Vector3(0, a, PI / 4))
		5:  # Scarab Gold: kumbang skarab
			ball(n, Vector3(0, -0.12, -0.04), 0.3, c, Vector3(1, 0.7, 1.3), 0.9, 0.15, 16)
			box(n, Vector3(0, 0.07, -0.08), Vector3(0.02, 0.05, 0.62), c.darkened(0.6))
			ball(n, Vector3(0, -0.14, 0.38), 0.15, c.darkened(0.25), Vector3(1.2, 0.8, 0.9), 0.9, 0.2)
			for x in [-1, 1]:
				for k in 3:
					var knee := Vector3(x * 0.46, -0.16, -0.3 + k * 0.27)
					rod(n, Vector3(x * 0.24, -0.18, -0.22 + k * 0.2), knee, 0.035, c.darkened(0.4), true, 0.8)
					rod(n, knee, knee + Vector3(x * 0.1, -0.22, 0), 0.028, c.darkened(0.4), true, 0.8)
				spike(n, Vector3(x * 0.08, -0.12, 0.48), Vector3(x * 0.4, 0.3, 1), 0.18, 0.04, gold)
				ball(n, Vector3(x * 0.1, -0.06, 0.46), 0.035, lapis, Vector3.ONE, 0.0, 0.1)
		6:  # Desert Glass: pecahan kaca petir
			for p in [[0.0, 0.0, 0.0, 0.95], [-0.24, 0.1, 0.45, 0.62], [0.25, 0.04, -0.4, 0.7], [0.08, 0.2, -0.9, 0.42], [-0.1, -0.16, 0.9, 0.4]]:
				var d := Vector3(sin(-p[2]), cos(p[2]), p[1])
				spike(n, Vector3(p[0], -0.42, p[1]), d, p[3], 0.13, c.lightened(rng.randf() * 0.3), 4, 0.5, 0.02)
			scatter(n, rng, c, 8, 0.045, false)
		7:  # Pharaoh's Mask: topeng firaun
			box(n, Vector3(0, 0.02, -0.06), Vector3(0.7, 0.6, 0.12), gold, Vector3.ZERO, 0.8, 0.2)
			for k in 5:
				box(n, Vector3(0, -0.2 + k * 0.12, 0.005), Vector3(0.72, 0.045, 0.02), c, Vector3.ZERO, 0.3, 0.3)
			ball(n, Vector3(0, 0.04, 0.06), 0.23, gold.lightened(0.15), Vector3(1, 1.2, 0.6), 0.8, 0.2, 14)
			for x in [-1, 1]:
				glow(n, Vector3(x * 0.09, 0.09, 0.2), Vector3(0.1, 0.035, 0.02), c)
				box(n, Vector3(x * 0.09, 0.14, 0.2), Vector3(0.13, 0.025, 0.02), lapis)
				box(n, Vector3(x * 0.28, -0.3, -0.02), Vector3(0.16, 0.24, 0.1), gold, Vector3(0, 0, x * 0.2), 0.8, 0.2)
			box(n, Vector3(0, -0.28, 0.08), Vector3(0.08, 0.22, 0.08), lapis)
			tube(n, Vector3(0, 0.42, 0.02), 0.03, 0.06, 0.2, c, 8, Vector3(0.2, 0, 0), 0.6, 0.2)
		8:  # Eternal Hourglass: jam pasir abadi
			for y in [-0.36, 0.48]:
				tube(n, Vector3(0, y, 0), 0.34, 0.34, 0.09, gold.darkened(0.15), 8, Vector3.ZERO, 0.8, 0.2)
			tube(n, Vector3(0, 0.26, 0), 0.25, 0.03, 0.36, c.lightened(0.35), 12, Vector3.ZERO, 0.3, 0.02)
			tube(n, Vector3(0, -0.13, 0), 0.03, 0.25, 0.36, c, 12, Vector3.ZERO, 0.3, 0.02)
			for x in [-0.27, 0.27]:
				for z in [-0.14, 0.14]:
					tube(n, Vector3(x, 0.06, z), 0.028, 0.028, 0.8, gold, 8, Vector3.ZERO, 0.8, 0.2)
			glow(n, Vector3(0, 0.06, 0), Vector3(0.035, 0.12, 0.035), Color(1, 1, 0.85))
			ring(n, Vector3(0, 0.06, 0), 0.5, 0.02, c, Vector3(0.35, 0, -0.25), 0.0, 1.0, false)

# ---------- gua 6: katedral geode ----------

static func _geode(n: Node3D, i: int, c: Color, rng: RandomNumberGenerator) -> void:
	var shell := Color(0.34, 0.28, 0.4)
	match i:
		0:  # Quartz: gerombol kuarsa jarum
			base(n, rng, shell)
			var list := []
			for k in 13:
				list.append([Vector3(rng.randf_range(-0.8, 0.8), 1, rng.randf_range(-0.5, 0.8)), rng.randf_range(0.35, 0.8), rng.randf_range(0.05, 0.09)])
			crystals(n, Vector3(0, -0.3, 0), list, c)
		1:  # Amethyst: geode terbelah
			ball(n, Vector3(0, 0, -0.12), 0.46, shell, Vector3(1, 1, 0.6), 0.0, 1.0, 9)
			ring(n, Vector3(0, 0, 0.1), 0.45, 0.09, shell.lightened(0.4), Vector3(PI / 2, 0, 0))
			ring(n, Vector3(0, 0, 0.11), 0.37, 0.06, Color(0.9, 0.86, 0.95), Vector3(PI / 2, 0, 0))
			for k in 11:
				var a := TAU * k / 11
				var at := Vector3(cos(a) * 0.32, sin(a) * 0.32, 0.08)
				crystals(n, at, [[Vector3(-cos(a), -sin(a), 0.7), 0.24, 0.075]], c)
			crystals(n, Vector3(0, 0, 0.06), [[Vector3(0.1, 0.1, 1), 0.22, 0.11]], c.lightened(0.15))
		2:  # Citrine: menara kristal kuning
			base(n, rng, shell)
			for p in [[0.0, 0.0, 0.0], [-0.26, 0.1, 0.35], [0.27, 0.06, -0.3]]:
				crystals(n, Vector3(p[0], -0.36, p[1]), [[Vector3(-p[2], 1, 0), 1.0 - absf(p[0]) * 1.6, 0.17 - absf(p[0]) * 0.2]], c)
			ring(n, Vector3(0, -0.2, 0), 0.34, 0.05, Color(0.9, 0.75, 0.4), Vector3.ZERO, 0.8, 0.2)
		3:  # Opal: telur opal berbintik pelangi
			ball(n, Vector3(0, 0.02, 0), 0.34, c, Vector3(0.95, 1.2, 0.85), 0.3, 0.05, 22)
			for k in 26:
				var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(0.2, 1)).normalized()
				ball(n, Vector3(0, 0.02, 0) + d * Vector3(0.325, 0.41, 0.29), rng.randf_range(0.025, 0.055), Color.from_hsv(rng.randf(), 0.6, 1.0), Vector3(1, 1, 1), 0.0, 1.0, 6, false)
			ring(n, Vector3(0, -0.36, 0), 0.3, 0.09, Color(0.85, 0.8, 0.6), Vector3.ZERO, 0.8, 0.25)
		4:  # Prism: prisma kaca dan sinar pelangi
			tube(n, Vector3(0, 0.02, 0), 0.34, 0.34, 0.36, c.lightened(0.55), 3, Vector3(PI / 2, 0, PI), 0.5, 0.02)
			rod(n, Vector3(-0.62, -0.14, 0), Vector3(-0.14, 0.02, 0.2), 0.022, Color.WHITE, false)
			for k in 6:
				rod(n, Vector3(0.14, 0.02, 0.2), Vector3(0.62, 0.2 - k * 0.1, 0.2), 0.02, Color.from_hsv(k / 7.0, 0.8, 1.0), false)
			box(n, Vector3(0, -0.36, 0), Vector3(0.6, 0.12, 0.44), shell)
		5:  # Chime Crystal: lonceng kristal gantung
			for x in [-0.44, 0.44]:
				box(n, Vector3(x, 0.02, 0), Vector3(0.08, 0.92, 0.08), shell)
			box(n, Vector3(0, 0.48, 0), Vector3(1.0, 0.09, 0.12), shell.lightened(0.2))
			for k in 5:
				var x := -0.28 + k * 0.14
				var h: float = [0.34, 0.48, 0.62, 0.44, 0.3][k]
				rod(n, Vector3(x, 0.46, 0), Vector3(x, 0.34, 0), 0.01, Color(0.85, 0.8, 0.6))
				tube(n, Vector3(x, 0.34 - h / 2, 0), 0.055, 0.055, h, c.lightened(k * 0.08), 6, Vector3.ZERO, 0.4, 0.05)
				spike(n, Vector3(x, 0.34 - h, 0), -UP, 0.11, 0.055, c.lightened(0.45), 6, 0.4, 0.05)
		6:  # Diamond: berlian potong brilian
			tube(n, Vector3(0, 0.2, 0), 0.24, 0.44, 0.2, c, 10, Vector3.ZERO, 0.7, 0.01)
			tube(n, Vector3(0, -0.11, 0), 0.44, 0.0, 0.42, c.darkened(0.12), 10, Vector3.ZERO, 0.7, 0.01)
			ring(n, Vector3(0, 0.1, 0), 0.455, 0.022, Color.WHITE, Vector3.ZERO, 0.0, 1.0, false)
			for p in [Vector3(-0.3, 0.42, 0.2), Vector3(0.42, 0.28, 0.1), Vector3(0.1, 0.52, 0)]:
				for a in [0.0, PI / 2]:
					glow(n, p, Vector3(0.14, 0.014, 0.014), Color.WHITE, Vector3(0, 0, a))
			ring(n, Vector3(0, -0.38, 0), 0.24, 0.07, Color(0.85, 0.88, 0.95), Vector3.ZERO, 0.8, 0.2)
		7:  # Soul Mirror: cermin jiwa berbingkai
			ball(n, Vector3(0, 0.1, 0), 0.34, c, Vector3(0.82, 1.12, 0.12), 0.7, 0.01, 24)
			for k in 18:
				var a := TAU * k / 18
				rock(n, rng, Vector3(cos(a) * 0.32, 0.1 + sin(a) * 0.42, 0), Vector3.ONE * 0.065, shell.lightened(0.35), 0.6, 0.3)
			for x in [-1, 1]:
				ball(n, Vector3(x * 0.08, 0.16, 0.05), 0.035, Color.WHITE, Vector3(1, 0.6, 0.3), 0.0, 1.0, 8, false)
			ball(n, Vector3(0, -0.02, 0.05), 0.05, Color(0.2, 0.1, 0.35), Vector3(1, 1.4, 0.3))
			tube(n, Vector3(0, -0.38, 0), 0.07, 0.22, 0.14, shell, 8)
		8:  # Crown of Light: mahkota cahaya
			ring(n, Vector3(0, -0.12, 0), 0.42, 0.11, Color(1.0, 0.82, 0.3), Vector3.ZERO, 0.8, 0.15)
			for k in 8:
				var a := TAU * k / 8
				var at := Vector3(sin(a) * 0.36, -0.1, cos(a) * 0.36)
				spike(n, at, Vector3(sin(a) * 0.12, 1, cos(a) * 0.12), 0.48 if k % 2 == 0 else 0.3, 0.085, Color(1.0, 0.82, 0.3), 4, 0.8, 0.15)
				ball(n, at + Vector3(sin(a) * 0.07, -0.02, cos(a) * 0.07), 0.05, Color.from_hsv(k / 8.0, 0.55, 1.0), Vector3.ONE, 0.0, 1.0, 8, false)
			ball(n, Vector3(0, 0.34, 0), 0.13, c, Vector3.ONE, 0.0, 1.0, 14, false)
			ring(n, Vector3(0, 0.34, 0), 0.22, 0.015, c, Vector3(PI / 2, 0, 0), 0.0, 1.0, false)
			base(n, rng, shell)

# ---------- gua 7: mulut magma ----------

static func _lava(n: Node3D, rng: RandomNumberGenerator, at: Vector3, size: Vector3, count: int, c: Color) -> void:
	for k in count:
		var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.4, 1), rng.randf_range(0.3, 1)).normalized()
		glow(n, at + d * size, Vector3(0.025, rng.randf_range(0.08, 0.17), 0.025), c, Vector3(0, 0, rng.randf_range(-1.4, 1.4)))

static func _magma(n: Node3D, i: int, c: Color, rng: RandomNumberGenerator) -> void:
	var ash := Color(0.2, 0.16, 0.16)
	match i:
		0:  # Basalt: tiang segi enam
			for p in [[0.0, 0.0, 0.8], [0.3, 0.02, 0.55], [-0.3, 0.0, 0.64], [0.15, 0.26, 0.4], [-0.15, 0.26, 0.32], [0.14, -0.26, 0.9], [-0.16, -0.25, 0.72]]:
				tube(n, Vector3(p[0], -0.44 + p[2] / 2, p[1]), 0.165, 0.165, p[2], c.darkened(rng.randf() * 0.25), 6)
				tube(n, Vector3(p[0], -0.43 + p[2], p[1]), 0.13, 0.13, 0.015, c.lightened(0.2), 6)
		1:  # Sulfur: kawah belerang berasap
			tube(n, Vector3(0, -0.3, 0), 0.24, 0.5, 0.3, ash, 9)
			ring(n, Vector3(0, -0.14, 0), 0.3, 0.1, c)
			var list := []
			for k in 9:
				var a := TAU * k / 9
				list.append([Vector3(sin(a) * 0.6, 1, cos(a) * 0.6), rng.randf_range(0.22, 0.44), 0.07])
			crystals(n, Vector3(0, -0.18, 0), list, c)
			for k in 4:
				ball(n, Vector3(sin(k * 2.0) * 0.1, 0.2 + k * 0.13, 0), 0.07 + k * 0.02, Color(0.85, 0.85, 0.6), Vector3(1, 0.75, 1), 0.0, 1.0, 8)
		2:  # Obsidian: bilah kaca hitam
			base(n, rng, ash)
			for p in [[0.0, 0.0, 0.95, 0.2], [0.26, -0.5, 0.62, 0.15], [-0.27, 0.55, 0.58, 0.14]]:
				var d := Vector3(sin(-p[1]), cos(p[1]), 0)
				var at := Vector3(p[0], -0.32, 0)
				tube(n, at + d * p[2] / 2, 0.0, p[3], p[2], c.darkened(0.45), 4, Vector3(0, 0, p[1]), 0.8, 0.02, true, Vector3(1, 1, 0.45))
				rod(n, at + Vector3(0, 0.05, p[3] * 0.4), at + d * p[2] * 0.8 + Vector3(0, 0, 0.04), 0.012, c.lightened(0.5), false)
		3:  # Ruby: permata merah oval di cakar
			base(n, rng, ash)
			ball(n, Vector3(0, 0.12, 0), 0.34, c, Vector3(0.9, 1.15, 0.8), 0.4, 0.02, 8)
			ball(n, Vector3(-0.1, 0.24, 0.24), 0.05, Color(1.0, 0.75, 0.75), Vector3(0.8, 1.4, 0.4), 0.0, 1.0, 6, false)
			for k in 4:
				var a := TAU * k / 4 + PI / 4
				var knee := Vector3(sin(a) * 0.36, -0.06, cos(a) * 0.32)
				rod(n, Vector3(sin(a) * 0.18, -0.26, cos(a) * 0.16), knee, 0.055, Color(0.7, 0.55, 0.25), true, 0.8)
				spike(n, knee, Vector3(-sin(a) * 0.5, 1, -cos(a) * 0.5), 0.24, 0.05, Color(0.85, 0.68, 0.3))
		4:  # Magmite: batu retak berlava
			rock(n, rng, Vector3(0, -0.05, 0), Vector3(0.44, 0.38, 0.4), ash)
			_lava(n, rng, Vector3(0, -0.05, 0), Vector3(0.44, 0.38, 0.41), 26, c)
			for k in 6:
				var a := rng.randf() * TAU
				ball(n, Vector3(sin(a) * 0.46, -0.43, cos(a) * 0.4), rng.randf_range(0.06, 0.12), c.lightened(0.15), Vector3(1.3, 0.25, 1.3), 0.0, 1.0, 8, false)
		5:  # Dragonscale: sisik naga bertumpuk
			base(n, rng, ash)
			for row in 4:
				for k in 4 - (row % 2):
					var x := (k - (3 - row % 2) / 2.0) * 0.22
					var y := 0.34 - row * 0.19
					ball(n, Vector3(x, y, 0.04 + row * 0.055), 0.14, c.darkened(row * 0.08), Vector3(1, 1.15, 0.3), 0.6, 0.25, 10)
					spike(n, Vector3(x, y - 0.1, 0.07 + row * 0.055), Vector3(0, -1, 0.3), 0.12, 0.055, c.lightened(0.3), 4)
		6:  # Mountain Blood: genangan darah gunung
			base(n, rng, ash)
			ball(n, Vector3(0, -0.2, 0), 0.4, c, Vector3(1.15, 0.22, 1), 0.3, 0.02, 18)
			for p in [[0.0, 0.0, 0.66, 0.13], [0.22, 0.08, 0.36, 0.08], [-0.21, 0.04, 0.45, 0.09]]:
				tube(n, Vector3(p[0], -0.2 + p[2] / 2, p[1]), p[3] * 0.45, p[3], p[2], c, 10, Vector3.ZERO, 0.3, 0.02)
				ball(n, Vector3(p[0], -0.2 + p[2], p[1]), p[3], c.lightened(0.1), Vector3.ONE, 0.3, 0.02, 14)
			for k in 8:
				var a := TAU * k / 8
				spike(n, Vector3(sin(a) * 0.5, -0.4, cos(a) * 0.42), Vector3(sin(a) * 0.2, 1, cos(a) * 0.2), rng.randf_range(0.2, 0.36), 0.08, ash.lightened(0.15))
		7:  # Eruption Core: inti letusan dengan pecahan mengorbit
			ball(n, Vector3(0, 0.06, 0), 0.22, c.lightened(0.25), Vector3.ONE, 0.0, 1.0, 14, false)
			for d in [Vector3(1, 0.3, 0.2), Vector3(-1, 0.2, 0.3), Vector3(0.2, 1, 0.1), Vector3(-0.2, -1, 0.2), Vector3(0.5, -0.4, -0.8), Vector3(-0.5, 0.6, -0.6)]:
				rock(n, rng, Vector3(0, 0.06, 0) + d.normalized() * 0.37, Vector3.ONE * 0.13, ash)
				rod(n, Vector3(0, 0.06, 0), Vector3(0, 0.06, 0) + d.normalized() * 0.3, 0.03, c, false)
			ring(n, Vector3(0, 0.06, 0), 0.56, 0.025, c, Vector3(0.4, 0, 0.3), 0.0, 1.0, false)
			scatter(n, rng, Color(1.0, 0.8, 0.3), 14, 0.045, false)
		8:  # Demon Fang: taring iblis
			base(n, rng, ash)
			var bone := Color(0.9, 0.84, 0.74)
			var pts := [Vector3(-0.1, -0.3, 0), Vector3(0.1, -0.02, 0), Vector3(0.16, 0.24, 0), Vector3(0.06, 0.46, 0)]
			for k in 3:
				rod(n, pts[k], pts[k + 1], 0.2 - k * 0.05, bone.darkened(0.15 - k * 0.08))
			spike(n, pts[3], Vector3(-0.7, 0.7, 0), 0.24, 0.07, bone.lightened(0.2))
			for k in 3:
				ring(n, pts[0].lerp(pts[2], k * 0.32 + 0.1), 0.22 - k * 0.04, 0.035, c, Vector3(0, 0, -0.5), 0.0, 1.0, false)
			for x in [-0.36, 0.38]:
				spike(n, Vector3(x, -0.3, 0.1), Vector3(-x * 0.4, 1, 0), 0.34, 0.09, bone.darkened(0.2))

# ---------- gua 8: palung tenggelam ----------

static func _sea(n: Node3D, i: int, c: Color, rng: RandomNumberGenerator) -> void:
	var wet := Color(0.2, 0.34, 0.42)
	for k in 4:  # gelembung
		ball(n, Vector3(rng.randf_range(-0.55, 0.55), rng.randf_range(0.2, 0.6), rng.randf_range(-0.1, 0.2)), rng.randf_range(0.022, 0.04), Color(0.75, 0.95, 1.0), Vector3.ONE, 0.0, 0.1, 8)
	match i:
		0:  # Coral: karang bercabang
			base(n, rng, wet)
			for k in 6:
				var a := Vector3((k - 2.5) * 0.09, -0.3, rng.randf_range(-0.1, 0.1))
				var b := a + Vector3((k - 2.5) * 0.08, rng.randf_range(0.28, 0.42), rng.randf_range(-0.08, 0.08))
				rod(n, a, b, 0.065, c)
				for s in [-0.14, 0.12]:
					var t := b + Vector3(s, rng.randf_range(0.14, 0.28), 0)
					rod(n, b, t, 0.04, c.lightened(0.15))
					ball(n, t, 0.04, c.lightened(0.4))
		1:  # Shell Iron: kerang besi
			base(n, rng, wet)
			for k in 9:
				var a := -1.2 + k * 0.3
				var d := Vector3(sin(a), cos(a), 0)
				ball(n, Vector3(0, -0.24, 0) + d * 0.3, 0.1, c.darkened(0.2) if k % 2 else c, Vector3.ONE, 0.8, 0.3)
				rod(n, Vector3(0, -0.24, -0.04), Vector3(0, -0.24, 0) + d * 0.34, 0.09, c.darkened(0.2) if k % 2 else c, true, 0.8)
			box(n, Vector3(0, -0.26, 0.02), Vector3(0.3, 0.14, 0.18), c.darkened(0.4), Vector3.ZERO, 0.8, 0.4)
		2:  # Pearl: mutiara dalam tiram terbuka
			tube(n, Vector3(0, -0.32, 0), 0.5, 0.3, 0.16, wet.lightened(0.3), 11)
			tube(n, Vector3(0, -0.22, 0), 0.43, 0.43, 0.04, Color(0.98, 0.8, 0.86), 11)
			tube(n, Vector3(0, 0.1, -0.36), 0.48, 0.34, 0.12, wet.lightened(0.3), 11, Vector3(1.15, 0, 0))
			ball(n, Vector3(0, -0.01, 0.06), 0.23, c, Vector3.ONE, 0.5, 0.05, 22)
			ball(n, Vector3(-0.08, 0.08, 0.26), 0.04, Color.WHITE, Vector3.ONE, 0.0, 1.0, 8, false)
		3:  # Aquamarine: kristal air bergelombang
			base(n, rng, wet)
			crystals(n, Vector3(0, -0.32, 0), [[Vector3(0, 1, 0), 0.9, 0.15], [Vector3(0.35, 1, 0.1), 0.66, 0.12], [Vector3(-0.4, 1, 0.1), 0.72, 0.12]], c)
			for k in 3:
				ring(n, Vector3(0, -0.2 + k * 0.2, 0), 0.42 - k * 0.07, 0.02, Color(0.7, 1.0, 1.0), Vector3(0.2 * (k - 1), 0, 0.15), 0.0, 1.0, false)
		4:  # Wreck Coin: tumpukan koin karam
			for p in [[-0.26, 0.0, 6], [0.24, 0.06, 4], [0.02, 0.28, 2]]:
				for k in p[2]:
					tube(n, Vector3(p[0] + rng.randf_range(-0.03, 0.03), -0.4 + k * 0.075, p[1]), 0.19, 0.19, 0.06, c.darkened(rng.randf() * 0.25), 14, Vector3.ZERO, 0.9, 0.3)
			tube(n, Vector3(0.08, 0.16, 0.02), 0.27, 0.27, 0.07, c, 16, Vector3(1.25, 0, -0.2), 0.9, 0.2)
			ring(n, Vector3(0.08, 0.17, 0.06), 0.2, 0.04, c.lightened(0.45), Vector3(1.25, 0, -0.2), 0.9, 0.2)
			glow(n, Vector3(0.08, 0.17, 0.085), Vector3(0.08, 0.08, 0.01), c.darkened(0.45), Vector3(-0.3, 0, PI / 4))
			scatter(n, rng, Color(0.25, 0.6, 0.45), 10)
		5:  # Black Pearl: mutiara hitam di lilitan tentakel
			ball(n, Vector3(0, 0.12, 0), 0.29, c.darkened(0.35), Vector3.ONE, 0.8, 0.03, 22)
			ball(n, Vector3(-0.1, 0.23, 0.25), 0.045, Color(0.75, 0.75, 1.0), Vector3.ONE, 0.0, 1.0, 8, false)
			var arm := Color(0.42, 0.28, 0.55)
			for k in 5:
				var a := TAU * k / 5
				var p0 := Vector3(sin(a) * 0.52, -0.44, cos(a) * 0.44)
				var p1 := Vector3(sin(a + 0.6) * 0.36, -0.14, cos(a + 0.6) * 0.32)
				var p2 := Vector3(sin(a + 1.2) * 0.3, 0.14, cos(a + 1.2) * 0.3)
				rod(n, p0, p1, 0.09, arm)
				rod(n, p1, p2, 0.06, arm)
				ball(n, p2, 0.035, arm.lightened(0.4))
		6:  # Leviathan Scale: satu sisik raksasa
			base(n, rng, wet)
			ball(n, Vector3(0, 0.12, 0), 0.44, c, Vector3(0.9, 1.15, 0.18), 0.6, 0.2, 16)
			for k in 4:
				ring(n, Vector3(0, 0.02 + k * 0.03, 0.04 + k * 0.012), 0.36 - k * 0.08, 0.022, c.lightened(0.2 + k * 0.12), Vector3(PI / 2, 0, 0), 0.6, 0.2)
			rod(n, Vector3(0, -0.34, 0.09), Vector3(0, 0.58, 0.07), 0.028, c.lightened(0.55), false)
		7:  # Broken Trident: trisula patah
			base(n, rng, wet)
			var metal := c.darkened(0.1)
			rod(n, Vector3(-0.3, -0.36, 0), Vector3(-0.04, 0.02, 0), 0.06, metal, true, 0.8)
			box(n, Vector3(0.02, 0.12, 0), Vector3(0.56, 0.1, 0.1), metal, Vector3(0, 0, -0.55), 0.8, 0.2)
			var up := Vector3(0.52, 0.85, 0).normalized()
			var side := Vector3(0.85, -0.52, 0).normalized()
			for k in [-1, 0, 1]:
				var from: Vector3 = Vector3(0.02, 0.12, 0) + side * k * 0.24
				var to: Vector3 = from + up * (0.3 if k == 0 else 0.22)
				rod(n, from, to, 0.04, metal, true, 0.8)
				spike(n, to, up, 0.18, 0.07, c.lightened(0.4), 4, 0.8, 0.1)
			rod(n, Vector3(0.36, -0.36, 0.2), Vector3(0.5, -0.12, 0.24), 0.05, metal.darkened(0.2), true, 0.8)
		8:  # Ocean Heart: hati samudra berkalung ombak
			for x in [-0.17, 0.17]:
				ball(n, Vector3(x, 0.16, 0), 0.24, c, Vector3(1, 1, 0.7), 0.6, 0.02, 7)
			tube(n, Vector3(0, -0.11, 0), 0.38, 0.0, 0.46, c, 7, Vector3.ZERO, 0.6, 0.02, true, Vector3(1, 1, 0.55))
			glow(n, Vector3(-0.14, 0.24, 0.18), Vector3(0.05, 0.14, 0.01), Color(0.85, 0.95, 1.0), Vector3(0, 0, -0.7))
			ring(n, Vector3(0, 0.04, 0), 0.54, 0.03, Color(0.9, 0.95, 1.0), Vector3(0.45, 0, 0.2), 0.8, 0.15)
			for k in 10:
				var a := TAU * k / 10
				ball(n, Vector3(sin(a) * 0.42, -0.36 + sin(a * 3) * 0.04, cos(a) * 0.36), 0.09, Color(0.55, 0.85, 1.0), Vector3(1.2, 0.7, 1.2))

# ---------- gua 9: relung tanpa cahaya ----------

static func _dark(n: Node3D, i: int, c: Color, rng: RandomNumberGenerator) -> void:
	var void_black := Color(0.07, 0.05, 0.1)
	match i:
		0:  # Soot: gumpalan jelaga mengepul
			for p in [[0.0, -0.18, 0.0, 0.3], [0.28, -0.3, 0.1, 0.19], [-0.27, -0.28, 0.08, 0.2]]:
				rock(n, rng, Vector3(p[0], p[1], p[2]), Vector3.ONE * p[3], c)
			for k in 7:
				ball(n, Vector3(sin(k * 1.7) * 0.18, 0.08 + k * 0.09, cos(k * 1.7) * 0.1), 0.14 - k * 0.014, c.darkened(k * 0.06), Vector3.ONE, 0.0, 1.0, 7)
			scatter(n, rng, c.darkened(0.3), 22, 0.04)
		1:  # Shadow: siluet bayangan bertudung
			base(n, rng, void_black)
			tube(n, Vector3(0, -0.04, 0), 0.12, 0.34, 0.58, void_black, 9)
			ball(n, Vector3(0, 0.33, 0), 0.19, void_black, Vector3.ONE, 0.0, 1.0)
			spike(n, Vector3(0, 0.4, -0.04), Vector3(0, 1, -0.4), 0.22, 0.13, void_black)
			for x in [-1, 1]:
				glow(n, Vector3(x * 0.07, 0.34, 0.18), Vector3(0.07, 0.025, 0.01), c.lightened(0.35), Vector3(0, 0, x * 0.35))
			for k in 9:
				var a := TAU * k / 9
				spike(n, Vector3(sin(a) * 0.34, -0.3, cos(a) * 0.3), Vector3(sin(a), 0.7, cos(a)), rng.randf_range(0.2, 0.34), 0.05, c, 4, 0.0, 1.0, false)
		2:  # Blackbone: tengkorak dan tulang silang
			var bone := c.darkened(0.25)
			for x in [-1.0, 1.0]:
				rod(n, Vector3(-0.45 * x, -0.38, 0), Vector3(0.45 * x, -0.14, 0), 0.05, bone.darkened(0.3))
				ball(n, Vector3(0.45 * x, -0.14, 0), 0.075, bone.darkened(0.3))
				ball(n, Vector3(-0.45 * x, -0.38, 0), 0.075, bone.darkened(0.3))
			ball(n, Vector3(0, 0.18, 0), 0.3, bone, Vector3(1, 0.95, 0.9), 0.0, 0.8, 12)
			box(n, Vector3(0, -0.08, 0.06), Vector3(0.3, 0.16, 0.24), bone)
			for x in [-0.11, 0.11]:
				ball(n, Vector3(x, 0.17, 0.24), 0.085, void_black)
				glow(n, Vector3(x, 0.17, 0.33), Vector3(0.035, 0.035, 0.01), Color(1.0, 0.35, 0.3))
			for k in 5:
				box(n, Vector3(-0.1 + k * 0.05, -0.08, 0.185), Vector3(0.012, 0.12, 0.012), void_black)
		3:  # Void: lubang hampa bercincin
			ball(n, Vector3(0, 0.06, 0), 0.25, Color(0.02, 0.0, 0.04), Vector3.ONE, 0.0, 1.0, 22, false)
			for k in 3:
				ring(n, Vector3(0, 0.06, 0), 0.36 + k * 0.11, 0.03 - k * 0.006, c.darkened(k * 0.2), Vector3(0.35 + k * 0.3, 0, -0.3 + k * 0.35), 0.0, 1.0, false)
			for k in 12:
				var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-0.5, 1)).normalized()
				rock(n, rng, Vector3(0, 0.06, 0) + d * rng.randf_range(0.42, 0.62), Vector3.ONE * rng.randf_range(0.025, 0.055), Color(0.25, 0.18, 0.32))
		4:  # Whisper: helai bisikan melayang
			base(n, rng, void_black)
			for s in 3:
				var prev := Vector3((s - 1) * 0.24, -0.3, 0)
				for k in 6:
					var next := Vector3((s - 1) * 0.24 + sin(k * 1.3 + s * 2) * 0.13, -0.3 + (k + 1) * 0.14, cos(k * 1.3 + s) * 0.08)
					rod(n, prev, next, 0.04 - k * 0.004, c.lightened(k * 0.08), false)
					prev = next
				ball(n, prev, 0.05, Color.WHITE, Vector3.ONE, 0.0, 1.0, 8, false)
		5:  # Eclipse: gerhana
			ball(n, Vector3(0, 0.1, 0.05), 0.31, void_black, Vector3.ONE, 0.0, 1.0, 24, false)
			ring(n, Vector3(0, 0.1, 0), 0.37, 0.07, c, Vector3(PI / 2, 0, 0), 0.0, 1.0, false)
			for k in 16:
				var a := TAU * k / 16
				var d := Vector3(sin(a), cos(a), 0)
				spike(n, Vector3(0, 0.1, -0.02) + d * 0.36, d, 0.24 if k % 2 == 0 else 0.13, 0.045, c.lightened(0.3), 4, 0.0, 1.0, false)
			base(n, rng, void_black)
		6:  # Hollow Eye: mata kosong di batu retak
			rock(n, rng, Vector3(0, -0.02, -0.08), Vector3(0.48, 0.42, 0.3), Color(0.2, 0.19, 0.22))
			ball(n, Vector3(0, 0.02, 0.2), 0.24, void_black, Vector3(1.35, 0.85, 0.35))
			for y in [-1, 1]:
				for x in [-1, 1]:
					rod(n, Vector3(x * 0.34, 0.02, 0.25), Vector3(0, 0.02 + y * 0.19, 0.27), 0.032, Color(0.34, 0.32, 0.36))
			ring(n, Vector3(0, 0.02, 0.29), 0.11, 0.035, c, Vector3(PI / 2, 0, 0), 0.0, 1.0, false)
			ball(n, Vector3(0, 0.02, 0.3), 0.025, c.lightened(0.6), Vector3.ONE, 0.0, 1.0, 8, false)
		7:  # Nightmare: gumpalan duri bermata banyak
			ball(n, Vector3(0, 0.02, 0), 0.27, void_black, Vector3.ONE, 0.0, 1.0, 10)
			for k in 18:
				var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.7, 1), rng.randf_range(-1, 0.45)).normalized()
				spike(n, Vector3(0, 0.02, 0) + d * 0.2, d, rng.randf_range(0.24, 0.44), 0.075, c.darkened(rng.randf() * 0.5))
			for p in [[-0.11, 0.1, 0.06], [0.1, 0.05, 0.045], [0.0, -0.1, 0.035], [0.13, 0.17, 0.028], [-0.15, -0.07, 0.025]]:
				ball(n, Vector3(p[0], p[1], 0.26), p[2], Color(1.0, 0.9, 0.35), Vector3(1, 1, 0.5), 0.0, 1.0, 10, false)
				glow(n, Vector3(p[0], p[1], 0.29), Vector3(p[2] * 0.3, p[2] * 1.3, 0.005), void_black)
		8:  # Forgotten Name: nisan tanpa nama
			box(n, Vector3(0, -0.04, 0), Vector3(0.58, 0.66, 0.16), Color(0.33, 0.33, 0.4))
			tube(n, Vector3(0, 0.29, 0), 0.29, 0.29, 0.16, Color(0.33, 0.33, 0.4), 18, Vector3(PI / 2, 0, 0))
			for row in 3:
				var x := -0.2
				while x < 0.18:
					var w := rng.randf_range(0.03, 0.09)
					glow(n, Vector3(x + w / 2, 0.22 - row * 0.14, 0.09), Vector3(w, 0.035, 0.01), c, Vector3(0, 0, rng.randf_range(-0.2, 0.2)))
					x += w + 0.025
			rod(n, Vector3(-0.22, -0.04, 0.1), Vector3(0.22, 0.14, 0.1), 0.016, void_black)
			box(n, Vector3(0, -0.4, 0.06), Vector3(0.78, 0.09, 0.42), Color(0.22, 0.22, 0.28))
			for x in [-0.36, 0.36]:
				rod(n, Vector3(x, -0.36, 0.18), Vector3(x, -0.18, 0.18), 0.03, Color(0.8, 0.78, 0.7))
				ball(n, Vector3(x, -0.13, 0.18), 0.035, Color(0.6, 0.7, 1.0), Vector3(1, 1.6, 1), 0.0, 1.0, 8, false)

# ---------- gua 10: jantung wabah ----------

static func _plague(n: Node3D, i: int, c: Color, rng: RandomNumberGenerator) -> void:
	var sick := Color(0.55, 0.95, 0.2)
	var stone := Color(0.3, 0.26, 0.27)
	match i:
		0:  # Stoneflesh: daging yang membatu
			for p in [[0.0, -0.1, 0.0, 0.34], [0.26, -0.24, 0.12, 0.21], [-0.27, -0.22, 0.08, 0.22], [0.06, 0.2, 0.04, 0.2]]:
				ball(n, Vector3(p[0], p[1], p[2]), p[3], c.darkened(rng.randf() * 0.25), Vector3(1, 0.9, 1), 0.0, 0.6, 9)
			for k in 3:
				rod(n, Vector3(-0.3 + k * 0.22, -0.2, 0.3), Vector3(-0.18 + k * 0.2, 0.14, 0.3), 0.022, Color(0.55, 0.12, 0.16))
			for k in 4:
				rock(n, rng, Vector3(rng.randf_range(-0.35, 0.35), rng.randf_range(-0.3, 0.25), 0.22), Vector3.ONE * 0.1, stone)
		1:  # Ember Core: bara di dalam sangkar batu
			ball(n, Vector3(0, 0.04, 0), 0.23, c, Vector3.ONE, 0.0, 1.0, 14, false)
			ball(n, Vector3(0, 0.04, 0.17), 0.09, Color(1.0, 0.9, 0.5), Vector3.ONE, 0.0, 1.0, 10, false)
			for k in 3:
				ring(n, Vector3(0, 0.04, 0), 0.38, 0.07, stone, Vector3(PI / 2, k * PI / 3, 0))
			ring(n, Vector3(0, 0.04, 0), 0.39, 0.07, stone)
			base(n, rng, stone)
		2:  # Villager's Tear: liontin air mata warga
			base(n, rng, stone)
			for x in [-0.34, 0.34]:
				rod(n, Vector3(x, -0.3, 0), Vector3(x * 0.85, 0.42, 0), 0.045, Color(0.4, 0.28, 0.18))
			rod(n, Vector3(-0.31, 0.42, 0), Vector3(0.31, 0.42, 0), 0.04, Color(0.4, 0.28, 0.18))
			rod(n, Vector3(0, 0.42, 0), Vector3(0, 0.2, 0), 0.012, Color(0.8, 0.75, 0.6))
			spike(n, Vector3(0, 0.02, 0), UP, 0.22, 0.14, c, 16, 0.4, 0.02)
			ball(n, Vector3(0, -0.02, 0), 0.16, c, Vector3.ONE, 0.4, 0.02, 18)
			ball(n, Vector3(-0.05, 0.02, 0.14), 0.03, Color.WHITE, Vector3.ONE, 0.0, 1.0, 8, false)
			for x in [-0.14, 0.12, 0.2]:
				ball(n, Vector3(x, -0.18, 0.22), 0.035, c.lightened(0.3))
		3:  # Fallen Star: bintang jatuh tertancap
			ball(n, Vector3(0, -0.4, 0), 0.5, stone.darkened(0.3), Vector3(1.1, 0.22, 0.95))
			ring(n, Vector3(0, -0.34, 0), 0.44, 0.11, stone)
			var mid := Vector3(0, 0.08, 0)
			ball(n, mid, 0.17, c.lightened(0.4), Vector3(1, 1, 0.6), 0.0, 1.0, 10, false)
			for k in 5:
				var a := TAU * k / 5 + 0.35
				spike(n, mid, Vector3(sin(a), cos(a), 0), 0.5, 0.14, c, 4, 0.0, 1.0, false)
			scatter(n, rng, c, 12, 0.045, false)
		4:  # Plague Vein: batu dengan urat wabah berdenyut
			rock(n, rng, Vector3(0, -0.08, -0.04), Vector3(0.42, 0.36, 0.34), stone)
			for k in 7:
				var a := TAU * k / 7 + 0.2
				var mid := Vector3(cos(a) * 0.22, -0.08 + sin(a) * 0.2, 0.34)
				var end := Vector3(cos(a + 0.35) * 0.46, -0.08 + sin(a + 0.35) * 0.4, 0.1)
				rod(n, Vector3(0, -0.08, 0.36), mid, 0.045, c, false)
				rod(n, mid, end, 0.025, c.darkened(0.2), false)
				ball(n, end, 0.05, c.darkened(0.35))
			ball(n, Vector3(0, -0.08, 0.33), 0.12, c, Vector3(1, 1, 0.6), 0.2, 0.1)
		5:  # Broken Seal: segel terbelah
			base(n, rng, stone)
			var wax := c.darkened(0.3)
			for x in [-1.0, 1.0]:
				var at := Vector3(x * 0.23, 0.08 - x * 0.04, 0)
				ball(n, at, 0.3, wax, Vector3(0.68, 1.15, 0.28), 0.3, 0.3, 10)
				ring(n, at + Vector3(0, 0, 0.09), 0.14, 0.035, c.lightened(0.35), Vector3(PI / 2, 0, x * 0.2), 0.0, 1.0, false)
				glow(n, at + Vector3(0, 0, 0.1), Vector3(0.035, 0.2, 0.01), c.lightened(0.35), Vector3(0, 0, x * 0.6))
			var prev := Vector3(0.0, 0.5, 0.05)
			for k in 5:
				var next := Vector3(0.07 if k % 2 == 0 else -0.07, 0.34 - k * 0.15, 0.08)
				rod(n, prev, next, 0.022, sick, false)
				prev = next
		6:  # Dead Sun: matahari mati retak
			ball(n, Vector3(0, 0.08, 0), 0.33, c.darkened(0.7), Vector3.ONE, 0.2, 0.8, 12)
			_lava(n, rng, Vector3(0, 0.08, 0), Vector3.ONE * 0.33, 16, c)
			for k in 11:
				var a := TAU * k / 11
				var d := Vector3(sin(a), cos(a), 0)
				spike(n, Vector3(0, 0.08, 0) + d * 0.37, d.rotated(Vector3.BACK, 0.35), rng.randf_range(0.12, 0.26), 0.055, c.darkened(0.45))
			base(n, rng, stone)
		7:  # Master's Oath: palu sumpah sang guru
			base(n, rng, stone)
			var iron := Color(0.3, 0.3, 0.36)
			rod(n, Vector3(-0.2, -0.3, 0), Vector3(0.08, 0.22, 0), 0.055, Color(0.45, 0.3, 0.16))
			var tilt := Vector3(0, 0, -0.5)
			box(n, Vector3(0.12, 0.3, 0), Vector3(0.58, 0.28, 0.28), iron, tilt, 0.8, 0.3)
			var side := Basis.from_euler(tilt) * Vector3.RIGHT
			for s in [-0.27, 0.27]:
				box(n, Vector3(0.12, 0.3, 0) + side * s, Vector3(0.09, 0.33, 0.33), c, tilt, 0.8, 0.15)
			glow(n, Vector3(0.12, 0.3, 0.145), Vector3(0.12, 0.12, 0.01), c, Vector3(0, 0, PI / 4 - 0.5))
			ring(n, Vector3(-0.02, 0.04, 0), 0.11, 0.035, c, tilt, 0.8, 0.15)
			ball(n, Vector3(0.36, -0.2, 0.26), 0.07, sick.darkened(0.2))
		8:  # Genesis: benih awal mula dengan orbit
			ball(n, Vector3(0, 0.1, 0), 0.2, Color.WHITE, Vector3.ONE, 0.0, 1.0, 20, false)
			for k in 3:
				var tilt := Vector3(0.4 + k * 1.05, 0, k * 0.9)
				ring(n, Vector3(0, 0.1, 0), 0.46, 0.018, Color(1.0, 0.85, 0.5), tilt, 0.8, 0.1)
				var at := Vector3(0, 0.1, 0) + Basis.from_euler(tilt) * Vector3(sin(k * 2.2) * 0.45, 0, cos(k * 2.2) * 0.45)
				ball(n, at, 0.065, Color.from_hsv(k / 3.0, 0.55, 1.0), Vector3.ONE, 0.0, 1.0, 10, false)
			for x in [-1, 1]:
				ball(n, Vector3(x * 0.2, -0.3, 0), 0.19, Color(0.45, 0.85, 0.35), Vector3(1.1, 0.3, 0.7))
			rod(n, Vector3(0, -0.4, 0), Vector3(0, -0.12, 0), 0.04, Color(0.4, 0.7, 0.3))
			base(n, rng, stone)
