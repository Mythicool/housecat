extends "res://src/under/start.gd"
## Starts the game with both other places in it, the Under and the Depot. res://depot.tscn uses this file.
## --mods=core,gen,house,props,cat loads half a game without them, add ,under or ,depot for one of them.

const DepotBoot := preload("res://src/depot/boot.gd")


const NAME := "Housecat The Depot"             ## the program that starts this scene, and with it the folder of its lives. An older program would throw away what it does not know
var _parts_reader: Thread
var _part_scripts: Array[GDScript] = []
var _installed := false


func _ready() -> void:
	if not OS.has_feature("editor"):
		World.read_args()
		var folder := OS.get_user_data_dir()
		if not World.is_test and folder.get_file() == NAME and take_over(folder.get_base_dir(), folder): Cfg._ready()          # it has read its defaults already
	await super()


## First loads in pool jobs can leave zero-reference objects on exit in
## Godot 4.7.2. Use one joined reader while the house is built. Hold the
## scripts for discovery in both halls. Nodes still start on the main thread.
func _collect() -> Array[Dictionary]:
	var steps := await super()
	var mods := World.arg("mods")
	var selected := mods.split(",")
	var folders := PackedStringArray()
	if mods == "" or selected.has("under"):
		folders.append("res://src/under/parts")
		folders.append("res://src/under/spire")
	if mods == "" or selected.has("depot"):
		folders.append(DepotBoot.Depot.PARTS)
	if folders.is_empty(): return steps
	var paths := PackedStringArray()
	for folder in folders:
		for file in ResourceLoader.list_directory(folder):
			if file.ends_with(".gd"): paths.append(folder.path_join(file))
	_parts_reader = Thread.new()
	if _parts_reader.start(_read_scripts.bind(paths), Thread.PRIORITY_LOW) == OK:
		steps.append({"at": 1000, "name": "Checking the post", "run": _finish_reading})
	else:
		_parts_reader = null
		_part_scripts = _read_scripts(paths)
	# The ordinary entrance timers begin construction two and three seconds
	# into the menu. In the full release, finish both before accepting input
	# so the first steps out of bed never race a new room or shader.
	if mods == "" and OS.has_feature("housecat_baked") and RenderingServer.get_rendering_device():
		steps.append({"at": 1001, "name": "Looking under the sofa", "run": _prepare_under})
		steps.append({"at": 1002, "name": "Sorting the parcels", "run": _prepare_depot})
	return steps


func _prepare_under() -> void:
	_with_the_under()
	await World.stage.get_node(^"Under").call(&"build", true)


func _prepare_depot() -> void:
	await World.stage.get_node(^"Depot").call(&"build", true)


func _finish_reading() -> void:
	while _parts_reader.is_alive(): await get_tree().process_frame
	_part_scripts = _parts_reader.wait_to_finish()
	_parts_reader = null


func _exit_tree() -> void:
	if _parts_reader and _parts_reader.is_started(): _parts_reader.wait_to_finish()
	super()


## The first start of this program: the life of the program with the Under goes on here, or else that of the house. The old one stays as it is.
static func take_over(all: String, folder: String) -> bool:
	return inherit_life(all.path_join("Housecat The Under"), folder) or inherit_life(all.path_join("Housecat"), folder)


func _with_the_under() -> void:
	if _installed: return
	_installed = true
	super()
	var wanted := World.arg("mods")
	if wanted != "" and not wanted.split(",").has("depot"): return
	for s: Dictionary in DepotBoot.steps(): s.run.call()
