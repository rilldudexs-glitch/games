extends Node3D
# Karakter kotak bersendi (siku + lutut), kostum, aura, dan semua animasinya.

const Items := preload("res://items.gd")
const Weapons := preload("res://weapons.gd")
const SKIN := Color(0.95, 0.8, 0.45)
const SWING_TIME := 0.8
const HIT_AT := 0.52  # detik saat beliung menghantam
const OUTFITS := [
	{"name": "Petani", "rarity": "Common", "color": Color(0.75, 0.75, 0.75), "shirt": Color(0.2, 0.5, 0.9), "pants": Color(0.2, 0.25, 0.3), "trim": Color(0.35, 0.25, 0.15), "hat": "", "cape": false, "aura": 0},
	{"name": "Penambang", "rarity": "Uncommon", "color": Color(0.35, 0.85, 0.35), "shirt": Color(0.25, 0.55, 0.3), "pants": Color(0.3, 0.22, 0.15), "trim": Color(0.95, 0.75, 0.1), "hat": "helm", "cape": false, "aura": 0},
	{"name": "Ksatria Laut", "rarity": "Rare", "color": Color(0.3, 0.6, 1.0), "shirt": Color(0.55, 0.65, 0.8), "pants": Color(0.15, 0.25, 0.5), "trim": Color(0.2, 0.45, 0.95), "hat": "helm", "cape": true, "aura": 0},
	{"name": "Penyihir Senja", "rarity": "Epic", "color": Color(0.75, 0.4, 1.0), "shirt": Color(0.35, 0.15, 0.55), "pants": Color(0.18, 0.08, 0.3), "trim": Color(0.75, 0.4, 1.0), "hat": "witch", "cape": true, "aura": 24},
	{"name": "Raja Emas", "rarity": "Legendary", "color": Color(1.0, 0.75, 0.15), "shirt": Color(0.95, 0.72, 0.15), "pants": Color(0.55, 0.08, 0.1), "trim": Color(1.0, 0.9, 0.4), "hat": "crown", "cape": true, "aura": 40},
	{"name": "Dewa Bara", "rarity": "Mythic", "color": Color(1.0, 0.25, 0.2), "shirt": Color(0.12, 0.08, 0.1), "pants": Color(0.1, 0.07, 0.08), "trim": Color(1.0, 0.3, 0.05), "hat": "horns", "cape": true, "aura": 80},
]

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
var swing := -1.0  # detik sejak ayunan dimulai, -1 = tidak mengayun

static func box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, glow := false) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	if glow:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = mat
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = pos
	parent.add_child(m)
	return m

static func joint(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n

func dress(o: Dictionary, skin := SKIN) -> void:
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
	body = joint(self, Vector3(0, 0.9, 0))
	box(body, Vector3(0.9, 0.9, 0.45), Vector3(0, 0.45, 0), o.shirt)
	box(body, Vector3(0.94, 0.14, 0.49), Vector3(0, 0.07, 0), o.trim)
	var head := joint(body, Vector3(0, 0.9, 0))
	box(head, Vector3(0.55, 0.55, 0.55), Vector3(0, 0.29, 0), skin)
	for x in [-0.11, 0.11]:
		box(head, Vector3(0.08, 0.11, 0.02), Vector3(x, 0.34, 0.285), Color.BLACK)
	box(head, Vector3(0.22, 0.05, 0.02), Vector3(0, 0.16, 0.285), Color(0.45, 0.2, 0.15))
	_hat(head, o.hat, o.trim)
	for x in [-0.66, 0.66]:
		var shoulder := joint(body, Vector3(x, 0.82, 0))
		box(shoulder, Vector3(0.38, 0.46, 0.4), Vector3(0, -0.17, 0), o.shirt)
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
	if o.cape:
		cape = joint(body, Vector3(0, 0.85, -0.25))
		box(cape, Vector3(0.86, 1.35, 0.06), Vector3(0, -0.68, -0.03), o.trim.darkened(0.25))
	if o.aura > 0:
		_aura(o.color, o.aura)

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
func hold(kind: String, model := 0, variant := 0) -> void:
	var key := "%s-%d-%d" % [kind, model, variant]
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
	tool = holder
	match kind:
		"pickaxe":
			holder.add_child(Weapons.pickaxe(variant))
		"senjata":
			holder.add_child(Weapons.build(model, variant))
			if Items.MODELS[model] == "Pedang Ganda":
				off_tool = joint(elbows[0], Vector3(0, -0.38, 0))
				off_tool.add_child(Weapons.build(model, variant))
		"palu":
			box(holder, Vector3(0.1, 0.1, 1.25), Vector3(0, 0, 0.42), Color(0.5, 0.32, 0.16))
			box(holder, Vector3(0.3, 0.5, 0.3), Vector3(0, 0, 1.0), Color(0.3, 0.3, 0.33))

func start_swing() -> void:
	swing = 0.0

# Dipanggil tiap frame. moving = sedang jalan. Mengembalikan true tepat saat hantaman.
func animate(delta: float, moving: bool) -> bool:
	idle += delta
	blend = move_toward(blend, 1.0 if moving else 0.0, delta * 6.0)
	if moving:
		walk += delta * 9.5
	var s := sin(walk) * blend
	var breath := sin(idle * 2.2) * 0.02 * (1.0 - blend)
	body.position.y = 0.9 + absf(cos(walk)) * 0.11 * blend + breath
	body.rotation = Vector3(0.14 * blend, s * 0.16, s * 0.04)
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		legs[i].rotation.x = s * side * 0.75
		# lutut menekuk saat kaki diayun ke depan
		knees[i].rotation.x = maxf(0.0, -cos(walk) * side) * 1.1 * blend
		arms[i].rotation = Vector3(-s * side * 0.7, 0, -side * (0.06 + breath))
		elbows[i].rotation.x = -0.15 - (0.35 + 0.25 * s * -side) * blend
	if tool:
		# alat dipanggul santai di tangan kanan
		arms[1].rotation.x = -0.25 - s * 0.15
		elbows[1].rotation.x = -0.7
		tool.rotation.x = -0.45
	if off_tool:
		off_tool.rotation.x = -0.45
		arms[0].rotation.x = -0.25 + s * 0.15
		elbows[0].rotation.x = -0.7
	if cape:
		cape.rotation.x = 0.1 + 0.55 * blend + sin(idle * 7.0) * 0.06 * (0.3 + blend)
	if ring:
		ring.rotation.y += delta * 1.5
	if swing < 0:
		return false
	var before := swing
	swing += delta
	_pose_swing()
	if swing >= SWING_TIME:
		swing = -1.0
	return before < HIT_AT and before + delta >= HIT_AT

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
