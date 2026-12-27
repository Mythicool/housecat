extends "res://src/under/start.gd"
## Starts the game with both other places in it, the Under and the Depot. res://depot.tscn uses this file.
## --mods=core,gen,house,props,cat loads half a game without them, add ,under or ,depot for one of them.

const DepotBoot := preload("res://src/depot/boot.gd")


func _with_the_under() -> void:
	super()
	var wanted := World.arg("mods")
	if wanted != "" and not wanted.split(",").has("depot"): return
	for s: Dictionary in DepotBoot.steps(): s.run.call()
