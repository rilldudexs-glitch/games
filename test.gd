extends SceneTree
# godot --headless --path . -s test.gd  -> mainkan semua quest, tempa, dan cek save

const SAVE := "user://test_save.json"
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

func _init() -> void:
	DirAccess.remove_absolute(SAVE)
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
	var rock := _target(game, "batu")
	_go(game, rock.node.position)
	_check(rock.hp == 3 and game.player.tool.name == "beliung", "angkat beliung dulu")
	_wait(game)
	_check(rock.hp == 2, "kena saat hantaman")

	# jalan kaki dari desa sampai dalam gua tanpa portal
	if true:
		var swamp: Array = [Vector3(11, 0, -1), Vector3(11, 0, -18), Vector3(0, 0, -28)]
		for i in swamp.size() - 1:
			for k in 20:
				_check(not game._blocked(swamp[i].lerp(swamp[i + 1], k / 20.0)), "jalan ke rawa terhalang")
	game.player.position = Vector3(10, 0, 0)
	game.yaw = 0.0
	game.stick = Vector2(1, 0)
	for n in 130:
		game._process(0.05)
	game.stick = Vector2.ZERO
	_check(game.in_cave(), "bisa jalan kaki masuk gua (x=%.1f)" % game.player.position.x)
	game.hp = 10
	game.tool = ""
	game.select("beliung")
	_check(game.tool == "beliung" and game.player.tool.name == "beliung", "hotbar pasang")
	game.select("beliung")
	_check(game.tool == "" and game.player.tool == null, "hotbar lepas")

	for i in game.Items.QUESTS.size():
		var q: Array = game.Items.QUESTS[i]
		_talk(game)
		_check(game.accepted, "quest %d diterima" % i)
		if q[0] == "pedang":
			_smith(game)
		else:
			var done := 0
			for t in game.targets:
				if t.kind == q[0] and done < q[1]:
					var tries := 0
					while t.dead <= 0 and tries < 60:
						game.hp = 10
						_go(game, t.node.position)
						_wait(game)
						tries += 1
					done += 1
		_talk(game)
		_check(game.quest == i + 1, "quest %d selesai" % i)

	for tab in ["Bahan", "Senjata", "Kostum"]:
		game.open_bag(tab)
	game.queue_free()
	await process_frame
	var again := _new_game()
	await process_frame
	_check(again.quest == again.Items.QUESTS.size() and again.weapons.size() == 1 and again.inv.inti >= 1, "save dimuat lagi")
	again.queue_free()
	FileAccess.open(SAVE, FileAccess.WRITE).store_string("rusak{")
	var broken := _new_game()
	await process_frame
	_check(broken.quest == 0, "save rusak tidak bikin macet")
	DirAccess.remove_absolute(SAVE)
	print("TEST GAGAL" if failed else "TEST OK")
	quit(1 if failed else 0)

func _smith(game: Node3D) -> void:
	game.inv.batu += 3
	game.player.position = game.ANVIL + Vector3(1.5, 0, 0)
	game.cooldown = 0.0
	game.act()
	var f: Control = game.forge
	_check(f.visible, "minigame terbuka")
	_check(f.size.x > 1000 and f.button.get_global_rect().position.x > 300, "tombol forging di tengah layar (%s)" % f.size)
	for n in 3:
		f.pick("batu")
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
	game._process(0.05)
	_check(game.weapons.size() == 1 and game.weapons[0].quality == 2 and game.equipped == 0 and game.tool == "pedang", "pedang jadi, kualitas Sempurna")
	_check(game.npc.position == game.BROM, "Brom kembali")

func _target(game: Node3D, kind: String) -> Dictionary:
	for t in game.targets:
		if t.kind == kind:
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
