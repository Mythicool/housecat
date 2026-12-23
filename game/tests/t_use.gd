extends CatBench
## The key "use": eat, drink, scratch, open, curl up, dig, knead. Each one is started with the real key, judged, and filmed.
## run (parts side by side):   --auto=t_use --mods=core,gen,house,props,cat --only=bowls,claws   --only=leaves   --only=nests   --only=mess,litter,knead        pictures: --film

var cat: Cat
var use: CatUse
var list: Array[Image] = []


func go() -> void:
	cat = World.cat
	use = cat.get_node("Use")
	World.set_state(&"playing")
	await ticks(20)
	fast(not World.args.has("film"))
	for part in World.arg("only", "bowls,claws,leaves,nests,mess,litter,knead").split(","): await call("_" + part)
	fast(false)
	if not list.is_empty(): paste("use_" + World.arg("only", "all").replace(",", "_"), list, 4)


func ticks(n: int) -> void:
	for i in n: await get_tree().physics_frame


func stand(at: Vector3, look_at: Vector3) -> void:
	var d := look_at - at
	cat.teleport(at, atan2(-d.x, -d.z))
	World.cam.yaw = cat.yaw
	World.cam.pitch = -0.2
	await ticks(16)


## Presses the key and waits until the cat does it. Returns the thing that it uses, or null.
func start(what: String, wait_for := 150) -> Interact:
	var words := use.words()
	press("use", 0.06)
	for i in wait_for:
		await ticks(1)
		if cat.acts._stage == CatActs.DO: return cat.acts.what as Interact
	print("        %s: the key did nothing. Offered: \"%s\", cat at %s, verb %s" % [what, words, cat.global_position, cat.acts.verb])
	return null


func film(moments: int, every: int, from := Vector3(0.75, 0.32, -0.15)) -> void:
	for i in moments:
		await ticks(every)
		if not World.args.has("film"): continue
		var x := cat.global_transform
		var eye_at := x * from
		var h := cat.ray(cat.global_position + Vector3.UP * 0.25, eye_at)
		if not h.is_empty(): eye_at = x * Vector3(-from.x, from.y, from.z)
		look(eye_at, x * Vector3(0, 0.13, -0.12), 42.0)
		await wait(3)
		list.append(await picture(480))
	game_view()


func leave() -> void:
	hold("back")
	await ticks(24)
	release("back")
	await ticks(10)


func _bowls() -> void:
	for b: Array in [["food_bowl", &"eat"], ["water_bowl", &"drink"]]:
		var n := get_tree().get_first_node_in_group(b[0]) as Node3D
		await stand(n.global_position + Vector3(0.05, 0.0, -0.55), n.global_position)
		var i := await start(b[0])
		await film(2, 60)
		await ticks(150)
		expect(i is Uses.Bowl and i.verb == b[1] and (i as Uses.Bowl).left < 0.95, "%s: %.2f is left after four seconds" % [b[0], (i as Uses.Bowl).left if i is Uses.Bowl else -1.0])
		await leave()
		expect(not cat.acts.is_busy(), "a push on the stick ends it")
	var g := Props.make(&"glass", Kit.put(-3.3, 0.001, -0.4), {"holds": "water"}, false)
	await ticks(20)
	await stand(Vector3(-3.3, 0.01, 0.1), g.global_position)
	var told := [false]
	var hear := func(kind: StringName, _w: Node, _p: int, _at: Vector3) -> void: told[0] = told[0] or kind == &"drank"
	Bus.mischief.connect(hear)
	var s := await start("glass")
	await film(2, 60)
	await ticks(60)
	Bus.mischief.disconnect(hear)
	expect(s is Uses.Sip and told[0], "it drinks from a glass, and that is mischief")
	await leave()


func _claws() -> void:
	var arm: Node3D
	for b in World.stage.find_children("SofaArm*", "StaticBody3D", true, false): arm = b
	var z := ((arm.get_child(0) as CollisionShape3D).shape as BoxShape3D).size.z * 0.5
	var front := arm.global_transform * Vector3(0, 0, -z)
	front.y = 0.0
	var way := -arm.global_basis.z
	var post: Array = await _post()
	for t: Array in [["the sofa", front, way, false], ["the post", post[0], post[1], true]]:
		var h := World.ray((t[1] as Vector3) + (t[2] as Vector3) * 0.32 + Vector3.UP * 0.3, (t[1] as Vector3) + (t[2] as Vector3) * 0.32 + Vector3.DOWN * 0.1)
		await stand(h.get("position", t[1]), t[1])
		var i := await start(t[0])
		var marks := ClawMarks._list.size()
		await film(2, 70, Vector3(0.62, 0.42, 0.05))
		await ticks(90)
		expect(i is Uses.Scratch and ClawMarks._list.size() > marks and (i as Uses.Scratch).is_allowed() == t[3], "%s is scratched, %d marks, allowed: %s" % [t[0], ClawMarks._list.size(), (i as Uses.Scratch).is_allowed() if i is Uses.Scratch else "?"])
		await leave()


## A side of a post in the cat tree that can be scratched: [foot of the post, way to the cat]
func _post() -> Array:
	for post: Node3D in get_tree().get_nodes_in_group(&"climbable"):
		var c := post.get_child(0) as CollisionShape3D
		if c == null or not c.shape is CylinderShape3D: continue
		var foot := post.global_position + Vector3.DOWN * (c.shape as CylinderShape3D).height * 0.5
		for a in 16:
			var way := Vector3.FORWARD.rotated(Vector3.UP, a * TAU / 16.0)
			var g := World.ray(foot + way * 0.32 + Vector3.UP * 0.15, foot + way * 0.32 + Vector3.DOWN * 0.4)
			if g.is_empty(): continue
			cat.teleport(g.position, atan2(way.x, way.z))
			await ticks(2)
			if (use._own[0] as Uses.Scratch).can(cat): return [Vector3(foot.x, (g.position as Vector3).y, foot.z), way]
	return [Vector3.ZERO, Vector3.FORWARD]


func _leaves() -> void:
	var good := []
	var shut := []
	var doors: Array[Uses.Open] = []
	for n in Uses._leaves(World.stage):
		for c in n.get_children():
			if c is Uses.Open: doors.append(c)
	for d in doors:
		var l := d.leaf
		# in front of it, as the spot itself would be
		var axis := l.global_basis * l._axis
		var way := axis if l.slides else axis.cross(d.global_position - l.global_position).normalized()
		var at := d.global_position + way * 0.5
		var h := World.ray(at + Vector3.UP * 0.05, at + Vector3.DOWN * 0.45)
		if absf(way.y) > 0.4 or h.is_empty():
			shut.append(l.name)
			continue
		cat.teleport(h.position, atan2(way.x, way.z))
		await ticks(2)
		(good if d.can(cat) else shut).append(l.name)
	expect(good.size() >= 14, "the cat can open %d doors and drawers: %s" % [good.size(), ", ".join(good)])
	print("        not from the floor or a counter: ", ", ".join(shut))
	var done := 0
	var some := ["FridgeDoor", "WardrobeLeft"]
	for g: StringName in good:
		if done + some.size() < 7 and not some.has(String(g)) and good.find(g) % 4 == 0: some.append(String(g))
	for d in doors:
		if not some.has(String(d.leaf.name)) or not good.has(d.leaf.name): continue
		var h := World.ray(d.global_position + d._way * 0.5 + Vector3.UP * 0.05, d.global_position + d._way * 0.5 + Vector3.DOWN * 0.45)
		if h.is_empty(): continue
		await stand(h.position, d.global_position)
		var i := await start(String(d.leaf.name))
		if done < 2: await film(2, 50)
		await ticks(230)
		var l := (i as Uses.Open).leaf if i is Uses.Open else d.leaf          # the door beside it is as good
		if expect(l.amount > 0.05, "%s is open by %.2f after %d pulls (wanted %s)" % [l.name, l.amount, (i as Uses.Open)._pulls if i is Uses.Open else 0, d.leaf.name]): done += 1
		cat.acts.stop()


func _nests() -> void:
	for d: Dictionary in Plan.nests:
		var n: Uses.Nest
		for c in World.stage.get_children():
			if c is Uses.Nest and (c as Uses.Nest).prompt == d.words: n = c
		var ok := false
		var at := n.spot.origin
		for a in 36:
			# a free place on the floor (or on what stands beside it) from which it can be reached
			var q := at + Vector3.FORWARD.rotated(Vector3.UP, a * TAU / 12.0) * float([0.62, 0.36, 0.80][a / 12])
			var h := World.ray(Vector3(q.x, at.y + 0.30, q.z), Vector3(q.x, at.y - 1.0, q.z))
			if h.is_empty() or not cat.finder._room_at(h.position + Vector3.UP * 0.01): continue
			await stand(h.position, at)
			if use.best != n: continue
			var i := await start(d.words)
			await ticks(170)
			ok = i == n and cat.pose == &"sleep" and cat.global_position.distance_to(at) < 0.06
			if ok: break
			cat.acts.stop()
		expect(ok, "%s: %s at %s, wanted %s" % [d.words, cat.pose, cat.global_position, at])
		if ok: await film(1, 10, Vector3(0.7, 0.55, -0.45))
		await leave()


func _mess() -> void:
	Spills.pour(&"milk", Vector3(-3.3, 0.3, -0.4), 0.10, Vector3.ZERO, false)
	await ticks(130)
	await stand(Vector3(-3.3, 0.01, 0.15), Vector3(-3.3, 0, -0.4))
	var p: Puddle
	for n in get_tree().get_nodes_in_group(&"mess"): if n is Puddle: p = n
	var i := await start("milk")
	await film(2, 60)
	var was := p._dry
	await ticks(240)
	expect(i is Uses.Lick and (not is_instance_valid(p) or p._dry > was + 0.1), "spilled milk is licked up: %.2f" % (p._dry if is_instance_valid(p) else 1.0))
	await leave()


func _litter() -> void:
	var n := get_tree().get_first_node_in_group(&"litter") as Node3D
	await stand(n.global_position + Vector3(-0.42, 0.0, 0.0), n.global_position)
	var i := await start("litter")
	await film(3, 80, Vector3(-0.75, 0.42, -0.2))
	for k in 500:
		await ticks(1)
		if not cat.acts.is_busy(): break
	expect(i is Uses.Litter and i.time > 7.9, "the litter box is used for %.1f s" % (i.time if i else 0.0))


func _knead() -> void:
	var cute := [0]
	var hear := func(kind: StringName, _at: Vector3, _a: float) -> void: cute[0] += 1 if kind == &"knead" else 0
	Bus.cute.connect(hear)
	cat.teleport(Vector3(-1.2, 0.62, 2.42), 0.0)
	await ticks(60)
	var i := await start("knead")
	await film(2, 60)
	await ticks(200)
	Bus.cute.disconnect(hear)
	expect(i is Uses.Knead and cute[0] >= 2, "the blanket is kneaded %d times on %s" % [cute[0], cat.floor_surf])
	await leave()
