extends "res://src/main.gd"
## Starts the game with the second place in it. res://under.tscn uses this file, main.tscn starts the game without the place.
## It asks nothing of main.gd but the signal World.booted, because that file changes often. The signal comes before a test begins, and the step below builds nothing.
## --mods=core,gen,house,props,cat loads half a game without the place, --mods=core,gen,house,props,cat,under loads it too.

const Boot := preload("res://src/under/boot.gd")


func _ready() -> void:
	if not OS.has_feature("editor"):
		World.read_args()
		var folder := OS.get_user_data_dir()
		if not World.is_test and folder.get_file() == "Housecat The Under":
			if inherit_life(folder.get_base_dir().path_join("Housecat"), folder):
				# Cfg is an autoload and has already read its defaults. Reload before boot.
				Cfg._ready()
	World.booted.connect(_with_the_under, CONNECT_ONE_SHOT)
	await super()


## Only the new program's first start. Never consume, rename or rewrite the original.
## A recovery file also counts as an existing life. Settings can be newer than the save.
static func inherit_life(source: String, target: String) -> bool:
	for name_ in ["life.json", "life_new.json", "life_before.json", "life_writing.json"]:
		if FileAccess.file_exists(target.path_join(name_)): return false
	var original := source.path_join("life.json")
	if Save._read(original).is_empty(): return false
	var temp := target.path_join("life_new.json")
	if DirAccess.copy_absolute(original, temp) != OK: return false
	if Save._read(temp).is_empty(): return false
	if DirAccess.rename_absolute(temp, target.path_join("life.json")) != OK: return false
	var settings := source.path_join("settings.cfg")
	var local := target.path_join("settings.cfg")
	if not FileAccess.file_exists(local) and ConfigFile.new().load(settings) == OK:
		return DirAccess.copy_absolute(settings, local) == OK
	return true


func _with_the_under() -> void:
	var wanted := World.arg("mods")
	if wanted != "" and not wanted.split(",").has("under"): return
	for s: Dictionary in Boot.steps(): s.run.call()
