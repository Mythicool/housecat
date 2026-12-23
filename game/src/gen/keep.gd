class_name Keep
extends RefCounted
## Writes files of user://cache. Several programs share them (tests of all sessions, the finished game), and any of them can end in the middle.
## So a file is written under a name of its own and gets its real name when it is whole. Nobody ever reads half a file.
##   Keep.write(file, func(f: FileAccess) -> void: f.store_var(v))

## Any thread. False when it could not be written, for example on a full disk: then there is no file, and the next start makes it again.
static func write(file: String, fill: Callable, squeezed := false) -> bool:
	DirAccess.make_dir_recursive_absolute(file.get_base_dir())
	var own := "%s.%d_%d.new" % [file, OS.get_process_id(), OS.get_thread_caller_id()]
	var f := FileAccess.open_compressed(own, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD) if squeezed else FileAccess.open(own, FileAccess.WRITE)
	if f == null: return false
	fill.call(f)
	var whole := f.get_error() == OK
	f.close()
	if whole and DirAccess.rename_absolute(own, file) == OK: return true
	DirAccess.remove_absolute(own)             # somebody reads the same file just now, or the disk is full
	return false


## Removes older files with the same beginning and the same end, but not this one.
static func only(file: String, beginning: String) -> void:
	var dir := file.get_base_dir()
	for old in DirAccess.get_files_at(dir):
		if old != file.get_file() and old.begins_with(beginning) and old.get_extension() == file.get_extension(): DirAccess.remove_absolute(dir.path_join(old))
