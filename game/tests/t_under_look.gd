extends "res://tests/under_bench.gd"
## The world of the Under: old things that have grown, the hall, its light and its cost.
## --only=giant (every kind has a mesh and a body), stands (the cat stands on them), shell, air, cost (QUIET=1, on the computer with the good card), film (pictures: overlook floor above giants)

const Giant := preload("res://src/under/giant.gd")
const Close := preload("res://src/under/close.gd")
const KINDS: Array[StringName] = [&"coin", &"dice", &"yarn_ball", &"keys", &"hair_tie", &"record", &"book", &"spoon", &"knife", &"mug", &"bowl", &"plate", &"vase", &"jar", &"bottle", &"bell", &"pen", &"button",
	&"clothes_peg", &"glove", &"hat", &"scarf", &"shoe", &"slipper", &"sock", &"comb", &"hairbrush", &"lip_balm", &"rubber_duck", &"cushion", &"feather", &"toy_mouse", &"ball", &"spring", &"bauble", &"glasses",
	&"tin_can", &"candle", &"alarm_clock", &"picture_frame"]


func go() -> void:
	if wants(&"giant"): await _giant()
	if wants(&"stands"): await _stands()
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
	"back": [Vector3(27.5, 3.4, 1.8), Vector3(20.4, 3.6, 0.0), 62.0], "sky": [Vector3(28.0, 2.0, 2.0), Vector3(35.0, 24.0, -6.0), 75.0], "near": [Vector3(23.9, 2.75, -1.2), Vector3(24.6, 2.55, -2.6), 50.0]}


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
