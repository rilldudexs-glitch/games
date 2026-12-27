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
			_check(seen.has(Vector2i(24, 0)), "biome %d tidak tembus ke berikutnya" % b)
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
					shape += "%s%s%.1f;" % [n.mesh.size.snapped(Vector3.ONE * 0.01), n.position.snapped(Vector3.ONE * 0.01), n.rotation.x]
			shapes[shape] = true
			w.free()
		_check(shapes.size() == 16, "%s: bentuk varian cuma %d" % [Items.MODELS[m], shapes.size()])
	for v in 16:
		Weapons.pickaxe(v).free()

func _init() -> void:
	DirAccess.remove_absolute(SAVE)
	_check_maps()
	_check_weapons()
	var game := _new_game()
	await process_frame
	for i in game.Character.OUTFITS.size():
		game.wear(i)
		game.player.animate(0.1, true)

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

	var rock := _ore(game, 0)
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
	var hard := _ore(game, 4)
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
					var fits: bool = t.enemy if q.type == "kill" else (not t.enemy and t.ore == q.ore)
					if fits and done < q.n:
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

	_check(game.player_level > 1 and game.stat_points > 0, "XP menaikkan level")
	var pts: int = game.stat_points
	var max_before: int = game.hp_max()
	game.allocate_stat("vit")
	_check(game.stat_points == pts - 1 and game.hp_max() == max_before + 2, "poin status terpakai")
	game.ores[0] = 4
	var had: int = game.money
	game.sell()
	_check(game.money == had + 4 * Items.ore_price(0) and game.ores[0] == 0, "jual ore")
	for tab in ["Ore", "Senjata", "Pickaxe", "Kostum", "Status", "Toko"]:
		game.open_bag(tab)
	var saved: int = game.money
	game.queue_free()
	await process_frame
	var again := _new_game()
	await process_frame
	_check(again.quest == quests.size() and again.weapons.size() == 1 and again.money == saved and again.pick == 9, "save dimuat lagi")
	again.queue_free()
	FileAccess.open(SAVE, FileAccess.WRITE).store_string(JSON.stringify({"coins": 77, "level": 4, "stats": {"str": 2}, "quest": 3, "weapons": [{"name": "x"}]}))
	var old := _new_game()
	await process_frame
	_check(old.money == 77 and old.player_level == 4 and old.stats.str == 2 and old.weapons.is_empty(), "save lama: uang dan level terbawa")
	old.queue_free()
	FileAccess.open(SAVE, FileAccess.WRITE).store_string("rusak{")
	var broken := _new_game()
	await process_frame
	_check(broken.quest == 0, "save rusak tidak bikin macet")
	DirAccess.remove_absolute(SAVE)
	print("TEST GAGAL" if failed else "TEST OK")
	quit(1 if failed else 0)

func _smith(game: Node3D) -> void:
	game.ores[0] += 3
	game.player.position = game.ANVIL + Vector3(1.5, 0, 0)
	game.cooldown = 0.0
	game.act()
	var f: Control = game.forge
	_check(f.visible, "minigame terbuka")
	_check(f.size.x > 1000 and f.button.get_global_rect().position.x > 300, "tombol forging di tengah layar (%s)" % f.size)
	f.pick_model(6)
	for n in 3:
		f.pick(0)
	f.held = true
	for n in 400:
		if f.step == "lebur":
			f.held = f.value < 0.68
			f._process(0.05)
	f.press()
	while f.step == "tuang" and f.value < 0.85:
		f._process(0.02)
	f.release()
	for n in f.HITS:
		f.value = f.IDEAL
		f.press()
		game._process(0.05)
	for n in 30:
		f._process(0.1)
	_check(f.step == "hasil", "sampai layar hasil")
	f.finish()
	f.finish()  # tekan dua kali tidak boleh menggandakan
	game._process(0.05)
	_check(game.weapons.size() == 1 and game.weapons[0].quality == 2 and game.weapons[0].model == 6 and game.equipped == 0 and game.tool == "senjata", "senjata jadi, kualitas Sempurna")
	_check(game.player.off_tool != null, "pedang ganda dipegang dua tangan")
	_check(game.npc.position == game.BROM, "Brom kembali")

func _enter(game: Node3D, b: int) -> void:
	game.player.position = Vector3(World.biome_x(b) + 2.0, 0, 0)
	game._process(0.01)

func _ore(game: Node3D, key: int) -> Dictionary:
	for t in game.targets:
		if not t.enemy and t.ore == key and t.dead <= 0:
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
