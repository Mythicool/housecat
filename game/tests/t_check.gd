extends Bench
## Loads every script once, so all mistakes show up in one quick run (tools/check.sh). Shaders are only checked in a run with a window.
func go() -> void:
	var list := PackedStringArray()
	_find("res://", list)
	for p in list:
		var s := load(p) as GDScript
		if s == null or not s.can_instantiate() and not s.is_abstract(): expect(false, p)
	print("  checked ", list.size(), " scripts")

func _find(at: String, list: PackedStringArray) -> void:
	for f in DirAccess.get_files_at(at):
		if f.ends_with(".gd"): list.append(at.path_join(f))
	for d in DirAccess.get_directories_at(at):
		if not d.begins_with("."): _find(at.path_join(d), list)
