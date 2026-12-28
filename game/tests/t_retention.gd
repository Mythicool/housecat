extends Bench
## BLIND=1 --auto=t_retention --mods=core,sim --fresh
## All disk fixtures belong to this run. Never point a test at the installed bank or a saved life.

func go() -> void:
	if not expect(World.is_test and World.sim != null and World.cat == null, "core and sim only"): return
	_banks()
	_media()


func _put(path: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if not f: return false
	var wrote := f.store_string("fixture")
	f.close()
	return wrote


func _banks() -> void:
	var temp := DirAccess.create_temp("housecat_retention")
	if not expect(temp != null and temp.make_dir_recursive("cache/sound") == OK, "temporary cache"): return
	var home := temp.get_current_dir()
	var dir := home.path_join("cache/sound/")
	var current := dir + "bank_000000000000.bin"
	var recent := dir + "bank_abcdef456789.bin"
	var other := ["bank_notes.bin", "bank_a1234567890g.bin", "bank_1234567890ab.bin.4_5.new", "bank_1234567890ab.program", "purr.bin"]
	var made := true
	for i in 9:
		made = _put(dir + "bank_%012d.bin" % i) and made
		made = _put(dir + "cat_%d.bin" % i) and made
	for f: String in other: made = _put(dir + f) and made
	if not expect(made, "temporary banks, writer, lookalikes and other cache"): return
	Bank._trim(recent, home)
	Bank._trim(dir + "bank_notes.bin", home)
	Bank._trim(current, home.path_join("other"))
	expect(DirAccess.get_files_at(dir).size() == 18 + other.size(), "missing, invalid or out-of-root current cannot evict")
	OS.delay_msec(1100) # file times count real seconds even in a fixed-step test
	if not expect(_put(recent), "newer fallback"): return
	var writing := dir + "bank_fedcba987654.bin"
	var staging := "%s.%d_%d.new" % [writing, OS.get_process_id(), OS.get_thread_caller_id()]
	var writer := FileAccess.open(staging, FileAccess.WRITE)
	if not expect(writer != null and writer.store_string("start"), "begin concurrent write"): return
	Bank._trim(current, home)
	writer.store_string("end")
	writer.close()
	var saved := DirAccess.rename_absolute(staging, writing) == OK
	expect(saved and FileAccess.get_file_as_string(writing) == "startend", "open writer can finish through pruning")
	expect(FileAccess.file_exists(current) and FileAccess.file_exists(recent) and DirAccess.get_files_at(dir).size() == 12 + other.size(), "old current and newest other bank survive")
	Bank._trim(writing, home)
	expect(FileAccess.file_exists(writing) and FileAccess.file_exists(recent) and not FileAccess.file_exists(current), "published bank and one older bank")
	var intact := true
	for f: String in other: intact = FileAccess.get_file_as_string(dir + f) == "fixture" and intact
	expect(intact, "lookalikes, .new and other sound files untouched")
	Keep.prune(dir + "cat_0.bin", "cat_")
	expect(DirAccess.get_files_at(dir).size() == 2 + 7 + other.size() and FileAccess.file_exists(dir + "cat_0.bin"), "other caches retain six older versions")


func _media() -> void:
	var main := World.main
	var args := World.args
	var keepers := (World.sim as Sim).keepers.duplicate()
	World.args = args.duplicate()
	World.cat = Node3D.new()
	add_child(World.cat)
	# Supply hostile names only after Sim has booted. No test save is read or written.
	for life: Variant in [null, "fix07", "", "1", "../album", "a/../../replay", "x\\..\\..\\album", "C:\\", "user://", "x".repeat(300)]:
		if life == null: World.args.erase("life")
		else: World.args.life = life
		var run := Node.new()
		add_child(run)
		World.main = run
		var album := Album.new()
		run.add_child(album)
		var cams := PetCams.new()
		run.add_child(cams)
		cams.set_process(false)
		var a := album._dir
		var b := cams._dir
		if not expect(not a.is_empty() and not b.is_empty() and a != b and not a.begins_with("user://") and not b.begins_with("user://"), "private media folders"):
			run.free()
			break
		var shot := album.add(Image.create(8, 8, false, Image.FORMAT_RGB8), "fixture")
		var film := Film.new()
		film.id = 1
		cams._keep(film, PackedByteArray([1, 2]))
		var peer := Node.new()
		add_child(peer)
		var other := PetCams.TestMedia.for_run(peer, "album")
		var c := other.path
		expect(c != a and other.claim(c + "shot_1.jpg") and _put(c + "shot_1.jpg"), "same life, separate concurrent owner")
		expect(not other.claim(a + "shot_1.jpg") and not other.claim(c + "../shot_1.jpg") and not other.claim(c + "film_1.jpg"), "cannot claim another path or kind")
		var restored := PetCams.TestMedia.for_run(run, "replay")
		album.unpack(album.pack())
		expect(not shot.is_empty() and album.shots.size() == 1 and restored.owns(cams.file_of(film)) and FileAccess.file_exists(cams.file_of(film)), "both keepers wrote to owned storage")
		run.free()
		expect(not DirAccess.dir_exists_absolute(a) and not DirAccess.dir_exists_absolute(b) and FileAccess.file_exists(c + "shot_1.jpg"), "run exits without touching the other run")
		peer.free()
		expect(not DirAccess.dir_exists_absolute(c), "peer removes its own folder")
	World.main = main
	World.args = args
	(World.sim as Sim).keepers = keepers
	World.cat.free()
	World.cat = null
	var owner := Node.new()
	add_child(owner)
	var store := PetCams.TestMedia.for_run(owner, "album")
	var path := store.path
	if expect(not path.is_empty() and _put(path + "shot_1.jpg"), "pre-existing file fixture"):
		expect(not store.claim(path + "shot_1.jpg"), "refuse to overwrite an unowned JPEG")
		store.clear()
		owner.free()
		expect(FileAccess.get_file_as_string(path + "shot_1.jpg") == "fixture", "reset and exit preserve unowned data")
		DirAccess.remove_absolute(path + "shot_1.jpg")
		DirAccess.remove_absolute(path.trim_suffix("/"))
