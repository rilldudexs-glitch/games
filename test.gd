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

func _hit(game: Node3D, pos: Vector3) -> void:
	game.player.position = pos + Vector3(0, 0, 1.2)
	game.cooldown = 0.0
	game.act()
