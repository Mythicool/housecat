class_name Save
extends RefCounted
## The life of the cat in one file, user://life.json. It is written under another name first and then renamed, and the version before stays as life_before.json. So there is always one whole file.

const FILE := "user://life.json"
const VERSION := 1

static var file := FILE          ## tests use their own, --life=name too


static func write(life: Dictionary) -> bool:
	life["version"] = VERSION
	var fresh := file.trim_suffix(".json") + "_new.json"
	var f := FileAccess.open(fresh, FileAccess.WRITE)
	if f == null: return false
	f.store_string(JSON.stringify(life, "\t"))
	f.flush()
	var ok := f.get_error() == OK
	f.close()
	if not ok or _read(fresh).is_empty(): return false
	var dir := DirAccess.open("user://")
	var before := file.trim_suffix(".json") + "_before.json"
	if FileAccess.file_exists(file) and not _read(file).is_empty():
		if FileAccess.file_exists(before): dir.remove(before)
		dir.rename(file, before)
	elif FileAccess.file_exists(file): dir.remove(file)
	return dir.rename(fresh, file) == OK


## {} when there is no life yet.
static func read() -> Dictionary:
	for f: String in [file, file.trim_suffix(".json") + "_new.json", file.trim_suffix(".json") + "_before.json"]:
		var d := _read(f)
		if not d.is_empty(): return d
	return {}


static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(path)) != OK or not j.data is Dictionary: return {}
	return j.data if int(j.data.get("version", 0)) == VERSION else {}


static func erase() -> void:
	var dir := DirAccess.open("user://")
	for f: String in [file, file.trim_suffix(".json") + "_new.json", file.trim_suffix(".json") + "_before.json"]:
		if FileAccess.file_exists(f): dir.remove(f)
