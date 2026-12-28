extends "res://src/main.gd"
## Starts the game with the second place in it. res://under.tscn uses this file, main.tscn starts the game without the place.
## It asks nothing of main.gd but the signal World.booted, because that file changes often. The signal comes before a test begins, and the step below builds nothing.
## --mods=core,gen,house,props,cat loads half a game without the place, --mods=core,gen,house,props,cat,under loads it too.

const Boot := preload("res://src/under/boot.gd")
const Reader := preload("res://src/under/reader.gd")
const OWN := "Housecat The Under"          ## this name gives the program a folder of its own for lives and settings
const DOOR := 47261                        ## only on this computer: the first copy listens here and says its name to whoever knocks

static var _door: TCPServer
static var _guest: StreamPeerTCP


func _ready() -> void:
	World.read_args()
	if not World.is_test:
		if is_second(DOOR):
			OS.alert("Housecat The Under is open already. Two copies would write over each other's life.", OWN)
			get_tree().quit()
			return
		keep_the_door(self)
		# Started from source the project has the name of the normal game, and that one throws away what it does not know in a life.
		var at_home := OS.get_user_data_dir().get_file() == OWN
		if not at_home:
			ProjectSettings.set_setting("application/config/name", OWN)
			DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir())
		var folder := OS.get_user_data_dir()
		if inherit_life(folder.get_base_dir().path_join("Housecat"), folder) or not at_home:
			# Cfg is an autoload and has read its settings already, before the copy or in the other folder. The signal is for the volumes.
			Cfg._ready()
			Cfg.changed.emit("audio/master")
	_calm_the_card()
	if _wants_the_place():
		Reader.begin(self)
		tree_exiting.connect(Reader.end)
		tree_exited.connect(func() -> void: TexBaker.close())          # the module gen collects its texture jobs only after its first step. Whoever closes the window before that would leave ours behind, and the program did not end
	World.booted.connect(_with_the_under, CONNECT_ONE_SHOT)
	await super()


## Both values are read anew by the engine while it runs, so they can be set here and the project file of the normal game stays as it is.
func _calm_the_card() -> void:
	# The engine stores its growing collection of graphics programs in the middle of play, and the picture stops for 0.1 s and more each time. At the end it stores it in any case.
	ProjectSettings.set_setting("rendering/rendering_device/pipeline_cache/save_chunk_size_mb", 4096.0)
	# It prepares materials for the smoothing that stands in the project, not for the one of the window (quality.gd). Each was finished only at its first sight.
	var level: Dictionary = Quality.LEVELS[clampi(int(Cfg.v("video/quality")), 0, 3)]
	var part: float = Cfg.v("video/render_scale")
	if part <= 0.0: part = level.scale
	ProjectSettings.set_setting("rendering/anti_aliasing/quality/msaa_3d", Viewport.MSAA_2X if part < 0.99 else int(level.msaa))


## True when another copy of this program answers. A port that somebody else uses or blocks must keep nobody from playing.
static func is_second(port: int) -> bool:
	_door = TCPServer.new()
	if _door.listen(port, "127.0.0.1") == OK: return false
	_door = null
	var knock := StreamPeerTCP.new()
	if knock.connect_to_host("127.0.0.1", port) != OK: return false
	var until := Time.get_ticks_msec() + 1200
	while Time.get_ticks_msec() < until:
		knock.poll()
		if knock.get_status() == StreamPeerTCP.STATUS_ERROR or knock.get_status() == StreamPeerTCP.STATUS_NONE: return false
		if knock.get_status() == StreamPeerTCP.STATUS_CONNECTED and knock.get_available_bytes() >= OWN.length(): return knock.get_utf8_string(OWN.length()) == OWN
		OS.delay_msec(10)
	return false


static func keep_the_door(host: Node) -> void:
	if _door == null: return
	var t := Timer.new()
	t.name = "Door"
	t.wait_time = 0.2
	t.autostart = true
	t.ignore_time_scale = true
	t.process_mode = Node.PROCESS_MODE_ALWAYS          # the game rests in the background
	t.timeout.connect(answer)
	t.tree_exiting.connect(func() -> void:          # not later: at the very end of the program there is no network any more
		if _door: _door.stop()
		_door = null
		_guest = null)
	host.add_child(t)


static func answer() -> void:
	while _door and _door.is_connection_available():
		_guest = _door.take_connection()          # kept until the next one comes, or the words are gone with it
		_guest.put_data(OWN.to_utf8_buffer())


## Only the new program's first start. Never consume, rename or rewrite the original.
## Any local save or recovery file takes precedence. The result tracks the life alone.
static func inherit_life(source: String, target: String) -> bool:
	var folder := DirAccess.open(target)
	if folder == null or _has_life(folder): return false
	# Same order as Save.read(), restricted to whole files we can copy unchanged.
	for name_: String in ["life.json", "life_new.json", "life_before.json"]:
		var original := source.path_join(name_)
		if Save._read(original).is_empty(): continue
		_import_pictures(source, folder)          # before the life: at its first save it forgets pictures that are not there
		if not _import_file(original, folder, "life.json"): return false
		var settings := source.path_join("settings.cfg")
		if not _occupied(folder, "settings.cfg") and FileAccess.file_exists(settings):
			_import_file(settings, folder, "settings.cfg")
		return true
	return false


## The pictures and the films of the pet cameras. One that cannot be copied must not cost the life.
static func _import_pictures(source: String, folder: DirAccess) -> void:
	for sub: String in ["album", "replay"]:
		var from := source.path_join(sub)
		var to := folder.get_current_dir().path_join(sub)
		if not DirAccess.dir_exists_absolute(from) or DirAccess.make_dir_recursive_absolute(to) != OK: continue
		for f in DirAccess.get_files_at(from):
			if not FileAccess.file_exists(to.path_join(f)): DirAccess.copy_absolute(from.path_join(f), to.path_join(f))


static func _occupied(folder: DirAccess, name_: String) -> bool:
	return folder.file_exists(name_) or folder.dir_exists(name_) or folder.is_link(name_)


static func _has_life(folder: DirAccess) -> bool:
	for name_: String in ["life.json", "life_new.json", "life_before.json", "life_writing.json"]:
		if _occupied(folder, name_): return true
	return false


## A failed or interrupted copy must never become a save slot or a live settings file.
static func _import_temp(name_: String) -> String:
	return "%s.%d_%d.import" % [name_, OS.get_process_id(), OS.get_thread_caller_id()]


static func _import_file(original: String, folder: DirAccess, name_: String) -> bool:
	var temp := _import_temp(name_)
	if folder.dir_exists(temp): return false
	# The OS can reuse a previous process's IDs after a crash.
	if folder.file_exists(temp): temp += ".%d" % Time.get_ticks_usec()
	if _occupied(folder, temp): return false
	var path := folder.get_current_dir().path_join(temp)
	var digest := FileAccess.get_sha256(original)
	if digest.is_empty(): return false
	# A shortened settings file can still parse successfully. Check every byte.
	var whole := DirAccess.copy_absolute(original, path) == OK and FileAccess.get_sha256(path) == digest
	if whole:
		if name_ == "life.json":
			whole = not Save._read(path).is_empty() and not _has_life(folder)
		else:
			whole = ConfigFile.new().load(path) == OK and not _occupied(folder, name_)
	if whole and folder.rename(temp, name_) == OK: return true
	if folder.file_exists(temp): folder.remove(temp)
	return false


static func _wants_the_place() -> bool:
	var wanted := World.arg("mods")
	return wanted == "" or wanted.split(",").has("under")


func _with_the_under() -> void:
	if not _wants_the_place(): return
	for s: Dictionary in Boot.steps(): s.run.call()
