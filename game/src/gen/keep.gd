class_name Keep
extends RefCounted
## Writes files of user://cache. Several programs share them (tests of all sessions, the finished game), and any of them can end in the middle.
## So a file is written under a name of its own and gets its real name when it is whole. Nobody ever reads half a file.
##   Keep.write(file, func(f: FileAccess) -> void: f.store_var(v))

const OTHERS := 6           ## so many files of other versions stay

## Full releases can carry the original outputs of the procedural makers.
## Match their exact versioned names. All writes still go to user://, so an
## ordinary source run or a new recipe uses the usual local cache and maker.
static func source(file: String) -> String:
	if OS.has_feature("housecat_baked") and file.begins_with("user://cache/"):
		var packed := "res://baked/" + file.trim_prefix("user://cache/")
		if FileAccess.file_exists(packed): return packed
	return file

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


## Keeps this version and, by default, the six newest others with the same beginning and end:
## tests of different versions run side by side, and each of them would throw away the files of the others. With two, four sessions on one computer took each other's cat away.
static func only(file: String, beginning: String) -> void:
	if not _can_make(): return
	prune(file, beginning)


## A stricter pattern applies to the whole scan, including temporary files.
static func prune(file: String, beginning: String, others := OTHERS, pattern: RegEx = null) -> void:
	var dir := file.get_base_dir()
	var current := file.get_file()
	var folder := DirAccess.open(dir)
	if folder == null or others < 0: return
	if pattern and (not pattern.search(current) or folder.is_link(current) or not folder.file_exists(current)): return
	var old: Array[String] = []
	for f in folder.get_files():
		if not f.begins_with(beginning) or f == current: continue
		if pattern and (not pattern.search(f) or folder.is_link(f)): continue
		if f.ends_with(".new") and Time.get_unix_time_from_system() - FileAccess.get_modified_time(dir.path_join(f)) > 600.0: DirAccess.remove_absolute(dir.path_join(f))      # of a game that was ended while it wrote
		if f.get_extension() == file.get_extension(): old.append(dir.path_join(f))
	if old.size() <= others: return
	# Sort a snapshot. A writer can publish a replacement while this list is being sorted.
	var modified := {}
	for path in old: modified[path] = FileAccess.get_modified_time(path)
	old.sort_custom(func(a: String, b: String) -> bool: return modified[a] > modified[b])
	for i in range(others, old.size()):
		var path := old[i]
		if pattern and (folder.is_link(path.get_file()) or FileAccess.get_modified_time(path) != modified[path]): continue
		DirAccess.remove_absolute(path)


## Without a graphics card (a test without a window, or with OpenGL) the makers of shapes give nothing. An empty cat in the cache is loaded by every later start, also by the game of the user.
static func _can_make() -> bool: return OS.has_feature("web") or RenderingServer.get_rendering_device() != null
