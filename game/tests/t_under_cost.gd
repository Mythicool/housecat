extends "res://tests/under_bench.gd"
## What the light of the hall costs the graphics card. It needs a window, and numbers only count when nobody else plays:
##   QUIET=1 TAG=light bash tools/gd.sh 500 --audio-driver Dummy --resolution 2560x1440 -- --auto=t_under_cost --ui --mind --only=views
##   views      pictures per second, the card and the longest picture in every view, and how even the pictures come
##   suspects   switches one thing after the other off and on again and prints how many ms of the card each one costs. gd.sh with --gpu-profile before the -- also prints every pass
##   shots      the views as pictures without a word on them, for your own eye and for tools/under/blind.sh
##   first      goes in once and looks at everything for the first time, without any wait before: how long does the picture stop? Only start.gd keeps these stops away, so it needs its scene:
##              bash tools/gd.sh 500 --audio-driver Dummy --resolution 2560x1440 res://under.tscn -- --auto=t_under_cost --ui --mind --only=first
## Soon after its start the game still works beside the picture and the first view looks slow (57 instead of 118 pictures a second), so it waits a minute. --rest=3 does not. --view=arrival,crown chooses among them, --of=arrival those in which the suspects are switched. shots are 960 wide, --wide=0 keeps every pixel.

const Album := preload("res://tests/t_under_all.gd")
const VIEWS: Array[StringName] = [&"arrival", &"crown", &"vinyl", &"dunes", &"east", &"back", &"above"]


func go() -> void:
	if not expect(DisplayServer.get_name() != "headless", "there is a window"): return
	if World.arg("only") == "first":
		await _first()
		return
	await there()
	check_parts()
	await TexBaker.finish()
	await secs(float(World.arg("rest", "3" if World.arg("only") == "shots" else "60")))
	var chosen := views()
	if World.arg("only").contains("shots"): for v in chosen: await _shot(v)
	if World.arg("only").contains("views"): for v in chosen: await _speed(v)
	if World.arg("only").contains("suspects"): for v in World.arg("of", "arrival,crown,east").split(","): await _suspects(StringName(v))
	game_view()


static func views() -> Array[StringName]:
	var asked := World.arg("view")
	return VIEWS.filter(func(v: StringName) -> bool: return asked == "" or asked.split(",").has(String(v)))


func to_view(v: StringName) -> void:
	if v == &"arrival": game_view()
	else: callv(&"look", Album.VIEWS[v])
	await wait(20)


## The papers of the game are gone for the picture, the paws of the cat stay.
func _shot(v: StringName) -> void:
	await to_view(v)
	var papers: Array[Node] = get_tree().root.find_children("*", "CanvasLayer", true, false).filter(func(l: Node) -> bool: return (l as CanvasLayer).visible)
	for l: CanvasLayer in papers: l.visible = false
	await secs(1.2)
	DirAccess.make_dir_recursive_absolute(dir.path_join("under/light"))
	await snap("under/light/" + v + World.arg("mark"), int(World.arg("wide", "960")))
	for l: CanvasLayer in papers: l.visible = true


func _speed(v: StringName) -> void:
	await to_view(v)
	await secs(1.0)
	await perf(String(v), 3.0)
	var card: Array[float] = []
	var ms := await _pictures(2.5, card)
	print("  even %s: half of the pictures take less than %.1f ms, 95 of 100 less than %.1f, 99 of 100 less than %.1f, the longest %.1f. The card needs less than %.1f for half of them, %.1f when nothing disturbs it" % [
		v, ms[ms.size() / 2], ms[ms.size() * 95 / 100], ms[ms.size() * 99 / 100], ms[-1], card[card.size() / 2], card[card.size() / 10]])


## As a player comes in: the hall was built while the cat was at home, then nothing waits for anything any more.
func _first() -> void:
	print("  the scene is %s" % World.main.scene_file_path)
	await load_place()
	await under.build(true)
	await secs(2.0)
	var cap := Engine.max_fps
	Engine.max_fps = 0
	var seen: Array[Array] = []          # [microseconds, what one looks at]
	var at: Array[String] = ["the way in, the eyes are shut"]
	var note := func() -> void: seen.append([Time.get_ticks_usec(), at[0]])
	get_tree().process_frame.connect(note)
	await under.enter(&"test")
	at[0] = "arrival"
	await secs(3.0)
	at[0] = "once round with the camera of the game"
	for i in 240:
		mouse(Vector2(12.0, 0.0))
		await wait(1)
	for v in VIEWS.slice(1):
		at[0] = v
		callv(&"look", Album.VIEWS[v])
		await secs(1.5)
	at[0] = "storm"
	var storm: Node = under.part(&"storm")
	callv(&"look", Album.VIEWS[&"east"])
	if storm: storm.call(&"begin", &"up")
	await secs(8.0)
	get_tree().process_frame.disconnect(note)
	Engine.max_fps = cap
	if storm: storm.call(&"over")
	var worst := {}
	for i in range(1, seen.size()):
		var ms: float = (seen[i][0] - seen[i - 1][0]) / 1000.0
		(worst.get_or_add(seen[i][1], []) as Array).append(ms)
	var stops := PackedStringArray()
	for v: String in worst:
		var ms: Array = worst[v]
		if not v.begins_with("the way in") and ms.max() > 50.0: stops.append("%s %.0f ms" % [v, ms.max()])
		var many := ms.size()
		ms.sort()
		ms.reverse()
		print("  first %s: %d pictures, the longest %s ms, %d above 50 ms, half of them below %.1f" % [v, many, ms.slice(0, 4).map(func(x: float) -> String: return "%.0f" % x), ms.filter(func(x: float) -> bool: return x > 50.0).size(), ms[many / 2]])
	expect(stops.is_empty(), "no picture took longer than 50 ms at a first look %s" % [stops])


## Milliseconds of each picture, the shortest first, and in card those of the graphics card.
func _pictures(seconds: float, card: Array[float]) -> Array[float]:
	var rid := get_viewport().get_viewport_rid()
	var cap := Engine.max_fps
	Engine.max_fps = 0
	await wait(10)
	var ms: Array[float] = []
	var from := Time.get_ticks_usec()
	var last := from
	while last - from < seconds * 1e6:
		await get_tree().process_frame
		var t := Time.get_ticks_usec()
		ms.append((t - last) / 1000.0)
		card.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		last = t
	Engine.max_fps = cap
	ms.sort()
	card.sort()
	return ms


# --- one after the other ---

## name -> [off, on]
func suspects() -> Dictionary:
	var air: Node = under.air
	var env: Environment = air.env
	var sun: DirectionalLight3D = air.sun
	var soft := int((Quality.LEVELS[clampi(int(Cfg.v("video/quality")), 0, 3)] as Dictionary).soft)
	var lamps: Array = (air._lamps as Dictionary).values()
	var shaded := lamps.filter(func(l: Light3D) -> bool: return l.shadow_enabled)
	var r := {
		"nothing": [func() -> void: pass, func() -> void: pass],
		"all of the fog": _flag(env, &"volumetric_fog_enabled"),
		"the grid of the fog as fine as on 27 December, 192 x 128": _grid(192, 128),
		"the shafts": _flag(air.get_node(^"Shafts"), &"visible"),
		"corner shade (SSAO)": _flag(env, &"ssao_enabled"),
		"mirror images (SSR), only at the records": _flag(air, &"_mirrors"),
		"glow": _flag(env, &"glow_enabled"),
		"outline light": _flag(air.outline, &"visible"),
		"motes": _flag(air.get_node(^"Motes"), &"visible"),
		"the sun": _flag(sun, &"visible"),
		"shadow of the sun": _flag(sun, &"shadow_enabled"),
		"second shadow picture": _value(sun, &"directional_shadow_mode", DirectionalLight3D.SHADOW_ORTHOGONAL),
		"soft change between them": _flag(sun, &"directional_shadow_blend_splits"),
		"soft filter %d to 0, sun" % soft: [func() -> void: RenderingServer.directional_soft_shadow_filter_set_quality(0), func() -> void: RenderingServer.directional_soft_shadow_filter_set_quality(soft)],
		"soft filter %d to 0, lamps" % soft: [func() -> void: RenderingServer.positional_soft_shadow_filter_set_quality(0), func() -> void: RenderingServer.positional_soft_shadow_filter_set_quality(soft)],
		"%d lamps" % lamps.size(): _all(lamps, &"visible"),
		"shadows of %d lamps" % shaded.size(): _all(shaded, &"shadow_enabled"),
		"cat": _flag(World.cat, &"visible"),
	}
	for part: Array in [["bricks", ["WallWest", "WallEast", "WallNorth", "WallSouth"]], ["floor", ["Ground"]], ["boards and beams", ["Boards", "Beams"]]]:
		var meshes: Array[MeshInstance3D] = []
		for n: String in part[1]: meshes.append(under.shell.find_child(n, true, false))
		r["paint of the " + part[0]] = _plain(meshes)
	return r


func _flag(o: Object, p: StringName) -> Array: return _value(o, p, false)


func _value(o: Object, p: StringName, other: Variant) -> Array:
	var now: Variant = o.get(p)
	return [func() -> void: o.set(p, other), func() -> void: o.set(p, now)]


func _all(list: Array, p: StringName) -> Array:
	return [func() -> void: for o: Object in list: o.set(p, false), func() -> void: for o: Object in list: o.set(p, true)]


func _grid(size: int, depth: int) -> Array:
	var of := "rendering/environment/volumetric_fog/volume_"
	return [func() -> void: RenderingServer.environment_set_volumetric_fog_volume_size(size, depth),
			func() -> void: RenderingServer.environment_set_volumetric_fog_volume_size(ProjectSettings.get_setting(of + "size", 64), ProjectSettings.get_setting(of + "depth", 64))]


## The same mesh with the cheapest paint there is.
func _plain(meshes: Array[MeshInstance3D]) -> Array:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type spatial;\nvoid fragment() { ALBEDO = vec3(0.12, 0.08, 0.06); ROUGHNESS = 1.0; SPECULAR = 0.0; }"
	return [func() -> void: for i in meshes: i.material_override = m, func() -> void: for i in meshes: i.material_override = null]


func _suspects(v: StringName) -> void:
	await to_view(v)
	var cap := Engine.max_fps
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	await secs(1.0)
	print("  card %s: %.2f ms with everything" % [v, await _card(90)])
	var all := suspects()
	for what: String in all: await cost_of(v, what, all[what][0], all[what][1])
	Engine.max_fps = cap


## With, without, with, without: other work on the computer comes and goes, so the two are always measured side by side.
func cost_of(v: StringName, what: String, off: Callable, on: Callable) -> float:
	off.call()
	await _settled()
	on.call()
	await _settled()
	var with_: Array[float] = []
	var without: Array[float] = []
	for i in 3:
		with_.append(await _card())
		off.call()
		without.append(await _card())
		on.call()
	with_.sort()
	without.sort()
	print("  cost %s | %s | %.2f ms (%.2f, without %.2f)" % [v, what, with_[1] - without[1], with_[1], without[1]])
	return with_[1] - without[1]


## The middle one of the times that the card needed for some pictures.
func _card(n := 36) -> float:
	var rid := get_viewport().get_viewport_rid()
	await wait(8)          # the card is up to three pictures behind
	var ms: Array[float] = []
	for i in n:
		await get_tree().process_frame
		ms.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
	ms.sort()
	return ms[n / 2]


## A switch may need other programs on the card. They are made beside the game, and until they are there a slow one draws.
func _settled() -> void:
	var before := -1
	var same := 0
	while same < 25:
		await get_tree().process_frame
		var n := 0
		for i in range(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION + 1): n += RenderingServer.get_rendering_info(i as RenderingServer.RenderingInfo)
		same = same + 1 if n == before else 0
		before = n
	await secs(0.25)
