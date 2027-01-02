extends SceneTree
# godot --headless --path . -s test.gd  -> mainkan semua quest, tempa, toko, biome, dan cek save

const SAVE := "user://test_save.json"
const Items := preload("res://items.gd")
const World := preload("res://world.gd")
const Weapons := preload("res://weapons.gd")
var failed := false

func _check(ok: bool, what: String) -> void:
	if not ok:
		failed = true
		printerr("GAGAL: " + what)

func _new_game() -> Node3D:
	var game: Node3D = load("res://main.tscn").instantiate()
	game.save_path = SAVE
	load("res://cine.gd").off = true
	root.add_child(game)
	return game

# semua sel tiap biome tersambung ke mulut lorong, dan lorong tembus sampai biome berikut
func _check_maps() -> void:
	for b in 10:
		var open := World.cells(b)
		var seen := {Vector2i(0, 0): true}
		var queue: Array[Vector2i] = [Vector2i(0, 0)]
		while not queue.is_empty():
			var c: Vector2i = queue.pop_back()
			for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				if open.has(c + d) and not seen.has(c + d):
					seen[c + d] = true
					queue.append(c + d)
		_check(seen.size() == open.size(), "biome %d ada ruang terputus" % b)
		if b < 9:
			_check(seen.has(Vector2i(World.COLS - 1, 0)), "biome %d tidak tembus ke berikutnya" % b)
	for x in range(0, 45):
		_check(World.walkable(Vector3(x, 0, 0)), "lobby ke gua putus di x=%d" % x)

# 8 x 16 senjata harus beda bentuk, bukan cuma warna
func _check_weapons() -> void:
	for m in Items.MODELS.size():
		var shapes := {}
		for v in 16:
			var w := Weapons.build(m, v)
			var shape := ""
			for n in w.get_children():
				if n is MeshInstance3D:
					if n.mesh is ArrayMesh:
						shape += str(n.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]) + ";"
					else:
						shape += "%s%s%.1f;" % [n.mesh.size.snapped(Vector3.ONE * 0.01), n.position.snapped(Vector3.ONE * 0.01), n.rotation.x]
			shapes[shape] = true
			w.free()
		_check(shapes.size() == 16, "%s: bentuk varian cuma %d" % [Items.MODELS[m], shapes.size()])
	for v in 16:
		Weapons.pickaxe(v).free()

func _init() -> void:
	_wipe()
	_check_maps()
	_check_weapons()
	_check_forge_rules()
	var game := _new_game()
	await process_frame
	game.rng.seed = 7
	game.forge.rng.seed = 7
	for i in game.Character.OUTFITS.size():
		game.wear(i)
		game.player.animate(0.1, true)
	game.bag.hide()

	game.player.position = game.npc.position + Vector3(0, 0, 1.2)
	game._process(0.05)
	_touch(game, game.action_button.get_global_rect().get_center())
	_check(game.accepted, "tombol aksi bekerja")
	game.accepted = false

	game.player.position = game.ANVIL + Vector3(0, 0, 1.3)
	_check(game.context() == "Tempa", "dekat landasan = Tempa")
	game.player.position = game.SHOP + Vector3(-1.3, 0, -0.5)
	_check(game.context() == "Toko" and not game._blocked(game.player.position), "toko bisa didekati")

	# jalan kaki dari lobby sampai dalam gua tanpa portal
	game.player.position = Vector3(10, 0, 0)
	game.yaw = 0.0
	game.stick = Vector2(1, 0)
	for n in 130:
		game._process(0.05)
	game.stick = Vector2.ZERO
	_check(game.player.position.x > 42, "bisa jalan kaki masuk gua (x=%.1f)" % game.player.position.x)
	_check(game.biomes.has(0) and not game.biomes.has(3), "hanya biome dekat yang dimuat")

	var rock := _rock(game, 0)
	_go(game, rock.node.position)
	_check(rock.hp == 3 and game.player.tool.get_meta("kind") == "pickaxe", "angkat beliung dulu")
	_wait(game)
	_check(rock.hp == 2, "kena saat hantaman")

	game.hp = 10
	game.tool = ""
	game.select("pickaxe")
	_check(game.tool == "pickaxe" and game.player.tool != null, "hotbar pasang")
	game.select("pickaxe")
	_check(game.tool == "" and game.player.tool == null, "hotbar lepas")

	# ore biome 2 butuh pickaxe yang lebih baik
	_enter(game, 2)
	var hard := _rock(game, 2)
	_go(game, hard.node.position)
	_check(game.player.swing < 0, "ore keras ditolak tanpa pickaxe")

	var quests := Items.quests()
	for i in quests.size():
		var q: Dictionary = quests[i]
		_talk(game)
		_check(game.accepted, "quest %d diterima" % i)
		match q.type:
			"forge":
				_smith(game)
			"buy":
				game.money += Items.PICK_PRICE[q.pick]
				game.player.position = game.SHOP + Vector3(-1.3, 0, -0.5)
				game.cooldown = 0.0
				game.act()
				_check(game.bag.visible, "toko terbuka")
				game.buy(q.pick)
				game.bag.hide()
				_check(game.pick == q.pick, "pickaxe %d terbeli" % q.pick)
			_:
				_enter(game, Items.ore_tier(q.ore) if q.type == "mine" else 0)
				var done := 0
				for t in game.targets.duplicate():
					var fits: bool = t.enemy if q.type == "kill" else (not t.enemy and t.biome == Items.ore_tier(q.ore))
					if fits and (done < q.n if q.type == "kill" else game.have(q) < q.n):
						var tries := 0
						while t.dead <= 0 and tries < 60:
							game.hp = game.hp_max()
							_go(game, t.node.position)
							_wait(game)
							tries += 1
						done += 1
		var before: int = game.money
		_talk(game)
		_check(game.quest == i + 1 and game.money == before + q.reward, "quest %d selesai dan dibayar" % i)

	_check_npcs(game)
	_check_village(game)
	_check_links()
	_check_zones(game)
	_check_combat(game)
	_check_caves(game)
	var W = load("res://world.gd")
	for i in game.keepers.size():
		var spot: Vector3 = game.keepers[i].position + Vector3(0, 0, 2.4 if W.STALLS[i][1] < 0 else -2.4)
		game.player.position = spot
		_check(W.walkable(spot) and not game._blocked(spot) and game.context() == "Toko", "toko %d bisa didatangi" % i)
		game.cooldown = 0.0
		game.act()
		_check(game.bag.visible, "toko %d terbuka" % i)
		game.bag.hide()
	var head := Vector3(-34, 2, 1)
	_check(game._clear(head, Vector3(0, 0.2, 1).normalized()) < 9.0, "kamera berhenti sebelum masuk rumah")
	_check(W.walkable(Vector3(-50, 0, 21)) and not W.walkable(Vector3(-40, 0, 21)), "jembatan kedua")
	var coins: int = game.money
	game.money = 3000
	game.player.position = game.stands.excl.position + Vector3(0, 0, 1.2)
	game.cooldown = 0.0
	game.act()
	_check(not game.excl and game.money == 3000, "tekan sekali belum membeli")
	game.cooldown = 0.0
	game.act()
	_check(game.excl and game.money == 500 and game.bonus("mine") >= 25.0, "Ember Pickaxe terbeli")
	game.open_bag("Pickaxe")
	game.bag_ui.selected = 99
	game.open_bag("Pickaxe")
	_check(game.bag_ui.selected == game.pick + 1, "Ember Pickaxe ada di tas")
	game.bag.hide()
	game.money = coins
	var Items = load("res://items.gd")
	for r in 3:
		var sum := 0.0
		for v in Items.rock_odds(0, r, 10.0).values():
			sum += v
		_check(absf(sum - 1.0) < 0.001, "peluang batu %d berjumlah 100%%" % r)
	_check(game.player_level > 1 and game.stat_points > 0, "XP menaikkan level")
	var pts: int = game.stat_points
	var max_before: int = game.hp_max()
	game.allocate_stat("vit")
	_check(game.stat_points == pts - 1 and game.hp_max() == max_before + 2, "poin status terpakai")
	for k in game.ores:
		game.ores[k] = 0
	game.ores[0] = 4
	var had: int = game.money
	game.sell()
	_check(game.money == had + 4 * Items.ore_price(0) and game.ores[0] == 0, "jual ore")
	await _check_gear(game)
	game._save()
	var saved: int = game.money
	var kept := [game.armors.size(), game.worn.duplicate(), game.runes.size(), game.race, game.ava.hair]
	game.queue_free()
	await process_frame
	var again := _new_game()
	await process_frame
	_check(again.quest == quests.size() and again.weapons.size() == 1 and again.money == saved and again.pick == 9, "save dimuat lagi")
	_check([again.armors.size(), again.worn, again.runes.size(), again.race, again.ava.hair] == kept and again.weapons[0].rune.id == 0 and again.weapons[0].ores.size() == 3, "armor, rune, ras, ava tersimpan (%s | %s %s)" % [str(kept), str([again.armors.size(), again.worn, again.runes.size(), again.race, again.ava.hair]), str(again.weapons[0])])
	again.queue_free()
	FileAccess.open(SAVE, FileAccess.WRITE).store_string(JSON.stringify({"coins": 77, "level": 4, "stats": {"str": 2}, "quest": 3, "weapons": [{"name": "x"}]}))
	var old := _new_game()
	await process_frame
	_check(old.money == 77 and old.player_level == 4 and old.stats.str == 2 and old.weapons.is_empty(), "save lama: uang dan level terbawa")
	old.queue_free()
	_wipe()
	FileAccess.open(SAVE, FileAccess.WRITE).store_string("rusak{")
	var broken := _new_game()
	await process_frame
	_check(broken.quest == 0, "save rusak tidak bikin macet")
	# file utama rusak -> pakai salinan .bak; file rusak disimpan
	_wipe()
	var first := _new_game()
	await process_frame
	first.money = 111
	first._save()
	first.money = 222
	first._save()
	first.queue_free()
	FileAccess.open(SAVE, FileAccess.WRITE).store_string("{putus")
	var back := _new_game()
	await process_frame
	_check(back.money == 111 and FileAccess.file_exists(SAVE + ".rusak"), "cadangan .bak dipakai (%d)" % back.money)
	back.queue_free()
	_wipe()
	FileAccess.open(SAVE, FileAccess.WRITE).store_string('{"v":3,"level":[],"money":500,"quest":"x","worn":[9,9,9],"armors":[{"slot":[],"variant":{},"quality":null}],"runes":[{"id":99}],"ava":{"hair":50}}')
	var odd := _new_game()
	await process_frame
	_check(odd.money == 500 and odd.player_level == 1 and odd.worn == [-1, -1, -1], "nilai salah tipe tidak bikin gagal muat (%d %d %s)" % [odd.money, odd.player_level, str(odd.worn)])
	odd.queue_free()
	_wipe()
	await _check_rocks()
	_check_intro()
	_check_moves()
	print("TEST GAGAL" if failed else "TEST OK")
	quit(1 if failed else 0)

func _check_intro() -> void:
	var sound := preload("res://sfx.gd").new()
	root.add_child(sound)
	var intro := preload("res://intro.gd").new(sound)
	root.add_child(intro)
	intro._process(1.0)
	_check(intro.struck and intro.sparks.size() > 0 and not intro.is_queued_for_deletion(), "intro: palu menghantam")
	intro._process(3.0)
	_check(intro.is_queued_for_deletion(), "intro selesai sendiri")
	sound.queue_free()

func _check_moves() -> void:
	var c := preload("res://character.gd").new()
	root.add_child(c)
	c.dress({"shirt": Color.BLUE, "pants": Color.BLACK, "trim": Color.WHITE, "hat": "", "cape": false, "aura": 0})
	var bad := []
	for m in 8:
		c.hold("senjata", m, 0, -1)
		for style in 5:
			c.start_swing(style)
			var hits := 0
			for f in 90:
				if c.animate(1.0 / 30.0, false):
					hits += 1
			if hits != 1 or c.swing >= 0 or absf(c.legs[0].position.y - 0.9) > 0.001:
				bad.append([m, style, hits])
	_check(bad.is_empty(), "gerakan 8 senjata x 5: sekali kena lalu pulih %s" % str(bad))
	c.running = true
	for f in 10:
		c.animate(1.0 / 30.0, true)
	_check(c.body.rotation.x > 0.4, "lari condong ke depan")
	var arm: float = c.arms[1].rotation.x
	c.start_swing(0)
	c.animate(1.0 / 60.0, true)
	_check(absf(c.arms[1].rotation.x - arm) < 0.5, "ganti gerakan tidak melompat")
	c.swing = -1.0
	c.stride = 0.0
	var at: float = c.walk
	c.animate(1.0 / 30.0, true)
	_check(c.walk == at, "terhalang: kaki tidak meluncur")
	c.queue_free()

func _wipe() -> void:
	for end in ["", ".bak", ".tmp", ".rusak"]:
		DirAccess.remove_absolute(SAVE + end)

func _check_gear(game: Node3D) -> void:
	var before: int = game.hp_max()
	var mix := []
	mix.resize(18)
	mix.fill(57)
	game.ores[57] = 18
	var seeded := RandomNumberGenerator.new()
	var plate := Items.forge_item(true, mix, 1.0, seeded)
	plate.slot = 1
	game._forged(mix, plate)
	_check(game.armors.size() == 1 and game.worn[1] == 0 and game.defense() > 0 and game.hp_max() > before, "zirah nambah pertahanan dan HP")
	_check(game.bonus("def") >= 24, "trait obsidian aktif")
	game.hp = game.hp_max()
	for i in 10:
		game.take_hit(2)
	_check(game.hp > game.hp_max() - 20 and game.hp < game.hp_max(), "pertahanan mengurangi damage")
	game.runes = [{"id": 0, "sub": -1, "level": 0}, {"id": 3, "sub": 4, "level": 2}]
	game.attach_rune(1, "senjata", 0)
	_check(game.runes.size() == 2, "rune armor ditolak di senjata")
	game.attach_rune(0, "senjata", 0)
	_check(game.runes.size() == 1 and game.bonus("dmg") >= 8, "rune terpasang")
	game.money += Items.REROLL_PRICE
	game.reroll_race()
	_check(game.gacha.visible and game.gacha.reel[game.gacha.STOP] == game.race, "animasi berhenti di ras hasil")
	game.gacha.skip()
	game.gacha._process(0.1)
	_check(game.gacha.done() and game.gacha.close_button.visible, "animasi bisa dilewati")
	game.gacha.hide()
	game.set_ava("hair", 3)
	for i in Items.RACES.size():
		game.race = i
		game.redress()
	var n: int = game.weapons.size()
	game.sell_item(false, game.equipped)
	_check(game.weapons.size() == n, "senjata dipakai tidak bisa dijual")
	for tab in ["Ore", "Senjata", "Armor", "Pickaxe", "Rune", "Ava", "Status", "Toko"]:
		game.open_bag(tab)
		await process_frame
	game.bag.hide()

func _check_forge_rules() -> void:
	for armor in [false, true]:
		for n in range(3, 31):
			var sum := 0.0
			for e in Items.odds(armor, n):
				sum += e[1]
			_check(absf(sum - 1.0) < 0.001, "peluang n=%d tidak 100%%" % n)
	_check(Items.odds(false, 3)[0][0] == 0 and Items.odds(false, 30)[0][0] == 7, "3 ore = belati, 30 ore = palu godam")
	var mix := [57, 0, 0, 0, 0, 0, 0, 0, 0, 0]  # obsidian 10%
	_check(Items.trait_share(mix, 57, true) > 0.3 and Items.trait_share(mix, 57, true) < 0.4, "trait 10% aktif sebagian")
	_check(Items.trait_share(mix + [0], 57, true) == 0.0, "trait di bawah 10% mati")
	_check(Items.trait_share([57, 57, 57, 0, 0, 0, 0, 0, 0, 0], 57, true) == 1.0, "trait 30% penuh")
	_check(Items.weapon_damage({"model": 1, "variant": 3, "quality": 1}) == int(round(3 + 3 * 2.2)) + 2, "senjata lama tidak berubah")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var rare := 0
	for i in 2000:
		var d := Items.roll_drop(0, 2, 0.0, rng)
		_check(d[1] >= 2 and d[1] <= 4, "jumlah drop")
		rare += 1 if Items.ore_tier(d[0]) == 1 else 0
	_check(rare > 130 and rare < 270, "peluang ore gua berikutnya ~10%% (%d)" % rare)
	_check(Items.look_ore({"ores": [2, 40, 40]}) == 40 and Items.look_ore({"ores": [2, 40]}) == 40 and Items.look_ore({"ores": []}) == -1, "ore penentu tampilan")
	for k in Items.ORE_COUNT:
		var w: Node3D = load("res://weapons.gd").build(k % 8, k % 16, k)
		var piece: Node3D = load("res://character.gd").armor_piece(k % 4, k % 16, k)
		_check(w.get_child_count() > 3 and piece.get_child_count() > 0, "tampilan ore %d" % k)
		w.free()
		piece.free()
	var shapes := {}
	for k in Items.ORE_COUNT:
		var model: Node3D = load("res://ores.gd").node(k)
		var sig := ""
		for part in model.find_children("*", "MeshInstance3D", true, false):
			sig += "%s%s%s;" % [part.mesh.get_class(), str(part.position.snappedf(0.01)), str(part.mesh.get_aabb().size.snappedf(0.01))]
		shapes[sig] = true
		model.free()
	_check(shapes.size() == Items.ORE_COUNT, "bentuk 90 ore beda semua (%d)" % shapes.size())
	_check(Items.ORES.size() == Items.ORE_COUNT and Items.BIOMES.size() * Items.PER_CAVE == Items.ORE_COUNT, "daftar ore 90")

# batu terkikis, isi muncul di 50%, pulih kalau ditinggal; save v3 pindah ke kunci ore baru
func _check_rocks() -> void:
	_wipe()
	FileAccess.open(SAVE, FileAccess.WRITE).store_string('{"v":3,"ores":{"0":5,"13":7},"weapons":[{"model":1,"variant":2,"quality":1,"f":2,"ores":[13,13,0]}]}')
	var game := _new_game()
	await process_frame
	_check(game.ores[0] == 5 and game.ores[Items.migrate_ore(13)] == 7 and game.weapons[0].ores == [57, 57, 0], "ore save lama dipindah")
	_enter(game, 0)
	var t: Dictionary = game.targets.filter(func(x: Dictionary) -> bool: return not x.enemy and x.rock == 2)[0]
	t.hp = t.max * 0.5
	game._erode(t)
	_check(t.stage == 2 and t.drop.size() == 2 and t.shell.has_node("isi"), "isi batu muncul di 50%")
	t.idle = 5.9
	game._process(0.2)
	_check(t.hp == t.max and t.drop.is_empty() and t.stage == 0, "batu pulih")
	game.queue_free()
	_wipe()

func _smith(game: Node3D) -> void:
	game.ores[0] += 3
	game.player.position = game.ANVIL + Vector3(1.5, 0, 0)
	game.cooldown = 0.0
	game.act()
	var f: Control = game.forge
	_check(f.visible, "minigame terbuka")
	_check(f.size.x > 1000, "layar tempa penuh (%s)" % f.size)
	f.pick_model(0)
	f.pick(0)
	f.pick(0)
	f.smelt()
	_check(f.step == "pilih", "kurang dari 3 ore tidak bisa dilebur")
	f.pick(0)
	f.unpick(0)
	f.pick(0)
	f.smelt()
	for n in 400:
		if f.step == "lebur":
			f.pump(1.0 if n % 2 == 0 else 0.0)
			f._process(0.05)
	_check(f.step == "tuang", "pompa memanaskan tungku")
	for n in 600:
		if f.step == "tuang":
			f.held = f.marker < f.zone
			f._process(0.02)
	_check(f.step == "pecah", "tuang selesai")
	for n in 3:
		f.press()
	_check(f.step == "tempa", "cetakan pecah")
	var miss: int = f.hits
	f.press(f.target() + Vector2(500, 0))
	_check(f.hits == miss, "ketukan jauh dari lingkaran diabaikan")
	for n in f.HITS:
		f.value = f.IDEAL
		f.press()
		game._process(0.05)
	f.dip_by(0.5)
	f.dip_by(0.6)
	for n in 30:
		f._process(0.1)
	_check(f.step == "hasil", "sampai layar hasil")
	_check(f.scroll.custom_minimum_size.y >= f.list.get_child(0).custom_minimum_size.y, "tombol Ambil tidak terpotong")
	f.finish()
	f.finish()  # tekan dua kali tidak boleh menggandakan
	game._process(0.05)
	_check(game.weapons.size() == 1 and game.weapons[0].quality == 2 and game.weapons[0].model in [0, 1] and game.weapons[0].ores.size() == 3 and game.equipped == 0 and game.tool == "senjata", "senjata jadi, kualitas Sempurna")
	_check(game.npc.position == game.BROM, "Brom kembali")
	_check(game.player.visible and game.npc.visible, "badan tampil lagi setelah menempa")

# semua aula dan cabang rahasia bisa dicapai jalan kaki dari mulut gua
func _check_links() -> void:
	for b in Items.BIOMES.size():
		var open := World.cells(b)
		var seen := {Vector2i(0, 0): true}
		var todo: Array[Vector2i] = [Vector2i(0, 0)]
		while not todo.is_empty():
			var c: Vector2i = todo.pop_back()
			for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				if open.has(c + d) and not seen.has(c + d):
					seen[c + d] = true
					todo.append(c + d)
		var goals: Array = World.zones[b] + [World.secrets[b]]
		if b < 9:
			goals.append(Vector2i(World.COLS - 1, 0))
		_check(goals.all(func(c: Vector2i) -> bool: return seen.has(c)), "gua %d tersambung" % (b + 1))

# gua 1: zona, boss bicara lalu tumbang, gerobak nabrak dinding
func _check_zones(game: Node3D) -> void:
	_enter(game, 0)
	var boss: Dictionary = game.targets.filter(func(t: Dictionary) -> bool: return t.enemy and t.kind == "mandor")[0]
	for c in World.halls0:
		_check(World.cells(0).has(c), "pusat zona bisa diinjak")
	for i in 400:
		if boss.state == "talk":
			break
		game.pending = boss
		game.player.position = boss.node.position + Vector3(1.0, 0, 0)
		game._impact()
	_check(boss.state == "talk" and boss.dead <= 0, "boss berhenti dan bicara")
	var coins: int = game.money
	for i in 400:
		game._enemy_step(boss, 0.1)
		if boss.dead > 0:
			break
	_check(boss.dead > 0 and game.money > coins, "boss tumbang dan memberi hadiah")
	_enter(game, 1)
	var cart: Dictionary = game.targets.filter(func(t: Dictionary) -> bool: return t.enemy and t.kind == "gerobak")[0]
	game.player.position = cart.node.position + Vector3(0, 0, 40.0)
	cart.state = "charge"
	cart.clock = 100.0
	cart.aim = Vector3(0, 0, 1)
	cart.hit = false
	for i in 1000:
		game._enemy_step(cart, 0.05)
		if cart.state == "stun":
			break
	_check(cart.state == "stun", "gerobak nyangkut di dinding")

# combo, semua 24 skill, mastery, dash
func _check_combat(game: Node3D) -> void:
	var C = load("res://combat.gd")
	var cb = game.combat
	var had: Array = game.weapons.duplicate()
	var eq: int = game.equipped
	var tool: String = game.tool
	_enter(game, 0)
	for m in 8:
		game.weapons = [{"model": m, "variant": 0, "quality": 0, "ores": [0, 0, 0], "f": 2, "rune": {}}]
		game.equipped = 0
		game.tool = "senjata"
		cb.mastery[str(m)] = 40
		for i in 3:
			var t: Dictionary = game.targets.filter(func(x: Dictionary) -> bool: return x.enemy and x.kind == "")[0]
			t.dead = 0.0
			t.hp = t.max
			game.player.position = t.node.position + Vector3(0, 0, 1.5)
			game.player.swing = -1.0
			cb.cool[i] = 0.0
			cb.cast(i)
			for k in 30:
				cb.update(0.1)
			_check(cb.cool[i] > 0 or C.SKILLS[m][i][1] == "", "skill %s terpakai" % C.SKILLS[m][i][0])
		cb.window = 0.0
		var finishers := 0
		for k in cb.combo_length(m):
			cb.swing()
			finishers += int(cb.finisher)
		_check(finishers == 1 and cb.finisher and cb.combo_length(m) in [3, 4, 5], "combo %d" % m)
	var at: Vector3 = game.player.position
	cb.stamina = cb.STAMINA_MAX
	cb.tired = false
	cb.run = true
	for k in 80:
		cb.sprint(true, 0.1)
	_check(cb.stamina == 0 and cb.tired and not cb.sprint(true, 0.1), "lari berhenti saat stamina habis")
	cb.dash_cool = 0.0
	cb.dash_time = 0.0
	cb.dash()
	_check(cb.dash_time <= 0, "dash ditolak tanpa stamina")
	for k in 30:
		cb.update(0.1)
	_check(not cb.tired and cb.sprint(true, 0.1), "stamina terisi lagi")
	cb.run = false
	cb.stamina = cb.STAMINA_MAX
	cb.dash_cool = 0.0
	cb.dash()
	_check(cb.stamina == cb.STAMINA_MAX - cb.DASH_COST, "dash pakai stamina")
	for k in 5:
		cb.update(0.05)
	_check(game.player.position.distance_to(at) > 1.0 and cb.invuln >= 0.0, "dash bergerak")
	cb.invuln = 1.0
	var hp: int = game.hp
	game._hurt_player(3)
	_check(game.hp == hp, "dash kebal")
	cb.invuln = 0.0
	cb.mastery = {"0": 3}
	game.weapons = [{"model": 0, "variant": 0, "quality": 0, "ores": [0, 0, 0], "f": 2, "rune": {}}]
	cb.gain(false)
	_check(cb.level(0) == 2 and cb.combo_length(0) == 3, "mastery naik")
	game._save()
	cb.mastery = {}
	game._load()
	_check(cb.level(0) == 2, "mastery tersimpan")
	game.weapons = had
	game.equipped = eq
	game.tool = tool
	game.player.swing = -1.0

# gua 2-10: boss dan musuh khas ada, semua gerakan jalan, boss bisa dikalahkan
func _check_caves(game: Node3D) -> void:
	for b in range(1, 10):
		_enter(game, b)
		var bosses: Array = game.targets.filter(func(t: Dictionary) -> bool: return t.enemy and t.biome == b and t.boss)
		var mobs: Array = game.targets.filter(func(t: Dictionary) -> bool: return t.enemy and t.biome == b and t.kind == "mob")
		_check(bosses.size() == 1 and mobs.size() >= 8, "gua %d punya boss dan musuh khas" % b)
		var boss: Dictionary = bosses[0]
		for i in 2:
			var at: float = boss.walk
			game._enemy_anim(boss, 0.05, true, false)
			_check(i == 0 or boss.walk == at, "musuh yang terhalang tidak meluncur kakinya")
		for move in ["charge", "ring", "slam", "sweep", "rain"]:
			game.combat.invuln = 1000.0
			game.player.position = boss.node.position + Vector3(2, 0, 0)
			game._attack(boss, move)
			for i in 200:
				if boss.state == "":
					break
				game._enemy_step(boss, 0.05)
			_check(boss.state == "" or boss.state == "stun", "gua %d gerakan %s selesai (%s)" % [b, move, boss.state])
			boss.state = ""
			boss.node.position = boss.home
		if mobs[0].move == "fuse":
			game._attack(mobs[0], "fuse")
			for i in 40:
				game._enemy_step(mobs[0], 0.05)
			_check(mobs[0].dead > 0, "gua %d peledak meledak" % b)
		for i in 5000:
			if boss.dead > 0:
				break
			game._hit(boss, boss.max * 0.1)
		_check(boss.dead > 0 and boss.phase == 3, "gua %d boss lewat 3 fase lalu tumbang" % b)
		for i in 40:
			game._ragdoll(boss, 0.05)
		_check(not boss.node.visible and absf(boss.rig.rotation.x) > 1.0, "gua %d boss ambruk lalu hilang" % b)
		game._ragdoll_reset(boss)
		_check(boss.rig.rotation == Vector3.ZERO, "gua %d boss bangkit tegak lagi" % b)
	game.cine.off = false
	game.cine.opening()
	for i in 700:
		if not game.cine.active:
			break
		game.cine._process(0.05)
	_check(not game.cine.active and game.player.visible and game.player.position == game.SPAWN, "film pembuka selesai, pemain di desa")
	game.cine.off = true
	game.combat.invuln = 0.0

func _enter(game: Node3D, b: int) -> void:
	game.player.position = Vector3(World.biome_x(b) + 2.0, 0, 0)
	game._process(0.01)

# batu paling kecil di gua b
func _rock(game: Node3D, b: int) -> Dictionary:
	for t in game.targets:
		if not t.enemy and t.biome == b and t.rock == 0 and t.dead <= 0:
			return t
	return {}

func _talk(game: Node3D) -> void:
	game.player.position = game.npc.position + Vector3(0, 0, 1.2)
	game.cooldown = 0.0
	game.act()

func _go(game: Node3D, pos: Vector3) -> void:
	game.player.position = pos + Vector3(0, 0, 1.2)
	game.cooldown = 0.0
	game.act()

func _wait(game: Node3D) -> void:
	for i in 20:
		game._process(0.05)

func _touch(game: Node3D, pos: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 1
		e.pressed = down
		e.position = pos
		game._input(e)

# semua NPC: ambil, penuhi, setor; misi ulang lanjut, papan habis setelah 3; tersimpan
func _check_npcs(game: Node3D) -> void:
	var Q = load("res://quests.gd")
	for id in Q.NPCS:
		for step in (Q.story_size() if id == "tetua" else (Q.DODO.size() if id == "dodo" else 3)):
			_meet(game, id)
			_check(game.side[id].on, "%s %d diterima" % [id, step])
			var q: Dictionary = game._side_quest(id)
			var before: int = game.money
			match q.type:
				"mine":
					game.ores[q.ore] += q.n
					game._story_tick()
				"talk": _meet(game, q.target)
				_:
					for i in q.n:
						game._count(q.type, q.get("rock", -1), q.get("biome", -1), [q.get("at", -1)])
			_meet(game, id)
			_check(game.side[id].i == step + 1 and game.money >= before + q.reward, "%s %d selesai" % [id, step])
	_check(game._side_quest("papan").is_empty() and not game._side_quest("pemburu").is_empty(), "harian habis, misi ulang lanjut")
	_check(Q.get_quest("tetua", {"i": Q.story_size()}).is_empty() and Q.CHAPTERS.all(func(c: Array) -> bool: return c[1].size() == 6), "9 bab lengkap dan bisa tamat")
	for id in game.sfx.SOUNDS:
		_check(game.sfx.streams[id].data.size() > 1000, "suara %s" % id)
	var stick := Node3D.new()
	game.add_child(stick)
	game.sfx.trail(stick, Vector3.ZERO, 0.03)
	stick.rotation.y = 1.0
	game.sfx.trail(stick, Vector3.ZERO, 0.03)
	_check(game.sfx._trail.mesh.get_surface_count() == 1, "jejak tebasan")
	for i in 10:
		game.sfx.trail(null, Vector3.ZERO, 0.05)
	_check(game.sfx._trail.mesh.get_surface_count() == 0, "jejak tebasan hilang")
	stick.queue_free()
	game.sfx.spark(Vector3.ZERO, Color.WHITE, true)
	game.money = 100000
	var w := {"model": 0, "variant": 3, "quality": 1, "ores": [], "rune": {}}
	game.weapons.append(w)
	var at: int = game.weapons.size() - 1
	var dmg := Items.weapon_damage(w)
	game.enchant(false, at)
	_check(w.plus == 1 and Items.weapon_damage(w) > dmg and game.money == 100000 - Items.enchant_price(0) and "+1" in Items.item_name(w), "enchant naik")
	_check(game._item(JSON.parse_string(JSON.stringify(w)), "model", 7).plus == 1, "enchant tersimpan")
	game.weapons.remove_at(at)
	game.bag.hide()
	game.player.position = game.SPAWN
	game.potions.sehat = 0
	game.buy_potion("sehat", 60)
	game.hp = 1
	_check(game.potions.sehat == 1 and game.drink("sehat") and game.hp > 1 and game.potions.sehat == 0 and not game.drink("sehat"), "ramuan sehat")
	game.potions.tenaga = 1
	game.drink("tenaga")
	game.combat.stamina = 0.0
	game._tick_buffs(1.0)
	_check(game.combat.stamina == game.combat.STAMINA_MAX, "ramuan tenaga")
	game._tick_buffs(30.0)
	_check(game.buffs.is_empty(), "ramuan habis waktu")
	game.open_potions()
	_check(game.journal.find_children("*", "Button", true, false).size() == 9, "panel ramuan")
	game.hp = game.hp_max()
	game.close_journal()
	game.open_menu()
	_check(game.journal.find_children("*", "Button", true, false).size() == 9, "menu 9 tombol")
	game.got = {}
	game.title_id = ""
	game.feats.rock = 100
	game._check_feats()
	_check(game.got.has("batu1") and game.got.has("batu100") and not game.got.has("batu1000") and game.title_id == "batu1", "achievement terbuka")
	_check(game.title_tag.visible and "Penambang Baru" in game.title_tag.text, "title di atas kepala")
	game.open_achievements()
	_check(game.journal.find_children("*", "Button", true, false).size() == game.got.size() + 1, "daftar achievement")
	game._save()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(game.save_path))
	_check("batu100" in d.got and d.title == "batu1" and d.feats.rock == 100, "achievement tersimpan")
	game.open_menu()
	game.open_title()
	_check(game.journal.find_children("*", "Button", true, false).size() == 5, "layar judul")
	game._save()
	var before := FileAccess.get_file_as_string(game.save_path)
	game.journal._wipe()  # START GAME: save dihapus, cadangan tetap ada
	_check(not FileAccess.file_exists(game.save_path) and not FileAccess.file_exists(game.save_path + ".bak"), "save lama dihapus")
	_check(FileAccess.get_file_as_string(game.save_path + ".lama") == before, "cadangan save")
	Title.skip = false
	DirAccess.remove_absolute(game.save_path + ".lama")
	game._save()
	game.open_menu()
	game.player.position = World.cell_center(3, Vector2i(5, 0))
	game.go_home()
	_check(game.journal == null and World.biome_at(game.player.position.x) == 0 and game.player.position.x < World.cell_center(0, Vector2i.ZERO).x, "pulang ke desa")
	game.open_journal()
	_check(game.journal != null, "jurnal terbuka")
	game.close_journal()
	game.side.papan.day = "2000-01-01"
	_check(not game._side_quest("papan").is_empty(), "harian direset hari baru")
	game._save()
	var again := _new_game()
	_check(again.side.tetua.i == Q.story_size() and again.weapons.any(func(w: Dictionary) -> bool: return w.ores[0] == 89) and again.side.pemburu.i == 3, "misi NPC tersimpan")
	again.queue_free()
	game.weapons = game.weapons.filter(func(w: Dictionary) -> bool: return w.ores[0] != 89)  # hadiah tamat, jangan ganggu tes lain

func _meet(game: Node3D, id: String) -> void:
	game.player.position = game.people[id].position + Vector3(0, 0, 1.2)
	game.cooldown = 0.0
	game.act()

func _check_village(game: Node3D) -> void:
	var v: Village = game.village
	var money: int = game.money
	var ores: Dictionary = game.ores.duplicate()
	var race: int = game.race
	v.daily = ""
	_check(v.claim_daily() and not v.claim_daily() and v.streak == 1, "hadiah harian sekali sehari")
	game.race = 0
	v.take_race()
	_check(not v.finish_race_step(), "quest ras belum beres")
	for stat in ["rock", "forge", "boss"]:
		game.feats[stat] += 200
		v.finish_race_step()
	_check(v.awake.has(0) and v.bonus("luck") >= 1.5, "ras bangkit")
	game.money = 200000
	for k in Items.PER_CAVE:
		game.ores[Items.ore_key(0, k)] = 10
	var hp: int = game.hp_max()
	_check(v.build(0) and not v.build(0) and v.cave_ores(0) == Items.PER_CAVE * 10 - 20 and game.hp_max() >= hp, "bangunan berdiri")
	v.essence = 100
	v.use_totem(0)
	_check(v.totem == 0 and v.essence == 70 and v.totem_node != null and v.bonus("dmg") >= 10, "totem aktif")
	v.use_totem(0)
	_check(v.totem == -1 and v.totem_node == null, "totem dilepas")
	var slots := v.slots
	v.buy_slots()
	_check(v.slots == slots + 10, "beli slot")
	v.found[3] = true
	var copy := Village.new(game)
	copy.load_data(JSON.parse_string(JSON.stringify(v.save_data())))
	_check(copy.awake == [0] and copy.built == [0] and copy.owned == [0] and copy.found.has(3) and copy.slots == v.slots, "data desa tersimpan")
	for tab: String in Village.TABS:
		v.open(tab)
		_check(game.journal != null, "tab " + tab)
	game.go_isle()
	var rocks: Array = game.targets.filter(func(t: Dictionary) -> bool: return t.get("isle", false))
	_check(rocks.size() == 24 and World.walkable(game.player.position) and not game.in_village(), "pulau")
	game._process(0.05)
	_check(game.isle.visible and not game.lobby.visible, "pulau tampil")
	game.go_home()
	game._process(0.05)
	_check(game.lobby.visible and not game.isle.visible, "pulang dari pulau")
	game.set_thrifty(true)
	var deco: Array = game.get_tree().get_nodes_in_group("deco")
	_check(not deco.is_empty() and deco.all(func(n: Node3D) -> bool: return not n.visible), "hiasan disembunyikan saat hemat")
	_check(game.get_viewport().scaling_3d_scale < 0.7, "mode hemat")
	game.set_thrifty(false)
	v.awake = []
	v.built = []
	game.race = race
	game.money = money
	game.ores = ores
	game._save()
