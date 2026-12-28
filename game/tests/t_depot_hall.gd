extends "res://tests/depot_bench.gd"
## The hall of the Depot: cardboard, steel, building, light.
##   look          the first look into the hall and views from the height of the cat (--view=first,stage: only these)
##   walk          the cat climbs the rack and the stair    off   every value of the house is back    light   both files know the same light    cost   draws and time (QUIET=1, on the computer with the good card)
##   look_parts    every size of carton, open and shut, new, worn and wet, and the materials of steel.gd

const Carton := preload("res://src/depot/carton.gd")
const Steel := preload("res://src/depot/steel.gd")


func go() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("depot"))
	if wants(&"carton"): await _carton()
	if wants(&"light"): _light()
	if wants(&"walk"): await _walk()
	if wants(&"off"): await _off()
	if World.arg("only").contains("look_parts"): await _look_parts()          # only when they are asked for: they need a window
	elif World.arg("only").contains("look"): await _look()
	if World.arg("only").contains("cost"): await _cost()


# --- cardboard ---

func _carton() -> void:
	await there([&"none"])
	for size: StringName in Carton.SIZE:
		var at := Depot.at(-3.0 + 1.5 * Carton.SIZE.keys().find(size), 0.0, 5.0)
		var t0 := Time.get_ticks_usec()
		var p := Carton.loose(Transform3D(Basis.IDENTITY, at), size, {"seed": 7})
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		await secs(0.4)
		expect(p.global_position.distance_to(at) < 0.02 and p.mass > 0.39 and p.mass < 1.61 and Props.all.has(p), "a %s carton lies where it was put (%.3f m beside it): %.2f kg, made in %.1f ms" % [size, p.global_position.distance_to(at), p.mass, ms])
		p.shove(p.center(), Vector3(0, 0.5, 1.5) * p.mass)
		await secs(0.7)
		expect(p.global_position.distance_to(at) > 0.03, "and can be shoved")
	var box: Node3D = Carton.open(depot.zone(&"stage"), Kit.put(-39, 0, 3), Vector3(0.55, 0.35, 0.45))
	box.flaps(1.0)
	await put_cat(box.position + Vector3(0, 0.03, 0))
	await secs(1.0)
	expect(World.cat.global_position.distance_to(box.position) < 0.15 and World.cat.global_position.y < 0.1, "the cat fits into an open one %s" % (World.cat.global_position - box.position))
	var m: Node3D = Carton.many(depot.zone(&"stage"), &"small", 100)
	m.set_one(3, Transform3D(Basis.IDENTITY, Depot.at(1, 0, 3)), {"seed": 5})
	expect(m.multimesh.instance_count == 100, "a hundred are one node")


func _look_parts() -> void:
	await there([&"none"])
	await TexBaker.finish()
	World.cat.teleport(Depot.at(12, 0.02, 12), 0.0)
	var root: Node3D = depot.zone(&"stage")
	var k := Kit.new()
	var x := -1.9
	for size: StringName in Carton.SIZE:
		var s: Vector3 = Carton.SIZE[size]
		x += s.x * 0.5
		Carton.into(k, Kit.put(-39 + x, 0, 5.0, 14), s, {"seed": 11 + int(x * 10), "worn": 0.15})
		Carton.into(k, Kit.put(-39 + x, 0, 4.0, -20), s, {"seed": 60 + int(x * 10), "worn": 1.0, "label": &"fragile" if size == &"middle" else &""})
		x += s.x * 0.5 + 0.12
	Carton.into(k, Kit.put(-38.0, 0, 6.0, -30), Carton.SIZE[&"large"], {"seed": 5, "worn": 0.7, "wet": 1.0})
	Carton.into(k, Kit.put(-40.4, 0, 6.0, 25), Carton.SIZE[&"large"], {"seed": 9, "worn": 0.35, "hole": true, "words": "RETURN\nTO SENDER"})
	k.build(root, "Row")
	var b: Node3D = Carton.open(root, Kit.put(-39.2, 0, 6.1, 20), Vector3(0.5, 0.32, 0.4), {"seed": 3, "hole": true})
	b.flaps(1.0)
	await wait(40)
	look(Depot.at(0.0, 0.75, 7.6), Depot.at(0, 0.25, 5.0), 55.0)
	await wait(50)
	await snap("depot/parts_row")
	look(Depot.at(-0.9, 0.55, 7.0), Depot.at(-0.5, 0.18, 6.0), 45.0)
	await wait(20)
	await snap("depot/parts_near")
	look(Depot.at(0.95, 0.5, 6.75), Depot.at(1.0, 0.22, 6.0), 40.0)
	await wait(20)
	await snap("depot/parts_wet")
	look(Depot.at(-0.6, 0.62, 4.75), Depot.at(-0.8, 0.22, 4.0), 40.0)
	await wait(20)
	await snap("depot/parts_worn")
	var s := Kit.new()
	var list := [Steel.paint(Steel.ORANGE, 0.2), Steel.paint(Steel.BLUE, 0.9), Steel.bare(), Steel.rubber(), Steel.concrete(), Steel.stripes(), Steel.acrylic(), Steel.screen()]
	for i in list.size():
		s.box(Vector3(0.34, 0.4, 0.3), Depot.at(-1.6 + i * 0.45, 0.2, 9.0), list[i], 0.012)
		s.cylinder(0.08, 0.25, Depot.at(-1.6 + i * 0.45, 0.4, 9.0), list[i], 0.004)
	Steel.roller(s, Kit.put(-39.0, 0.06, 9.4), 0.8)
	Steel.post(s, Depot.at(0.9, 0, 9.4), 0.5, Steel.paint(Steel.YELLOW, 0.8))
	Steel.cable(s, [Depot.at(-1.5, 0.01, 9.5), Depot.at(-1.1, 0.01, 9.35), Depot.at(-0.7, 0.01, 9.5)])
	s.build(root, "Steel")
	Steel.sign(root, "DAYS WITHOUT\nCAT: 2190", Kit.put(-39.9, 0.75, 9.0), Vector2(0.7, 0.24))
	Steel.sign(root, "BREAD 4.2 KG", Kit.put(-38.6, 0.75, 9.0), Vector2(0.6, 0.2), Color(0.3, 0.9, 1.0), Color(0.02, 0.08, 0.1), 2.0)
	look(Depot.at(0, 0.7, 10.9), Depot.at(0, 0.35, 9.0), 55.0)
	await wait(60)
	await snap("depot/parts_steel")


# --- the hall ---

const VIEWS := {
	"first": [Vector3(0, 2.3, 16.0), Vector3(0, 2.6, 0), 70.0], "stage": [Vector3(3.2, 0.35, 9.6), Vector3(-4.0, 1.6, -4.0), 68.0], "door": [Vector3(-10.6, 0.35, 15.2), Vector3(-14.2, 1.0, 21.5), 62.0], "snow": [Vector3(11.4, 0.35, 17.2), Vector3(14.2, 0.3, 20.8), 58.0],
	"rack": [Vector3(-5.6, 0.35, -9.6), Vector3(-11.0, 1.7, -16.0), 66.0], "lane": [Vector3(17.2, 0.35, 13.5), Vector3(15.6, 1.0, -8.0), 66.0], "back": [Vector3(-4.5, 5.2, -16.9), Vector3(1.0, 1.5, 6.0), 72.0], "roof": [Vector3(-6.0, 1.2, 9.0), Vector3(4.0, 11.0, -6.0), 72.0],
	"small": [Vector3(-9.3, 1.25, 19.2), Vector3(-10.9, 1.0, 20.7), 46.0], "den": [Vector3(4.6, 0.35, -11.0), Vector3(-1.0, 2.6, -19.0), 68.0]}


func _look() -> void:
	await there([&"none"])
	await TexBaker.finish()
	for n: String in VIEWS:
		if World.args.has("view") and not World.arg("view").split(",").has(n): continue
		look(Depot.MIDDLE + VIEWS[n][0], Depot.MIDDLE + VIEWS[n][1], VIEWS[n][2])
		await wait(45)
		await snap("depot/hall_" + n)
	if World.args.has("view") and not World.arg("view").contains("cat"): return
	for p: Array in [["stage", Vector3(0.6, 0, 4.0), 0.4], ["lane", Vector3(4.9, 0, 10.4), 2.4], ["grid", Vector3(9.8, 0, 2.0), -0.8]]:
		await put_cat(Depot.MIDDLE + p[1], p[2])
		game_view()
		await wait(50)
		await snap("depot/cat_" + p[0])


## Both files count with the same islands.
func _light() -> void:
	var Light: GDScript = load("res://src/depot/light.gd")
	var code := (load("res://shaders/depot/steel_light.gdshaderinc") as ShaderInclude).code
	var numbers := func(from: String) -> Array:
		var part := code.substr(code.find(from))
		part = part.substr(part.find("{") + 1).get_slice("}", 0)
		return Array(RegEx.create_from_string("-?\\d+\\.\\d+").search_all(part)).map(func(m: RegExMatch) -> float: return m.get_string().to_float())
	var a: Array = numbers.call("HALL_ISLE[9] =")
	var b: Array = numbers.call("HALL_TINT[9] =")
	var same := a.size() == 36 and b.size() == 27
	for i in 9:
		for j in 4: same = same and absf(a[i * 4 + j] - Light.ISLES[i][j]) < 0.001
		for j in 3: same = same and absf(b[i * 3 + j] - Light.TINTS[i][j]) < 0.001
	expect(same, "shader and script know the same nine islands of light")


func _walk() -> void:
	await there([&"none"])
	var cat := World.cat as Cat
	var before: int = cat.rescues
	await put_cat(Depot.at(-10.4, 0, -20.2), -PI * 0.5)
	cat.driver = func(c: Cat) -> void:
		c.wish = Vector3(1, 0, 0)
		c.running = true
	for i in 40:
		await secs(0.1)
		if cat.global_position.x > -39.0 - 4.7: break
	cat.driver = Callable()
	await secs(0.5)
	expect(cat.global_position.y > 4.4, "the cat walks up the stair to the balcony: %s" % (cat.global_position - Depot.MIDDLE))
	# floor, three shelves, balcony: with the jump key, as the player does it
	for w: Array in [[Vector3(-8.0, 0, -12.2), Vector3(-8.0, 1.2, -14.0)], [Vector3(-8.7, 1.2, -14.1), Vector3(-10.4, 2.4, -14.1)], [Vector3(-10.6, 2.4, -14.1), Vector3(-9.0, 3.6, -14.1)], [Vector3(-6.9, 3.6, -15.6), Vector3(-4.7, 4.5, -17.0)]]:
		var from: Vector3 = Depot.MIDDLE + w[0]
		var way: Vector3 = w[1] - w[0]
		var there_ := false
		for i in 3:
			await put_cat(from + Vector3(way.x, 0, way.z).normalized() * 0.15 * i, atan2(-way.x, -way.z))
			await secs(0.3)
			await press("jump", 0.1)
			await secs(1.2)
			there_ = absf(cat.global_position.y - w[1].y) < 0.12
			if there_: break
		expect(there_, "from %s one jump up to %.1f: %s" % [w[0], w[1].y, cat.global_position - Depot.MIDDLE])
	expect(cat.rescues == before, "nobody had to rescue it")


func _off() -> void:
	await load_place([&"none"])
	var light: Node = World.light
	for i in 30:                                   # the eye gets used to the house first, that takes some seconds
		var seen: float = light.exposure
		await secs(0.5)
		if absf(light.exposure - seen) < 0.002: break
	var world: WorldEnvironment
	for n in light.get_children(): if n is WorldEnvironment: world = n
	var read := func() -> Dictionary:
		return {"env": world.environment, "sun": light.sun.visible, "moon": light.moon.visible, "exposure": light.exposure, "paused": light.bounce.paused, "works": light.is_processing()}
	var before: Dictionary = read.call()
	var shadow := World.cat.find_child("Shadow", true, false) as VisualInstance3D
	var layers := shadow.layers if shadow else 0
	await there()
	expect(shadow != null and shadow.layers == (layers | 1), "the hall lamps see the cat's shadow")
	expect(depot.light.shadows() == 4, "four lamps have a shadow")
	expect(world.environment != before.env, "the hall has air of its own")
	depot.light.dim(0.2, 0.2)
	depot.light.alarm(true)
	await secs(0.5)
	expect(absf(depot.light._lamps[&"stage"].light.light_energy - 0.2 * depot.light._lamps[&"stage"].energy) < 0.01, "dim() reaches the lamps")
	# Measure the restoration itself. Ten frames later the house eye has
	# already adjusted to the doormat, which can be a different room.
	await depot.leave(&"test")
	var after: Dictionary = read.call()
	expect(shadow != null and shadow.layers == layers, "the cat's original shadow layers are restored")
	for key: Variant in before:
		var same: bool = absf(before[key] - after[key]) < 0.02 if before[key] is float else before[key] == after[key]
		expect(same, "%s is back: %s, before %s" % [key, after[key], before[key]])
	await wait(10)
	expect(light.exposure > 0 and is_equal_approx(light.exposure, light.env.tonemap_exposure), "the eye adapts to the house again")


func _cost() -> void:
	await there([&"none"])
	await TexBaker.finish()
	for n: String in ["first", "stage", "back", "door"]:
		look(Depot.MIDDLE + VIEWS[n][0], Depot.MIDDLE + VIEWS[n][1], VIEWS[n][2])
		await wait(60)
		var draws := RenderingServer.viewport_get_render_info(get_viewport().get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
		var shade := RenderingServer.viewport_get_render_info(get_viewport().get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
		await perf("depot_" + n)
		expect(draws + shade < 260, "%s: %d draws and %d for shadows" % [n, draws, shade])
