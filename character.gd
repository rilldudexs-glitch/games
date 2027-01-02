extends Node3D
# Karakter kotak bersendi (siku + lutut), kostum, aura, dan semua animasinya.

const Items := preload("res://items.gd")
const Weapons := preload("res://weapons.gd")
const SKIN := Color(0.95, 0.8, 0.45)
const SWING_TIME := 0.8
const HIT_AT := 0.52  # detik saat beliung menghantam
const GRIP_ANGLE := 0.86  # bahu miring ke tengah supaya kedua tangan bertemu
const OUTFITS := [
	{"name": "Petani", "rarity": "Common", "color": Color(0.75, 0.75, 0.75), "shirt": Color(0.2, 0.5, 0.9), "pants": Color(0.2, 0.25, 0.3), "trim": Color(0.35, 0.25, 0.15), "hat": "", "cape": false, "aura": 0},
	{"name": "Penambang", "rarity": "Uncommon", "color": Color(0.35, 0.85, 0.35), "shirt": Color(0.25, 0.55, 0.3), "pants": Color(0.3, 0.22, 0.15), "trim": Color(0.95, 0.75, 0.1), "hat": "helm", "cape": false, "aura": 0},
	{"name": "Ksatria Laut", "rarity": "Rare", "color": Color(0.3, 0.6, 1.0), "shirt": Color(0.55, 0.65, 0.8), "pants": Color(0.15, 0.25, 0.5), "trim": Color(0.2, 0.45, 0.95), "hat": "helm", "cape": true, "aura": 0},
	{"name": "Penyihir Senja", "rarity": "Epic", "color": Color(0.75, 0.4, 1.0), "shirt": Color(0.35, 0.15, 0.55), "pants": Color(0.18, 0.08, 0.3), "trim": Color(0.75, 0.4, 1.0), "hat": "witch", "cape": true, "aura": 24},
	{"name": "Raja Emas", "rarity": "Legendary", "color": Color(1.0, 0.75, 0.15), "shirt": Color(0.95, 0.72, 0.15), "pants": Color(0.55, 0.08, 0.1), "trim": Color(1.0, 0.9, 0.4), "hat": "crown", "cape": true, "aura": 40},
	{"name": "Dewa Bara", "rarity": "Mythic", "color": Color(1.0, 0.25, 0.2), "shirt": Color(0.12, 0.08, 0.1), "pants": Color(0.1, 0.07, 0.08), "trim": Color(1.0, 0.3, 0.05), "hat": "horns", "cape": true, "aura": 80},
]

# pilihan ava buatan sendiri
const AVA := {
	"skin": [Color(0.95, 0.8, 0.45), Color(0.98, 0.82, 0.68), Color(0.78, 0.57, 0.4), Color(0.45, 0.3, 0.22)],
	"face": ["Senyum", "Serius", "Kedip", "Keren"],
	"hair": ["Botak", "Pendek", "Jabrik", "Panjang", "Kuncir"],
	"hair_color": [Color(0.12, 0.09, 0.08), Color(0.45, 0.26, 0.12), Color(0.95, 0.8, 0.35), Color(0.85, 0.2, 0.15), Color(0.25, 0.5, 0.95), Color(0.95, 0.95, 0.95)],
	"shirt": ["Ikut kostum", Color(0.85, 0.2, 0.2), Color(0.15, 0.65, 0.35), Color(0.15, 0.35, 0.85), Color(0.1, 0.1, 0.12), Color(0.93, 0.93, 0.93), Color(0.95, 0.5, 0.75)],
}

var body: Node3D
var arms: Array[Node3D] = []   # bahu kiri, kanan
var elbows: Array[Node3D] = []
var legs: Array[Node3D] = []   # pinggul kiri, kanan
var knees: Array[Node3D] = []
var cape: Node3D
var tool: Node3D
var off_tool: Node3D  # tangan kiri (pedang ganda)
var ring: Node3D
var walk := 0.0
var blend := 0.0  # 0 = diam, 1 = jalan penuh
var idle := 0.0
var running := false
var swing := -1.0  # detik sejak ayunan dimulai, -1 = tidak mengayun
var style := -1  # -1 = ayunan nambang, 0..4 = gerakan combo
var swing_time := SWING_TIME
var hit_at := HIT_AT
var head: Node3D
var stride := 1.0  # porsi jarak yang benar-benar ditempuh, supaya kaki tidak meluncur
var lean := 0.0  # miring saat belok, diisi main.gd
var _state := 0
var _fade := 0.0

static func box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, glow := false) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	if glow:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	else:  # fresnel: garis terang di tepi, karakter lepas dari latar
		mat.rim_enabled = true
		mat.rim = 0.2
		mat.rim_tint = 0.6
	mesh.material = mat
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = pos
	parent.add_child(m)
	return m

static var _blob: QuadMesh

static func shadow(parent: Node3D, width: float) -> void:
	if _blob == null:
		var fade := Gradient.new()
		fade.set_color(0, Color(0, 0, 0, 0.65))
		fade.set_color(1, Color(0, 0, 0, 0.0))
		var tex := GradientTexture2D.new()
		tex.gradient = fade
		tex.width = 64
		tex.height = 64
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_texture = tex
		_blob = QuadMesh.new()
		_blob.orientation = PlaneMesh.FACE_Y
		_blob.material = mat
	var m := MeshInstance3D.new()
	m.mesh = _blob
	m.scale = Vector3(width, 1, width)
	m.position.y = 0.09
	parent.add_child(m)

static func joint(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n

func dress(o: Dictionary, skin := SKIN, ava := {}, race := 0, armor := []) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	arms = []
	elbows = []
	legs = []
	knees = []
	cape = null
	tool = null
	off_tool = null
	ring = null
	var shirt: Color = o.shirt
	var helmet := armor.any(func(a: Dictionary) -> bool: return a.slot == 0)
	if not ava.is_empty():
		skin = AVA.skin[ava.skin]
		if ava.shirt > 0:
			shirt = AVA.shirt[ava.shirt]
	if race == 3:  # Golem berkulit batu
		skin = Color(0.55, 0.54, 0.52)
	body = joint(self, Vector3(0, 0.9, 0))
	box(body, Vector3(0.9, 0.9, 0.45), Vector3(0, 0.45, 0), shirt)
	box(body, Vector3(0.94, 0.14, 0.49), Vector3(0, 0.07, 0), o.trim)
	head = joint(body, Vector3(0, 0.9, 0))
	box(head, Vector3(0.55, 0.55, 0.55), Vector3(0, 0.29, 0), skin)
	_face(head, ava.get("face", 0))
	if not ava.is_empty():
		_hair(head, ava.hair, AVA.hair_color[ava.hair_color], helmet or o.hat != "")
	if not helmet:
		_hat(head, o.hat, o.trim)
	_race(head, race, skin)
	for x in [-0.66, 0.66]:
		var shoulder := joint(body, Vector3(x, 0.82, 0))
		box(shoulder, Vector3(0.38, 0.46, 0.4), Vector3(0, -0.17, 0), shirt)
		var elbow := joint(shoulder, Vector3(0, -0.38, 0))
		box(elbow, Vector3(0.36, 0.44, 0.38), Vector3(0, -0.22, 0), skin)
		arms.append(shoulder)
		elbows.append(elbow)
	for x in [-0.23, 0.23]:
		var hip := joint(self, Vector3(x, 0.9, 0))
		box(hip, Vector3(0.42, 0.48, 0.43), Vector3(0, -0.23, 0), o.pants)
		var knee := joint(hip, Vector3(0, -0.46, 0))
		box(knee, Vector3(0.4, 0.44, 0.41), Vector3(0, -0.22, 0), o.pants)
		box(knee, Vector3(0.43, 0.16, 0.52), Vector3(0, -0.37, 0.05), o.trim)
		legs.append(hip)
		knees.append(knee)
	for a in armor:
		var v: int = a.variant
		match int(a.slot):
			0:
				head.add_child(armor_piece(0, v, Items.look_ore(a)))
			1:
				body.add_child(armor_piece(1, v, Items.look_ore(a)))
				for arm in arms:
					arm.add_child(armor_piece(3, v, Items.look_ore(a)))
			2:
				for knee in knees:
					knee.add_child(armor_piece(2, v, Items.look_ore(a)))
	if o.cape:
		cape = joint(body, Vector3(0, 0.85, -0.25))
		box(cape, Vector3(0.86, 1.35, 0.06), Vector3(0, -0.68, -0.03), o.trim.darkened(0.25))
	if o.aura > 0:
		_aura(o.color, o.aura)
	shadow(self, 1.5)

# slot: 0 helm, 1 zirah, 2 sepatu, 3 pelindung bahu (bagian zirah)
static func armor_piece(slot: int, v: int, ore := -1) -> Node3D:
	var root := Node3D.new()
	var parts := {}
	var main := Weapons.metal(Weapons.tint(v, 0, ore), false, 0.75 if v < 2 else 0.3, 0.05 if v < 2 else 0.6)
	var deco := Weapons.metal(Weapons.tint(v, 2, ore), v >= 8, 0.3, 0.6)
	var up := Vector3.UP
	var stage := v / 4
	match slot:
		0:
			Weapons.tube(parts, main, [up * 0.44, up * 0.58, up * 0.68, up * 0.74], [0.42, 0.39, 0.27, 0.02], 10)
			Weapons.tube(parts, deco, [up * 0.42, up * 0.49], [0.44, 0.44], 10)
			Weapons.tube(parts, deco, [Vector3(0, 0.72, 0.1), Vector3(0, 0.8 + stage * 0.07, -0.05), Vector3(0, 0.72, -0.28)], [Vector2(0.03, 0.03), Vector2(0.05, 0.04), Vector2(0.01, 0.01)], 6)
			if v >= 10:
				for x in [-1.0, 1.0]:
					Weapons.tube(parts, deco, [Vector3(x * 0.36, 0.55, 0), Vector3(x * 0.58, 0.68, 0), Vector3(x * 0.56, 0.95, 0)], [0.08, 0.05, 0.0], 6)
		1:
			Weapons.tube(parts, main, [up * 0.2, up * 0.45, up * 0.72, up * 0.88], [Vector2(0.48, 0.28), Vector2(0.55, 0.33), Vector2(0.6, 0.34), Vector2(0.45, 0.27)], 8)
			Weapons.tube(parts, deco, [up * 0.16, up * 0.24], [Vector2(0.52, 0.31), Vector2(0.52, 0.31)], 8)
			Weapons.tube(parts, deco, [Vector3(0, 0.6, 0.3), Vector3(0, 0.6, 0.38)], [0.11 + stage * 0.02, 0.0], 6)
		2:
			Weapons.tube(parts, main, [up * -0.45, up * -0.3, up * -0.1], [Vector2(0.27, 0.25), Vector2(0.25, 0.24), Vector2(0.24, 0.23)], 8)
			Weapons.tube(parts, main, [Vector3(0, -0.38, 0.1), Vector3(0, -0.39, 0.34)], [Vector2(0.09, 0.2), Vector2(0.05, 0.13)], 8)
			Weapons.tube(parts, deco, [up * -0.12, up * -0.06], [Vector2(0.27, 0.26), Vector2(0.27, 0.26)], 8)
		3:
			Weapons.tube(parts, main, [up * -0.08, up * 0.04, up * 0.13], [0.3, 0.26, 0.02], 8)
			Weapons.tube(parts, deco, [up * -0.11, up * -0.06], [0.32, 0.32], 8)
			if v >= 6:
				Weapons.tube(parts, deco, [up * 0.08, up * (0.2 + stage * 0.07)], [0.07, 0.0], 5)
	Weapons.commit(root, parts)
	if ore >= 0:
		match slot:
			0:
				Weapons.ore_deco(root, ore, [[Vector3(-0.36, 0.58, 0), Vector3(-1, 1, 0)], [Vector3(0.36, 0.58, 0), Vector3(1, 1, 0)], [Vector3(0, 0.72, -0.1), Vector3(0, 1, -0.3)]], 1.7)
				Weapons.emblem(root, ore, Vector3(0, 0.6, 0.45), Vector3.ZERO, 0.3)
			1:
				Weapons.ore_deco(root, ore, [[Vector3(-0.24, 0.78, 0.55), Vector3(-0.4, 0.5, 1)], [Vector3(0.24, 0.78, 0.55), Vector3(0.4, 0.5, 1)]], 1.6)
				Weapons.emblem(root, ore, Vector3(0, 0.52, 0.62), Vector3.ZERO, 0.4)
			2:
				Weapons.ore_deco(root, ore, [[Vector3(0, -0.14, 0.26), Vector3(0, 0.3, 1)]], 0.8)
			3:
				Weapons.ore_deco(root, ore, [[Vector3(0, 0.1, 0), Vector3.UP], [Vector3(-0.18, 0.04, 0), Vector3(-1, 1, 0)], [Vector3(0.18, 0.04, 0), Vector3(1, 1, 0)]], 1.6)
	return root

func _face(head: Node3D, kind: int) -> void:
	for x in [-0.11, 0.11]:
		var h := 0.03 if kind == 2 and x > 0 else (0.06 if kind == 1 else 0.11)
		box(head, Vector3(0.08, h, 0.02), Vector3(x, 0.34, 0.285), Color.BLACK)
		if kind == 1:
			box(head, Vector3(0.12, 0.035, 0.02), Vector3(x, 0.42, 0.285), Color(0.15, 0.08, 0.05)).rotation.z = 0.25 * signf(x)
	if kind == 3:
		box(head, Vector3(0.4, 0.12, 0.02), Vector3(0, 0.35, 0.3), Color(0.05, 0.05, 0.08))
	box(head, Vector3(0.22, 0.05 if kind != 1 else 0.03, 0.02), Vector3(0, 0.16, 0.285), Color(0.45, 0.2, 0.15))

# covered: ada topi/helm, bagian atas rambut tidak digambar
func _hair(head: Node3D, kind: int, c: Color, covered: bool) -> void:
	if kind == 0:
		return
	if not covered:
		box(head, Vector3(0.6, 0.12, 0.6), Vector3(0, 0.6, 0), c)
		if kind == 2:
			for x in [-0.18, 0.0, 0.18]:
				for z in [-0.15, 0.12]:
					box(head, Vector3(0.11, 0.2, 0.11), Vector3(x, 0.72, z), c).rotation = Vector3(z, 0, -x)
	box(head, Vector3(0.6, 0.34, 0.08), Vector3(0, 0.4, -0.29), c)
	if kind == 3:
		box(head, Vector3(0.62, 0.62, 0.1), Vector3(0, 0.12, -0.31), c)
		for x in [-0.31, 0.31]:
			box(head, Vector3(0.08, 0.55, 0.3), Vector3(x, 0.22, -0.14), c)
	elif kind == 4:
		box(head, Vector3(0.18, 0.55, 0.16), Vector3(0, 0.12, -0.4), c).rotation.x = 0.35

func _race(head: Node3D, race: int, skin: Color) -> void:
	var white := Color(0.96, 0.95, 0.92)
	match race:
		1:  # Elf
			for x in [-1.0, 1.0]:
				box(head, Vector3(0.22, 0.09, 0.06), Vector3(x * 0.36, 0.36, 0), skin).rotation.z = x * 0.5
		2:  # Kurcaci
			box(head, Vector3(0.46, 0.3, 0.12), Vector3(0, -0.02, 0.28), Color(0.62, 0.3, 0.12))
		3:  # Golem
			for x in [-0.62, 0.62]:
				box(body, Vector3(0.34, 0.24, 0.36), Vector3(x, 1.0, 0), skin.darkened(0.2)).rotation = Vector3(0.3, 0.4, x)
		4:  # Iblis
			for x in [-1.0, 1.0]:
				box(head, Vector3(0.1, 0.26, 0.1), Vector3(x * 0.2, 0.7, 0.05), Color(0.85, 0.1, 0.1), true).rotation.z = -x * 0.4
			var tail := joint(body, Vector3(0, 0.05, -0.24))
			box(tail, Vector3(0.08, 0.08, 0.7), Vector3(0, -0.15, -0.3), Color(0.6, 0.08, 0.08)).rotation.x = -0.5
			box(tail, Vector3(0.18, 0.18, 0.14), Vector3(0, -0.33, -0.66), Color(0.85, 0.1, 0.1), true).rotation.z = PI / 4
		5:  # Kitsune
			var fur := Color(1.0, 0.55, 0.12)
			for x in [-1.0, 1.0]:
				box(head, Vector3(0.18, 0.28, 0.1), Vector3(x * 0.2, 0.74, 0), fur).rotation.z = -x * 0.25
				box(head, Vector3(0.09, 0.15, 0.02), Vector3(x * 0.2, 0.72, 0.06), white).rotation.z = -x * 0.25
			for i in [-1.0, 0.0, 1.0]:
				var tail := joint(body, Vector3(i * 0.16, 0.08, -0.24))
				tail.rotation = Vector3(0.45, -i * 0.6, 0)
				box(tail, Vector3(0.22, 0.22, 0.55), Vector3(0, 0, -0.3), fur)
				box(tail, Vector3(0.28, 0.28, 0.25), Vector3(0, 0.05, -0.65), fur.lightened(0.1))
				box(tail, Vector3(0.18, 0.18, 0.18), Vector3(0, 0.1, -0.84), white)
		6:  # Malaikat
			for x in [-1.0, 1.0]:
				for k in 4:
					box(body, Vector3(0.62 - k * 0.09, 0.13, 0.05), Vector3(x * (0.62 - k * 0.06), 0.85 - k * 0.17, -0.34), white).rotation.z = x * (0.55 - k * 0.22)
			for i in 10:
				var a := TAU * i / 10.0
				box(head, Vector3(0.17, 0.04, 0.05), Vector3(sin(a) * 0.3, 0.98, cos(a) * 0.3), Color(1.0, 0.9, 0.35), true).rotation.y = a

func _hat(head: Node3D, kind: String, c: Color) -> void:
	match kind:
		"helm":
			box(head, Vector3(0.64, 0.22, 0.64), Vector3(0, 0.62, 0), c)
			box(head, Vector3(0.16, 0.14, 0.04), Vector3(0, 0.62, 0.34), Color(1, 1, 0.8), true)
		"witch":
			box(head, Vector3(1.0, 0.08, 1.0), Vector3(0, 0.6, 0), c.darkened(0.5))
			box(head, Vector3(0.5, 0.3, 0.5), Vector3(0, 0.79, 0), c.darkened(0.3))
			box(head, Vector3(0.24, 0.3, 0.24), Vector3(0, 1.08, -0.05), c)
		"crown":
			box(head, Vector3(0.6, 0.14, 0.6), Vector3(0, 0.63, 0), c)
			for p in [Vector3(-0.23, 0.78, 0.23), Vector3(0.23, 0.78, 0.23), Vector3(-0.23, 0.78, -0.23), Vector3(0.23, 0.78, -0.23)]:
				box(head, Vector3(0.12, 0.2, 0.12), p, c)
		"horns":
			for x in [-0.28, 0.28]:
				box(head, Vector3(0.14, 0.34, 0.14), Vector3(x, 0.68, 0), c, true)
				box(head, Vector3(0.1, 0.24, 0.1), Vector3(x * 1.35, 0.92, 0), c, true)

func _aura(c: Color, amount: int) -> void:
	var p := CPUParticles3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * 0.09
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = c
	mesh.material = mat
	p.mesh = mesh
	p.amount = amount
	p.lifetime = 1.2
	p.local_coords = true
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 0.95
	p.emission_ring_inner_radius = 0.55
	p.emission_ring_height = 0.2
	p.direction = Vector3.UP
	p.spread = 6.0
	p.gravity = Vector3(0, 1.2, 0)
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 1.4
	p.position.y = 0.15
	add_child(p)
	ring = joint(self, Vector3(0, 0.04, 0))
	for i in 12:
		var a := TAU * i / 12.0
		box(ring, Vector3(0.28, 0.04, 0.1), Vector3(sin(a), 0, cos(a)), c, true).rotation.y = a

# kind: "pickaxe", "senjata", "palu", atau "" (tangan kosong)
func hold(kind: String, model := 0, variant := 0, ore := -1) -> void:
	var key := "%s-%d-%d-%d" % [kind, model, variant, ore]
	if tool and tool.get_meta("key") == key:
		return
	for n in [tool, off_tool]:
		if n:
			n.get_parent().remove_child(n)
			n.queue_free()
	tool = null
	off_tool = null
	if kind == "":
		return
	var holder := joint(elbows[1], Vector3(0, -0.38, 0))
	holder.set_meta("key", key)
	holder.set_meta("kind", kind)
	holder.set_meta("model", model if kind == "senjata" else -1)
	tool = holder
	match kind:
		"pickaxe":
			holder.add_child(Weapons.pickaxe(variant))
			if model == 1:  # pickaxe eksklusif: bara menyala
				for p in [Vector3(0, 0.3, 0.85), Vector3(0, -0.3, 0.85), Vector3(0, 0, 1.15)]:
					box(holder, Vector3(0.16, 0.16, 0.16), p, Color(1.0, 0.45, 0.05))
		"senjata":
			holder.add_child(Weapons.build(model, variant, ore))
			if Items.MODELS[model] == "Pedang Ganda":
				off_tool = joint(elbows[0], Vector3(0, -0.38, 0))
				off_tool.add_child(Weapons.build(model, variant, ore))
		"palu":
			box(holder, Vector3(0.1, 0.1, 1.25), Vector3(0, 0, 0.42), Color(0.5, 0.32, 0.16))
			box(holder, Vector3(0.3, 0.5, 0.3), Vector3(0, 0, 1.0), Color(0.3, 0.3, 0.33))

# urutan sama dengan Items.MODELS: [lama ayunan, porsi ancang-ancang, dua tangan, gerakan combo 0-3 + penutup]
const TEMPO := [
	[0.40, 0.20, false, ["tusuk", "kanan", "tusuk", "kiri", "terkam"]],
	[0.50, 0.34, false, ["kanan", "kiri", "belah", "tusuk", "lompat"]],
	[0.60, 0.36, true, ["kanan", "kiri", "belah", "kanan", "putar"]],
	[0.78, 0.46, true, ["belah", "kanan", "belah", "kiri", "hantam"]],
	[0.55, 0.50, false, ["cabut", "kiri", "cabut", "kanan", "cabut"]],
	[0.66, 0.34, true, ["sapu", "sapukiri", "sapu", "sapukiri", "putar"]],
	[0.44, 0.26, false, ["kanan", "kiri", "silang", "tusuk", "putar"]],
	[0.82, 0.48, true, ["hantam", "kanan", "hantam", "kiri", "lompat"]],
]
# [lengan awal, lengan akhir, putar badan awal, akhir, condong awal, akhir, siku awal, jongkok]
const MOVES := {
	"kanan": [Vector3(-2.0, 0, -1.7), Vector3(-1.0, 0, 1.3), -1.15, 1.05, -0.12, 0.3, -1.3, 0.6],
	"kiri": [Vector3(-2.0, 0, 1.7), Vector3(-1.0, 0, -1.3), 1.15, -1.05, -0.12, 0.3, -1.3, 0.6],
	"belah": [Vector3(-3.1, 0, 0), Vector3(-0.35, 0, 0), -0.25, 0.15, -0.4, 0.55, -0.9, 0.8],
	"tusuk": [Vector3(-0.5, 0, 0), Vector3(-1.57, 0, 0), -0.8, 0.45, 0.05, 0.3, -2.0, 0.6],
	"terkam": [Vector3(-2.7, 0, 0), Vector3(-1.0, 0, 0), -0.4, 0.2, 0.3, 0.75, -1.4, 1.0],
	"cabut": [Vector3(-0.7, 0, -1.2), Vector3(-1.7, 0, 1.6), -1.0, 1.1, 0.35, 0.15, -1.5, 1.0],
	"sapu": [Vector3(-1.4, 0, -1.9), Vector3(-1.2, 0, 1.6), -1.7, 1.6, 0.05, 0.2, -0.4, 0.7],
	"sapukiri": [Vector3(-1.4, 0, 1.6), Vector3(-1.2, 0, -1.9), 1.6, -1.7, 0.05, 0.2, -0.4, 0.7],
	"silang": [Vector3(-2.4, 0, -1.3), Vector3(-0.8, 0, 0.8), 0.0, 0.0, -0.3, 0.45, -1.0, 0.7],
	"lompat": [Vector3(-3.1, 0, 0), Vector3(-0.35, 0, 0), -0.25, 0.15, -0.4, 0.55, -0.9, 1.0],
	"hantam": [Vector3(-3.2, 0, 0), Vector3(-0.2, 0, 0), -0.15, 0.1, -0.5, 0.75, -1.2, 1.0],
	"putar": [Vector3(-1.5, 0, 1.0), Vector3(-1.5, 0, 1.0), 0.0, TAU, 0.0, 0.15, -0.2, 0.5],
}

func weapon() -> int:
	return maxi(0, tool.get_meta("model", -1)) if tool else 1

func start_swing(kind := -1) -> void:
	swing = 0.0
	style = kind
	swing_time = SWING_TIME
	if kind >= 0:
		swing_time = TEMPO[weapon()][0] * (1.4 if kind == 4 else 1.0)
	hit_at = HIT_AT if kind < 0 else swing_time * 0.5
	body.rotation.y = 0.0

# Dipanggil tiap frame. moving = sedang jalan. Mengembalikan true tepat saat hantaman.
func animate(delta: float, moving: bool) -> bool:
	idle += delta
	blend = move_toward(blend, 1.0 if moving else 0.0, delta * 6.0)
	if moving:
		walk += delta * (8.0 if running else 9.5) * stride
	var s := sin(walk) * blend
	var breath := sin(idle * 2.2) * 0.02 * (1.0 - blend)
	body.position.y = 0.9 + absf(cos(walk)) * 0.11 * blend + breath
	body.rotation = Vector3(0.14 * blend, s * 0.16, s * 0.04)
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		legs[i].position.y = 0.9
		legs[i].rotation.x = s * side * 0.75
		# lutut menekuk saat kaki diayun ke depan
		knees[i].rotation.x = maxf(0.0, -cos(walk) * side) * 1.1 * blend
		arms[i].rotation = Vector3(-s * side * 0.7, 0, -side * (0.06 + breath))
		arms[i].position.z = 0.0
		elbows[i].rotation.x = -0.15 - (0.35 + 0.25 * s * -side) * blend
	if tool:
		# alat dipanggul santai di tangan kanan
		arms[1].rotation.x = -0.25 - s * 0.15
		elbows[1].rotation.x = -0.7
		tool.rotation = Vector3(-0.45, 0, 0)
	if off_tool:
		off_tool.rotation = Vector3(-0.45, 0, 0)
		arms[0].rotation.x = -0.25 + s * 0.15
		elbows[0].rotation.x = -0.7
	if running and moving:
		_pose_run(s)
	# condong ke depan saat mulai jalan, ke belakang saat berhenti; miring saat belok
	body.rotation.x += ((1.0 if moving else 0.0) - blend) * 0.18
	body.rotation.z += lean
	# kepala menahan putaran badan supaya tetap menghadap depan
	head.rotation = Vector3(0, -body.rotation.y * 0.7, 0)
	if cape:
		cape.rotation.x = 0.1 + 0.55 * blend + sin(idle * 7.0) * 0.06 * (0.3 + blend)
	if ring:
		ring.rotation.y += delta * 1.5
	var state := 10 + style if swing >= 0 else (2 if running and moving else int(moving))
	var hit := false
	if swing >= 0:
		var before := swing
		swing += delta
		head.rotation = Vector3.ZERO
		if style < 0:
			_pose_swing()
		else:
			_pose_combo()
		if swing >= swing_time:
			swing = -1.0
		hit = before < hit_at and before + delta >= hit_at
	_inertia(state, delta)
	return hit

# inertialization: saat gerakan berganti, selisih pose lama diluruhkan pelan, tidak lompat
func _inertia(state: int, delta: float) -> void:
	var changed := state != _state
	_state = state
	if changed:
		_fade = 1.0
	_fade = maxf(0.0, _fade - delta / 0.14)
	for n: Node3D in [body, head, tool, off_tool] + arms + elbows + legs + knees:
		if n == null:
			continue
		if changed and n.has_meta("seen"):
			var seen: Array = n.get_meta("seen")
			var r: Vector3 = seen[0] - n.rotation
			n.set_meta("off", [Vector3(wrapf(r.x, -PI, PI), wrapf(r.y, -PI, PI), wrapf(r.z, -PI, PI)), seen[1] - n.position])
		if n.has_meta("off"):
			var off: Array = n.get_meta("off")
			n.rotation += off[0] * _fade * _fade
			n.position += off[1] * _fade * _fade
		n.set_meta("seen", [n.rotation, n.position])

# condong, langkah lebar, lutut tinggi, senjata ditenteng ke belakang
func _pose_run(s: float) -> void:
	var up := absf(cos(walk)) * 0.2
	body.position.y = 0.82 + up
	body.rotation = Vector3(0.5, s * 0.22, 0)
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		legs[i].position.y = 0.86 + up * 0.5
		legs[i].rotation.x = s * side * 1.15 - 0.2
		knees[i].rotation.x = 0.35 + maxf(0.0, -cos(walk) * side) * 1.6
		arms[i].rotation = Vector3(-s * side * 1.3, 0, -side * 0.15)
		elbows[i].rotation.x = -1.35
	for i in 2:
		var blade: Node3D = [off_tool, tool][i]
		if blade:
			arms[i].rotation = Vector3(0.85 + s * 0.12, 0, (1.0 if i == 0 else -1.0) * -0.3)
			elbows[i].rotation.x = -0.25
			blade.rotation = Vector3(2.5, 0, 0)

# 0-3 urutan combo, 4 penutup; gerakannya tergantung jenis senjata
func _pose_combo() -> void:
	var t: Array = TEMPO[weapon()]
	var move: String = t[3][style]
	var m: Array = MOVES[move]
	var k := clampf(swing / swing_time, 0.0, 1.0)
	var wind := smoothstep(0.0, t[1], k)                        # ancang-ancang
	# kinetic chain: kaki mulai dulu, lalu badan, lengan paling akhir
	var go := _go(k, t[1], move)
	var go_body := _go(k + 0.035, t[1], move)
	var go_legs := _go(k + 0.07, t[1], move)
	var w := wind * (1.0 - smoothstep(0.76, 1.0, k))             # tahan, baru pulih
	var a: Vector3 = (m[0] as Vector3).lerp(m[1], go)
	var two: bool = t[2]
	if two:
		a.z = a.z * 0.5 - GRIP_ANGLE * 0.6
	arms[1].rotation = arms[1].rotation.lerp(a, w)
	elbows[1].rotation.x = lerpf(elbows[1].rotation.x, lerpf(m[6], -0.15, go), w)
	arms[0].rotation = arms[0].rotation.lerp(Vector3(lerpf(-0.9, 0.7, go), 0, lerpf(-0.9, -0.3, go)), w)
	if two:
		arms[0].rotation = arms[0].rotation.lerp(Vector3(a.x, 0, a.z + GRIP_ANGLE * 1.6), w)
		elbows[0].rotation.x = elbows[1].rotation.x
		for i in 2:
			arms[i].position.z = 0.2 * w
	elif move in ["silang", "putar"] or off_tool:
		# pedang ganda: tangan kiri ikut menebas
		var left := Vector3(a.x, 0, -a.z)
		if off_tool and move == "kiri":
			left = a
			arms[1].rotation = Vector3(0.4, 0, 0.3) * w
		if move in ["silang", "putar", "tusuk"] or (off_tool and move == "kiri"):
			arms[0].rotation = arms[0].rotation.lerp(left, w)
			elbows[0].rotation.x = elbows[1].rotation.x
	if move == "tusuk":
		arms[1].position.z = 0.45 * go * w
	body.rotation.x = lerpf(body.rotation.x, lerpf(m[4], m[5], go_body), w)
	body.rotation.y = lerpf(m[2], m[3], go_body) * (1.0 if move == "putar" else w)
	var height := 0.75 if move == "lompat" else (0.4 if move in ["hantam", "terkam", "putar"] else 0.0)
	# hang time: puncaknya datar; lalu kaki menekuk sebentar saat mendarat
	var hop := (1.0 - pow(absf(clampf(k / 0.56, 0.0, 1.0) * 2.0 - 1.0), 3.0)) * height
	var land := sin(clampf((k - 0.56) / 0.2, 0.0, 1.0) * PI) * height
	var crouch: float = m[7] * w + land
	body.position.y = 0.9 - crouch * 0.24 + hop
	legs[0].rotation.x = lerpf(legs[0].rotation.x, -0.8 * go_legs, w)   # kaki kiri melangkah
	legs[1].rotation.x = lerpf(legs[1].rotation.x, 0.55 * go_legs, w)
	knees[0].rotation.x = lerpf(knees[0].rotation.x, 0.85 * crouch, w)
	knees[1].rotation.x = lerpf(knees[1].rotation.x, 0.4 * crouch, w)
	for l in legs:
		l.position.y = 0.9 - crouch * 0.14 + hop
	for blade in [tool, off_tool]:
		if blade:
			blade.rotation.x = lerpf(-0.45, lerpf(0.3, 1.3, go), w)

func _go(k: float, wind: float, move: String) -> float:
	if move == "putar":
		return smoothstep(0.15, 0.75, k)
	var go := clampf((k - wind - 0.04) / (0.56 - wind), 0.0, 1.0)  # tebas, cepat
	return 1.0 - pow(1.0 - go, 3.0)

# Angkat tinggi dua tangan, tahan, hantam sekuat tenaga, bangkit.
func _pose_swing() -> void:
	var up := smoothstep(0.0, 0.36, swing)
	var down := clampf((swing - 0.43) / (HIT_AT - 0.43), 0.0, 1.0)
	down *= down
	var back := smoothstep(HIT_AT + 0.1, SWING_TIME, swing)
	var arm := lerpf(lerpf(-0.25, -2.9, up), -0.75, down)
	var elbow := lerpf(lerpf(-0.7, -0.3, up), -0.1, down)
	var lean := lerpf(lerpf(0.0, -0.3, up), 0.6, down)
	var wrist := lerpf(lerpf(-0.45, 0.15, up), 1.35, down)
	var crouch := down * (1.0 - back)
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		arms[i].rotation = Vector3(lerpf(arm, -0.25, back), 0, side * 0.3 * up * (1.0 - back))
		elbows[i].rotation.x = lerpf(elbow, -0.4, back)
		knees[i].rotation.x = maxf(knees[i].rotation.x, crouch * 0.8)
		legs[i].rotation.x -= crouch * 0.4
	body.rotation.x = lerpf(lean, 0.0, back)
	body.position.y = 0.9 + up * (1.0 - down) * 0.1 - crouch * 0.2
	if tool:
		tool.rotation.x = lerpf(wrist, -0.45, back)
	if off_tool:
		off_tool.rotation.x = tool.rotation.x
		arms[0].rotation.x = arms[1].rotation.x
		elbows[0].rotation.x = elbows[1].rotation.x
	elif tool and tool.get_meta("kind") in ["pickaxe", "palu"]:
		var grip := smoothstep(0.0, 0.14, swing) * (1.0 - back)
		for i in 2:
			arms[i].rotation.z = lerpf(arms[i].rotation.z, GRIP_ANGLE if i == 0 else -GRIP_ANGLE, grip)
		arms[0].rotation.x = arms[1].rotation.x
		elbows[0].rotation.x = elbows[1].rotation.x
		# gagang tetap lurus ke depan walau bahu miring ke tengah
		var pitch := arms[1].rotation.x + elbows[1].rotation.x + tool.rotation.x
		for i in 2:
			# bahu maju dan lengan terulur supaya tidak tenggelam di badan
			arms[i].position.z = 0.24 * grip
			arms[i].rotation.x = lerpf(arms[i].rotation.x, minf(arms[i].rotation.x, -1.3), grip)
		tool.basis = (arms[1].basis * elbows[1].basis).inverse() * Basis(Vector3.RIGHT, pitch)
