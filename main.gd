extends Node2D

const Player = preload("res://player.gd")
const Joystick = preload("res://joystick.gd")


func _ready() -> void:
	var player := Player.new()
	player.position = Vector2(640, 360)
	add_child(player)

	var layer := CanvasLayer.new()
	add_child(layer)

	var joystick := Joystick.new()
	layer.add_child(joystick)
	player.joystick = joystick


func _draw() -> void:
	# Arena sederhana
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.16, 0.18, 0.22))
	draw_rect(Rect2(0, 0, 1280, 720), Color(1, 1, 1, 0.3), false, 4.0)
