extends Node3D
# World Forge v0.33: lobby salju, 10 biome gua, toko, pickaxe per biome, 8x16 senjata, save.

const Character := preload("res://character.gd")
const World := preload("res://world.gd")
const Rock := preload("res://rock.gd")
const Items := preload("res://items.gd")
const Forge := preload("res://forge.gd")
const Tex := preload("res://tex.gd")
const UI := preload("res://ui.gd")
const Bag := preload("res://bag.gd")
const BossModel := preload("res://boss_model.gd")
const Cine := preload("res://cine.gd")
var cine: Cine
const Quests := preload("res://quests.gd")
const Combat := preload("res://combat.gd")
const Intro := preload("res://intro.gd")
const Caves := preload("res://caves.gd")
const Gacha := preload("res://gacha.gd")
const SPEED := 6.0
const REACH := 2.4
const STICK_RADIUS := 110.0
const LOOK_SPEED := 0.006  # radian per piksel geser
const ANVIL := Vector3(2.4, 0, -9)
const BROM := Vector3(0, 0, -9)
const SPAWN := Vector3(0, 0, 3)
const SHOP := Vector3(7, 0, 6)
# urutan sama dengan World.STALLS: [nama toko, penjual, tab tas yang dibuka]
const STALLS := [["Toko Pickaxe", "Bu Ratna", "Toko"], ["Gudang Senjata", "Pak Jaka", "Senjata"], ["Toko Armor", "Bima", "Armor"], ["Rumah Rune", "Nyai Sekar", "Rune"], ["Penjahit", "Lala", "Ava"], ["Peramal Ras", "Mbah Darmo", "Status"]]
const TOOLS := ["pickaxe", "senjata"]
const TOOL_ICON := ["beliung", "pedang"]

var player: Character
var npc: Character
var solids: Array = []  # [posisi, radius]
var outfit := 0
var pending := {}  # target yang akan kena saat hantaman
var shake := 0.0
var dust_clock := 0.0
var npc_clock := 0.0
var env: Environment
var bag: PanelContainer
var bag_list: VBoxContainer
var bag_ui: Bag
var bag_tab := "Ore"
var bag_button: Button
var menu_button: Button
var sfx := preload("res://sfx.gd").new()
var action_icon: Control
var slots: Array[Button] = []
var tool := ""  # alat yang dipegang lewat hotbar
var world: World
var lobby: Node3D
var shop: Character
var biomes := {}  # nomor -> node, hanya yang dekat pemain
var money_text: Label
var marker: Label
var hud: CanvasLayer
var hp_bar: ProgressBar
var side_bars: Control  # bar tegak di samping karakter: merah HP, biru stamina
var side_hp: ProgressBar
var side_stamina: ProgressBar
var hp_text: Label
var quest_name: Label
var quest_bar: ProgressBar
var quest_text: Label
var enemy_box: VBoxContainer
var enemy_name: Label
var enemy_bar: ProgressBar
var dialog: PanelContainer
var dialog_text: Label
var toast_time := 0.0
var dialog_time := 0.0
var dialog_name: Label
var side := {}  # id NPC -> {"i", "n", "on", "day"}
var track := "brom"  # misi yang tampil di panel dan ditunjuk penanda
var people := {}  # id -> node NPC
var journal: Control
var quest_panel: PanelContainer
var odds_box: HBoxContainer  # peluang isi batu yang sedang didekati
var odds_shown := ""
var icons := {}  # kunci ore -> gambar 3D untuk panel peluang
const EXCL_PRICE := 2500
const STANDS := {"pick": Vector3(56, 0, 3), "excl": Vector3(62, 0, -3)}  # berseberangan supaya tulisannya tidak bertumpuk
const EXCL_BONUS := {"mine": 25.0, "luck": 25.0}
var excl := false  # Ember Pickaxe sudah dibeli
var keepers: Array[Node3D] = []  # penjual di jalan pertokoan
var stands := {}  # "pick"/"excl" -> pajangan di mulut Stone Cave
var confirm := ""  # tekan dua kali supaya tidak terbeli tak sengaja
var confirm_time := 0.0
var enemy_time := 0.0
var last_enemy := {}
var rest_heal := 0.0
var combat: Combat
var gacha: Gacha
var cave_mix := 0.0
var save_version := 4
var action_button: Button
var forge: Forge
var camera: Camera3D
var targets: Array[Dictionary] = []  # ore dan musuh di biome yang dimuat
var money := 0
var ores := {}  # kunci ore (int) -> jumlah
var pick := 0  # pickaxe terbaik yang dimiliki
var progress := 0  # hitungan quest kill/forge
var player_level := 1
var player_xp := 0
var stat_points := 0
var stats := {"str": 0, "vit": 0, "agi": 0}
var level_text: Label
var xp_bar: ProgressBar
var weapons: Array = []
var equipped := -1
var armors: Array = []
var worn := [-1, -1, -1]  # indeks armor terpasang: helm, zirah, sepatu
var runes: Array = []
var pick_rune := {}
var race := 0
var ava := {"skin": 0, "face": 0, "hair": 1, "hair_color": 0, "shirt": 0}
var hurt := 0.0  # sisa damage pecahan
var rng := RandomNumberGenerator.new()
var save_path := "user://save.json"
var feats := {"rock": 0, "rare": 0, "forge": 0, "kill": 0, "boss": 0}  # hitungan untuk achievement
var got := {}  # id achievement yang sudah terbuka
var title_id := ""  # title yang dipakai
var title_tag: Label3D
var feat_clock := 0.0
var village: Village
var isle: Node3D
var thrifty := false  # mode hemat: render lebih kecil, jarak pandang lebih pendek
var potions := {"sehat": 0, "tenaga": 0, "kuat": 0, "hoki": 0}
var buffs := {}  # id ramuan -> sisa detik (tidak disimpan)
var potion_button: Button
var enchant_msg := ""  # hasil enchant terakhir, ditampilkan di tas
var quest := 0
var accepted := false
var hp := 10
var cooldown := 0.0
var stick := Vector2.ZERO
var stick_id := -1
var stick_origin := Vector2.ZERO
var toast: Label
var knob: Panel
var base: Panel
var yaw := 0.0
var pitch := -0.4
var zoom := 9.0
var fingers := {}  # jari kamera: index -> {pos, moved}

func _ready() -> void:
	add_child(sfx)
	village = Village.new(self)
	combat = Combat.new(self)
	# 3D dirender lebih kecil supaya ringan di HP; HUD tetap tajam
	get_viewport().scaling_3d_scale = 0.9
	for k in Items.ORE_COUNT:
		ores[k] = 0
	_environment()
	world = World.new(self)
	lobby = world.build_lobby()
	solids = world.solids
	player = Character.new()
	add_child(player)
	player.position = SPAWN
	player.rotation.y = PI
	_master()
	_keeper()
	_spawn_npcs()
	_spawn_keepers()
	_spawn_stands()
	camera = Camera3D.new()
	camera.far = 160.0
	cine = Cine.new(self)
	add_child(cine)
	add_child(camera)
	rng.randomize()
	_load()
	hp = hp_max()
	redress()
	_hud()
	_show_title()
	village.show_built()
	_build_isle()
	set_thrifty(Title.load_thrifty())
	_say("Temui Master Brom di bengkel.")
	Title.load_settings()
	if save_path == "user://save.json" and not Title.skip:  # tes dan foto layar langsung masuk game
		open_title()
		add_child(Intro.new(sfx))
	Title.skip = false
	if Title.fresh:
		Title.fresh = false
		cine.opening()

func hp_max() -> int:
	var flat := 10 + 2 * pick + int(stats.vit) * 2
	for a in worn_items():
		flat += Items.armor_hp(a)
	return int(round(flat * (1.0 + bonus("hp") / 100.0)))

func worn_items() -> Array:
	var out := []
	for i in worn:
		if i >= 0 and i < armors.size():
			out.append(armors[i])
	return out

# jumlah bonus persen dari ras, senjata dipakai, armor, dan rune beliung
func bonus(kind: String) -> float:
	var total: float = Items.RACES[race][3].get(kind, 0)
	var gear := worn_items()
	if equipped >= 0:
		gear.append(weapons[equipped])
	for it in gear:
		total += Items.trait_bonus(it).get(kind, 0.0)
		total += Items.rune_bonus(it.get("rune", {})).get(kind, 0.0)
	return total + Items.rune_bonus(pick_rune).get(kind, 0.0) + (EXCL_BONUS.get(kind, 0.0) if excl else 0.0) + (50.0 if kind == "luck" and buffs.has("hoki") else 0.0) + village.bonus(kind)

func defense() -> int:
	var d := 0
	for a in worn_items():
		d += Items.armor_def(a)
	return int(round(d * (1.0 + bonus("def") / 100.0) + bonus("def") / 5.0))

# pertahanan mengurangi damage musuh: 20 pertahanan = setengahnya
func take_hit(dmg: int) -> void:
	hurt += dmg * 20.0 / (20.0 + defense())
	var whole := int(hurt)
	hurt -= whole
	hp -= whole

func redress() -> void:
	player.swing = -1.0
	pending = {}
	player.dress(Character.OUTFITS[outfit], Character.SKIN, ava, race, worn_items())
	hp = mini(hp, hp_max())
	if tool != "":
		_hold_tool()

# ---------- level dan poin status ----------

func _xp_needed() -> int:
	return 40 + (player_level - 1) * 25 + int(pow(player_level - 1, 1.35) * 8.0)

func _move_speed() -> float:
	return (SPEED + float(stats.agi) * 0.08) * (1.0 + bonus("speed") / 100.0)

func allocate_stat(kind: String) -> void:
	if stat_points <= 0 or not stats.has(kind):
		return
	stats[kind] += 1
	stat_points -= 1
	if kind == "vit":
		hp = mini(hp + 2, hp_max())
	_save()
	_say("%s naik! Sisa poin: %d" % [kind.to_upper(), stat_points])
	if bag.visible:
		open_bag("Status")

# true kalau naik level (pesan level up sudah ditampilkan)
func _gain_xp(amount: int) -> bool:
	player_xp += maxi(amount, 0)
	var gained := 0
	while player_xp >= _xp_needed():
		player_xp -= _xp_needed()
		player_level += 1
		gained += 1
	if gained == 0:
		return false
	stat_points += gained * 3
	hp = hp_max()
	_say("LEVEL UP! Lv.%d  +%d poin status" % [player_level, gained * 3])
	return true

func _environment() -> void:
	var node := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = 0.88
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 45.0
	env.fog_depth_end = 140.0
	_ambience()
	# warna sinematik: ACES, kontras dan saturasi dinaikkan sedikit, pendar hanya untuk yang terang
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.92
	env.tonemap_white = 2.2
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.12
	env.glow_enabled = not thrifty
	env.glow_intensity = 0.5
	env.glow_hdr_threshold = 0.95
	node.environment = env
	add_child(node)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -30, 0)
	sun.light_energy = 0.95
	sun.light_color = Color(1.0, 0.92, 0.8)  # lampu utama hangat
	add_child(sun)
	var fill := DirectionalLight3D.new()  # pengisi lembut dari arah berlawanan, seperti softbox
	fill.rotation_degrees = Vector3(-25, 145, 0)
	fill.light_energy = 0.28
	fill.light_color = Color(0.62, 0.72, 1.0)
	fill.light_specular = 0.0
	add_child(fill)
	_sky(0.0)

var sky: Sky
var snow: CPUParticles3D

# langit bergradasi, salju turun, dan asap tungku di lobby
func _ambience() -> void:
	var paint := ProceduralSkyMaterial.new()
	paint.sky_top_color = Color(0.3, 0.48, 0.82)
	paint.sky_horizon_color = Color(0.82, 0.88, 0.96)
	paint.ground_horizon_color = Color(0.82, 0.88, 0.96)
	paint.ground_bottom_color = Color(0.6, 0.66, 0.76)
	sky = Sky.new()
	sky.sky_material = paint
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.sky = sky
	snow = _particles(Vector3(0.07, 0.07, 0.07), Color.WHITE, 260, 6.0, Vector3(18, 0.2, 18))
	snow.direction = Vector3(0.2, -1, 0.1)
	snow.initial_velocity_min = 1.2
	snow.initial_velocity_max = 2.0
	var smoke := _particles(Vector3(1.0, 1.0, 1.0), Color(0.55, 0.53, 0.55), 24, 4.0, Vector3(0.3, 0.1, 0.3))
	smoke.direction = Vector3(0.3, 1, 0)
	smoke.initial_velocity_min = 1.0
	smoke.initial_velocity_max = 2.0
	smoke.position = Vector3(-5, 17, -16.6)

func _particles(size: Vector3, color: Color, amount: int, life: float, area: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = Tex.material("glow", color)
	p.mesh = mesh
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.gravity = Vector3.ZERO
	p.spread = 12.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = area
	add_child(p)
	return p

# 0 = di lobby, 1 = di dalam gua
func _sky(mix: float) -> void:
	env.background_mode = Environment.BG_SKY if mix < 0.5 else Environment.BG_COLOR
	if snow:
		snow.visible = mix < 0.5 and not thrifty
		if player:
			snow.position = player.position + Vector3(0, 9, 0)
	var cave: Color = Items.BIOMES[World.biome_at(player.position.x) if player else 0][2]
	env.background_color = Color(0.68, 0.8, 0.94).lerp(cave, mix)
	# di gua kabutnya lebih dekat dan sedikit diwarnai kristal gua, biar ada kedalaman
	var b: int = World.biome_at(player.position.x) if player else 0
	env.background_color = env.background_color.lerp((cave.lightened(0.14)).lerp(World.THEME[b][5], 0.1), mix)
	env.fog_light_color = env.background_color
	env.fog_depth_begin = lerpf(45.0, 16.0, mix)
	env.fog_depth_end = lerpf(140.0, 85.0, mix)
	var tint := Color(0.78, 0.66, 0.6) if player and World.biome_at(player.position.x) == 0 else Color(0.58, 0.55, 0.66)
	env.ambient_light_color = Color(0.64, 0.64, 0.68).lerp(tint, mix)

# Master Brom: pandai besi berjanggut putih, sibuk menempa saat tidak diajak bicara.
func _master() -> void:
	npc = Character.new()
	add_child(npc)
	npc.dress({"shirt": Color(0.55, 0.18, 0.12), "pants": Color(0.2, 0.18, 0.18), "trim": Color(0.3, 0.2, 0.12), "hat": "", "cape": false, "aura": 0}, Color(0.8, 0.6, 0.4))
	var white := Color(0.92, 0.92, 0.9)
	var head: Node3D = npc.body.get_child(2)
	_box(head, Vector3(0.6, 0.3, 0.12), Vector3(0, 0.02, 0.28), white)
	_box(head, Vector3(0.36, 0.22, 0.1), Vector3(0, -0.2, 0.28), white)
	_box(head, Vector3(0.6, 0.1, 0.6), Vector3(0, 0.6, 0), white)
	_box(npc.body, Vector3(0.7, 0.85, 0.05), Vector3(0, 0.25, 0.26), Color(0.35, 0.24, 0.14))
	npc.hold("palu")
	npc.position = BROM
	npc.scale = Vector3.ONE * 1.15
	var tag := Label3D.new()
	tag.text = "Master Brom\nPandai Besi Desa Bara"
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.position.y = 3.0
	tag.pixel_size = 0.004
	tag.font_size = 48
	tag.outline_size = 16
	tag.modulate = Color(1.0, 0.75, 0.3)
	npc.add_child(tag)

func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	return Character.box(parent, size, pos, color)

func _tag(parent: Node3D, text: String, y: float, color: Color, size := 48) -> Label3D:
	var tag := Label3D.new()
	tag.text = text
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.position.y = y
	tag.pixel_size = 0.004
	tag.font_size = size
	tag.outline_size = 16
	tag.modulate = color
	parent.add_child(tag)
	return tag

func _keeper() -> void:
	shop = Character.new()
	add_child(shop)
	shop.dress({"shirt": Color(0.2, 0.45, 0.6), "pants": Color(0.25, 0.2, 0.3), "trim": Color(0.95, 0.85, 0.5), "hat": "", "cape": false, "aura": 0}, Color(0.9, 0.7, 0.55))
	shop.position = SHOP
	shop.rotation.y = -PI * 0.75
	_tag(shop, "Nona Sari\nToko", 2.8, Color(0.6, 0.9, 1.0))
	Tex.box(self, "plank", Vector3(2.2, 0.9, 0.7), SHOP + Vector3(0.2, 0.45, 1.3), Color(0.5, 0.32, 0.18))
	Tex.box(self, "plain", Vector3(2.6, 0.2, 1.6), SHOP + Vector3(0.2, 3.3, 1.2), Color(0.85, 0.25, 0.2))
	for x in [-0.95, 1.35]:
		Tex.box(self, "plank", Vector3(0.16, 3.3, 0.16), SHOP + Vector3(x, 1.65, 1.3), Color(0.35, 0.22, 0.12))
	solids.append([SHOP, 0.8])
	solids.append([SHOP + Vector3(0.2, 0, 1.3), 1.0])

# ---------- biome: ore dan musuh ----------

func _load_biome(b: int) -> void:
	var node := world.build_biome(b)
	if thrifty:
		get_tree().call_group("deco", "set_visible", false)
	biomes[b] = node
	var r := RandomNumberGenerator.new()
	r.seed = 300 + b
	var free: Array = World.cells(b).keys().filter(func(c: Vector2i) -> bool: return c.x >= 3 and (c.y < -1 or c.y > 0) and World.landmark(b, c) < 0 and not (b == 0 and (STANDS.values().any(func(p: Vector3) -> bool: return p.distance_to(World.cell_center(0, c)) < 6.5))))
	var used: Array[Vector2i] = []
	var z: Array = World.zones[b]
	# sisakan arena, api unggun, dan hiasan aula
	free = free.filter(func(c: Vector2i) -> bool: return (c - z[4]).length() > 5.0 and (c - z[3]).length() > 2.0 and (c - z[1]).length() > 3.0 and not (absi(c.x - z[2].x) <= 4 and absi(c.y - z[2].y) in ([1] if b == 0 else [2])))
	for i in 70:  # 42 batu biasa, 21 urat, 7 kristal; musuh ditaruh per zona
		var c: Vector2i = free[r.randi() % free.size()]
		while used.any(func(u: Vector2i) -> bool: return (u - c).length() < 2.0):
			c = free[r.randi() % free.size()]
		used.append(c)
		_spawn_ore(node, b, 0 if i < 42 else (1 if i < 63 else 2), World.cell_center(b, c))
	if b == 0:
		_stone_zones(node, free, used)
	else:
		_cave_zones(node, b, free, used)

# tiap baris plan: [jenis, sel pusat, jumlah]
func _place_enemies(node: Node3D, b: int, plan: Array, free: Array, used: Array[Vector2i]) -> void:
	for row in plan:
		var near: Array = free.filter(func(c: Vector2i) -> bool: return not used.has(c))
		near.sort_custom(func(m: Vector2i, n: Vector2i) -> bool: return (m - row[1]).length_squared() < (n - row[1]).length_squared())
		for k in row[2]:
			var c: Vector2i = near[mini(k * 4 + 3, near.size() - 1)]
			used.append(c)
			_spawn_enemy(node, b, World.cell_center(b, c), false, row[0])

func _cave_zones(node: Node3D, b: int, free: Array, used: Array[Vector2i]) -> void:
	var z: Array = World.zones[b]
	var common := "gerobak" if b == 1 else ""
	for dx in [-2, 0, 2]:  # isi cabang rahasia
		_spawn_ore(node, b, 2, World.cell_center(b, World.secrets[b] + Vector2i(dx, 0)))
	_place_enemies(node, b, [["", (z[0] + z[1]) / 2, 3], ["mob", z[1], 3], [common, z[2], 6], ["mob", z[2], 3], ["", z[3], 4], [common, (z[2] + z[3]) / 2, 2]], free, used)
	for d in [Vector2i(-2, -2), Vector2i(-2, 2), Vector2i(2, -2), Vector2i(2, 2)]:
		_spawn_enemy(node, b, World.cell_center(b, z[4] + d), false, "mob")
	_spawn_enemy(node, b, World.cell_center(b, z[4] + Vector2i(1, 0)), true, "boss")

func _stone_zones(node: Node3D, free: Array, used: Array[Vector2i]) -> void:
	var z := World.halls0
	_place_enemies(node, 0, [["ronda", (z[0] + z[1]) / 2, 2], ["batu", z[1], 3], ["ronda", z[2], 3], ["", z[2], 4], ["batu", z[2], 2], ["", z[3], 3], ["batu", z[3], 1]], free, used)
	_spawn_ore(node, 0, 2, World.cell_center(0, World.secret0))
	for dx in [-2, 2]:
		_spawn_ore(node, 0, 2, World.cell_center(0, World.secret0 + Vector2i(dx, 0)))
	for k in 4:  # pasukan arena
		_spawn_enemy(node, 0, World.cell_center(0, z[4] + [Vector2i(-2, -2), Vector2i(-2, 2), Vector2i(2, -2), Vector2i(2, 2)][k]), false)
	_spawn_enemy(node, 0, World.cell_center(0, z[4] + Vector2i(1, 0)), true, "mandor")

func _unload_biome(b: int) -> void:
	targets = targets.filter(func(t: Dictionary) -> bool: return t.biome != b or t.get("isle", false))
	if pending.get("biome", -1) == b:
		pending = {}
	if last_enemy.get("biome", -1) == b:
		last_enemy = {}
		enemy_time = 0.0
	biomes[b].queue_free()
	biomes.erase(b)

func _add_target(parent: Node3D, n: Node3D, biome: int, pos: Vector3, data: Dictionary) -> void:
	n.position = pos
	parent.add_child(n)
	data.merge({"node": n, "home": pos, "biome": biome, "size": n.scale, "max": data.hp, "dead": 0.0, "bite": 0.0})
	targets.append(data)

func _spawn_ore(parent: Node3D, b: int, rock: int, pos: Vector3) -> void:
	var n := Node3D.new()
	var vein: Color = Items.BIOMES[b][4 + int(absf(pos.z)) % 2][1]
	var stone: Color = Items.BIOMES[b][1].lightened(0.1)
	var size: float = Items.ROCKS[rock][4]
	var shell := Node3D.new()
	shell.scale = Vector3.ONE * size
	shell.rotation.y = fposmod(pos.x * 1.7 + pos.z, TAU)
	var body := MeshInstance3D.new()
	body.mesh = Rock.mesh(stone, vein, rock, 0)
	shell.add_child(body)
	n.add_child(shell)
	_add_target(parent, n, b, pos, {"enemy": false, "rock": rock, "radius": 1.05 * size, "hp": roundf((3.0 + 2.0 * b) * Items.ROCKS[rock][3])})
	var t: Dictionary = targets.back()
	t.merge({"shell": shell, "body": body, "mesh": [stone, vein], "stage": 0, "drop": [], "idle": 0.0})
	t.bar = Rock.bar(n, Items.rock_name(b, rock), vein, 1.9 * size + 1.2)

# 75% / 50% / 25% HP: batu makin terkikis; di 50% isinya kelihatan
func _erode(t: Dictionary) -> void:
	var left: float = maxf(t.hp, 0.0) / t.max
	var stage := 3 if left <= 0.25 else (2 if left <= 0.5 else (1 if left <= 0.75 else 0))
	Rock.set_bar(t.bar, maxf(t.hp, 0.0), t.max)
	if stage == t.stage:
		return
	t.stage = stage
	t.body.mesh = Rock.mesh(t.mesh[0], t.mesh[1], t.rock, stage)
	if stage >= 2 and t.hp > 0 and t.drop.is_empty():
		t.drop = Items.roll_drop(t.biome, t.rock, bonus("luck"), rng)
		Rock.reveal(t.shell, t.drop[0], Items.ROCKS[t.rock][4])

# batu pulih utuh, isinya diacak lagi nanti
func _restore(t: Dictionary) -> void:
	t.hp = t.max
	t.drop = []
	t.stage = 0
	t.body.mesh = Rock.mesh(t.mesh[0], t.mesh[1], t.rock, 0)
	Rock.hide_reveal(t.shell)
	Rock.set_bar(t.bar, t.hp, t.max)

func _spawn_enemy(parent: Node3D, b: int, pos: Vector3, boss: bool, kind := "") -> void:
	var n := Node3D.new()
	var name: String = "Raja Bara" if boss else Items.BIOMES[b][3]
	if kind != "":
		name = {"ronda": "Kerangka Ronda", "batu": "Si Setengah Batu", "gerobak": "Penarik Gerobak", "mandor": "Mandor Lonceng"}.get(kind, name)
	var eye: Color = Items.BIOMES[b][4][1]
	var body: Color = Items.BIOMES[b][1].lightened(0.15)
	var speed := 2.8
	var top := 2.5
	# rig = badan yang dianimasikan; n tetap untuk posisi, arah, dan skala
	var data: Array = []
	if kind in ["boss", "mob"]:
		data = Caves.DATA[b][kind]
		name = data[0]
		body = data[2]
	var shape: String = data[1] if not data.is_empty() else ("slime" if name == "Slime" else ("bone" if kind in ["ronda", "gerobak", "mandor"] or name in ["Kerangka", "Kerangka Hangus", "Mumi", "Hantu"] else "golem"))
	var rig := Character.joint(n, Vector3.ZERO)
	var head: Node3D = null
	var arms: Array = []
	var legs: Array = []
	if shape == "slime":
		speed = 2.2
		top = 1.5
		_box(rig, Vector3(1.2, 0.9, 1.2), Vector3(0, 0.45, 0), body if not data.is_empty() else Color(0.3, 0.9, 0.5))
		for x in [-0.25, 0.25]:
			_box(rig, Vector3(0.16, 0.2, 0.04), Vector3(x, 0.55, 0.62), Color.BLACK)
	elif kind != "batu" and shape == "bone":
		var bone: Color = body if not data.is_empty() else {"Kerangka": Color(0.92, 0.9, 0.8), "Kerangka Hangus": Color(0.35, 0.3, 0.28), "Mumi": Color(0.85, 0.75, 0.52), "Hantu": Color(0.55, 0.5, 0.8),
			"Kerangka Ronda": Color(0.92, 0.9, 0.8), "Penarik Gerobak": Color(0.35, 0.3, 0.28), "Mandor Lonceng": Color(0.6, 0.58, 0.52)}[name]
		head = Character.joint(rig, Vector3(0, 1.62, 0))
		_box(head, Vector3(0.6, 0.6, 0.55), Vector3(0, 0.28, 0), bone)
		for y in [1.35, 1.1, 0.85]:
			_box(rig, Vector3(0.7, 0.14, 0.4), Vector3(0, y, 0), bone)
		_box(rig, Vector3(0.16, 0.8, 0.16), Vector3(0, 1.15, 0), bone.darkened(0.2))
		for x in [-0.5, 0.5]:
			arms.append(_limb(rig, Vector3(x, 1.5, 0), Vector3(0.18, 0.85, 0.18), bone))
		for x in [-0.22, 0.22]:
			legs.append(_limb(rig, Vector3(x, 0.76, 0), Vector3(0.2, 0.75, 0.2), bone))
			Character.box(head, Vector3(0.12, 0.12, 0.04), Vector3(x * 0.7, 0.33, 0.29), eye, true)
	else:
		speed = 1.8
		top = 2.9
		_box(rig, Vector3(1.3, 1.2, 0.8), Vector3(0, 1.35, 0), body)
		head = Character.joint(rig, Vector3(0, 1.96, 0))
		_box(head, Vector3(0.7, 0.55, 0.6), Vector3(0, 0.27, 0), body.lightened(0.1))
		for x in [-0.95, 0.95]:
			arms.append(_limb(rig, Vector3(x, 1.8, 0), Vector3(0.45, 1.4, 0.5), body.lightened(0.05)))
		for x in [-0.35, 0.35]:
			legs.append(_limb(rig, Vector3(x, 0.8, 0), Vector3(0.45, 0.8, 0.5), body))
			Character.box(head, Vector3(0.14, 0.1, 0.04), Vector3(x * 0.5, 0.32, 0.32), eye, true)
		Character.box(rig, Vector3(0.35, 0.35, 0.05), Vector3(0, 1.4, 0.42), eye, true)
	var prop: Node3D = null
	if kind == "batu":  # warga separuh membatu: kulit di kanan, batu di kiri
		speed = 1.3
		top = 2.5
		var skin := Color(0.9, 0.7, 0.55)
		var rock := Color(0.52, 0.52, 0.56)
		_box(rig, Vector3(0.55, 1.0, 0.55), Vector3(-0.27, 1.3, 0), Color(0.45, 0.3, 0.22))
		_box(rig, Vector3(0.6, 1.1, 0.65), Vector3(0.29, 1.32, 0), rock)
		head = Character.joint(rig, Vector3(0, 1.85, 0))
		_box(head, Vector3(0.65, 0.6, 0.6), Vector3(0, 0.3, 0), skin)
		_box(head, Vector3(0.34, 0.66, 0.64), Vector3(0.19, 0.31, 0), rock)
		for x in [-0.15, 0.15]:
			Character.box(head, Vector3(0.11, 0.07, 0.04), Vector3(x, 0.34, 0.34), Color.BLACK)
		arms = [_limb(rig, Vector3(-0.68, 1.75, 0), Vector3(0.24, 1.0, 0.26), skin), _limb(rig, Vector3(0.75, 1.75, 0), Vector3(0.45, 1.25, 0.5), rock)]
		legs = [_limb(rig, Vector3(-0.27, 0.8, 0), Vector3(0.28, 0.8, 0.3), Color(0.25, 0.22, 0.3)), _limb(rig, Vector3(0.29, 0.8, 0), Vector3(0.5, 0.8, 0.55), rock)]
	elif kind == "ronda":
		prop = Character.joint(arms[1][1], Vector3(0, -0.55, 0))
		_box(prop, Vector3(0.36, 0.36, 0.36), Vector3.ZERO, World.GOLD)
		_box(prop, Vector3(0.48, 0.1, 0.48), Vector3(0, -0.22, 0), World.GOLD.darkened(0.2))
	elif kind == "gerobak":
		top = 2.5
		prop = Character.joint(n, Vector3(0, 0, 1.0))
		_box(prop, Vector3(1.3, 0.7, 1.0), Vector3(0, 0.75, 0), World.WOOD)
		_box(prop, Vector3(1.0, 0.3, 0.7), Vector3(0, 1.2, 0), Color(0.16, 0.14, 0.16))
		for x in [-0.72, 0.72]:
			_box(prop, Vector3(0.14, 0.55, 0.55), Vector3(x, 0.28, 0), Color(0.2, 0.2, 0.22))
	elif kind == "mandor":
		speed = 2.0
		_box(head, Vector3(0.8, 0.22, 0.75), Vector3(0, 0.66, 0), Color(0.8, 0.55, 0.15))  # helm mandor
		prop = Character.joint(arms[1][1], Vector3(0, -0.75, 0))
		_box(prop, Vector3(0.75, 0.7, 0.75), Vector3.ZERO, World.GOLD)
		_box(prop, Vector3(1.0, 0.22, 1.0), Vector3(0, -0.42, 0), World.GOLD.darkened(0.2))
	if kind == "boss":
		speed = 2.0
		var y := 0.62
		match data[3]:
			"helm":
				_box(head, Vector3(0.82, 0.24, 0.75), Vector3(0, y, 0), Color(0.8, 0.55, 0.15))
				Character.box(head, Vector3(0.2, 0.2, 0.1), Vector3(0, y, 0.4), Color(1.0, 0.8, 0.3), true)
			"jamur":
				Character.box(head, Vector3(1.5, 0.35, 1.5), Vector3(0, y + 0.1, 0), Color(0.95, 0.35, 0.55), true)
				_box(head, Vector3(0.8, 0.3, 0.8), Vector3(0, y + 0.4, 0), Color(0.95, 0.55, 0.7))
			"tanduk":
				for x in [-0.45, 0.45]:
					var horn := _box(head, Vector3(0.18, 0.8, 0.18), Vector3(x, y + 0.2, 0), Color(0.95, 0.92, 0.85))
					horn.rotation.z = -x
			"mahkota":
				for x in [-0.27, 0.0, 0.27]:
					Character.box(head, Vector3(0.14, 0.34 + (0.2 if x == 0.0 else 0.0), 0.5), Vector3(x, y + 0.1, 0), Color(1.0, 0.82, 0.25), true)
			"capit":
				for a in arms:
					for x in [-0.25, 0.25]:
						_box(a[1], Vector3(0.3, 0.7, 0.55), Vector3(x, -0.85, 0), body.lightened(0.15))
			"jantung":
				for p in [Vector3(-0.3, 1.55, 0.5), Vector3(0.3, 1.55, 0.5), Vector3(0, 1.2, 0.5)]:
					Character.box(rig, Vector3(0.55, 0.55, 0.2), p, Color(1.0, 0.25, 0.1), true)
	var extras := {}
	if boss:  # ganti badan kotak dengan model Blender
		for c in rig.get_children():
			c.free()
		var model := BossModel.build(b, rig, eye)
		head = model.head
		arms = model.arms
		legs = model.legs
		extras = model.extras
		prop = model.bell if kind == "mandor" else null
	var hp_full := roundf(3.0 * pow(1.0 + b, 1.4)) * (6.0 if boss else 1.0)
	if boss:
		n.scale = Vector3.ONE * 1.8
	var tag := _tag(n, "", top + 0.5, Color(1.0, 0.55, 0.45), 40)
	Character.shadow(n, 3.4 if boss else 1.7)
	_add_target(parent, n, b, pos, {"enemy": true, "kind": kind, "move": data[3] if kind == "mob" else "", "turn": 0, "spots": [], "state": "", "clock": 0.0, "rest": 1.0, "alert": 0.0, "phase": 1, "line": 0, "prop": prop, "boss": boss, "name": name, "hp": hp_full, "speed": speed, "tag": tag,
		"extras": extras, "rig": rig, "head": head, "arms": arms, "legs": legs, "walk": 0.0, "blend": 0.0, "idle_t": randf() * TAU, "flinch": 0.0,
		"dmg": (1 + b / 3) * (2 if boss else 1), "money": int(5 * pow(b + 1.0, 1.5)) * (10 if boss else 1)})
	_enemy_tag(targets.back())

# tungkai dua ruas: [pangkal (bahu/pinggul), sendi tengah (siku/lutut)]
func _limb(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> Array:
	var half := size.y * 0.5
	var top := Character.joint(parent, pos)
	_box(top, Vector3(size.x, half, size.z), Vector3(0, -half * 0.5, 0), color)
	var mid := Character.joint(top, Vector3(0, -half, 0))
	_box(mid, Vector3(size.x * 0.85, half, size.z * 0.85), Vector3(0, -half * 0.5, 0), color)
	return [top, mid]

func _enemy_anim(t: Dictionary, delta: float, moving: bool, near: bool) -> void:
	t.idle_t += delta
	t.blend = move_toward(t.blend, 1.0 if moving else 0.0, delta * 5.0)
	var n: Node3D = t.node
	# langkah mengikuti jarak nyata supaya kaki tidak meluncur
	var moved: float = Vector2(n.position.x - t.get("last", n.position).x, n.position.z - t.get("last", n.position).z).length()
	var turn: float = angle_difference(t.get("yaw", n.rotation.y), n.rotation.y) / maxf(delta, 0.001)
	t.last = n.position
	t.yaw = n.rotation.y
	t.lean = lerpf(t.get("lean", 0.0), clampf(-turn * 0.05, -0.2, 0.2), minf(delta * 8.0, 1.0))
	if moving:
		t.walk += minf(moved, t.speed * delta * 3.0) * 3.2  # dibatasi: "last" bisa basi
	t.flinch = maxf(t.flinch - delta * 4.0, 0.0)
	var rig: Node3D = t.rig
	BossModel.animate(t.extras, t.idle_t, t.walk)
	var s: float = sin(t.walk) * t.blend
	var breath: float = sin(t.idle_t * 2.4)
	# angkat sebelum gigit (0.35 dtk), hantam sesudahnya
	var wind: float = 1.0 - t.bite / 0.35 if near and t.bite > 0.0 and t.bite < 0.35 else 0.0
	var slam: float = clampf((t.bite - 1.05) / 0.35, 0.0, 1.0)
	var arm_slam: float = clampf((t.bite - 0.95) / 0.35, 0.0, 1.0)  # lengan menyusul belakangan
	# serangan jurus: ancang-ancang ditahan, sesudah menghantam membungkuk
	var state: String = t.state
	if state in ["slam", "sweep", "ring", "rain", "aim"]:
		wind = 1.0
	elif state == "stun":
		slam = 0.7
		arm_slam = 0.7
	var key := "%s%d%d%d" % [state, int(wind > 0), int(slam > 0), int(moving)]
	var changed: bool = key != t.get("key", key)
	t.key = key
	if changed and state == "stun":
		t.land = 1.0
	t.land = maxf(t.get("land", 0.0) - delta * 3.5, 0.0)
	var land: float = sin(t.land * PI)
	t.fade = 1.0 if changed else maxf(t.get("fade", 0.0) - delta / 0.16, 0.0)
	rig.position.z = 0.35 * slam - 0.12 * wind
	if t.arms.is_empty():
		var hop: float = (1.0 - pow(absf(cos(t.walk * 0.8)), 3.0)) * t.blend  # menggantung di puncak
		var squash: float = 0.05 * breath * (1.0 - t.blend) + 0.22 * hop - 0.12 * t.blend + 0.25 * wind - 0.2 * slam - 0.3 * t.flinch
		rig.position.y = hop * 0.45
		rig.scale = Vector3(1.0 - squash * 0.6, 1.0 + squash, 1.0 - squash * 0.6)
		return
	var ghost: bool = t.name == "Hantu"
	rig.position.y = 0.2 + breath * 0.12 if ghost else absf(cos(t.walk)) * 0.09 * t.blend + breath * 0.015 - land * 0.18
	var start: float = ((1.0 if moving else 0.0) - t.blend) * 0.18  # condong saat mulai dan berhenti
	rig.rotation = Vector3(0.12 * t.blend + start + (0.45 if state == "charge" else 0.0) + 0.28 * slam - 0.18 * wind - 0.35 * t.flinch, s * 0.14, s * 0.06 + t.lean + 0.35 * t.flinch * t.get("side", 0.0))
	# kepala menahan putaran badan supaya tetap menghadap sasaran
	t.head.rotation = Vector3(breath * 0.05, sin(t.idle_t * 0.9) * 0.45 * (1.0 - t.blend) * (1.0 - wind) - rig.rotation.y * 0.7, 0)
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		t.legs[i][0].rotation.x = 0.25 + breath * 0.15 * side if ghost else s * side * 0.7
		t.legs[i][1].rotation.x = 0.4 if ghost else maxf(0.0, -cos(t.walk) * side) * 1.0 * t.blend + land * 0.6
		var reach := -s * side * 0.6 - breath * 0.05
		reach = lerpf(lerpf(reach, -2.7, wind), -0.7, arm_slam)
		t.arms[i][0].rotation = Vector3(reach + 0.9 * t.flinch, 0, side * -(0.08 + 0.03 * breath + 0.5 * t.flinch))
		t.arms[i][1].rotation.x = -0.25 - 0.35 * t.blend - 0.5 * wind
	var joints: Array = [rig, t.head]
	for limb in t.arms + t.legs:
		joints.append_array(limb)
	Character.inertia(joints, changed, t.fade)

# ragdoll palsu: badan ambruk, tiap sendi jadi pegas lemas. Tanpa fisika, jadi ringan dan tidak bisa mental.
const FALL := 1.5

func _joints(t: Dictionary) -> Array:
	var list: Array = [t.rig]
	if t.head:
		list.append(t.head)
	for limb in t.arms + t.legs:
		list.append_array(limb)
	return list

func _ragdoll_start(t: Dictionary) -> void:
	t.fall = FALL
	t.tag.hide()
	t.spring = []  # [sendi, sudut tujuan, kecepatan]
	for j: Node3D in _joints(t):
		var goal := Vector3(randf_range(-0.9, 0.9), 0, randf_range(-0.9, 0.9))
		if j == t.rig:  # tumbang ke belakang, menjauhi pemain
			goal = Vector3(-1.5, j.rotation.y, randf_range(-0.3, 0.3))
		var kick := Vector3(randf_range(-7, 7), 0, randf_range(-5, 5))
		t.spring.append([j, goal, Vector3(-4, 0, 0) if j == t.rig else kick])

func _ragdoll(t: Dictionary, delta: float) -> void:
	var dt := minf(delta, 0.05)
	t.fall -= delta
	for s: Array in t.spring:
		var j: Node3D = s[0]
		s[2] = (s[2] + (s[1] - j.rotation) * 60.0 * dt) * exp(-5.0 * dt)
		j.rotation += s[2] * dt
	var rig: Node3D = t.rig
	if t.arms.is_empty():  # slime: meleleh gepeng
		rig.scale = rig.scale.lerp(Vector3(1.6, 0.15, 1.6), minf(dt * 8.0, 1.0))
	rig.position.y = lerpf(rig.position.y, 0.3 if t.fall > 0.35 else -0.8, minf(dt * 6.0, 1.0))  # akhirnya tenggelam
	rig.position.z = lerpf(rig.position.z, -0.6, minf(dt * 5.0, 1.0))
	if t.fall <= 0:
		t.node.hide()

func _ragdoll_reset(t: Dictionary) -> void:
	t.fall = 0.0
	for s: Array in t.spring:
		s[0].rotation = Vector3.ZERO
		s[0].remove_meta("seen")
		s[0].remove_meta("off")
	t.rig.position = Vector3.ZERO
	t.rig.scale = Vector3.ONE
	t.flinch = 0.0
	t.erase("spring")
	t.tag.show()

func _enemy_tag(t: Dictionary) -> void:
	var bars := clampi(ceili(10.0 * t.hp / t.max), 0, 10)
	t.tag.text = "%s\n%s" % [t.name, "|".repeat(bars)]

func _panel(layer: Node, size: float, alpha: float) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", _style(Color(1, 1, 1, alpha), size / 2))
	p.size = Vector2(size, size)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.visible = false
	layer.add_child(p)
	return p

func _style(color: Color, radius: float, border := Color.TRANSPARENT, margin := 0.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(int(radius))
	s.set_content_margin_all(margin)
	if border.a > 0:
		s.set_border_width_all(4)
		s.border_color = border
	return s

func _text(parent: Node, font: int, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

# garis pemisah di bawah tiap baris daftar
func _ruled(list: Node) -> void:
	for c in list.get_children():
		var line := HSeparator.new()
		list.add_child(line)
		list.move_child(line, c.get_index() + 1)

func _bar(parent: Node, size: Vector2, fill: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = size
	b.show_percentage = false
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_theme_stylebox_override("background", _style(Color(0, 0, 0, 0.65), size.y / 2))
	b.add_theme_stylebox_override("fill", _style(fill, size.y / 2))
	parent.add_child(b)
	return b

# Control yang menempel di satu titik layar.
func _place(c: Control, anchor: Vector2, offset: Vector2, size: Vector2) -> void:
	c.anchor_left = anchor.x
	c.anchor_right = anchor.x
	c.anchor_top = anchor.y
	c.anchor_bottom = anchor.y
	c.offset_left = offset.x
	c.offset_top = offset.y
	c.offset_right = offset.x + size.x
	c.offset_bottom = offset.y + size.y

# tombol HUD ditangani di _input supaya bisa ditekan sambil jalan
func _icon_button(parent: Node, size: Vector2, kind: String, style: StyleBox) -> Button:
	var b := Button.new()
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "disabled"]:
		b.add_theme_stylebox_override(state, style)
	parent.add_child(b)
	var icon := UI.make(kind, minf(size.x, size.y) * 0.64)
	b.add_child(icon)
	icon.position = (size - icon.size) / 2
	return b

func _hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)

	# HP
	var heart := UI.make("hati", 56)
	hud.add_child(heart)
	heart.position = Vector2(24, 20)
	hp_bar = _bar(hud, Vector2(300, 34), Color(0.9, 0.22, 0.28))
	hp_bar.position = Vector2(92, 31)
	hp_text = _text(hp_bar, 24)
	hp_text.position = Vector2(14, 0)

	level_text = _text(hud, 22, Color(1.0, 0.82, 0.35))
	level_text.position = Vector2(92, 66)
	xp_bar = _bar(hud, Vector2(300, 12), Color(0.3, 0.72, 1.0))
	xp_bar.position = Vector2(92, 98)
	side_bars = Control.new()
	side_bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(side_bars)
	side_hp = _bar(side_bars, Vector2(14, 150), Color(0.9, 0.22, 0.28))
	side_stamina = _bar(side_bars, Vector2(10, 120), Color(0.3, 0.6, 1.0))
	side_stamina.position = Vector2(20, 0)
	for b in [side_hp, side_stamina]:
		b.fill_mode = ProgressBar.FILL_BOTTOM_TO_TOP
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var coin := UI.make("koin", 46)
	hud.add_child(coin)
	coin.position = Vector2(29, 116)
	money_text = _text(hud, 32, Color(1.0, 0.85, 0.3))
	money_text.position = Vector2(92, 117)

	# penanda tujuan misi
	marker = _text(hud, 30, Color(1.0, 0.85, 0.2))
	marker.size = Vector2(110, 80)
	marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# panel misi
	quest_panel = PanelContainer.new()
	quest_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quest_panel.add_theme_stylebox_override("panel", _style(Color(0.1, 0.08, 0.08, 0.72), 14, Color(0.9, 0.62, 0.2), 14))
	hud.add_child(quest_panel)
	quest_panel.position = Vector2(24, 172)
	quest_panel.custom_minimum_size.x = 368
	var rows := VBoxContainer.new()
	quest_panel.add_child(rows)
	_text(rows, 22, Color(1.0, 0.78, 0.3)).text = "MISI  (ketuk: jurnal)"
	quest_name = _text(rows, 28)
	quest_bar = _bar(rows, Vector2(0, 20), Color(0.3, 0.8, 0.35))
	quest_text = _text(rows, 22, Color(0.85, 0.85, 0.85))

	# HP musuh yang sedang dilawan
	odds_box = HBoxContainer.new()
	odds_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	odds_box.alignment = BoxContainer.ALIGNMENT_CENTER
	odds_box.add_theme_constant_override("separation", 8)
	hud.add_child(odds_box)
	_place(odds_box, Vector2(0.5, 0), Vector2(-240, 12), Vector2(480, 130))
	odds_box.hide()

	enemy_box = VBoxContainer.new()
	enemy_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(enemy_box)
	_place(enemy_box, Vector2(0.5, 0), Vector2(-200, 70), Vector2(400, 70))
	enemy_name = _text(enemy_box, 28)
	enemy_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	enemy_bar = _bar(enemy_box, Vector2(400, 24), Color(0.95, 0.45, 0.12))
	enemy_box.hide()

	toast = _text(hud, 30, Color(1.0, 0.95, 0.7))
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(toast, Vector2(0.5, 1), Vector2(-350, -200), Vector2(700, 40))

	# kotak dialog Master Brom
	dialog = PanelContainer.new()
	dialog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dialog.add_theme_stylebox_override("panel", _style(Color(0.12, 0.08, 0.07, 0.92), 18, Color(0.9, 0.62, 0.2), 18))
	hud.add_child(dialog)
	_place(dialog, Vector2(0.5, 1), Vector2(-360, -320), Vector2(720, 150))
	var talk := VBoxContainer.new()
	dialog.add_child(talk)
	dialog_name = _text(talk, 24, Color(1.0, 0.72, 0.3))
	dialog_text = _text(talk, 28)
	dialog_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialog_text.custom_minimum_size.x = 680
	dialog.hide()

	base = _panel(hud, STICK_RADIUS * 2, 0.2)
	knob = _panel(hud, 90, 0.6)

	bag_button = _icon_button(hud, Vector2(100, 100), "tas", _style(Color(0.1, 0.09, 0.1, 0.7), 20))
	_place(bag_button, Vector2(1, 0), Vector2(-124, 24), Vector2(100, 100))
	menu_button = Button.new()
	menu_button.text = "MENU"
	menu_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_button.focus_mode = Control.FOCUS_NONE
	menu_button.add_theme_stylebox_override("normal", _style(Color(0.1, 0.09, 0.1, 0.7), 20))
	menu_button.add_theme_font_size_override("font_size", 24)
	hud.add_child(menu_button)
	_place(menu_button, Vector2(1, 0), Vector2(-124, 136), Vector2(100, 72))
	potion_button = Button.new()
	potion_button.text = "RAMUAN"
	potion_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	potion_button.focus_mode = Control.FOCUS_NONE
	potion_button.add_theme_stylebox_override("normal", _style(Color(0.1, 0.09, 0.1, 0.7), 20))
	potion_button.add_theme_font_size_override("font_size", 20)
	hud.add_child(potion_button)
	_place(potion_button, Vector2(1, 0), Vector2(-124, 220), Vector2(100, 72))
	action_button = _icon_button(hud, Vector2(200, 200), "bicara", _style(Color(0.9, 0.48, 0.1, 0.85), 100, Color(1, 0.85, 0.5)))
	_place(action_button, Vector2(1, 1), Vector2(-240, -240), Vector2(200, 200))
	action_icon = action_button.get_child(0)
	for i in TOOLS.size():
		var slot := _icon_button(hud, Vector2(110, 110), TOOL_ICON[i], _style(Color(0.1, 0.09, 0.1, 0.7), 18))
		_place(slot, Vector2(0.5, 1), Vector2(-115 + i * 120, -130), Vector2(110, 110))
		var num := _text(slot, 22)
		num.text = str(i + 1)
		num.position = Vector2(10, 2)
		slots.append(slot)
	_slot_styles()

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var solid_style := _style(Color(0.1, 0.09, 0.12, 0.96), 18, Color(0.9, 0.62, 0.2), 16)
	bag = PanelContainer.new()
	bag.custom_minimum_size.x = 780
	bag.add_theme_stylebox_override("panel", solid_style)
	bag.hide()
	center.add_child(bag)
	bag_list = VBoxContainer.new()
	bag.add_child(bag_list)
	bag_ui = Bag.new(self)
	combat.build(hud)
	gacha = Gacha.new()
	add_child(gacha)
	forge = Forge.new()
	hud.add_child(forge)
	forge.setup(self, solid_style)
	forge.done.connect(_forged)
	forge.hammered.connect(func() -> void:
		shake = 0.3
		sfx.play("clink", 0.6)
		player.start_swing()
		player.swing = Character.HIT_AT - 0.05)

# Pilih alat di hotbar; tekan lagi untuk menyimpannya.
func select(kind: String, toggle := true) -> void:
	if kind == "senjata" and equipped < 0:
		_say("Belum punya senjata. Tempa dulu.")
		return
	tool = "" if tool == kind and toggle else kind
	if player.swing < 0:
		_hold_tool()
	_slot_styles()

func _hold_tool() -> void:
	if tool == "senjata":
		player.hold("senjata", weapons[equipped].model, weapons[equipped].variant, Items.look_ore(weapons[equipped]))
	else:
		player.hold(tool, 0, 9 if excl and tool == "pickaxe" else pick)  # Ember tampil seperti di pajangan

func _slot_styles() -> void:
	for i in slots.size():
		var on: bool = tool == TOOLS[i]
		slots[i].add_theme_stylebox_override("normal", _style(Color(0.45, 0.3, 0.1, 0.9) if on else Color(0.1, 0.09, 0.1, 0.7), 18, Color(1.0, 0.8, 0.3) if on else Color(1, 1, 1, 0.25)))
	var sword: Control = slots[1].get_child(0)
	sword.set_icon("pedang", Items.COLOR[Items.rarity(weapons[equipped].variant)] if equipped >= 0 else Color(0.45, 0.45, 0.48))

func open_bag(tab: String) -> void:
	bag_tab = tab
	bag_ui.open(tab)

func sell() -> void:
	for k in ores:
		money += ores[k] * Items.ore_price(k)
		ores[k] = 0
	_save()
	open_bag("Toko")

func buy(i: int) -> void:
	if i <= pick or money < Items.PICK_PRICE[i]:
		return
	money -= Items.PICK_PRICE[i]
	pick = i
	_got_pickaxe()
	open_bag("Toko")

func _got_pickaxe() -> void:
	hp = hp_max()
	tool = "pickaxe"
	_hold_tool()
	_slot_styles()
	_save()

# ---------- pajangan pickaxe di dunia ----------

func _spawn_stands() -> void:
	for id in ["pick", "excl"]:
		var n := Node3D.new()
		n.position = STANDS[id]
		add_child(n)
		var color := Color(0.5, 0.45, 0.42) if id == "pick" else Color(0.25, 0.12, 0.1)
		_box(n, Vector3(1.4, 0.5, 1.4), Vector3(0, 0.25, 0), color)
		_box(n, Vector3(1.0, 0.25, 1.0), Vector3(0, 0.62, 0), color.lightened(0.2) if id == "pick" else Color(1.0, 0.45, 0.05))
		_tag(n, "", 3.6, Color(1.0, 0.85, 0.3) if id == "pick" else Color(1.0, 0.5, 0.2), 44)
		var tag: Label3D = n.get_child(n.get_child_count() - 1)
		tag.name = "harga"
		tag.pixel_size = 0.007
		stands[id] = n

func _stand_pick() -> int:
	return mini(pick + 1, Items.PICK_PRICE.size() - 1)

func _update_stands(delta: float) -> void:
	confirm_time -= delta
	for id in stands:
		var n: Node3D = stands[id]
		n.visible = player.position.distance_to(n.position) < 60.0
		var v := _stand_pick() if id == "pick" else 9
		if n.get_meta("v", -1) != v:
			n.set_meta("v", v)
			var old := n.get_node_or_null("model")
			if old:
				old.free()
			var model: Node3D = load("res://weapons.gd").pickaxe(v)
			model.name = "model"
			model.position.y = 1.8
			model.rotation.x = -PI / 2
			model.scale = Vector3.ONE * 2.2
			n.add_child(model)
		n.get_node("model").rotation.y += delta * 1.2
		var owned: bool = excl if id == "excl" else pick >= v
		var title: String = "EKSKLUSIF\nEmber Pickaxe\n+25% tambang, +25% hoki" if id == "excl" else Items.pick_name(v)
		n.get_node("harga").text = "%s\n%s" % [title, "Dimiliki" if owned else "%d koin" % (EXCL_PRICE if id == "excl" else Items.PICK_PRICE[v])]

func _near_stand() -> String:
	for id in stands:
		if _near(stands[id].position) and not (excl if id == "excl" else pick >= _stand_pick()):
			return id
	return ""

func _buy_stand(id: String) -> void:
	var v := _stand_pick()
	var price: int = EXCL_PRICE if id == "excl" else Items.PICK_PRICE[v]
	var title: String = "Ember Pickaxe" if id == "excl" else Items.pick_name(v)
	if money < price:
		_say("Koin kurang: %s harganya %d." % [title, price])
		return
	if confirm != id or confirm_time <= 0:
		confirm = id
		confirm_time = 3.0
		_say("Tekan lagi untuk beli %s (%d koin)." % [title, price])
		return
	confirm = ""
	money -= price
	if id == "excl":
		excl = true
	else:
		pick = v
	_got_pickaxe()
	_say("%s didapat!" % title)

func equip(i: int) -> void:
	equipped = i
	tool = "senjata"
	_hold_tool()
	_slot_styles()
	_save()
	open_bag("Senjata")

func wear(i: int) -> void:
	outfit = i
	redress()
	_save()
	open_bag("Ava")

func set_ava(key: String, value: int) -> void:
	ava[key] = value
	redress()
	_save()
	open_bag("Ava")

func toggle_armor(i: int) -> void:
	var slot: int = armors[i].slot
	worn[slot] = -1 if worn[slot] == i else i
	redress()
	_save()
	open_bag("Armor")

# armor == true -> daftar armor, selain itu senjata. Yang sedang dipakai tidak bisa dijual.
func sell_item(armor: bool, i: int) -> void:
	var list: Array = armors if armor else weapons
	if i < 0 or i >= list.size() or (i in worn if armor else i == equipped):
		return
	var it: Dictionary = list[i]
	money += Items.sell_price(it)
	if not it.get("rune", {}).is_empty():
		runes.append(it.rune)
	list.remove_at(i)
	if armor:
		for s in 3:
			if worn[s] > i:
				worn[s] -= 1
	elif equipped > i:
		equipped -= 1
	_save()
	open_bag("Armor" if armor else "Senjata")

# kind: "senjata", "armor", atau "pickaxe". Rune lama kembali ke tas.
func attach_rune(r: int, kind: String, i: int) -> void:
	if r < 0 or r >= runes.size() or Items.RUNES[runes[r].id][1] != kind:
		return
	var rune: Dictionary = runes[r]
	runes.remove_at(r)
	if kind == "pickaxe":
		if not pick_rune.is_empty():
			runes.append(pick_rune)
		pick_rune = rune
	else:
		var it: Dictionary = (armors if kind == "armor" else weapons)[i]
		if not it.get("rune", {}).is_empty():
			runes.append(it.rune)
		it["rune"] = rune
	hp = mini(hp, hp_max())
	_save()
	open_bag("Rune")

func reroll_race() -> void:
	if money < Items.REROLL_PRICE:
		return
	money -= Items.REROLL_PRICE
	race = Items.roll_race(rng)
	redress()
	_save()
	open_bag("Status")
	gacha.play(race, rng)

func _forged(used: Array, w: Dictionary) -> void:
	feats.forge += 1
	# Validasi seluruh payload sebelum menyentuh inventory atau senjata.
	var armor := w.has("slot")
	if used.size() < Items.MIN_ORE or used.size() > Items.MAX_ORE or not w.has_all(["slot" if armor else "model", "variant", "quality"]):
		_say("Tempaan ditolak: data tidak valid.")
		return
	for o in used:
		if not o is int or not ores.has(o) or ores[o] < used.count(o):
			_say("Tempaan ditolak: stok ore tidak mencukupi.")
			return
	for o in used:
		ores[o] -= 1
	if armor:
		armors.append(w)
		var old: int = worn[w.slot]
		if old < 0 or Items.armor_def(w) >= Items.armor_def(armors[old]):
			worn[w.slot] = armors.size() - 1
		redress()
		hp = hp_max()
	else:
		weapons.append(w)
		if equipped < 0 or Items.weapon_damage(w) >= Items.weapon_damage(weapons[equipped]):
			equipped = weapons.size() - 1
		tool = "senjata"
	_count("forge", -1, -1, used.map(Items.ore_tier))
	player.swing = -1.0
	_hold_tool()
	_slot_styles()
	if not _gain_xp(20 + w.quality * 10):
		var stat := "DEF %d" % Items.armor_def(w) if armor else "DMG %d" % Items.weapon_damage(w)
		_say("Jadi! %s (%s), %s" % [Items.item_name(w), Items.QUALITY[w.quality], stat])
	_save()

# Tulis ke file sementara dulu, simpan salinan lama sebagai .bak, baru ganti.
func _save() -> void:
	var f := FileAccess.open(save_path + ".tmp", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"v": 4, "money": money, "ores": ores, "pick": pick, "quest": quest, "progress": progress, "accepted": accepted, "side": side, "track": track, "excl": excl, "weapons": weapons, "equipped": equipped, "outfit": outfit, "level": player_level, "xp": player_xp, "stat_points": stat_points, "stats": stats, "armors": armors, "worn": worn, "runes": runes, "pick_rune": pick_rune, "race": race, "ava": ava, "feats": feats, "got": got.keys(), "title": title_id, "potions": potions, "xt": village.save_data(), "mastery": combat.mastery}))
		f.flush()
	if not f or f.get_error() != OK:
		_say("GAGAL MENYIMPAN! Cek memori HP.")
		return
	f.close()
	if _read(save_path) != null:
		DirAccess.copy_absolute(save_path, save_path + ".bak")
	if DirAccess.rename_absolute(save_path + ".tmp", save_path) != OK:
		_say("GAGAL MENYIMPAN! Cek memori HP.")

func _read(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return null
	return json.data

# angka dari file: tipe lain diganti nilai bawaan
static func _num(v: Variant, fallback := 0, low := 0, high := 1000000000) -> int:
	return clampi(int(v), low, high) if v is float or v is int else fallback

static func _list(v: Variant) -> Array:
	return v if v is Array else []

func _rune(v: Variant) -> Dictionary:
	if not v is Dictionary or not v.has("id"):
		return {}
	return {"id": _num(v.id, 0, 0, Items.RUNES.size() - 1), "sub": _num(v.get("sub"), -1, -1, Items.RUNES.size() - 1), "level": _num(v.get("level"), 0, 0, 2)}

func _item(v: Variant, key: String, top: int) -> Dictionary:
	if not v is Dictionary or not v.has_all([key, "variant", "quality"]):
		return {}
	var it := {key: _num(v[key], 0, 0, top), "variant": _num(v.variant, 0, 0, 15), "quality": _num(v.quality, 0, 0, 2), "ores": [], "rune": _rune(v.get("rune"))}
	if _num(v.get("f"), 1) == 2:
		it["f"] = 2
	if _num(v.get("plus"), 0, 0, 10) > 0:
		it["plus"] = _num(v.plus, 0, 0, 10)
	for o in _list(v.get("ores")).slice(0, Items.MAX_ORE):
		if save_version < 4:
			it.ores.append(Items.migrate_ore(_num(o, 0, 0, 19)))
		else:
			it.ores.append(_num(o, 0, 0, Items.ORE_COUNT - 1))
	if it.ores.is_empty():
		it.erase("f")
	return it

# File bisa rusak atau dari versi lama: nilai yang tidak cocok diabaikan.
func _load() -> void:
	var data: Variant = _read(save_path)
	if data == null:
		if FileAccess.file_exists(save_path):
			# jangan sampai file rusak tertimpa tanpa jejak
			DirAccess.copy_absolute(save_path, save_path + ".rusak")
		data = _read(save_path + ".bak")
	if data == null:
		return
	var d: Dictionary = data
	save_version = _num(d.get("v"), 1)
	outfit = _num(d.get("outfit"), 0, 0, Character.OUTFITS.size() - 1)
	player_level = _num(d.get("level"), 1, 1, 10000)
	player_xp = _num(d.get("xp"))
	stat_points = _num(d.get("stat_points"), (player_level - 1) * 3)
	if d.get("stats") is Dictionary:
		for k in stats:
			stats[k] = _num(d.stats.get(k), 0, 0, 999)
	# save lama menyimpan uang sebagai "coins"
	money = _num(d.get("money", d.get("coins")))
	if _num(d.get("v"), 1) < 2:
		return  # bahan, senjata, dan quest save lama beda isi
	if d.get("ores") is Dictionary:
		if save_version < 4:  # 20 ore lama dipetakan ke daftar 90
			for old in 20:
				ores[Items.migrate_ore(old)] = _num(d.ores.get(str(old)))
		else:
			for k in ores:
				ores[k] = _num(d.ores.get(str(k)))
	pick = _num(d.get("pick"), 0, 0, Items.PICK_PRICE.size() - 1)
	quest = _num(d.get("quest"), 0, 0, Items.quests().size())
	progress = _num(d.get("progress"))
	accepted = d.get("accepted") is bool and d.accepted
	if d.get("side") is Dictionary:
		for id in Quests.NPCS:
			var e: Variant = d.side.get(id)
			if e is Dictionary:
				side[id] = {"i": _num(e.get("i")), "n": _num(e.get("n")), "on": e.get("on") is bool and e.on, "day": str(e.get("day", ""))}
	excl = d.get("excl") is bool and d.excl
	if d.get("mastery") is Dictionary:
		for m in Items.MODELS.size():
			combat.mastery[str(m)] = _num(d.mastery.get(str(m)))
	if d.get("track") is String and Quests.NPCS.has(d.track):
		track = d.track
	for w in _list(d.get("weapons")):
		var it := _item(w, "model", Items.MODELS.size() - 1)
		if not it.is_empty():
			weapons.append(it)
	equipped = _num(d.get("equipped"), -1, -1, weapons.size() - 1)
	for a in _list(d.get("armors")):
		var it := _item(a, "slot", 2)
		if not it.is_empty():
			armors.append(it)
	var on := _list(d.get("worn"))
	for s in mini(on.size(), 3):
		var i := _num(on[s], -1)
		worn[s] = i if i >= 0 and i < armors.size() and armors[i].slot == s else -1
	for r in _list(d.get("runes")):
		var rune := _rune(r)
		if not rune.is_empty():
			runes.append(rune)
	pick_rune = _rune(d.get("pick_rune"))
	race = _num(d.get("race"), 0, 0, Items.RACES.size() - 1)
	if d.get("feats") is Dictionary:
		for k in feats:
			feats[k] = _num(d.feats.get(k))
	for id in _list(d.get("got")):
		if id is String and not Achievements.find(id).is_empty():
			got[id] = true
	village.load_data(d.get("xt"))
	for k in ores:  # ore yang sudah dipegang langsung tercatat di index
		if ores[k] > 0:
			village.found[k] = true
	if d.get("potions") is Dictionary:
		for k in potions:
			potions[k] = _num(d.potions.get(k), 0, 0, Potions.MAX_OWN)
	if d.get("title") is String and got.has(d.title):
		title_id = d.title
	if d.get("ava") is Dictionary:
		for k in ava:
			ava[k] = _num(d.ava.get(k), ava[k], 0, Character.AVA[k].size() - 1)

func _say(text: String) -> void:
	toast.text = text
	toast_time = 3.0

func _dialog(text: String, who := "Master Brom") -> void:
	dialog_name.text = who
	dialog_text.text = text
	dialog.show()
	dialog_time = maxf(4.5, text.length() * 0.06)

# Kiri = stik jalan. Jari lain: geser = putar kamera, cubit = zoom. Aksi lewat tombol.
func _input(event: InputEvent) -> void:
	if cine.active or bag.visible or forge.visible or journal != null or gacha.visible:
		_release_stick()
		fingers.clear()
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if quest_panel.visible and quest_panel.get_global_rect().has_point(event.position):
				_release_stick()
				fingers.clear()
				open_journal()
				return
			if combat.touch(event.position):
				return
			if menu_button.get_global_rect().has_point(event.position):
				_release_stick()
				fingers.clear()
				open_menu()
				return
			if potion_button.get_global_rect().has_point(event.position):
				_release_stick()
				fingers.clear()
				open_potions()
				return
			if bag_button.get_global_rect().has_point(event.position):
				_release_stick()
				open_bag(bag_tab)
				return
			if action_button.visible and action_button.get_global_rect().has_point(event.position):
				act()
				return
			for i in slots.size():
				if slots[i].get_global_rect().has_point(event.position):
					select(TOOLS[i])
					return
			if stick_id == -1 and event.position.x < get_viewport().get_visible_rect().size.x / 2:
				stick_id = event.index
				stick_origin = event.position
				base.position = stick_origin - base.size / 2
				knob.position = stick_origin - knob.size / 2
				base.show()
				knob.show()
			else:
				fingers[event.index] = {"pos": event.position}
		elif event.index == stick_id:
			_release_stick()
		else:
			fingers.erase(event.index)
	elif event is InputEventScreenDrag:
		if event.index == stick_id:
			var d: Vector2 = (event.position - stick_origin).limit_length(STICK_RADIUS)
			stick = d / STICK_RADIUS
			knob.position = stick_origin + d - knob.size / 2
		elif fingers.has(event.index):
			_look(event.index, event.position)

func _release_stick() -> void:
	stick_id = -1
	stick = Vector2.ZERO
	base.hide()
	knob.hide()

func _look(id: int, pos: Vector2) -> void:
	var f: Dictionary = fingers[id]
	var d: Vector2 = pos - f.pos
	if fingers.size() == 1:
		yaw -= d.x * LOOK_SPEED
		pitch = clampf(pitch - d.y * LOOK_SPEED, -1.3, -0.08)
	else:
		for other in fingers:
			if other != id:
				var o: Vector2 = fingers[other].pos
				zoom = clampf(zoom * o.distance_to(f.pos) / maxf(o.distance_to(pos), 1.0), 4.0, 18.0)
				break
	f.pos = pos

func in_cave() -> bool:
	return player.position.x > World.CAVE_X

# jarak kamera yang bebas halangan ke arah back, maksimal zoom
func _clear(head: Vector3, back: Vector3) -> float:
	var d := 0.5
	while d <= zoom:
		var p := head + back * d
		if in_cave():
			if p.y > World.CEIL - 1.0:  # jangan menembus atap
				return d - 0.5
			# jarak 1.3 m dari dinding supaya bongkahan yang menjorok tidak menutupi layar
			if p.y < 9.0 and [Vector3(1.3, 0, 0), Vector3(-1.3, 0, 0), Vector3(0, 0, 1.3), Vector3(0, 0, -1.3)].any(func(o: Vector3) -> bool: return World.wall_at(p + o)):
				return d - 0.5
		elif p.y < 12.0 and not World.ISLE.has_point(Vector2(p.x, p.z)) and (p.x < World.LOBBY.position.x - 1.0 or absf(p.z) > World.LOBBY.end.y + 1.0):
			return d - 0.5
		elif world.buildings.any(func(b: AABB) -> bool: return b.has_point(p)):
			return d - 0.5
		d += 0.5
	return zoom

func _camera() -> void:
	var head := player.position + Vector3(0, 2, 0)
	var best_pitch := pitch
	var far := -1.0
	# kalau terhalang dekat, lihat lebih dari atas daripada menempel ke kepala
	for tilt in [pitch, pitch - 0.3, pitch - 0.6, -1.45]:
		var angle := maxf(tilt, -1.45)
		var room := _clear(head, Basis.from_euler(Vector3(angle, yaw, 0)) * Vector3(0, 0, 1))
		if room > far:
			far = room
			best_pitch = angle
		if room >= minf(zoom, 7.0):
			break
	var back := Basis.from_euler(Vector3(best_pitch, yaw, 0)) * Vector3(0, 0, 1)
	camera.position = head + back * maxf(far, 4.0)
	camera.rotation = Vector3(best_pitch, yaw, 0)

# selama menempa, kamera meluncur ke sudut yang diminta forge
func _cinematic(delta: float) -> void:
	# badan jangan menutupi landasan
	player.visible = false
	npc.visible = not forge.step in ["pecah", "tempa", "celup"]
	var k := 1.0 if forge._camera_jump else minf(delta * 4.0, 1.0)
	forge._camera_jump = false
	var want := Transform3D(Basis.IDENTITY, forge.cam_pos).looking_at(forge.cam_look)
	camera.transform = camera.transform.interpolate_with(want, k)

func _near(p: Vector3, r := REACH) -> bool:
	return player.position.distance_to(p) < r

func _nearest() -> Dictionary:
	var best := {}
	var best_d := INF
	for t in targets:
		# batu besar diukur dari permukaannya
		var d: float = player.position.distance_to(t.node.position) - (0.0 if t.enemy else t.radius - 0.8)
		if t.dead <= 0 and d < best_d and d < (3.6 if t.enemy and t.boss else REACH):
			best = t
			best_d = d
	return best

# Apa yang akan dilakukan tombol aksi sekarang.
func context() -> String:
	if _near_stall() >= 0:
		return "Toko"
	if _near_stand() != "":
		return "Beli"
	if _near_npc() != "":
		return "Bicara"
	# landasan dekat dengan Master Brom: yang lebih dekat yang menang
	if _near(npc.position) and player.position.distance_to(npc.position) <= player.position.distance_to(ANVIL):
		return "Bicara"
	if _near(shop.position):
		return "Toko"
	var t := _nearest()
	if not t.is_empty():
		return "Serang" if t.enemy else "Tambang"
	if _near(ANVIL):
		return "Tempa"
	return ""

func ore_total() -> int:
	var n := 0
	for k in ores:
		n += ores[k]
	return n

func act() -> void:
	var chaining: bool = combat.armed() and player.style >= 0 and player.swing >= player.swing_time * 0.7
	if cooldown > 0 or (player.swing >= 0 and not chaining):
		return
	cooldown = 0.15
	match context():
		"Beli":
			_buy_stand(_near_stand())
		"Bicara":
			var who := _near_npc()
			if who != "":
				_talk_npc(who)
			else:
				_talk()
		"Toko":
			_release_stick()
			fingers.clear()
			var i := _near_stall()
			open_bag(STALLS[i][2] if i >= 0 else "Toko")
		"Tempa":
			if ore_total() < 3:
				_say("Butuh minimal 3 ore.")
			else:
				_start_forge()
		"Serang", "Tambang":
			var best := _nearest()
			if not best.enemy and pick < best.biome:
				_say("Butuh %s. Beli di toko." % Items.pick_name(best.biome))
				return
			var to: Vector3 = best.node.position - player.position
			player.rotation.y = atan2(to.x, to.z)
			pending = best
			# alat yang cocok otomatis terpilih
			select("senjata" if best.enemy and equipped >= 0 else "pickaxe", false)
			if best.enemy and equipped >= 0:
				combat.swing()
			else:
				player.start_swing()
				sfx.play("swish", 0.7)

func _start_forge() -> void:
	if village.bag_full():
		_say("Tas penuh! Jual dulu atau beli slot di Desa & Koleksi.")
		return
	_release_stick()
	fingers.clear()
	dialog_time = 0.0
	player.position = ANVIL + Vector3(1.4, 0, 0)
	player.rotation.y = -PI / 2
	player.hold("palu")
	npc.position = ANVIL + Vector3(-1.9, 0, 0.2)
	npc.rotation.y = PI / 2
	npc.swing = -1.0
	forge.open(ores)

func _end_forge() -> void:
	player.visible = true
	npc.visible = true
	npc.position = BROM
	_hold_tool()
	yaw = 0.0

func b0_fire(p: Vector3) -> bool:
	return biomes.keys().any(func(b: int) -> bool: return p.distance_to(World.cell_center(b, World.zones[b][3])) < 4.5)

func _calm(t: Dictionary) -> void:
	t.node.scale = t.size
	if t.kind == "boss":
		t.speed = 2.0
	t.merge({"state": "", "clock": 0.0, "rest": 1.0, "alert": 0.0, "phase": 1, "line": 0}, true)
	if t.kind in ["mandor", "ronda"]:
		t.prop.show()

func _hurt_player(dmg: int) -> void:
	if combat.invuln > 0:
		return
	take_hit(dmg)
	sfx.play("hurt")
	shake = 0.3
	if hp <= 0:
		hp = hp_max()
		player.position = SPAWN
		player.swing = -1.0
		pending = {}
		yaw = 0.0
		_say("Kamu pingsan. Kembali ke lobby.")

func _shout(n: Node3D, text: String, color := Color(1.0, 0.85, 0.3)) -> void:
	Rock.float_text(self, n.position + Vector3(0, 3.4 * n.scale.y, 0), text, color, 64)

# lonceng: semua musuh di sekitar mengejar; di arena, pasukan yang tumbang bangkit
func _ring(t: Dictionary) -> void:
	_shout(t.node, "TENG!")
	for o in targets:
		if o.enemy and o != t and o.biome == t.biome and o.node.position.distance_to(t.node.position) < 24.0:
			o.alert = 7.0
			if t.kind == "mandor" and o.dead > 0:
				o.dead = 0.05

const LINES := [
	"Loncengku... pecah.",
	"Aku membunyikannya untuk membangunkan warga...",
	"...tapi yang bangun malah mayat.",
	"Lonceng itu bukan buatanku.",
	"Brom... dia yang menempanya.",
]

func _enemy_step(t: Dictionary, delta: float) -> void:
	var n: Node3D = t.node
	if bag.visible or forge.visible or journal != null:
		return
	var to: Vector3 = player.position - n.position
	t.alert = maxf(t.alert - delta, 0.0)
	t.rest = maxf(t.rest - delta, 0.0)
	var gap := 2.0 if t.boss else 1.2
	var near: bool = to.length() < gap + 0.3
	var walking := false
	var face := Vector3.INF
	if t.state == "":
		var goal: Vector3 = player.position if to.length() < (14.0 if t.boss else 7.0) or t.alert > 0 else t.home
		var step_to := n.position.move_toward(goal, t.speed * delta)
		walking = n.position.distance_to(goal) > gap and World.walkable(step_to)
		if walking:
			n.position = step_to
		if walking or near:
			face = player.position if near else goal
		match t.kind:
			"ronda":
				if to.length() < 7.0 and t.rest <= 0:
					_begin(t, "ring", 1.0)
			"batu":
				if near and t.rest <= 0:
					_begin(t, "slam", 0.8)
			"gerobak":
				if to.length() > 3.0 and to.length() < 11.0 and t.rest <= 0:
					_begin(t, "aim", 0.7)
					_shout(n, "!")
			"mob":
				if t.rest <= 0 and to.length() < {"fuse": 2.0, "rain": 10.0, "slam": 2.4, "sweep": 3.0, "charge": 10.0, "ring": 8.0}[t.move]:
					_attack(t, t.move)
			"boss":
				var moves: Array = Caves.DATA[t.biome].boss[4 if t.phase == 1 else 5]
				var move: String = moves[t.turn % moves.size()]
				if t.rest <= 0 and to.length() < {"rain": 18.0, "charge": 14.0, "ring": 16.0, "slam": 4.0, "sweep": 4.5}[move]:
					t.turn += 1
					_attack(t, move)
			"mandor":
				if t.rest <= 0 and to.length() < (16.0 if t.phase == 1 else 4.0):
					_begin(t, "ring" if t.phase == 1 else "sweep", 1.0)
		if t.kind != "batu" and t.move != "fuse":
			t.bite -= delta
			if not near:
				t.bite = maxf(t.bite, 0.35)  # sempat ancang-ancang sebelum gigitan pertama
			elif t.bite < 0.35 and t.state == "" and to.length() > gap:
				var lunge := n.position.move_toward(player.position, 2.0 * delta)
				if World.walkable(lunge):
					n.position = lunge
			if near and t.bite <= 0 and t.state == "":
				t.bite = 1.4
				_hurt_player(t.dmg)
	else:
		t.clock -= delta
		match t.state:
			"ring":
				if t.clock <= 0:
					_ring(t)
					_end(t, (3.0 if t.kind == "boss" else 9.0) if t.boss else 12.0)
			"slam":
				if t.clock <= 0:
					if to.length() < 2.6:
						_hurt_player(t.dmg * 3)
					shake = 0.3
					_begin(t, "stun", 2.0 if not t.boss else 1.4)
			"aim":
				face = player.position
				if t.clock <= 0:
					_begin(t, "charge", 1.2)
					t.aim = Vector3(to.x, 0, to.z).normalized()
					t.hit = false
			"charge":
				var next: Vector3 = n.position + t.aim * 10.0 * delta
				if not World.walkable(next + t.aim * 1.2):
					shake = 0.3
					_shout(n, "BRAK!")
					_begin(t, "stun", 2.5)
				else:
					n.position = next
					walking = true
					if not t.hit and player.position.distance_to(next + t.aim) < 1.6:
						t.hit = true
						_hurt_player(t.dmg * 2)
					if t.clock <= 0:
						_end(t, 3.0)
			"rain":
				face = player.position
				if t.clock <= 0:
					var hit := false
					for p: Vector3 in t.spots:
						combat.beam(p + Vector3(0, 10, 0), p, Color(1.0, 0.45, 0.2))
						hit = hit or Vector2(player.position.x - p.x, player.position.z - p.z).length() < 2.2
					if hit:
						_hurt_player(t.dmg * 2)
					shake = 0.25
					_end(t, 2.5 if t.boss else 4.0)
			"fuse":
				n.scale = t.size * (1.0 + (1.0 - t.clock) * 0.6)
				if t.clock <= 0:
					combat.ring(n.position, 3.5, Color(1.0, 0.35, 0.1))
					if to.length() < 3.5:
						_hurt_player(t.dmg * 3)
					shake = 0.35
					n.scale = t.size
					t.state = ""
					t.dead = 12.0  # meledak sendiri: tidak ada hadiah
					n.hide()
					return
			"sweep":
				if t.clock <= 0:
					_shout(n, "DUAR!")
					shake = 0.4
					if to.length() < (4.5 if t.boss else 3.0):
						_hurt_player(t.dmg * 2)
					_begin(t, "stun", 1.2)
			"talk":
				face = player.position
				if t.clock <= 0:
					if t.line < LINES.size():
						_say("Mandor Lonceng: " + LINES[t.line])
						t.line += 1
						t.clock = 2.6
					else:
						_defeat(t)
						return
			"stun":
				if t.clock <= 0:
					_end(t, 1.5 if t.kind == "batu" else 3.0)
	if face != Vector3.INF and Vector2(face.x - n.position.x, face.z - n.position.z).length() > 0.1:
		n.rotation.y = lerp_angle(n.rotation.y, atan2(face.x - n.position.x, face.z - n.position.z), minf(delta * 8.0, 1.0))
	if n.visible:
		_enemy_anim(t, delta, walking, near)
		_special_pose(t)

# mulai serangan khas, dengan ancang-ancang yang kelihatan
func _attack(t: Dictionary, move: String) -> void:
	_begin(t, "aim" if move == "charge" else move, {"charge": 0.7, "ring": 1.0, "slam": 0.8, "sweep": 1.0, "rain": 1.1, "fuse": 1.0}[move])
	match move:
		"charge", "fuse":
			_shout(t.node, "!")
		"rain":
			var count: int = 1 if not t.boss else (2 + t.phase)
			t.spots = [player.position]
			for k in count - 1:
				t.spots.append(player.position + Vector3(rng.randf_range(-5, 5), 0, rng.randf_range(-5, 5)))
			for p: Vector3 in t.spots:
				combat.ring(p, 2.2, Color(1.0, 0.2, 0.15), 1.1)
		"slam", "sweep":
			combat.ring(t.node.position, 2.6 if move == "slam" else (4.5 if t.boss else 3.0), Color(1.0, 0.25, 0.1), 0.8)

func _begin(t: Dictionary, state: String, time: float) -> void:
	t.state = state
	t.clock = time

func _end(t: Dictionary, rest: float) -> void:
	t.state = ""
	t.rest = rest

# pose ancang-ancang menimpa pose jalan
func _special_pose(t: Dictionary) -> void:
	var rig: Node3D = t.rig
	match t.state:
		"ring":
			t.arms[1][0].rotation = Vector3(-2.8, 0, -0.2 + sin(t.clock * 30.0) * 0.3)
		"slam":
			var k: float = 1.0 - t.clock / 0.8
			rig.rotation.x = -0.35 * k
			for a in t.arms:
				a[0].rotation.x = -2.8 * k
		"aim":
			rig.rotation.x = 0.35
		"rain":
			for a in t.arms:
				a[0].rotation.x = -2.9
		"charge":
			rig.rotation.x = 0.45
		"sweep":
			rig.rotation.y = -1.6 * (1.0 - t.clock)
			t.arms[1][0].rotation = Vector3(-1.6, 0, 1.0)
		"talk":
			rig.rotation.x = 0.35
			t.head.rotation = Vector3(0.45, 0, 0)
		"stun":
			if t.kind == "batu":
				rig.rotation.x = 1.25
			else:
				t.head.rotation.z = sin(t.clock * 8.0) * 0.3

# Kerusakan baru dihitung saat alat benar-benar menghantam.
func _blade_trail(delta: float) -> void:
	var cut: bool = player.swing >= 0 and player.style >= 0 and player.tool != null and player.tool.get_meta("kind") == "senjata" \
		and player.swing > player.swing_time * Character.TEMPO[player.weapon()][1] and player.swing < player.swing_time * 0.72
	sfx.trail(player.tool if cut else null, player.position, delta)

func _dust() -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * 0.28
	var back := player.position - player.basis.z * 0.45 + Vector3(randf_range(-0.25, 0.25), 0.15, 0)
	var m: MeshInstance3D = combat._fx(mesh, back, Color(0.75, 0.68, 0.55))
	var t := create_tween().set_parallel()
	t.tween_property(m, "scale", Vector3.ONE * 0.15, 0.45)
	t.tween_property(m, "position:y", 0.7, 0.45)
	t.chain().tween_callback(m.queue_free)

# motion warping: selama ancang-ancang serangan, melangkah mendekati musuh yang agak jauh
func _warp(delta: float) -> void:
	if player.style < 0 or player.swing < 0 or player.swing >= player.hit_at or pending.is_empty() or not pending.enemy or pending.dead > 0:
		return
	var to: Vector3 = pending.node.position - player.position
	to.y = 0
	var gap := to.length() - (2.6 if pending.boss else 1.7)
	if gap <= 0 or gap > 1.5:
		return
	var next := player.position + to.normalized() * minf(gap, 7.0 * delta)
	if World.walkable(next) and not _blocked(next):
		player.position = next
		player.rotation.y = lerp_angle(player.rotation.y, atan2(to.x, to.z), minf(delta * 14.0, 1.0))

func _impact() -> void:
	var best := pending
	pending = {}
	if best.is_empty() or best.dead > 0 or player.position.distance_to(best.node.position) > 4.0 + best.get("radius", 0.0):
		return
	var armed: bool = best.enemy and combat.armed()
	var power := _power(armed, best.enemy)
	if not best.enemy:
		sfx.play("clink")
		_hit(best, power)
		return
	if armed:
		power *= combat.hit_mult()
	if armed:
		var color := Color(1.0, 0.9, 0.55)
		sfx.spark(best.node.position + Vector3(0, 1.2, 0), color, combat.finisher)
		sfx.play("slam" if combat.finisher else "hit")
		combat.freeze = 0.045  # jeda sekejap: tebasan terasa berbobot
		shake = maxf(shake, 0.3 if combat.finisher else 0.12)
		_shout(best.node, str(roundi(power)), Color(1.0, 0.85, 0.2))
	else:
		sfx.play("hit", 1.3)
	_hit(best, power)
	if armed and best.dead <= 0:
		var shove := (0.4 if best.boss else 1.6) if combat.finisher else (0.0 if best.boss else 0.35)
		var push: Vector3 = best.node.position + (best.node.position - player.position).normalized() * shove
		if World.walkable(push):
			best.node.position = push
		shake = 0.45
		combat.freeze = 0.09
		combat.ring(best.node.position, 1.8, Color(1.0, 0.9, 0.5))

func _power(armed: bool, on_enemy := armed) -> float:
	var power: float = Items.weapon_damage(weapons[equipped]) if armed else Items.pick_power(pick)
	if buffs.has("kuat"):
		power *= 1.3
	if on_enemy:
		power = (power + int(stats.str)) * (1.0 + bonus("dmg") / 100.0)
		if rng.randf() * 100.0 < bonus("crit"):
			power *= 2.0
		if rng.randf() * 100.0 < bonus("leech"):
			hp = mini(hp + 1, hp_max())
	else:
		power *= 1.0 + bonus("mine") / 100.0
	return power

func _hit(best: Dictionary, power: float) -> void:
	if best.enemy:
		if best.state == "talk":
			return
		if best.state == "stun":
			power *= 2.0
		elif best.state == "ring" and not best.boss:
			_end(best, 6.0)  # dipukul saat mengangkat lonceng: batal
	best.hp -= power
	if best.enemy and best.kind == "mandor":
		if best.phase == 1 and best.hp <= best.max * 0.66:
			best.phase = 2
			best.hp = maxf(best.hp, best.max * 0.5)
			_end(best, 1.0)
			_say("Loncengnya retak! Mandor mengayunnya seperti gada.")
		if best.hp <= best.max * 0.33:
			best.hp = maxf(roundf(best.max * 0.33), 1.0)
			best.phase = 3
			best.prop.hide()
			_begin(best, "talk", 0.3)
			_enemy_tag(best)
			return
	if best.enemy and best.kind == "boss":
		var next := 3 if best.hp <= best.max * 0.33 else (2 if best.hp <= best.max * 0.66 else 1)
		if next > best.phase and best.hp > 0:
			best.phase = next
			best.turn = 0
			_shout(best.node, "MURKA!", Color(1.0, 0.3, 0.2))
			combat.ring(best.node.position, 5.0, Color(1.0, 0.3, 0.2))
			if next == 3:
				best.speed *= 1.35
	shake = 0.25
	Rock.float_text(self, best.node.position.lerp(player.position, 0.5) + Vector3(randf_range(-0.5, 0.5), 2.2, 0), "-%d" % maxi(roundi(power), 1), Color(1.0, 0.95, 0.6))
	var n: Node3D = best.node
	var color: Color = Color(1.0, 0.8, 0.4) if best.enemy else best.mesh[0]
	_debris(n.position.lerp(player.position, 0.35) + Vector3(0, 0.8, 0), color)
	n.scale = best.size * Vector3(1.15, 0.8, 1.15)
	create_tween().tween_property(n, "scale", best.size, 0.25).set_trans(Tween.TRANS_BACK)
	if best.enemy:
		best.flinch = 1.0
		best.side = clampf(n.to_local(player.position).x, -1.0, 1.0)  # oleng menjauhi arah pukulan
		_enemy_tag(best)
	else:
		best.idle = 0.0
		_erode(best)
	if best.hp > 0:
		if best.enemy:
			last_enemy = best
			enemy_time = 4.0
		return
	_defeat(best)

func _defeat(best: Dictionary) -> void:
	enemy_time = 0.0
	best.dead = (60.0 if best.boss else 12.0) if best.enemy else (Village.ISLE_RESPAWN if best.get("isle", false) else 8.0)
	if best.enemy:
		_ragdoll_start(best)
		if best.boss:
			best.fall = 2.2
			cine.play(best, Caves.DATA[best.biome].boss[6] if best.kind == "boss" else "Lonceng itu... bukan punyaku.", true)
	else:
		best.node.hide()
	if best.enemy:
		sfx.play("kill", 0.7 if best.boss else 1.0)
		combat.gain(best.boss)
		feats.kill += 1
		if best.kind == "boss":
			feats.boss += 1
		village.essence += 10 if best.boss else 1
		var coins := int(best.money * (1.0 + bonus("luck") / 100.0))
		money += coins
		_count("kill", -1, best.biome)
		if best.kind == "boss":
			_count("boss", -1, best.biome)
		var note := "%s kalah  +%d koin" % [best.name, coins]
		var found: bool = runes.size() < 60 and (best.boss or rng.randf() < 0.12 * (1.0 + bonus("luck") / 100.0))
		if found:
			runes.append(Items.roll_rune(best.biome, rng))
			note += "  +%s!" % Items.RUNES[runes.back().id][0]
		if not _gain_xp(100 if best.boss else 10 * (best.biome + 1)) or found:
			_say(note)
		if best.kind == "boss":
			_dialog(Caves.DATA[best.biome].boss[6], best.name)  # ucapan boss menimpa dialog jurnal
	else:
		var drop: Array = best.drop if not best.drop.is_empty() else Items.roll_drop(best.biome, best.rock, bonus("luck") + (Village.ISLE_LUCK if best.get("isle", false) else 0.0), rng)
		sfx.play("crumble")
		sfx.play("pickup")
		ores[drop[0]] += drop[1]
		village.found[drop[0]] = true
		feats.rock += 1
		if Items.ore_rarity(drop[0]) >= 6:
			feats.rare += 1
		_count("break", best.rock, best.biome)
		var at: Vector3 = best.node.position
		Rock.pop(self, at, drop[0], drop[1], player, _bag_pulse)
		Rock.float_text(self, at + Vector3(0, 3.0, 0), "+%d %s" % [drop[1], Items.ore_name(drop[0])], Items.ore_color(drop[0]), 64)
		var tier := Items.ore_rarity(drop[0])
		var rare: bool = Items.ore_tier(drop[0]) > best.biome or tier >= 6
		if not _gain_xp(8 + best.biome * 4) or rare:
			_say("%s+%d %s (%s)" % ["ORE LANGKA! " if rare else "", drop[1], Items.ore_name(drop[0]), Items.RARITY[tier]])
	_save()

# ---------- quest ----------

func current_quest() -> Dictionary:
	var list := Items.quests()
	return list[quest] if quest < list.size() else {}

# kill dan forge hanya dihitung selama quest-nya aktif
# caves: asal ore yang dipakai, untuk misi tempa per bab
func _count(type: String, rock := -1, biome := -1, caves: Array = []) -> void:
	if accepted and current_quest().get("type", "") == type:
		progress += 1
	for id in side:
		var q := _side_quest(id)
		var here: bool = not q.has("at") or q.at == biome or q.at in caves
		if side[id].on and q.get("type", "") == type and here and (type != "break" or (q.rock == rock and q.biome == biome)):
			side[id].n += 1
	_story_tick()

# langkah bab yang "auto" langsung dibayar dan lanjut, tidak perlu bolak-balik ke desa
func _story_tick() -> void:
	if not side.has("tetua"):
		return
	var s: Dictionary = side.tetua
	var q := _side_quest("tetua")
	while s.on and q.get("auto", false) and _side_have("tetua") >= q.n:
		if q.type == "mine":
			ores[q.ore] -= q.n
		money += q.reward
		s.i += 1
		s.n = 0
		_gain_xp(20 + q.n * 2)
		var next := _side_quest("tetua")
		_dialog("%s +%d koin\nLanjut: %s" % [q.answer, q.reward, next.text], "Jurnal")
		q = next

# ---------- misi NPC lain ----------

func _bag_pulse() -> void:
	bag_button.pivot_offset = bag_button.size / 2
	var tw := bag_button.create_tween()
	tw.tween_property(bag_button, "scale", Vector2(1.25, 1.25), 0.08)
	tw.tween_property(bag_button, "scale", Vector2.ONE, 0.12)

# tiga isi paling langka dari batu terdekat; false kalau tidak ada batu di jangkauan
func _update_odds() -> bool:
	var t := _nearest()
	if t.is_empty() or t.enemy or _near_stand() != "":
		return false
	var luck := bonus("luck")
	var key := "%d %d %.1f" % [t.biome, t.rock, luck]
	if key == odds_shown:
		return true
	odds_shown = key
	for c in odds_box.get_children():
		c.queue_free()
	var odds := Items.rock_odds(t.biome, t.rock, luck)
	var keys := odds.keys()
	keys.sort_custom(func(a: int, b: int) -> bool: return odds[a] < odds[b])
	for k in keys.slice(0, 3):
		var color: Color = Items.COLOR[Items.ore_rarity(k)]
		var card := PanelContainer.new()
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.custom_minimum_size = Vector2(150, 104)
		card.add_theme_stylebox_override("panel", _style(Color(0.08, 0.06, 0.07, 0.85), 10, color, 4))
		odds_box.add_child(card)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		card.add_child(col)
		var title := _text(col, 17, color)
		title.text = Items.ore_name(k)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.clip_text = true
		var art := TextureRect.new()
		art.texture = _ore_icon(k)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.custom_minimum_size = Vector2(0, 50)
		col.add_child(art)
		var pct := _text(col, 21)
		var v: float = odds[k] * 100.0
		pct.text = ("%.2f%%" if v < 1.0 else "%.1f%%") % v
		pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return true

# gambar kecil model ore, dirender sekali lalu dipakai ulang
func _ore_icon(k: int) -> Texture2D:
	if icons.has(k):
		return icons[k]
	var view := SubViewport.new()
	view.size = Vector2i(160, 120)
	view.own_world_3d = true
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.75, 0.78, 0.88)
	view.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -40, 0)
	view.add_child(sun)
	view.add_child(load("res://ores.gd").node(k))
	var cam := Camera3D.new()
	cam.fov = 40.0
	view.add_child(cam)
	add_child(view)
	cam.position = Vector3(0.9, 0.8, 1.6)
	cam.look_at(Vector3.ZERO)
	icons[k] = view.get_texture()
	return icons[k]

# ---------- jalan pertokoan ----------

func _spawn_keepers() -> void:
	var colors := [Color(0.6, 0.3, 0.2), Color(0.3, 0.3, 0.35), Color(0.25, 0.35, 0.55), Color(0.4, 0.2, 0.5), Color(0.8, 0.4, 0.55), Color(0.15, 0.4, 0.35)]
	for i in STALLS.size():
		var x: float = World.STALLS[i][0]
		var z: float = World.STALLS[i][1]
		var f := 1.0 if z < 0 else -1.0
		var who := Character.new()
		add_child(who)
		who.dress({"shirt": colors[i], "pants": colors[i].darkened(0.5), "trim": colors[i].lightened(0.4), "hat": "", "cape": false, "aura": 0}, Color(0.85, 0.65, 0.48))
		who.position = Vector3(x, 0, z + f * 3.3)
		who.rotation.y = 0.0 if f > 0 else PI
		_tag(who, "%s\n%s" % [STALLS[i][0], STALLS[i][1]], 4.6, Color(1.0, 0.85, 0.45), 80)
		keepers.append(who)

# toko yang mejanya ada di depan pemain; -1 kalau tidak ada
func _near_stall() -> int:
	for i in keepers.size():
		if _near(keepers[i].position, 2.8):
			return i
	return -1

func _side_quest(id: String) -> Dictionary:
	if id == "papan":
		var today := Time.get_date_string_from_system()
		if _side(id).day != today:
			side[id] = {"i": 0, "n": 0, "on": false, "day": today}
	return Quests.get_quest(id, _side(id))

func _side(id: String) -> Dictionary:
	if not side.has(id):
		side[id] = {"i": 0, "n": 0, "on": false, "day": ""}
	return side[id]

func _side_have(id: String) -> int:
	var q := _side_quest(id)
	if q.is_empty():
		return 0
	return ores[q.ore] if q.type == "mine" else _side(id).n

func _near_npc() -> String:
	for id in people:
		if _near(people[id].position):
			return id
	return ""

func _talk_npc(id: String) -> void:
	var title: String = Quests.NPCS[id][0]
	# misi "temui orang ini" selesai dulu
	for other in side:
		var want := _side_quest(other)
		if side[other].on and want.get("type", "") == "talk" and want.target == id and side[other].n < 1:
			side[other].n = 1
			_story_tick()
			_dialog("Jadi kau yang dikirim %s... Lihat kakiku. Sudah mulai keras. Sampaikan padanya." % Quests.NPCS[other][0], title)
			_save()
			return
	var q := _side_quest(id)
	if q.is_empty():
		_dialog("Besok ada misi baru." if id == "papan" else "Belum ada lagi untukmu. Kembali nanti.", title)
		return
	var s := _side(id)
	if not s.on:
		s.on = true
		s.n = 0
		track = id
		_dialog(q.talk, title)
		_story_tick()
	elif _side_have(id) >= q.n:
		if q.type == "mine":
			ores[q.ore] -= q.n
		money += q.reward
		s.i += 1
		s.on = false
		_gain_xp(20 + q.n * 2)
		if track == id:
			track = "brom"
		var prize := _chapter_prize(q) if id == "tetua" and q.has("auto") else ""
		_dialog(prize + ("%s\n" % q.answer if q.has("answer") else "Selesai. ") + "+%d koin" % q.reward, title)
	else:
		track = id
		_dialog("Belum beres: %s (%d/%d)" % [q.text, _side_have(id), q.n], title)
	_save()

# hadiah tamat bab: 3 ore langka gua itu; tamat cerita: pedang Genesis
func _chapter_prize(q: Dictionary) -> String:
	var rare := Items.ore_key(q.biome, 6)
	ores[rare] += 3
	if q.biome < Quests.CHAPTERS.size():
		return "Hadiah bab: 3 %s. " % Items.ore_name(rare)
	var genesis := Items.ORE_COUNT - 1
	weapons.append({"model": 3, "variant": 15, "quality": 2, "ores": [genesis, genesis, genesis], "f": 2})
	return "CERITA TAMAT. Hadiah: %s Genesis! " % Items.MODELS[3]

func _spawn_npcs() -> void:
	for id in Quests.NPCS:
		var info: Array = Quests.NPCS[id]
		var n: Node3D
		if id == "papan":
			n = Node3D.new()
			add_child(n)
			for x in [-0.9, 0.9]:
				_box(n, Vector3(0.18, 2.2, 0.18), Vector3(x, 1.1, 0), info[3])
			_box(n, Vector3(2.2, 1.3, 0.14), Vector3(0, 1.6, 0), info[3].lightened(0.2))
			for k in 3:
				_box(n, Vector3(0.45, 0.6, 0.05), Vector3(-0.65 + k * 0.65, 1.6, 0.1), Color(0.95, 0.9, 0.75))
		else:
			var who := Character.new()
			add_child(who)
			who.dress({"shirt": info[3], "pants": info[3].darkened(0.5), "trim": info[4], "hat": "", "cape": id == "tetua", "aura": 0}, Color(0.85, 0.65, 0.48))
			n = who
		n.position = info[2]
		_tag(n, "%s\n%s" % [info[0], info[1]], 2.9, info[4], 40)
		var mark := _tag(n, "!", 4.0, Color(1.0, 0.85, 0.2), 130)
		mark.name = "tanda"
		people[id] = n

# "!" ada misi, "?" siap disetor
func _npc_marks() -> void:
	for id in people:
		var n: Node3D = people[id]
		n.visible = player.position.distance_to(n.position) < 60.0
		if not n.visible:
			continue
		var q := _side_quest(id)
		var mark: Label3D = n.get_node("tanda")
		var on: bool = _side(id).on
		mark.visible = not q.is_empty() and (not on or _side_have(id) >= q.n)
		mark.text = "?" if on else "!"

# ---------- menu ----------

# memakai `journal` sebagai lapisan terbuka, jadi input dan HUD otomatis terkunci
func open_menu() -> void:
	close_journal()
	journal = PanelContainer.new()
	journal.add_theme_stylebox_override("panel", _style(Color(0.09, 0.07, 0.09, 0.97), 18, Color(0.9, 0.62, 0.2), 18))
	hud.add_child(journal)
	_place(journal, Vector2(0.5, 0.5), Vector2(-260, -330), Vector2(520, 660))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	journal.add_child(col)
	var title := _text(col, 34, Color(1.0, 0.75, 0.3))
	title.text = "MENU"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var bag_tab_of := func(tab: String) -> Callable:
		return func() -> void:
			close_journal()
			open_bag(tab)
	for entry in [["Lanjut Main", close_journal], ["Tas & Senjata", bag_tab_of.call("Senjata")], ["Status & Ras", bag_tab_of.call("Status")], ["Karakter", bag_tab_of.call("Ava")], ["Jurnal Misi", open_journal], ["Achievement", open_achievements], ["Desa & Koleksi", village.open], ["Pulang ke Desa", go_home], ["Menu Utama", func() -> void:
		_save()
		open_title()]]:
		_journal_button(col, entry[0], entry[1])

# layar judul: menutupi layar, desa kelihatan samar di belakang
func open_title() -> void:
	close_journal()
	journal = Title.new(self, FileAccess.file_exists(save_path) or FileAccess.file_exists(save_path + ".bak"))
	hud.add_child(journal)

func go_home() -> void:
	close_journal()
	player.position = SPAWN
	for t in targets:
		if t.enemy and t.dead <= 0:
			t.node.position = t.home
			_calm(t)
	_say("Kembali ke desa")

# ---------- achievement ----------

func feat_value(stat: String) -> int:
	match stat:
		"level":
			return player_level
		"money":
			return money
		"story":
			return _side("tetua").i
		"mastery":
			var best := 0
			for k in Items.MODELS.size():
				best = maxi(best, combat.level(k))
			return best
	return feats[stat]

func _check_feats() -> void:
	var news: Array[String] = []
	for a: Array in Achievements.LIST:
		if not got.has(a[0]) and feat_value(a[3]) >= a[4]:
			got[a[0]] = true
			news.append(a[5])
			if title_id == "":
				title_id = a[0]
	if not news.is_empty():
		sfx.play("pickup", 0.8)
		_say("ACHIEVEMENT! Title baru: %s" % ", ".join(news))
		_show_title()
		_save()

# title melayang di atas kepala pemain
func _show_title() -> void:
	var a := Achievements.find(title_id)
	if title_tag == null:
		if a.is_empty():
			return
		title_tag = _tag(player, "", 3.3, Color.WHITE, 68)
	title_tag.visible = not a.is_empty()
	if not a.is_empty():
		title_tag.text = "« %s »" % a[5]
		title_tag.modulate = a[6]

func open_achievements() -> void:
	close_journal()
	journal = PanelContainer.new()
	journal.add_theme_stylebox_override("panel", _style(Color(0.09, 0.07, 0.09, 0.97), 18, Color(0.9, 0.62, 0.2), 18))
	hud.add_child(journal)
	_place(journal, Vector2(0.5, 0.5), Vector2(-430, -320), Vector2(860, 640))
	var col := VBoxContainer.new()
	journal.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var heading := _text(head, 34, Color(1.0, 0.75, 0.3))
	heading.text = "ACHIEVEMENT  %d/%d" % [got.size(), Achievements.LIST.size()]
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_journal_button(head, "Tutup", close_journal)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 14)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	for a: Array in Achievements.LIST:
		var open: bool = got.has(a[0])
		var row := HBoxContainer.new()
		rows.add_child(row)
		var text := _text(row, 23, a[6] if open else Color(0.55, 0.55, 0.6))
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.text = "%s  (%d/%d)\n%s  ·  title: %s" % [a[1], a[4] if open else mini(feat_value(a[3]), a[4]), a[4], a[2], a[5]]
		if open:
			_journal_button(row, "Lepas" if title_id == a[0] else "Pakai", func() -> void:
				title_id = "" if title_id == a[0] else a[0]
				_show_title()
				_save()
				open_achievements())
	_ruled(rows)

# ---------- pulau langit ----------

func _build_isle() -> void:
	isle = Node3D.new()
	add_child(isle)
	var mid := Vector3(World.ISLE.get_center().x, 0, World.ISLE.get_center().y)
	var disc := func(radius: float, bottom: float, height: float, y: float, color: Color) -> void:
		var mesh := CylinderMesh.new()
		mesh.top_radius = radius
		mesh.bottom_radius = bottom
		mesh.height = height
		mesh.radial_segments = 16
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		if height < 1.0:
			mat = Tex.material("grass", color)
		var n := MeshInstance3D.new()
		n.mesh = mesh
		n.material_override = mat
		n.position = mid + Vector3(0, y, 0)
		isle.add_child(n)
	disc.call(42.0, 42.0, 0.6, -0.3, Color(0.32, 0.55, 0.34))
	disc.call(41.0, 25.0, 7.0, -4.1, Color(0.3, 0.27, 0.36))
	disc.call(25.0, 2.0, 14.0, -14.6, Color(0.22, 0.2, 0.3))
	for i in 12:  # kristal di pinggir dan pulau kecil di kejauhan
		var d := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 12)
		_box(isle, Vector3(0.7, 3.2, 0.7), mid + d * 36.0 + Vector3(0, 1.4, 0), Color(0.45, 0.75, 1.0)).rotation = Vector3(0.2, i, 0.2)
		if i % 3 == 0:
			_box(isle, Vector3(7, 2, 7), mid + d * 68.0 + Vector3(0, -3 + i, 0), Color(0.3, 0.27, 0.36))
			_box(isle, Vector3(7.4, 0.6, 7.4), mid + d * 68.0 + Vector3(0, -1.7 + i, 0), Color(0.32, 0.55, 0.34))
	var r := RandomNumberGenerator.new()
	r.seed = 99
	var keep: Node3D = world.root
	world.root = isle
	world._flush(func() -> void:
		for i in 260:
			var at := mid + Vector3.RIGHT.rotated(Vector3.UP, r.randf() * TAU) * sqrt(r.randf()) * 39.0
			if i % 5 == 0:
				world.flower(at, [Color(1.0, 0.45, 0.6), Color(1.0, 0.85, 0.3), Color(0.55, 0.7, 1.0)][i % 3], r)
			elif i % 5 == 1:
				world.pebble(at, Color(0.55, 0.53, 0.62), r)
			else:
				world.tuft(at, Color(0.34, 0.62, 0.3), r))
	world.root = keep
	for i in 24:  # dua cincin, tengahnya lapang untuk pemain datang
		var ring := 14.0 if i < 10 else 25.0
		var at := mid + Vector3.RIGHT.rotated(Vector3.UP, (i * TAU / 10.0) if i < 10 else (i - 10) * TAU / 14.0) * ring
		_spawn_ore(isle, 3, 0 if i % 3 else (2 if i % 12 == 0 else 1), at)
		targets.back()["isle"] = true
	isle.visible = false

func go_isle() -> void:
	close_journal()
	var tier: int = clampi(pick, 0, Items.BIOMES.size() - 1)
	for t in targets:
		if t.get("isle", false):
			t.biome = tier
			t.max = roundf((3.0 + 2.0 * tier) * Items.ROCKS[t.rock][3])
			if t.dead <= 0:
				_restore(t)
	player.position = Vector3(World.ISLE.get_center().x, 0, World.ISLE.get_center().y)
	_say("Pulau Langit")

func set_thrifty(on: bool) -> void:
	thrifty = on
	get_tree().call_group("deco", "set_visible", not on)
	if env:
		env.glow_enabled = not on
	get_viewport().scaling_3d_scale = 0.65 if on else 0.9

# ---------- ramuan ----------

func in_village() -> bool:
	return player.position.x > -120.0 and player.position.x < 90.0

func buy_potion(id: String, price: int) -> void:
	if not in_village() or money < price or potions[id] >= Potions.MAX_OWN:
		return
	money -= price
	potions[id] += 1
	sfx.play("pickup")
	_save()

func drink(id: String) -> bool:
	if potions[id] <= 0 or buffs.has(id) or (id == "sehat" and hp >= hp_max()):
		return false
	potions[id] -= 1
	for p: Array in Potions.LIST:
		if p[0] == id and p[4] > 0:
			buffs[id] = float(p[4])
	if id == "sehat":
		hp = mini(hp + ceili(hp_max() * 0.5), hp_max())
	sfx.play("pickup", 1.4)
	_save()
	return true

func _tick_buffs(delta: float) -> void:
	for id in buffs.keys():
		buffs[id] -= delta
		if buffs[id] <= 0:
			buffs.erase(id)
	if buffs.has("tenaga"):
		combat.stamina = combat.STAMINA_MAX
		combat.tired = false
	var left := 0.0
	for id in buffs:
		left = maxf(left, buffs[id])
	potion_button.text = "RAMUAN\n%ds" % ceili(left) if left > 0 else "RAMUAN"

func open_potions() -> void:
	close_journal()
	journal = PanelContainer.new()
	journal.add_theme_stylebox_override("panel", _style(Color(0.09, 0.07, 0.09, 0.97), 18, Color(0.9, 0.62, 0.2), 18))
	hud.add_child(journal)
	_place(journal, Vector2(0.5, 0.5), Vector2(-430, -300), Vector2(860, 600))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	journal.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var heading := _text(head, 34, Color(1.0, 0.75, 0.3))
	heading.text = "RAMUAN   %d koin" % money
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_journal_button(head, "Tutup", close_journal)
	for p: Array in Potions.LIST:
		col.add_child(HSeparator.new())
		var id: String = p[0]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		col.add_child(row)
		var text := _text(row, 23, p[5])
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.text = "%s  x%d\n%s%s" % [p[1], potions[id], p[2], " (%d detik)" % p[4] if p[4] > 0 else ""]
		_journal_button(row, "Aktif" if buffs.has(id) else "Minum", func() -> void:
			if drink(id):
				close_journal())
		if in_village():
			_journal_button(row, "Beli %d" % p[3], func() -> void:
				buy_potion(id, p[3])
				open_potions())
	if not in_village():
		_text(col, 20, Color(0.65, 0.65, 0.7)).text = "Beli ramuan cuma bisa di desa."

# ---------- enchant ----------

func enchant(armor: bool, i: int, boost := false) -> void:
	var list: Array = armors if armor else weapons
	if i < 0 or i >= list.size():
		return
	var it: Dictionary = list[i]
	var plus: int = it.get("plus", 0)
	if plus >= Items.ENCHANT_CHANCE.size() or money < Items.enchant_price(plus):
		return
	if boost and village.essence < Village.ESSENCE_COST:
		return
	money -= Items.enchant_price(plus)
	var chance: int = Items.ENCHANT_CHANCE[plus]
	if boost:
		village.essence -= Village.ESSENCE_COST
		chance += Village.ESSENCE_BOOST
	var won: bool = rng.randf() * 100.0 < chance
	if won:
		it["plus"] = plus + 1
		sfx.play("hit", 1.3)
		sfx.play("pickup")
	else:
		sfx.play("clink", 0.6)
	_save()
	enchant_msg = "BERHASIL!" if won else "GAGAL. Barang tetap utuh."
	open_bag("Armor" if armor else "Senjata")

# ---------- jurnal ----------

func open_journal() -> void:
	close_journal()
	journal = PanelContainer.new()
	journal.add_theme_stylebox_override("panel", _style(Color(0.09, 0.07, 0.09, 0.97), 18, Color(0.9, 0.62, 0.2), 18))
	hud.add_child(journal)
	_place(journal, Vector2(0.5, 0.5), Vector2(-430, -320), Vector2(860, 640))
	var col := VBoxContainer.new()
	journal.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var title := _text(head, 34, Color(1.0, 0.75, 0.3))
	title.text = "JURNAL"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_journal_button(head, "Tutup", close_journal)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	for id in ["brom"] + Quests.NPCS.keys():
		var q: Dictionary = current_quest() if id == "brom" else _side_quest(id)
		var on: bool = accepted if id == "brom" else _side(id).on
		if q.is_empty():
			continue
		var row := HBoxContainer.new()
		rows.add_child(row)
		var text := _text(row, 24, Color.WHITE if on else Color(0.6, 0.6, 0.65))
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var who: String = "Master Brom" if id == "brom" else Quests.NPCS[id][0]
		var got: int = have(q) if id == "brom" else _side_have(id)
		text.text = "%s: %s  %d/%d" % [who, q.text, mini(got, q.n), q.n] if on else "%s: ada misi, temui dia" % who
		if on:
			_journal_button(row, "Dilacak" if track == id else "Lacak", func() -> void:
				track = id
				_save()
				open_journal())
	_text(rows, 30, Color(0.8, 0.65, 1.0)).text = "\nWABAH BATU"
	for k in Quests.QUESTIONS.size():
		var line := _text(rows, 24)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.text = "%s?  %s" % [Quests.QUESTIONS[k], Quests.STORY[k].answer if _side("tetua").i > k else "???"]
	var done: int = _side("tetua").i
	for c in Quests.CHAPTERS.size():
		var start: int = Quests.STORY.size() + c * 6
		if done < start:
			break
		_text(rows, 28, Color(0.8, 0.65, 1.0)).text = "\nBab %d: %s" % [c + 2, Quests.CHAPTERS[c][0]]
		for k in 6:
			var line := _text(rows, 24)
			line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			line.text = "%s?  %s" % [Quests.QUESTIONS[k], Quests.CHAPTERS[c][1][k][4] if done > start + k else "???"]
	_ruled(rows)

func _journal_button(parent: Node, text: String, call: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(150, 56)
	b.add_theme_font_size_override("font_size", 24)
	b.pressed.connect(func() -> void: sfx.play("click"))
	b.pressed.connect(call, CONNECT_DEFERRED)
	parent.add_child(b)

func close_journal() -> void:
	if journal:
		journal.queue_free()
		journal = null

func have(q: Dictionary) -> int:
	match q.type:
		"mine":
			return ores[q.ore]
		"buy":
			return 1 if pick >= q.pick else 0
	return progress

func _debris(pos: Vector3, color: Color) -> void:
	for i in 8:
		var bit := _box(self, Vector3.ONE * randf_range(0.1, 0.22), pos, color)
		var fly := pos + Vector3(randf_range(-1.2, 1.2), randf_range(-0.6, 1.0), randf_range(-1.2, 1.2))
		var tw := bit.create_tween()
		tw.tween_property(bit, "position", fly, 0.3).set_ease(Tween.EASE_OUT)
		tw.tween_property(bit, "scale", Vector3.ZERO, 0.2)
		tw.tween_callback(bit.queue_free)

func _talk() -> void:
	var q := current_quest()
	if q.is_empty():
		_dialog("Kau sudah jadi pandai besi sejati, Nak.")
		return
	if not accepted:
		accepted = true
		progress = 0
		_dialog(q.talk)
	elif have(q) >= q.n:
		if q.type == "mine":
			ores[q.ore] -= q.n
		money += q.reward
		quest += 1
		accepted = false
		_gain_xp(30 + quest * 20)
		hp = hp_max()
		_dialog("Hmph, lumayan juga. Ini upahmu: %d koin." % q.reward)
	else:
		_dialog("Apa ini? Belum cukup!")
	_save()

func _blocked(pos: Vector3) -> bool:
	if pos.distance_to(npc.position) < 0.9:
		return true
	for n in people.values():
		if pos.distance_to(n.position) < 0.9:
			return true
	for n in stands.values():
		if pos.distance_to(n.position) < 0.9:
			return true
	for c in solids:
		if pos.distance_to(c[0]) < c[1]:
			return true
	for t in targets:
		if t.dead <= 0 and not t.enemy and pos.distance_to(t.node.position) < t.radius:
			return true
	return false

func _process(delta: float) -> void:
	if cine.active:  # adegan boss: permainan berhenti
		return
	if journal != null:  # menu/jurnal terbuka: permainan berhenti
		_update_hud(delta)
		return
	cooldown -= delta
	var dir := Vector3(stick.x, 0, stick.y).rotated(Vector3.UP, yaw)
	combat.update(delta)
	_tick_buffs(delta)
	if combat.freeze > 0:
		combat.freeze -= delta
		return
	# nambang berhenti di tempat; combo masih bisa maju pelan
	var pace := 1.0 if player.swing < 0 else (0.0 if player.style < 0 else 0.3)
	var running: bool = combat.sprint(dir.length() > 0.1 and pace > 0, delta)
	var move := dir * _move_speed() * (1.6 if running else 1.0) * pace * delta
	# per sumbu supaya bisa meluncur di samping rintangan
	var from := player.position
	for step in [Vector3(move.x, 0, 0), Vector3(0, 0, move.z)]:
		var next: Vector3 = player.position + step
		if World.walkable(next) and (not _blocked(next) or _blocked(player.position)):
			player.position = next
	var moving: bool = move.length() > 0.01
	player.stride = clampf(from.distance_to(player.position) / move.length(), 0.0, 1.0) if moving else 1.0
	var turn := angle_difference(player.rotation.y, atan2(dir.x, dir.z)) if moving else 0.0
	player.lean = lerpf(player.lean, clampf(-turn * 0.3, -0.2, 0.2), minf(delta * 8.0, 1.0))
	if moving:
		player.rotation.y = lerp_angle(player.rotation.y, atan2(dir.x, dir.z), minf(delta * 14.0, 1.0))
	player.running = running and moving
	if player.animate(delta * (1.35 if running and moving else 1.0), moving):
		_impact()
	_warp(delta)
	dust_clock -= delta
	if player.running and dust_clock <= 0:
		dust_clock = 0.14
		_dust()
	_blade_trail(delta)
	_master_idle(delta)
	feat_clock -= delta
	if feat_clock <= 0:
		feat_clock = 1.0
		_check_feats()

	for t in targets:
		var n: Node3D = t.node
		if t.dead > 0:
			t.dead -= delta
			if t.get("fall", 0.0) > 0:
				_ragdoll(t, delta)
			if t.dead <= 0:
				if t.has("spring"):
					_ragdoll_reset(t)
				t.hp = t.max
				if t.enemy:
					_calm(t)
				n.position = t.home
				n.show()
				if not t.enemy:
					_restore(t)
			continue
		if not t.enemy:
			if t.hp < t.max:
				t.idle += delta
				if t.idle > 6.0:
					_restore(t)
			continue
		_enemy_step(t, delta)
		if t.boss and not cine.seen.has(t.biome) and player.position.distance_to(t.node.position) < 14.0:
			cine.seen[t.biome] = true
			cine.play(t, Cine.INTRO[t.biome], false)
	if b0_fire(player.position):
		rest_heal += delta
		if rest_heal >= 1.0:
			rest_heal = 0.0
			hp = mini(hp + 1, hp_max())

	if forge.visible:
		_cinematic(delta)
	else:
		if forge.step == "" and npc.position != BROM:
			_end_forge()
		_camera()
	_stream(delta)
	shake = maxf(shake - delta, 0.0)
	camera.position += Vector3(randf() - 0.5, randf() - 0.5, 0) * shake * 0.6
	_update_hud(delta)

# Muat biome yang dekat, buang yang jauh; sembunyikan benda jauh.
func _stream(delta: float) -> void:
	var x := player.position.x
	for b in Items.BIOMES.size():
		var x0 := World.biome_x(b)
		var want := x > x0 - 40.0 and x < x0 + World.SPAN + 40.0
		if want and not biomes.has(b):
			_load_biome(b)
		elif not want and biomes.has(b):
			_unload_biome(b)
	lobby.visible = x > -120.0 and x < 90.0
	isle.visible = x < -120.0
	for node in biomes.values():
		for chunk in node.get_meta("chunks"):
			var to: Vector3 = chunk[1] - player.position
			chunk[0].visible = Vector2(to.x, to.z).length() < (48.0 if thrifty else 70.0)
	for t in targets:
		if t.dead <= 0:
			t.node.visible = player.position.distance_to(t.node.position) < (32.0 if thrifty else 45.0)
	cave_mix = move_toward(cave_mix, 1.0 if in_cave() else 0.0, delta * 1.5)
	_sky(cave_mix)

# ke mana pemain harus pergi untuk misi sekarang
# misi yang sedang dilacak: milik NPC lain atau Master Brom
func _tracked() -> Dictionary:
	if track != "brom" and _side(track).on:
		return _side_quest(track)
	return current_quest()

func goal() -> Vector3:
	var q := _tracked()
	var mine: bool = track != "brom" and _side(track).on
	if mine and _side_have(track) >= q.n:
		return Quests.NPCS[track][2]
	if not mine and (q.is_empty() or not accepted or have(q) >= q.n):
		return BROM
	if q.type == "talk":
		return Quests.NPCS[q.target][2]
	if q.type == "forge":
		return ANVIL
	if q.type == "buy":
		return SHOP
	var b: int = Items.ore_tier(q.ore) if q.type == "mine" else q.get("biome", 0)
	var best := Vector3(World.biome_x(b) + 4.0, 0, 0)
	var best_d := INF
	for t in targets:
		var match_it: bool = not t.enemy and not t.get("isle", false) and t.biome == b and (q.type != "break" or t.rock == q.rock)
		if q.type in ["kill", "boss"]:
			match_it = t.enemy and (not q.has("at") or t.biome == q.at) and (q.type == "kill" or t.kind == "boss")
		var d: float = player.position.distance_to(t.node.position)
		if match_it and t.dead <= 0 and d < best_d:
			best = t.node.position
			best_d = d
	return best

func _marker(busy: bool) -> void:
	var at := goal()
	var dist := player.position.distance_to(at)
	marker.visible = not busy and dist > 5.0 and not _tracked().is_empty()
	if not marker.visible:
		return
	var view := get_viewport().get_visible_rect().size
	var world_pos := at + Vector3(0, 2.5, 0)
	var p := camera.unproject_position(world_pos)
	if camera.is_position_behind(world_pos):
		p = Vector2(view.x - p.x, view.y)
	marker.position = p.clamp(Vector2(70, 110), view - Vector2(70, 270)) - Vector2(55, 40)
	marker.text = "!\n%d m" % int(dist)

func _update_hud(delta: float) -> void:
	var busy: bool = forge.visible or bag.visible or journal != null
	for c in hud.get_children():
		if c == forge or c == journal or c is CenterContainer or c == base or c == knob or c == action_button or c == marker:
			continue
		if c == dialog:
			dialog_time -= delta
			c.visible = dialog_time > 0 and not busy
		elif c == side_bars:
			c.visible = not busy
			side_bars.position = camera.unproject_position(player.position + Vector3(0, 1.5, 0)) + Vector2(-100, -75)
		elif c == odds_box:
			c.visible = not busy and _update_odds()
		elif c == enemy_box:
			enemy_time -= delta
			c.visible = enemy_time > 0 and not busy and not odds_box.visible
		else:
			c.visible = not busy
	hp_bar.max_value = hp_max()
	hp_bar.value = hp
	hp_text.text = "%d/%d" % [hp, hp_max()]
	money_text.text = str(money)
	level_text.text = "LEVEL %d  ·  %d poin" % [player_level, stat_points]
	xp_bar.max_value = _xp_needed()
	xp_bar.value = player_xp
	side_hp.max_value = hp_max()
	side_hp.value = hp
	side_stamina.max_value = combat.STAMINA_MAX
	side_stamina.value = combat.stamina
	if not last_enemy.is_empty():
		enemy_name.text = last_enemy.name
		enemy_bar.max_value = last_enemy.max
		enemy_bar.value = last_enemy.hp
	if track != "brom" and _side(track).on:
		var q := _side_quest(track)
		var got := mini(_side_have(track), q.n)
		quest_name.text = q.text
		quest_bar.max_value = q.n
		quest_bar.value = got
		quest_text.text = "%d/%d   +%d koin" % [got, q.n, q.reward]
	else:
		var q := current_quest()
		if not q.is_empty():
			var got := mini(have(q), q.n)
			quest_name.text = q.text if accepted else "Temui Master Brom"
			quest_bar.max_value = q.n
			quest_bar.value = got if accepted else 0
			quest_text.text = "%d/%d   +%d koin" % [got, q.n, q.reward] if accepted else "%d/%d misi selesai" % [quest, Items.quests().size()]
		else:
			quest_name.text = "Semua misi selesai"
			quest_bar.value = quest_bar.max_value
			quest_text.text = ""
	quest_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quest_name.custom_minimum_size.x = 340
	_npc_marks()
	for k in keepers:
		k.visible = player.position.distance_to(k.position) < 45.0
	_update_stands(delta)
	_marker(busy)
	toast_time -= delta
	toast.modulate.a = 0.0 if dialog.visible else clampf(toast_time, 0.0, 1.0)
	var what := context()
	action_button.visible = what != "" and not busy
	if what != "":
		var icons := {"Beli": "toko", "Bicara": "bicara", "Toko": "toko", "Tempa": "palu", "Tambang": "beliung", "Serang": "pedang"}
		action_icon.set_icon(icons[what])

# Menempa di landasan; berbalik menghadap pemain kalau didekati.
func _master_idle(delta: float) -> void:
	if forge.visible:
		npc.animate(delta, false)
		return
	shop.animate(delta, false)
	var near := player.position.distance_to(npc.position) < 4.0
	npc_clock -= delta
	var to := (player.position if near else ANVIL) - npc.position
	npc.rotation.y = lerp_angle(npc.rotation.y, atan2(to.x, to.z), minf(delta * 5.0, 1.0))
	if not near and npc_clock <= 0 and npc.swing < 0:
		npc_clock = 1.8
		npc.start_swing()
	if npc.animate(delta, false) and not near:
		_debris(ANVIL + Vector3(0, 1.2, 0), Color(1.0, 0.65, 0.15))
