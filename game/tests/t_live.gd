extends Bench
## A bench that stays open (tools/live.sh). It runs small GDScript pieces inside the open game, so a look can be tuned without loading again.
## In a piece: t is this bench (t.look, t.snap, t.sheet, t.say, t.fresh, t.wait, t.perf). World, Bus, Cfg work as usual.
var out := PackedStringArray()

func say(s: Variant) -> void: out.append(str(s))

## Reads changed shaders and scripts again. Give paths without res://, for example "shaders/fur.gdshader" or "src/cat/cat_motion.gd".
func fresh(paths: Array) -> void:
	for p: String in paths:
		var r := "res://" + p
		var text := FileAccess.get_file_as_string(r)
		var res: Resource = load(r)
		if res is Shader or res is ShaderInclude: res.set("code", text)
		elif res is GDScript:
			res.source_code = text
			say("%s: %s" % [p, error_string(res.reload(true))])

# A speed test can take the place after live.sh sends a piece. Check again before consuming it.
func _quiet_elsewhere(quiet: String, owner: String, cmd: String) -> bool:
	if not DirAccess.dir_exists_absolute(quiet): return false
	var win_file := FileAccess.open(quiet.path_join("win"), FileAccess.READ)
	var pid_file := FileAccess.open(quiet.path_join("pid"), FileAccess.READ)
	if not win_file or not pid_file: return true      # the queue may still be writing the place
	var slot := pid_file.get_line().strip_edges() + " " + win_file.get_line().strip_edges()
	if slot == owner: return false
	# live.sh can also confirm that this particular holder died. Leave cleanup to the queue.
	var piece := FileAccess.open(cmd, FileAccess.READ)
	return not piece or piece.get_line() != "# stale quiet " + slot

func go() -> void:
	_write("ready")
	print("live")
	var cmd := dir.path_join("cmd.gd")
	var turns := OS.get_environment("TURNS_DIR")
	if turns.is_empty(): turns = ProjectSettings.globalize_path("res://").path_join("../shots/.turns").simplify_path()
	var quiet := turns.path_join("quiet")
	var owner := World.arg("quiet-owner")
	var rest := float(World.arg("rest", "300"))
	var last := Time.get_ticks_msec()
	while true:
		await get_tree().process_frame
		if not FileAccess.file_exists(cmd) or _quiet_elsewhere(quiet, owner, cmd):
			var idle := (Time.get_ticks_msec() - last) / 1000.0
			if idle > 2.0:                                       # nobody looks, so leave the computer to the others
				Engine.max_fps = 5
				OS.delay_msec(150)                               # with --fixed-fps the limit above does nothing, and a resting bench took a whole core from every speed test
			if idle > rest:
				print("closed after %d s without a piece" % rest)
				return
			continue
		Engine.max_fps = 60
		var s := GDScript.new()
		s.source_code = FileAccess.get_file_as_string(cmd)
		if not s.source_code.contains("func run"): continue      # the file is still being written
		DirAccess.remove_absolute(cmd)
		out.clear()
		var e := s.reload()
		if e != OK: say("the piece has a mistake: " + error_string(e))
		else: await s.new().run(self)
		_write("\n".join(out))
		last = Time.get_ticks_msec()

func _write(text: String) -> void:
	var f := FileAccess.open(dir.path_join("out.tmp"), FileAccess.WRITE)
	f.store_string(text)
	f.close()
	DirAccess.rename_absolute(dir.path_join("out.tmp"), dir.path_join("out.txt"))
