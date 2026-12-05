extends Node2D

const Player = preload("res://player.gd")
const Joystick = preload("res://joystick.gd")
const AttackButton = preload("res://attack_button.gd")
const Enemy = preload("res://enemy.gd")

const MAX_ENEMIES := 6
const SPAWN_EVERY := 3.0

var _player
var _spawn_timer := 0.0


func _ready() -> void:
	_player = Player.new()
	_player.position = Vector2(640, 360)
	_player.died.connect(_on_player_died)
	add_child(_player)

	var layer := CanvasLayer.new()
	add_child(layer)

	var joystick := Joystick.new()
	layer.add_child(joystick)
	_player.joystick = joystick

	var button := AttackButton.new()
	layer.add_child(button)
	button.pressed.connect(_player.attack)

	for i in 3:
		_spawn_enemy()


func _process(delta: float) -> void:
	_spawn_timer += delta
	if _spawn_timer >= SPAWN_EVERY:
		_spawn_timer = 0.0
		if get_tree().get_nodes_in_group("enemies").size() < MAX_ENEMIES:
			_spawn_enemy()


func _spawn_enemy() -> void:
	var enemy := Enemy.new()
	enemy.target = _player
	var pos := Vector2.ZERO
	match randi() % 4:
		0:
			pos = Vector2(randf_range(40, 1240), 40)
		1:
			pos = Vector2(randf_range(40, 1240), 680)
		2:
			pos = Vector2(40, randf_range(40, 680))
		_:
			pos = Vector2(1240, randf_range(40, 680))
	enemy.position = pos
	add_child(enemy)


func _on_player_died() -> void:
	# Mati = mulai ulang
	get_tree().reload_current_scene.call_deferred()


func _draw() -> void:
	# Arena sederhana
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.16, 0.18, 0.22))
	draw_rect(Rect2(0, 0, 1280, 720), Color(1, 1, 1, 0.3), false, 4.0)
