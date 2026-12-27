extends "res://src/under/start.gd"
## Starts the game with both other places in it, the Under and the Depot. res://depot.tscn uses this file.
## --mods=core,gen,house,props,cat loads half a game without them, add ,under or ,depot for one of them.

const DepotBoot := preload("res://src/depot/boot.gd")


const NAME := "Housecat The Depot"             ## the program that starts this scene, and with it the folder of its lives. An older program would throw away what it does not know


func _ready() -> void:
	if not OS.has_feature("editor"):
		World.read_args()
		var folder := OS.get_user_data_dir()
		if not World.is_test and folder.get_file() == NAME and take_over(folder.get_base_dir(), folder): Cfg._ready()          # it has read its defaults already
	await super()


## The first start of this program: the life of the program with the Under goes on here, or else that of the house. The old one stays as it is.
static func take_over(all: String, folder: String) -> bool:
	return inherit_life(all.path_join("Housecat The Under"), folder) or inherit_life(all.path_join("Housecat"), folder)


func _with_the_under() -> void:
	super()
	var wanted := World.arg("mods")
	if wanted != "" and not wanted.split(",").has("depot"): return
	for s: Dictionary in DepotBoot.steps(): s.run.call()
