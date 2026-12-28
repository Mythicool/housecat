extends "res://tests/under_bench.gd"
## The porcelain cliffs and the scale. Every part of --only= stands alone, so start them side by side:
## light, heavy (what six weights do to the cat), flat (the wrong pan), push (each piece above a pan), laugh (the jar from 9.8 m), north, south (ten throws each), small (stick, wind), ribbon, cliffs, return, hand (only keys and the camera of the game), film (pictures), cost (speed, QUIET=1 on the computer with the good card)

const Giant := preload("res://src/under/giant.gd")

var scale_: Node3D
var pieces: Node
var tricks: Array[StringName] = []
var words: Array[String] = []


func go() -> void:
	Bus.trick.connect(func(id: StringName, w: String, _p: int, _at: Vector3) -> void:
		tricks.append(id)
		words.append(w))
	await there([&"cliffs", &"spire"] if World.arg("only").contains("china") else [&"cliffs"])
	scale_ = under.part(&"cliffs").scale_
	pieces = under.part(&"cliffs").pieces
	var many := 0
	for part: Array in [[&"light", _light], [&"heavy", _heavy], [&"flat", _flat], [&"push", _push], [&"laugh", _laugh], [&"north", _many.bind(0)], [&"south", _many.bind(1)],
			[&"small", _small], [&"ribbon", _ribbon], [&"cliffs", _cliffs], [&"return", _return], [&"hand", _hand]]:
		if not wants(part[0]): continue
		if many > 0:          # a visit of its own: the part before leaves things where it threw them
			await home()
			await there()
		many += 1
		await (part[1] as Callable).call()
	if World.arg("only").contains("fittings"): await _fittings()
	if World.arg("only").contains("glass"): await _glass()
	if World.arg("only").contains("china"): await _china()
	if World.arg("only").contains("film"): await _film()
	if World.arg("only").contains("cost"): await _cost()


## A thing falls on a pan from this height.
func drop(kind: StringName, times: float, pan: int, high: float) -> Prop:
	var p := Giant.thing(kind, Transform3D(Basis.IDENTITY, scale_.spot(pan) + Vector3(0.1, high, 0.05)), {"times": times})
	p.touch(&"cat")
	return p


## Puts the cat on a pan and lets a thing fall on the other. Returns the highest point and the highest speed of the cat.
func shot(kind: StringName, times: float, cat_on: int, high: float) -> Dictionary:
	var cat := World.cat as Cat
	cat.teleport(scale_.spot(cat_on) + Vector3.UP * 0.02, PI * 0.5)
	await wait(50)
	var p := drop(kind, times, 1 - cat_on, high)
	var kg := p.mass
	var r := {"kg": kg, "top": 0.0, "fast": 0.0, "up": 0.0, "low": 99.0, "flew": false}
	var t := 0
	while t < 420:
		await get_tree().physics_frame
		t += 1
		r.top = maxf(r.top, cat.global_position.y)
		if cat.velocity.y > 0.0: r.fast = maxf(r.fast, cat.velocity.length())          # the throw. How fast a cat falls is the matter of the cat
		r.up = maxf(r.up, cat.velocity.y)
		r.flew = r.flew or cat.stunt.by == &"scale"
		if r.flew and cat.mode == Cat.Mode.GROUND: break
	r["at"] = cat.global_position
	r["secs"] = t / 60.0
	if is_instance_valid(p) and not p.is_broken: p.queue_free()
	return r


func _light() -> void: await _weights([[&"mug", 1.4], [&"mug", 2.2], [&"jar", 1.8]], 0.0)
func _heavy() -> void: await _weights([[&"vase", 2.2], [&"jar", 2.5], [&"book", 2.2]], 9.0)


## list: kind and size, from pan to pan. least: so high each of them throws the cat.
func _weights(list: Array, least: float) -> void:
	var cat := World.cat as Cat
	var before := cat.rescues
	var last := 0.0
	for i in list.size():
		var r := await shot(list[i][0], list[i][1], i % 2, 8.0)
		print("  %-5s x%.1f  %5.2f kg  cat to %5.2f m, up with %5.2f, at most %5.2f m/s, %.1f s, lands at %s" % [list[i][0], list[i][1], r.kg, r.top, r.up, r.fast, r.secs, r.at])
		expect(r.fast <= 11.05, "not faster than 11 m/s")
		expect(r.top >= least, "above %.0f m" % least)
		expect(r.top > last or least > 0.0, "heavier is higher")
		last = r.top
	expect(cat.rescues == before, "no rescue")
	expect(tricks.has(&"scale_fly"), "Fair weight")


func _flat() -> void:
	var cat := World.cat as Cat
	cat.teleport(scale_.spot(0) + Vector3.UP * 0.02, 0.0)
	for i in 50: await get_tree().physics_frame
	expect(cat.mode == Cat.Mode.GROUND, "the cat is standing before the vase drops")
	var hits := []
	scale_.landed.connect(func(pan: int, force: float, by: Node3D) -> void:
		hits.append([pan, snappedf(force, 0.01), by.name if is_instance_valid(by) else "gone", cat.mode]))
	var vase := drop(&"vase", 2.2, 0, 8.0)
	# At high frame rates 110 rendered frames can precede impact, while
	# on a busy machine the cat can recover before that same frame.
	var tick := 0
	while tick < 150 and not (tricks.has(&"scale_flat") and cat.mode == Cat.Mode.FLOP):
		await get_tree().physics_frame
		tick += 1
	print("  vase tick %d, cat mode %d, pan hits %s, tricks %s" % [tick, cat.mode, hits, tricks])
	if is_instance_valid(vase): print("  vase at ", vase.global_position, ", cat at ", cat.global_position)
	expect(tricks.has(&"scale_flat") and cat.mode == Cat.Mode.FLOP, "under the vase the cat is flat")
	for i in 400: await get_tree().physics_frame
	expect(absf(scale_.tilt) < 0.15, "after a while it is nearly level: %.3f" % scale_.tilt)


## The slow push of a paw against one of the pieces above the pans: a ball that moves like the one of CatPaw, only faster. Returns the pan that it has hit, -1 for none.
func slow_push(p: Object) -> int:
	var thing := p.thing as Prop
	thing.touch(&"cat")
	var ball := AnimatableBody3D.new()
	ball.sync_to_physics = false
	var c := CollisionShape3D.new()
	var b := SphereShape3D.new()
	b.radius = 0.02
	c.shape = b
	ball.add_child(c)
	ball.collision_layer = World.L_PAW
	ball.position = thing.center() + Vector3(thing.look.box.get_longest_axis_size() * 0.5 + 0.05, -thing.look.box.size.y * 0.15, 0)
	World.stage.add_child(ball)
	var got := [-1]
	var hear := func(pan: int, _push_: float, by: Node3D) -> void: if by == thing: got[0] = pan
	scale_.landed.connect(hear)
	var t := 0
	while t < 600 and got[0] < 0 and is_instance_valid(thing) and not (thing.global_position.y < 0.8 and t > 60):
		await get_tree().physics_frame
		if is_instance_valid(thing) and thing.global_position.y > p.home.origin.y - 0.05: ball.position.x -= 0.0035
		t += 1
	scale_.landed.disconnect(hear)
	ball.queue_free()
	return got[0]


func _push() -> void:
	(World.cat as Cat).teleport(Vector3(30, 0.5, 12), 0.0)
	pieces.take_wool()
	var good := 0
	var clear := true
	for i in pieces.ABOVE.size():
		var p: Object = pieces.all[i]
		var kg: float = p.thing.mass
		var pan := await slow_push(p)
		good += 1 if pan == (0 if p.home.origin.z < 0.0 else 1) else 0
		print("  %-10s %.2f kg from %4.1f m  hits pan %d" % [p.kind, kg, p.home.origin.y, pan])
		await wait(30)
		if p.foot >= 0 and (pan >= 0 or not pieces.lives(p) or p.thing.global_position.y < p.home.origin.y - 0.05):
			if p.pressure > 0.0: clear = false
			if DisplayServer.get_name() != "headless" and pieces._feet.get_instance_color(p.foot).a > 0.0: clear = false          # without a window the engine keeps no colours and answers black, which is solid
	expect(good >= pieces.ABOVE.size() - 1, "%d of %d pieces hit the pan below them after a slow push" % [good, pieces.ABOVE.size()])
	expect(clear, "fallen pieces leave no contact marks above the pans")


## The first laugh: the blue jar from 9.8 m, the cat beside the sleeper in the other pan.
func _laugh() -> void:
	var cat := World.cat as Cat
	cat.teleport(scale_.spot(1) + Vector3(-0.35, 0.02, -0.25), PI * 0.5)
	await wait(50)
	var r := [0.0, 0.0]
	var watch := func() -> void:
		r[0] = maxf(r[0], cat.global_position.y)
		if cat.velocity.y > 0.0: r[1] = maxf(r[1], cat.velocity.length())
	get_tree().physics_frame.connect(watch)
	var pan := await slow_push(pieces.all[2])
	await wait(200)
	get_tree().physics_frame.disconnect(watch)
	expect(pan == 0, "the blue jar from 9.8 m comes down in the north pan")
	expect(r[0] > 9.0 and r[1] <= 11.05, "it throws the cat to %.2f m, with %.2f m/s" % r)
	expect(tricks.has(&"scale_fly") and words.has("Double launch"), "Double launch, because the wool flies along: %s" % [words])


## Ten throws in a row from one pan, with the stick to the left and to the right.
func _many(pan: int) -> void:
	var cat := World.cat as Cat
	var before := cat.rescues
	var flew := 0
	var ends: Array[Vector3] = []
	var kinds: Array = [[&"vase", 2.2], [&"mug", 2.3], [&"jar", 2.2], [&"book", 2.0], [&"snow_globe", 2.4]]
	for i in 10:
		var side := 0.0 if i % 3 == 0 else (1.0 if i % 3 == 1 else -1.0)
		cat.driver = func(c: Cat) -> void: c.wish = Vector3(0, 0, side) if side != 0.0 and (c.mode == Cat.Mode.FALL and c.air_left > 0.0 and c.leap.flight() < 0.03) else Vector3.ZERO
		var r := await shot(kinds[i % 5][0], kinds[i % 5][1], pan, 5.0 + i % 4 * 2.0)
		flew += 1 if r.flew else 0
		ends.append(r.at)
		if r.fast > 11.05: expect(false, "throw %d has %.2f m/s" % [i, r.fast])
	cat.driver = Callable()
	print("  they end at %s" % [ends])
	expect(flew == 10, "%d of 10 throws from pan %d" % [flew, pan])
	expect(cat.rescues == before, "no rescue")
	expect(ends.all(func(p: Vector3) -> bool: return p.y > 0.4), "nobody ends below the floor")
	expect(Props.all.all(func(p: Prop) -> bool: return p.global_position.y > -0.4), "no thing below the floor")


## The stick before the throw turns it, wind pushes the nearer pan, the ribbon can be climbed.
func _small() -> void:
	var cat := World.cat as Cat
	var ways: Array[float] = []
	for z: float in [-1.0, 0.0, 1.0]:
		cat.teleport(scale_.spot(1) + Vector3(0, 0.02, 0), PI * 0.5)
		await wait(40)
		cat.driver = func(c: Cat) -> void: c.wish = Vector3(0, 0, z) * 0.25
		await wait(2)
		scale_.hit(0, 45.0)
		cat.driver = Callable()
		await wait(6)
		ways.append(rad_to_deg(atan2(cat.velocity.z, -cat.velocity.x)))
		await wait(200)
	expect(ways[0] < -15.0 and absf(ways[1]) < 5.0 and ways[2] > 15.0, "the stick turns the throw: %s degrees" % [ways])
	cat.teleport(scale_.spot(0) + Vector3(0, 0.02, 0), PI * 0.5)
	await wait(40)
	scale_.blown(Vector3(39.5, 1.5, 3.0), Vector3.RIGHT, 1.0)
	await wait(10)
	expect(cat.stunt.by == &"scale" and cat.velocity.y > 6.0, "a full sneeze at the south pan throws the cat from the north pan")
	await wait(220)


## Up the satin ribbon with the claws, from the floor to 9.8 m.
func _ribbon() -> void:
	var cat := World.cat as Cat
	cat.teleport(Vector3(43.9, 0.52, -5.0), -PI * 0.5)
	await wait(10)
	_steer(Vector3(46.0, 0.5, -5.0))
	await wait(20)
	await press("jump", 0.05)
	hold("forward")
	var high := 0.0
	for i in 1300:
		await get_tree().physics_frame
		high = maxf(high, cat.global_position.y)
		if cat.mode == Cat.Mode.GROUND and cat.global_position.y > 9.7: break
	release("forward")
	_stop()
	expect(cat.global_position.y > 9.7, "up the ribbon to 9.8 m: highest %.2f, now %s" % [high, cat.global_position])


## Everything stands, nothing trembles, and a cat comes from the floor to the top on the stairs.
func _cliffs() -> void:
	var cat := World.cat as Cat
	expect(pieces.all.size() == 29, "28 pieces and a ball of wool: %d" % pieces.all.size())
	cat.teleport(Vector3(30, 0.5, 12), 0.0)
	await wait(240)
	var off: Array[String] = []
	for p in pieces.all: if not pieces.is_home(p): off.append("%s at %s, home %s" % [p.kind, p.thing.global_position, p.home.origin])
	expect(off.is_empty(), "after four seconds everything stands where it was put %s" % [off])
	var loose: Array[String] = []          # a thing that sleeps hangs in the air until somebody wakes it, so look for what carries it
	for p in pieces.all:
		if p != pieces.wool and cat.ray(p.home.origin + Vector3(0.06, 0.05, 0), p.home.origin + Vector3(0.06, -0.06, 0)).is_empty(): loose.append("%s %s" % [p.kind, p.home.origin])
	expect(loose.is_empty(), "something carries each of them %s" % [loose])
	print("  longest bite of the building: %.1f ms, all of it %.0f ms" % [under.bites.get(&"cliffs", 0.0), under.build_ms.cliffs])
	var Case: GDScript = load("res://src/under/cliffs/case.gd")
	for i in range(-1, 5):
		var s: float = Case.stairs(i)
		var y: float = 0.5 if i < 0 else Case.TOPS[i]
		var up: float = Case.TOPS[i + 1]
		cat.teleport(Vector3(45.85, y + 0.02, s * 4.6), -PI * 0.5)
		await wait(10)
		var ok := await _walk([Vector3(45.85, y, s * 5.4), Vector3(45.85, y + (up - y) * 0.52, s * 7.3)], 5.0)
		cat.finder.forget()
		var top := cat.global_position.y
		var there := false
		for tries in 4:
			_steer(Vector3(45.85, up, s * 5.2))
			await wait(12)
			await press("jump", 0.05)
			await wait(50)
			there = absf(cat.global_position.y - up) < 0.25
			if there: break
		_stop()
		expect(there, "from %.1f m up to %.1f m by the stairs (stack %s %.2f, now at %s)" % [y, up, ok, top, cat.global_position])


## Walks with the keys: the camera looks where the way goes, and the stick is held ahead.
func _walk(points: Array, secs_: float) -> bool:
	var cat := World.cat as Cat
	for p: Vector3 in points:
		var t := 0
		while t < secs_ * 60.0:
			_steer(p)
			await get_tree().physics_frame
			t += 1
			if Vector2(cat.global_position.x - p.x, cat.global_position.z - p.z).length() < 0.3: break
	_stop()
	return Vector2(cat.global_position.x - points[-1].x, cat.global_position.z - points[-1].z).length() < 0.5


func _steer(to: Vector3) -> void:
	var cat := World.cat as Cat
	cat.driver = func(c: Cat) -> void:
		var way := to - c.global_position
		way.y = 0.0
		c.wish = way.normalized() if way.length() > 0.1 else Vector3.ZERO
		c.running = false


func _stop() -> void: (World.cat as Cat).driver = Callable()


func _return() -> void:
	var cat := World.cat as Cat
	var a: Object = pieces.all[2]          # the blue jar breaks, the book only falls
	var b: Object = pieces.all[3]
	World.props.smash(a.thing, a.thing.global_position)
	var c: Object = pieces.all[12]
	World.props.smash(c.thing, c.thing.global_position)
	(b.thing as Prop).global_position = Vector3(42.0, 0.6, 5.5)
	(b.thing as Prop).touch(&"cat")
	cat.teleport(Vector3(26, 0.5, 0), PI * 0.5)          # it looks away
	await wait(60)
	expect(not pieces.lives(a) and not pieces.is_home(b), "one is broken, one lies below")
	await wait(60 * 34)
	expect(pieces.is_home(b), "the book stands on its edge again")
	expect(pieces.is_home(a), "there is a new blue jar above the pan")
	expect(not pieces.lives(c), "what stood elsewhere stays broken for this visit")
	await home()
	await there([&"cliffs"])
	await wait(20)
	expect(pieces.all.all(func(p: Object) -> bool: return pieces.is_home(p)), "at the next visit all stand there")
	expect(Props.all.all(func(p: Prop) -> bool: return p.global_position.y > -0.4), "nothing below the floor")


## Matched views through the clear rim, up from the ruler and across
## the knot where the ruler hangs. Then let it leave the hair tie.
func _glass() -> void:
	var marble: Node3D = under.part(&"cliffs").marble
	var at: Vector3 = marble.ball.global_position
	var end: Vector3 = marble.TO
	var knot := end + Vector3(0.18, 0.52, 0.37)
	await sheet("cat_eye", [[at + Vector3(-0.85, 0.10, 0.25), at, 48.0],
		[at + Vector3(-0.33, 0.14, -0.82), at, 47.0],
		[at + Vector3(-0.16, -0.06, 0.51), at - Vector3.UP * 0.156, 45.0],
		[knot + Vector3(-0.81, -0.05, 0.30), knot - Vector3.UP * 0.16, 55.0]], 2, 800)
	var sweep := []
	for offset: float in [-0.84, -0.52, 0.52, 0.84]:
		sweep.append([at + Vector3(-1.18, 0.08, 0.0), at + Vector3.BACK * offset, 49.0])
	await sheet("glass_edge", sweep, 2, 720, 6)
	marble.shove(at, (marble.TO - marble.FROM).normalized() * 1.2)
	look(Vector3(43.0, 5.3, 2.65), at)
	await wait(14)
	expect(marble.runs or marble.loose != null, "the marble rolls downhill")
	await snap("rolling")
	# Follow the real ball. Sample by distance so a slow render does not
	# turn the last shot into a picture of the empty ruler.
	var sequence: Array[Image] = []
	var start: float = marble.s
	var deadline := Engine.get_physics_frames() + 210
	for i in 6:
		while marble.s < start + i * 0.136 and not marble.loose and Engine.get_physics_frames() < deadline:
			await get_tree().physics_frame
		if marble.loose or Engine.get_physics_frames() >= deadline: break
		var here: Vector3 = marble.ball.global_position
		look(here + Vector3(-0.78, 0.12, 0.36), here, 46.0)
		sequence.append(await picture(640))
	expect(sequence.size() == 6, "six views along the first turn of the marble")
	paste("glass_turn", sequence, 2)


## Inspect the handles and all three snow globes before moving anything.
func _china() -> void:
	await TexBaker.finish()
	var figures := []
	var castings := {}
	var contacts := 0
	for item in pieces.all:
		if item.foot >= 0 and pieces._feet.get_instance_color(item.foot).a > 0.95:
			var centre: Vector3 = pieces._feet.get_instance_transform(item.foot).origin
			if centre.distance_to(item.thing.global_position) < 0.006: contacts += 1
		if item.kind != &"figure": continue
		var prop := item.thing as Prop
		var mesh := item.figure as ArrayMesh
		for child in prop.get_children():
			if child is MeshInstance3D and child.mesh == mesh and mesh.get_surface_count() == 1:
				castings[mesh] = true
				var box: AABB = child.transform * mesh.get_aabb()
				var at := prop.to_global(box.get_center())
				var span := maxf(box.size.y, box.size.z * 0.72)
				figures.append([at + Vector3(-1.53, 0.41, 0.55) * span, at, 44.0])
				var margin := INF
				for v: Vector3 in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
					if v.y < 0.0001: margin = minf(margin, (child.global_transform * v).x - item.bounds.position.x)
				expect(is_finite(margin) and margin >= 0.0 and absf(box.position.y) < 0.0001
					and box.end.y <= prop.look.box.size.y + 0.0001, "%s fits its height and rests behind the bevel (%.1f mm)" % [item.o.title, margin * 1000])
				print("  %s: %d triangles, %s" % [item.o.title, mesh.surface_get_array_index_len(0) / 3, mesh.get_aabb()])
	expect(castings.size() == 6, "six different glazed figures with a single surface each")
	expect(contacts == 27 and pieces._feet.instance_count == 27, "all round feet rest on shelf or cover in one batch")
	await sheet("cliffs_figures", figures, 2, 720, 12)
	var cups := []
	var printed := 0
	for item in pieces.all:
		if item.kind != &"mug": continue
		var cup := item.thing as Prop
		for child in cup.get_children():
			if child is MeshInstance3D and child.mesh == cup.look.mesh and child.get_surface_override_material(0) == pieces._china:
				printed += 1
		var high := cup.look.box.size.y
		var at := cup.global_position + Vector3.UP * (high * 0.48)
		for sign_: float in [-1.0, 1.0]:
			cups.append([at + Vector3(-1.48, 0.63, 0.74 * sign_) * high, at, 46.0])
	expect(cups.size() == 6, "three mugs stand on the shelves")
	expect(printed == 3 and pieces._china != null, "all three prints share a glaze and preserve the prop mesh")
	await sheet("cliffs_china", cups, 2, 720)
	var globes := []
	for item in pieces.all:
		if item.kind == &"snow_globe": globes.append(item.thing)
	for item in under.part(&"spire").drops.things:
		if item.kind == &"snow_globe": globes.append(item.prop)
	if not expect(globes.size() == 3, "globes on the book, the top shelf and the tin"): return
	expect(pieces._train != null and pieces._train.get_aabb().is_equal_approx(globes[0].look.fill.get_aabb()),
		"the train still fits the same glass")
	var views := []
	for globe: Prop in globes:
		var high := globe.look.box.size.y
		var at := globe.global_position + Vector3.UP * (high * 0.51)
		var front := Vector3.BACK if globe == globes.back() else Vector3.LEFT
		views.append([at + high * (front * 1.58 + Vector3.UP * 0.46), at, 43.0])
		views.append([at + high * (front.rotated(Vector3.UP, 0.62) * 1.1 + Vector3.UP * 0.15), at, 31.0])
	await sheet("cliffs_globes", views, 2, 720)


func _fittings() -> void:
	var drawer := Vector3(41.33, 0.715, 0)
	var pan: Vector3 = scale_.spot(1)
	await sheet("cliffs_fittings", [
		[drawer + Vector3(-1.17, 0.13, -0.28), drawer, 40.0],
		[drawer + Vector3(-0.36, 0.08, 0.22), drawer + Vector3.LEFT * 0.054, 34.0],
		[pan + Vector3(-0.98, -0.91, 0.84), pan - Vector3.UP * 0.18, 58.0],
		[pan + Vector3(-0.47, -0.74, 0.32), pan + Vector3(-0.31, -0.095, 0.21), 52.0]], 2, 800)
	await sheet("cliffs_bindings", [
		[Vector3(46.15, 4.97, -0.43), Vector3(47.72, 5.46, -0.48), 57.0],
		[Vector3(46.67, 5.13, 2.25), Vector3(47.72, 5.36, 2.64), 59.0],
		[Vector3(42.81, 4.92, -2.85), Vector3(43.41, 4.69, -3.55), 44.0],
		[Vector3(44.00, 6.15, 4.33), Vector3(44.98, 4.77, 3.56), 60.0]], 2, 800)
	await sheet("cliffs_feet", [
		[Vector3(46.46, 4.97, -0.43), Vector3(47.77, 4.69, -0.48), 47.0],
		[Vector3(46.96, 4.89, 2.24), Vector3(47.91, 4.66, 2.58), 46.0],
		[Vector3(44.21, 4.96, 4.35), Vector3(44.79, 4.63, 3.83), 53.0],
		[Vector3(45.91, 4.90, 4.91), Vector3(46.16, 4.70, 3.55), 48.0]], 2, 800)


func _film() -> void:
	await sheet("cliffs_scale", [[Vector3(36.5, 2.2, -4.5), Vector3(42.5, 2.6, 0), 60.0], [Vector3(40.2, 2.6, 1.6), Vector3(42.5, 1.7, 3.2), 50.0], [Vector3(39.4, 4.0, 0.3), Vector3(42.3, 4.0, 0), 45.0], [Vector3(39.5, 1.0, 5.2), Vector3(42.5, 1.6, 2.2), 50.0]], 2, 900)
	await sheet("cliffs_case", [[Vector3(28, 3.2, 0), Vector3(46, 8.0, 0), 62.0], [Vector3(38.6, 0.8, -6.6), Vector3(44.5, 4.2, -1.5), 68.0], [Vector3(45.7, 10.15, -6.2), Vector3(45.0, 9.9, 1.0), 65.0], [Vector3(43.75, 10.75, -3.35), Vector3(42.5, 1.8, -3.0), 62.0]], 2, 900)


## As the player does it: the cat stands behind the blue jar, the paw key is held. Then it sits in the pan, and the picture is that of the game.
func _hand() -> void:
	var cat := World.cat as Cat
	var p: Object = pieces.all[2]
	var got := [-1]
	scale_.landed.connect(func(pan: int, _force: float, by: Node3D) -> void: if by == p.thing: got[0] = pan)
	cat.teleport(p.home.origin + Vector3(0.42, 0.01, 0.0), PI * 0.5)
	await wait(60)
	await _shot("cliffs_hand_jar")
	hold("paw")
	var t := 0
	while t < 900 and is_instance_valid(p.thing) and p.thing.global_position.y > p.home.origin.y - 0.4:
		await get_tree().physics_frame
		t += 1
	release("paw")
	await wait(100)
	expect(got[0] == 0, "the paw key pushes the jar over the edge in %.1f s, and it hits pan %d" % [t / 60.0, got[0]])
	cat.teleport(scale_.spot(1) + Vector3(-0.35, 0.02, -0.2), PI * 0.5)
	await wait(80)
	await _shot("cliffs_hand_pan")
	drop(&"vase", 2.2, 0, 8.0)
	while cat.stunt.by != &"scale" and t < 2000:
		await get_tree().physics_frame
		t += 1
	for i in 3:
		await wait(14 + i * 22)
		await _shot("cliffs_hand_fly%d" % i)
	expect(cat.stunt.by == &"scale", "it flies")


func _shot(file: String) -> void: if DisplayServer.get_name() != "headless": await snap(file, 800)


func _cost() -> void:
	var cat := World.cat as Cat
	cat.teleport(Vector3(37.0, 0.52, 0.0), -PI * 0.5)
	await wait(60)
	await perf("before the cliffs", 4.0)
	cat.teleport(scale_.spot(1) + Vector3(-0.3, 0.02, 0), PI * 0.5)
	await wait(60)
	await perf("in the pan", 4.0)
	var t0 := Time.get_ticks_usec()
	for i in 200: scale_._physics_process(1.0 / 60.0)
	print("  the scale takes %.3f ms in a tick" % ((Time.get_ticks_usec() - t0) / 200000.0))
	t0 = Time.get_ticks_usec()
	for i in 200: pieces._physics_process(1.0 / 60.0)
	print("  the pieces take %.3f ms in a tick" % ((Time.get_ticks_usec() - t0) / 200000.0))
