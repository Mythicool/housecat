class_name Keep
extends RefCounted
## Writes files of user://cache. Several programs share them (tests of all sessions, the finished game), and any of them can end in the middle.
## So a file is written under a name of its own and gets its real name when it is whole. Nobody ever reads half a file.
##   Keep.write(file, func(f: FileAccess) -> void: f.store_var(v))

const OTHERS := 6           ## so many files of other versions stay

## Any thread. False when it could not be written, for example on a full disk: then there is no file, and the next start makes it again.
static func write(file: String, fill: Callable, squeezed := false) -> bool:
	if not _can_make(): return false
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


## Removes older files with the same beginning and the same end, but not this one and not the six newest others:
## tests of different versions run side by side, and each of them would throw away the files of the others. With two, four sessions on one computer took each other's cat away.
static func only(file: String, beginning: String) -> void:
	if not _can_make(): return
	var dir := file.get_base_dir()
	var old: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".new") and f.begins_with(beginning) and Time.get_unix_time_from_system() - FileAccess.get_modified_time(dir.path_join(f)) > 600.0: DirAccess.remove_absolute(dir.path_join(f))      # of a game that was ended while it wrote
		if f != file.get_file() and f.begins_with(beginning) and f.get_extension() == file.get_extension(): old.append(dir.path_join(f))
	if old.size() <= OTHERS: return
	old.sort_custom(func(a: String, b: String) -> bool: return FileAccess.get_modified_time(a) > FileAccess.get_modified_time(b))
	for i in range(OTHERS, old.size()): DirAccess.remove_absolute(old[i])


## Without a graphics card (a test without a window, or with OpenGL) the makers of shapes give nothing. An empty cat in the cache is loaded by every later start, also by the game of the user.
static func _can_make() -> bool: return OS.has_feature("web") or RenderingServer.get_rendering_device() != null
