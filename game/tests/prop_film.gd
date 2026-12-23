extends RefCounted
## Films of the cat at work with its paw, from the live bench: await load("res://tests/prop_film.gd").push_off(t, "glass")

## The cat stands on the coffee table and pushes a thing over the edge with the real key. One sheet with 12 moments.
static func push_off(t: Bench, kind: String, file := "push", options := {}, tap := false, from := Vector3(0.75, 0.12, 0.55)) -> void:
	var top := Plan.stations[&"sofa"].at.origin as Vector3
	var h := World.ray(Vector3(-2.2, 1.2, 1.6), Vector3(-2.2, 0.0, 1.6))
	var cat: Cat = World.cat
	var edge := Vector3.ZERO
	# the coffee table: find its western edge at the height of its top
	var table := _table()
	edge = table
	for p in Props.near(edge, 0.45): p.queue_free()
	Props.all = Props.all.filter(func(p: Variant) -> bool: return is_instance_valid(p) and not (p as Prop).is_queued_for_deletion())
	var p := Props.make(StringName(kind), Kit.put(edge.x + 0.045, edge.y, edge.z), options)
	cat.teleport(Vector3(edge.x + 0.045 + 0.30, edge.y + 0.002, edge.z), PI * 0.5)
	World.cam.yaw = PI * 0.5
	World.cam.pitch = -0.1
	World.set_state(&"playing")
	for i in 25: await t.get_tree().physics_frame
	var paw: CatPaw = cat.get_node("Paw")
	t.say("target %s at %s, thing %s, cat %s, top %s" % [paw.target, paw.point, p.global_position, cat.global_position, h.get("position")])
	var list: Array[Image] = []
	t.look(edge + from, edge + Vector3(-0.02, 0.02, 0), 40.0)
	if tap: t.press("paw", 0.05)
	else: t.hold("paw")
	var fell := -1
	for i in 400:
		await t.get_tree().physics_frame
		if is_instance_valid(p) and fell < 0 and p.global_position.y < edge.y - 0.03: fell = i
		var due: bool = (fell < 0 and i % (24 if not tap else 5) == 4 and list.size() < 6) or (fell >= 0 and (i - fell) % 4 == 0)
		if due and list.size() < 12:
			list.append(await t.picture(480))
			if fell >= 0 and list.size() == 7: t.release("paw")
		if list.size() >= 12: break
	t.release("paw")
	t.paste(file, list, 4)
	t.say("fell after %d ticks, broken %s, by cat %s, slow %s, worst hit %.2f" % [fell, p.is_broken if is_instance_valid(p) else "gone", p.by_cat() if is_instance_valid(p) else "", p.slow_push if is_instance_valid(p) else "", p.worst_hit if is_instance_valid(p) else 0.0])


static func _table() -> Vector3:
	var mugs := Props.all.filter(func(q: Prop) -> bool: return q.room == &"living" and q.kind == &"mug")
	var from: Vector3 = (mugs[0] as Prop).home.origin if not mugs.is_empty() else Vector3(-1.6, 0.41, 1.6)
	var x := from.x
	while x > from.x - 1.6:
		x -= 0.01
		var h := World.ray(Vector3(x, from.y + 0.2, from.z), Vector3(x, from.y - 0.1, from.z))
		if h.is_empty(): break
	return Vector3(x + 0.01, from.y, from.z)
