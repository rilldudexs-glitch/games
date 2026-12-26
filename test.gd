extends SceneTree
# godot --headless --path . -s test.gd  -> mainkan semua quest lewat act()

var failed := false

func _check(ok: bool, what: String) -> void:
	if not ok:
		failed = true
		printerr("GAGAL: " + what)

func _init() -> void:
	var game: Node3D = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	_touch(game, true, 900)
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	drag.position = Vector2(1000, 300)
	game._input(drag)
	_touch(game, false, 1000)
	_check(game.yaw < 0.0 and not game.accepted, "geser memutar kamera, bukan aksi")
	game.player.position = game.npc.position + Vector3(0, 0, 1.2)
	_touch(game, true, 900)
	_touch(game, false, 900)
	_check(game.accepted, "ketuk = aksi")
	var rock: Dictionary = game.targets[4]
	game.player.position = rock.node.position + Vector3(0, 0, 1.2)
	game.cooldown = 0.0
	game.act()
	_check(rock.hp == 3 and game.player.tool.name == "beliung", "angkat beliung dulu")
	for i in 20:
		game._process(0.05)
	_check(rock.hp == 2, "kena saat hantaman")
	game.accepted = false
	for i in game.Character.OUTFITS.size():
		game.wear(i)
		game.player.animate(0.1, true)
	for i in game.QUESTS.size():
		var q: Array = game.QUESTS[i]
		_hit(game, game.npc.position)
		_check(game.accepted, "quest diterima")
		var done := 0
		for t in game.targets:
			if t.kind == q[0] and done < q[1]:
				for h in 3:
					_hit(game, t.node.position)
				done += 1
		_hit(game, game.npc.position)
		_check(game.quest == i + 1, "quest %d selesai" % i)
	print("TEST GAGAL" if failed else "TEST OK")
	quit(1 if failed else 0)

func _touch(game: Node3D, down: bool, x: float) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 1
	e.pressed = down
	e.position = Vector2(x, 300)
	game._input(e)

func _hit(game: Node3D, pos: Vector3) -> void:
	game.player.position = pos + Vector3(0, 0, 1.2)
	game.cooldown = 0.0
	game.act()
	for i in 20:
		game._process(0.05)
