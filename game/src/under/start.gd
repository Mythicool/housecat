extends "res://src/main.gd"
## Starts the game with the second place in it. res://under.tscn uses this file, main.tscn starts the game without the place.
## It asks nothing of main.gd but the signal World.booted, because that file changes often. The signal comes before a test begins, and the step below builds nothing.
## --mods=core,gen,house,props,cat loads half a game without the place, --mods=core,gen,house,props,cat,under loads it too.

const Boot := preload("res://src/under/boot.gd")


func _ready() -> void:
	World.booted.connect(_with_the_under, CONNECT_ONE_SHOT)
	await super()


func _with_the_under() -> void:
	var wanted := World.arg("mods")
	if wanted != "" and not wanted.split(",").has("under"): return
	for s: Dictionary in Boot.steps(): s.run.call()
