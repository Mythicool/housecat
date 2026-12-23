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

func go() -> void:
	_write("ready")
	print("live")
	var cmd := dir.path_join("cmd.gd")
	while true:
		await get_tree().process_frame
		if not FileAccess.file_exists(cmd): continue
		var s := GDScript.new()
		s.source_code = FileAccess.get_file_as_string(cmd)
		if not s.source_code.contains("func run"): continue      # the file is still being written
		DirAccess.remove_absolute(cmd)
		out.clear()
		var e := s.reload()
		if e != OK: say("the piece has a mistake: " + error_string(e))
		else: await s.new().run(self)
		_write("\n".join(out))

func _write(text: String) -> void:
	var f := FileAccess.open(dir.path_join("out.tmp"), FileAccess.WRITE)
	f.store_string(text)
	f.close()
	DirAccess.rename_absolute(dir.path_join("out.tmp"), dir.path_join("out.txt"))
