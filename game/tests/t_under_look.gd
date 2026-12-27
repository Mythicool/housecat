extends "res://tests/under_bench.gd"
## The world of the Under: old things that have grown, the hall, its light and its cost.
## --only=giant (every kind has a mesh and a body), stands (the cat stands on them), shell, air, feet (every shader knows the exact sun, and the floor knows what stands on it), cost (QUIET=1, on the computer with the good card), film (pictures: overlook floor above giants)

const Giant := preload("res://src/under/giant.gd")
const Close := preload("res://src/under/close.gd")
const KINDS: Array[StringName] = [&"coin", &"dice", &"yarn_ball", &"keys", &"hair_tie", &"record", &"book", &"spoon", &"knife", &"mug", &"bowl", &"plate", &"vase", &"jar", &"bottle", &"bell", &"pen", &"button",
	&"clothes_peg", &"glove", &"hat", &"scarf", &"shoe", &"slipper", &"sock", &"comb", &"hairbrush", &"lip_balm", &"rubber_duck", &"cushion", &"feather", &"toy_mouse", &"ball", &"spring", &"bauble", &"glasses",
	&"tin_can", &"candle", &"alarm_clock", &"picture_frame"]


func go() -> void:
	if wants(&"giant"): await _giant()
	if wants(&"stands"): await _stands()
	if wants(&"shell"): await _shell()
	if wants(&"air"): await _air()
	if wants(&"feet"): await _feet()
	if World.arg("only").contains("cost"): await _cost()          # only when it is asked for: they need a window
	if World.arg("only").contains("film"): await _film()


# --- old things ---

func _giant() -> void:
	await load_place([&"none"])
	var root := Node3D.new()
	World.stage.add_child(root)
	var bad: Array[String] = []
	var no_body: Array[String] = []
	var stretched: Array[String] = []
	var young: Array[String] = []
	var t0 := Time.get_ticks_msec()
	var slow := 0.0
	for i in KINDS.size():
		var kind := KINDS[i]
		var times := 6.0 + i % 4 * 4.0
		var at := Kit.put(100.0 + i % 8 * 5.0, 100.0 + i, i / 8 * 6.0)
		var t1 := Time.get_ticks_usec()
		var b := Giant.stand(root, kind, times, at)
		slow = maxf(slow, (Time.get_ticks_usec() - t1) / 1000.0)
		var small := PropLooks.of(kind, {}).box.size * times
		var l := Giant.look(kind, times)
		if not l.mesh.get_aabb().size.is_equal_approx(l.box.size) and (l.mesh.get_aabb().size - small).length() > small.length() * 0.06: bad.append("%s %s instead of %s" % [kind, l.mesh.get_aabb().size, small])
		for s in l.mesh.get_surface_count():
			var m := l.mesh.surface_get_material(s) as ShaderMaterial
			var name := m.shader.resource_path.get_file().get_basename() if m else "?"
			if m == null or not m.shader.code.contains("old_close") and not name in Close.KEEP_AS_IT_IS: young.append("%s: %s" % [kind, name])
		for s in l.mesh.get_surface_count(): if _grain(l.mesh, s) > 0.0 and not _same_grain(kind, l): stretched.append("%s" % kind)
		await get_tree().physics_frame
		await get_tree().physics_frame
		# somewhere near its highest place (between the bristles of a brush it is a little lower) a line from above meets the body where the mesh ends
		var top := _highest(l.mesh)
		var least := INF
		for way: Vector3 in [Vector3.ZERO, Vector3(0.02, 0, 0), Vector3(-0.02, 0, 0), Vector3(0, 0, 0.02), Vector3(0, 0, -0.02)]:
			var from := b.global_transform * (top + way) + Vector3(0, 0.5, 0)
			var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * (l.box.size.y + 1.0), World.L_FURNITURE)
			var h := World.stage.get_world_3d().direct_space_state.intersect_ray(q)
			if not h.is_empty(): least = minf(least, absf(h.position.y - from.y + 0.5))
		if least > maxf((0.30 if kind == &"hairbrush" else 0.12) * l.box.size.y, 0.03): no_body.append("%s %.2f m beside its top" % [kind, least])
	print("  %d things in %.1f s, the slowest took %.0f ms" % [KINDS.size(), (Time.get_ticks_msec() - t0) / 1000.0, slow])
	expect(bad.is_empty(), "each of %d kinds has its shape in the right size %s" % [KINDS.size(), bad])
	expect(no_body.is_empty(), "each has a body where one sees it %s" % [no_body])
	expect(stretched.is_empty(), "no material is stretched %s" % [stretched])
	expect(young.is_empty(), "every material is an old one %s" % [young])
	var k := Kit.new()
	k.frame = Kit.put(3, 0, 0)
	var box := Giant.into(k, &"dice", 10.0, Kit.put(1, 0, 0, 45))
	var into := k.mesh()
	expect(into.get_surface_count() > 0 and absf(into.get_aabb().get_center().x - 4.0) < 0.05 and absf(box.get_center().x - 1.0) < 0.05, "into() puts it into a kit at its place")
	Giant.into(k, &"dice", 14.0, Kit.put(3, 0, 0))
	expect(k.mesh().get_surface_count() == into.get_surface_count(), "two dice of different size are one surface")
	var ball := Giant.loose(root, &"yarn_ball", 8.0, Kit.put(20, 90, 0))
	expect(ball is Prop and ball.gravity_scale < 0.5 and ball.mass > 0.5, "loose() makes a heavy, slow Prop: %.2f kg" % ball.mass)
	var coin := Giant.thing(&"coin", Kit.put(21, 90, 0), {"times": 2.0})
	expect(absf(coin.look.box.size.x - PropLooks.of(&"coin", {}).box.size.x * 2.0) < 0.001 and coin.can_carry, "thing() makes a coin of twice the size that the cat can carry")
	ball.queue_free()
	coin.queue_free()
	root.queue_free()
	await wait(2)


func _highest(m: ArrayMesh) -> Vector3:
	var best := Vector3(0, -INF, 0)
	for s in m.get_surface_count():
		for v: Vector3 in m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]: if v.y > best.y: best = v
	return Vector3(best.x, best.y, best.z) * Vector3(0.985, 1.0, 0.985)


## Metres of texture for each metre of the thing. 0: its texture is not measured in metres.
func _grain(m: ArrayMesh, s: int) -> float:
	var mat := m.surface_get_material(s) as ShaderMaterial
	if mat == null or mat.get_shader_parameter("tile") == null: return 0.0
	var a := m.surface_get_arrays(s)
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var uv := 0.0
	var way := 0.0
	for i in range(0, idx.size() - 1, 3):
		uv += (a[Mesh.ARRAY_TEX_UV][idx[i]] as Vector2).distance_to(a[Mesh.ARRAY_TEX_UV][idx[i + 1]])
		way += (a[Mesh.ARRAY_VERTEX][idx[i]] as Vector3).distance_to(a[Mesh.ARRAY_VERTEX][idx[i + 1]])
	return uv / maxf(way, 0.0001)


func _same_grain(kind: StringName, l: Giant.Look) -> bool:
	var small := PropLooks.of(kind, {})
	if small.fit != Vector3.ONE: return true
	var a := {}
	for s in small.mesh.get_surface_count(): a[small.mesh.surface_get_material(s).resource_name] = _grain(small.mesh, s)
	for s in l.mesh.get_surface_count():
		var g := _grain(l.mesh, s)
		var before: float = a.get(l.mesh.surface_get_material(s).resource_name, 0.0)
		if g > 0.0 and before > 0.0 and (g / before < 0.6 or g / before > 1.7): return false
	return true


func _stands() -> void:
	await load_place([&"none"])
	var root := Node3D.new()
	World.stage.add_child(root)
	for a: Array in [[&"dice", 14.0], [&"book", 8.0], [&"cushion", 6.0], [&"mug", 12.0], [&"coin", 18.0], [&"glove", 10.0]]:
		var l := Giant.look(a[0], a[1])
		var b := Giant.stand(root, a[0], a[1], Kit.put(36, 10.0, 20))
		await get_tree().physics_frame
		var top := _highest(l.mesh) if a[0] in [&"mug", &"glove"] else Vector3(l.box.get_center().x, l.box.end.y, l.box.get_center().z)
		World.cat.teleport(b.position + top + Vector3(0, 0.1, 0), 0.0)
		await secs(1.0)
		var high: float = World.cat.global_position.y - 10.0
		expect(high > -0.05 and high < l.box.end.y + 0.15, "the cat stands on a %s: %.2f m high, its top is %.2f m" % [a[0], high, l.box.end.y])
		b.queue_free()
		await get_tree().physics_frame
	root.queue_free()


# --- pictures ---

const VIEWS := {
	"overlook": [Vector3(21.6, 3.35, 0.35), Vector3(32.0, 6.5, -0.6), 72.0], "floor": [Vector3(27.6, 0.85, 7.6), Vector3(36.0, 5.0, -8.0), 72.0], "above": [Vector3(20.5, 15.5, 10.0), Vector3(37.0, 1.0, -5.0), 70.0],
	"back": [Vector3(27.5, 3.4, 1.8), Vector3(20.4, 3.6, 0.0), 62.0], "sky": [Vector3(28.0, 2.0, 2.0), Vector3(35.0, 24.0, -6.0), 75.0], "sleeve": [Vector3(22.6, 3.5, 1.4), Vector3(20.3, 4.7, -0.2), 55.0], "dust": [Vector3(26.2, 0.85, 15.0), Vector3(29.0, 0.5, 18.5), 60.0], "steps": [Vector3(26.6, 1.3, -8.2), Vector3(21.8, 1.6, -4.0), 62.0],
	"near": [Vector3(23.9, 2.75, -1.2), Vector3(24.6, 2.55, -2.6), 50.0]}


func _film() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
	await there([&"none"])
	await TexBaker.finish()
	for n: String in VIEWS:
		if World.args.has("view") and not World.arg("view").split(",").has(n): continue
		look(VIEWS[n][0], VIEWS[n][1], VIEWS[n][2])
		await wait(70)
		await snap("under/look_" + n)
	if not World.args.has("view") or World.arg("view").contains("game"):
		game_view()
		await secs(1.5)
		await snap("under/look_game")


# --- the hall ---

func _shell() -> void:
	await there([&"none"])
	var out: Array[String] = []
	var bodies := 0
	for c: CollisionShape3D in under.place.find_children("*", "CollisionShape3D", true, false):
		bodies += 1
		var box := c.global_transform * c.shape.get_debug_mesh().get_aabb()
		if not Under.BOX.grow(0.01).encloses(box): out.append("%s %s" % [c.get_parent().name, box])
	expect(out.is_empty(), "%d bodies, none reaches out of the place %s" % [bodies, out])
	var meshes: int = under.shell.find_children("*", "MeshInstance3D", true, false).size() + under.zone(&"overlook").find_children("*", "MeshInstance3D", true, false).size()
	expect(meshes <= 25, "hall and overlook are %d meshes (at most 25)" % meshes)
	# the slide goes down all the way, and the steps are low enough for a cat
	var before := 9.0
	var bumps := 0
	for i in 28:
		var y := _ground(Vector2(20.65 + i * 0.1, 0.0), 6.0)
		if y > before + 0.02: bumps += 1
		before = y
	expect(bumps == 0 and absf(before - 2.4) < 0.06, "the bolster goes down without a bump and ends on the cushion at %.2f" % before)
	for side: float in [-1.0, 1.0]:
		var h: Array[float] = [_ground(Vector2(22.2, 3.0 * side), 3.4), _ground(Vector2(22.2, 4.5 * side), 3.4), _ground(Vector2(22.3, 6.05 * side), 3.4), _ground(Vector2(22.4, 7.4 * side), 3.4)]
		var highest := maxf(h[0] - h[1], maxf(h[1] - h[2], h[2] - h[3]))
		expect(h[0] > h[1] and h[1] > h[2] and h[2] > h[3] and highest < 0.72, "steps down to the %s: %s" % ["north" if side < 0.0 else "south", h.map(func(v: float) -> String: return "%.2f" % v)])
	# nothing falls through
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var fallen: Array[RigidBody3D] = []
	for i in 14:
		var kind: StringName = [&"dice", &"coin", &"button", &"yarn_ball", &"spoon", &"mug", &"book"][i % 7]
		var at := Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf(), 0) * 3.0), Vector3(rng.randf_range(27.0, 52.0), rng.randf_range(2.0, 6.0), rng.randf_range(-26.0, 26.0)))
		var b: RigidBody3D = Giant.loose(null, kind, 8.0, at) if i % 2 == 0 else Giant.thing(kind, at)
		b.sleeping = false
		fallen.append(b)
	await secs(5.0)
	var lost := 0
	for b in fallen:
		if is_instance_valid(b) and (b.global_position.y < 0.45 or not Under.BOX.has_point(b.global_position)): lost += 1
	expect(lost == 0, "14 things were thrown in, %d fell through the floor" % lost)
	for b in fallen: if is_instance_valid(b): b.queue_free()
	await home()


func _ground(p: Vector2, from: float) -> float:
	var h := World.stage.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, from, p.y), Vector3(p.x, -2.0, p.y), World.L_WORLD | World.L_FURNITURE))
	return h.position.y if not h.is_empty() else -9.0


# --- the light ---

const Air := preload("res://src/under/air.gd")


func _light_now() -> Dictionary:
	var l: Node = World.light
	var r := {"env": l.env, "process": l.is_processing(), "sun": l.sun.visible, "sun energy": l.sun.light_energy, "moon": l.moon.visible, "exposure": l.exposure, "paused": l.bounce.paused, "up": l.sky_up, "side": l.sky_side, "down": l.sky_down}
	for n in l.get_children(): if n is WorldEnvironment: r["shown env"] = n.environment
	for p: Dictionary in (l.env as Environment).get_property_list(): if p.usage & PROPERTY_USAGE_STORAGE: r["env " + p.name] = l.env.get(p.name)
	for n: String in ["Dust", "MoverLamps"]:
		var o: Node = l.get_node_or_null(NodePath(n))
		if o: r[n] = [o.process_mode, o.get("visible")]
	return r


func _air() -> void:
	# the numbers of the shader and those of the script are the same
	var code := (load("res://shaders/under/cave.gdshaderinc") as ShaderInclude).code
	var same := code.contains("vec3(%.2f, %.1f, %.2f)" % [Air.FALL.x, Air.FALL.y, Air.FALL.z])
	for l in Air.LINES: same = same and code.contains("vec4(%.1f, %.1f, %.1f, %.2f)" % [l.x, l.y, l.z, l.w])
	expect(same, "the shader knows the same cracks and the same sun as air.gd")
	await load_place([&"none"])
	await wait(5)
	World.light.set_process(false)          # the eye of the house would go on adapting while we look
	var before := _light_now()
	await there([&"none"])
	var air: Node = under.air
	expect(air.env != null and World.light.exposure != before.exposure, "the place has its own air")
	expect(air.cracks.size() == 4 and air.cracks.filter(func(c: Dictionary) -> bool: return c.bright).size() == 3, "four cracks, three of them bright")
	air.shade(0, 1.0)
	air.shine(2.0, 1.0)
	await secs(0.8)
	expect(air._dark[0] == 1.0 and air._soles[0].visible and air.sun.light_energy > Air.SUN * 1.5, "one crack is dark, the others shine")
	air.shade(0, 0.0)
	var a: SpotLight3D = air.spot(&"test", Vector3(30, 5, 0), Vector3(30, 0, 0), Color.WHITE, 1.0, 8.0, 40.0)
	expect(air.spot(&"test", Vector3(31, 5, 0), Vector3(31, 0, 0), Color.WHITE, 1.0, 8.0, 40.0) == a and air.shadows() <= 4, "the same lamp again is the same lamp, %d lamps with a shadow" % air.shadows())
	air._lamps.erase(&"test")
	a.queue_free()
	await home()
	var after := _light_now()
	var other: Array[String] = []
	for n: String in before: if str(before[n]) != str(after[n]): other.append("%s: %s -> %s" % [n, before[n], after[n]])
	expect(other.is_empty(), "%d values of the light are as before %s" % [before.size(), other])
	World.light.set_process(true)


const Contact := preload("res://src/under/shell_contact.gd")


func _feet() -> void:
	await there([&"none"])
	var dull: Array[String] = []
	var knows := 0
	for path: String in Close._taught:
		var code: String = Close._taught[path].code
		if not code.contains("cave.gdshaderinc") or code.contains("unshaded"): continue
		if code.contains("cave_here"): knows += 1
		else: dull.append(path.get_file())
	expect(knows >= 12, "%d shaders of the place have the soft rim of the sun, without it: %s" % [knows, dull])
	var ground := under.shell.get_node(^"Ground") as MeshInstance3D
	var m := ground.mesh.surface_get_material(0) as ShaderMaterial
	var t0 := Time.get_ticks_msec()
	while m.get_shader_parameter("feet") == null and Time.get_ticks_msec() - t0 < 20000: await wait(5)
	var map := m.get_shader_parameter("feet") as Texture2D
	if not expect(map != null, "the floor has its map of feet after %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0)): return
	var img := map.get_image()
	var light := func(x: float, z: float) -> float: return img.get_pixelv(Vector2i((Vector2(x, z) - Contact.FROM) / Contact.CELL)).r
	expect(light.call(25.6, 0.0) < 0.55 and light.call(30.0, 0.0) > 0.9, "it is dark at the foot of the suitcase (%.2f) and bright in the open (%.2f)" % [light.call(25.6, 0.0), light.call(30.0, 0.0)])
	await home()


# --- what it costs ---

func _cost() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
	await there([&"none"])
	await TexBaker.finish()
	game_view()
	await secs(2.5)
	await snap("under/full_game", 0)
	await perf("overlook, the camera of the game", 3.0)
	var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	expect(draws < 350, "%d draws from the overlook" % draws)
	for n: String in ["overlook", "floor", "above"]:
		look(VIEWS[n][0], VIEWS[n][1], VIEWS[n][2])
		await secs(1.2)
		await snap("under/full_" + n, 0)
		await perf(n, 2.0)
