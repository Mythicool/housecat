extends "res://src/main.gd"
## Starts the game with the second place in it. res://under.tscn uses this file, main.tscn starts the game without the place.
## It asks nothing of main.gd but that _boot() builds the game: that file changes often.

const Boot := preload("res://src/under/boot.gd")


func _boot() -> void:
	await super()
	for s: Dictionary in Boot.steps(): await s.run.call()
