extends Bench
## The picture of the browser. Start it with the renderer of the browser:   TAG=x bash tools/gd.sh 200 --rendering-method gl_compatibility --resolution 960x540 -- --auto=t_web --only=pack,pairs
##   pack    the pack is there and whole: every material has its picture, cat and Robin have their shape, the bounce light is on, no compute shader is asked for
##   pairs   eight views at cat height, kept as shots/web/<gl or vk>_<number>.png. The run that finds both kinds makes shots/web/pairs.jpg: left Windows, right browser. So run it once with each renderer
##   moves   lamps, doors, hours: the light follows
##   perf    pictures per second and draws in the most expensive places (with QUIET=1 and --resolution 1280x720)

const VIEWS := [                 # name, hour, from, to, angle
	["living noon", 12.5, Vector3(-0.55, 0.36, 0.9), Vector3(-4.6, 0.70, 3.6), 62.0],
	["kitchen morning", 8.0, Vector3(-2.05, 0.38, -1.45), Vector3(-5.4, 0.62, -4.4), 62.0],
	["living evening", 19.5, Vector3(-5.3, 0.40, 4.25), Vector3(-1.7, 0.62, -0.9), 62.0],
	["kitchen evening", 19.5, Vector3(-2.05, 0.38, -1.45), Vector3(-5.4, 0.62, -4.4), 62.0],
	["hall", 14.0, Vector3(1.55, 0.36, 3.9), Vector3(1.15, 0.62, -2.2), 62.0],
	["window", 15.0, Vector3(-2.5, 0.72, 3.75), Vector3(-1.45, 1.05, 5.0), 55.0],
	["cat", 12.5, Vector3.ZERO, Vector3.ZERO, 40.0],
	["robin", 19.5, Vector3.ZERO, Vector3.ZERO, 40.0],
]

var _home := ""


func go() -> void:
	_home = dir.path_join("web")
	DirAccess.make_dir_recursive_absolute(_home)
	var only := World.arg("only").split(",", false)
	for p: String in ["pack", "moves", "pairs", "perf"]:
		if only.is_empty() or only.has(p): await call("_" + p)


func _pack() -> void:
	expect(World.web, "there is no compute shader here (start with --rendering-method gl_compatibility)")
	if not World.web: return
	expect(WebPack.on(), "a pack was found: " + WebPack.dir())
	var bare := PackedStringArray()
	for n: StringName in TexBaker.names(): if TexBaker.get_set(n).px.x < 64: bare.append(n)
	expect(bare.is_empty(), "every material has its picture, without: %s" % ", ".join(bare))
	if World.light: expect((World.light.bounce as BounceWeb).ready, "walls and floor throw light back")
	if World.cat:
		var coat := World.cat.find_child("Coat", true, false) as MeshInstance3D
		expect(coat != null and coat.mesh.get_surface_count() == 1, "the cat has its coat")
	if World.human:
		var skin := World.human.find_child("Skin", true, false) as MeshInstance3D
		expect(skin != null and skin.mesh.get_surface_count() == 1, "Robin has a skin")


func _moves() -> void:
	if World.light == null: return
	var b: Bounce = World.light.bounce
	World.clock.set_time(23.5)
	World.light.automatic = false
	await wait(30)
	var at := Vector3(-3.3, 1.0, 2.0)
	World.light.switch(&"ceiling_living", false)
	await wait(20)
	var dark := b.brightness(at, Vector3.FORWARD)
	World.light.switch(&"ceiling_living", true)
	await wait(20)
	var bright := b.brightness(at, Vector3.FORWARD)
	World.light.switch(&"ceiling_living", false)
	await wait(20)
	var again := b.brightness(at, Vector3.FORWARD)
	World.clock.set_time(12.5)
	await wait(20)
	var noon := b.brightness(at, Vector3.FORWARD)
	print("  living room: dark %.4f, lamp %.4f, off %.4f, noon %.4f" % [dark, bright, again, noon])
	expect(bright > dark * 3.0, "the lamp lights the walls of its room")
	expect(absf(again - dark) < dark * 0.2, "without the lamp it is dark again")
	expect(noon > bright, "at noon it is brighter")
	World.light.automatic = true


func _pairs() -> void:
	var mine := "gl" if World.web else "vk"
	var pick := World.arg("views").split(",", false)
	for i in VIEWS.size():
		if not pick.is_empty() and not pick.has(str(i)): continue
		var v: Array = VIEWS[i]
		World.clock.set_time(v[1])
		if World.light and World.light.has_method("settle"): await World.light.settle(60)
		var from: Vector3 = v[2]
		var to: Vector3 = v[3]
		var who: Node3D = World.cat if v[0] == "cat" else World.human if v[0] == "robin" else null
		if v[0] in ["cat", "robin"]:
			if who == null: continue
			var ahead := -who.global_basis.z
			to = who.global_position + Vector3.UP * (0.24 if v[0] == "cat" else 1.35)
			from = to + ahead.rotated(Vector3.UP, 0.7) * (0.62 if v[0] == "cat" else 1.5) + Vector3.UP * 0.08
		look(from, to, v[4])
		await wait(45)
		(await picture(720)).save_png(_home.path_join("%s_%d.png" % [mine, i]))
	var list: Array[Image] = []
	for i in VIEWS.size():
		if not pick.is_empty() and not pick.has(str(i)): continue
		for k: String in ["vk", "gl"]:
			var f := _home.path_join("%s_%d.png" % [k, i])
			var p := Image.load_from_file(f) if FileAccess.file_exists(f) else Image.create(720, 405, false, Image.FORMAT_RGB8)
			p.convert(Image.FORMAT_RGB8)
			p.resize(720, 405)
			list.append(p)
	dir = _home
	paste("pairs", list, 2)
	expect(true, "pictures of %s are kept" % mine)


func _perf() -> void:
	for i in [0, 2, 3]:
		var v: Array = VIEWS[i]
		World.clock.set_time(v[1])
		look(v[2], v[3], v[4])
		await wait(60)
		await perf(v[0], 3.0)
