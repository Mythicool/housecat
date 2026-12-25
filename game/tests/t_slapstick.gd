extends CatBench
## Robin loses their balance (package G2). Pictures land in shots/g2.
##   FPS=60 TAG=g2 bash tools/gd.sh 300 --resolution 320x180 -- --auto=t_slapstick --mind --only=fall,windmill,skate,reasons,drop,scene,climb,rodeo,audience,chase,again
##   --film=sit,windmill,skate,...   sheets from the side, the front and the height of the cat

var robin: Human
var mind: HumanMind
var cat: Cat
var slips: Array = []
var tricks: Array = []
var said: Array = []


func go() -> void:
	dir = dir.path_join("g2")
	DirAccess.make_dir_recursive_absolute(dir)
	robin = World.human as Human
	mind = robin.mind
	cat = World.cat as Cat
	seed(int(World.arg("seed", "5")))
	World.set_state(&"playing")
	World.clock.running = false
	Bus.human_slipped.connect(func(cause: StringName, dropped: Array, pos: Vector3) -> void: slips.append([cause, dropped, pos]))
	Bus.trick.connect(func(id: StringName, words: String, points: int, _p: Vector3) -> void: tricks.append([id, words, points]))
	Bus.human_said.connect(func(w: String, m: StringName, _p: Vector3) -> void:
		said.append(w)
		if World.args.has("talk"): print("    says (%s) %s" % [m, w]))
	for n in World.arg("only").split(",", false): await call("_part_" + n)
	for n in World.arg("film").split(",", false): await call("_film_" + n)


## Waits in the time of the game. True when the test came true.
func until(test: Callable, seconds: float) -> bool:
	var ticks := int(seconds * 60.0)
	for i in ticks:
		if test.call(): return true
		await get_tree().physics_frame
	return test.call()


func rest(seconds: float) -> void: await until(func() -> bool: return false, seconds)


## Nobody thinks, nothing is remembered, and Robin stands there.
func fresh(at: Vector3, yaw := 0.0, thinks := false) -> void:
	if mind:
		mind._cancel()
		mind._wants.clear()
		mind.senses.findings.clear()
		mind._last.clear()
		mind._hold = 0.0
		mind.has_day = false
		mind.patience = 0.85
		mind.love = 0.55
		mind.set_physics_process(thinks)
	robin.fall._last_at = -1000.0
	robin.fall._on = false
	robin.fall.forced = &""
	robin.fall.lucky = false
	for i in 2: if robin.hands.held[i]: robin.hands.let_fall(i)
	robin.teleport(at, yaw)
	robin.look(null)
	slips.clear()
	tricks.clear()
	said.clear()
	await rest(0.3)


# =====================================================================  films

## One sheet: every row is a moment, every column a camera. cams: [[from, to, fov], ...] in the space of Robin's place at the start.
func film(file: String, seconds: float, shots: int, cams: Array, width := 320) -> void:
	var base := robin.global_transform
	var list: Array[Image] = []
	for k in shots:
		for c: Array in cams:
			look(base * (c[0] as Vector3), base * (c[1] as Vector3), c[2])
			await RenderingServer.frame_post_draw
			list.append(await picture(width))
		await rest(seconds / shots)
	paste(file, list, cams.size() * 2)


## The best moment of the fall: the mug at the top, and the coffee that has left it. From the height of the cat, and near.
func _film_coffee() -> void:
	await fresh(OPEN, 1.5)
	var mug := Props.make(&"mug", Transform3D(Basis.IDENTITY, OPEN + Vector3(0.0, 1.0, 0.0)), {"holds": "coffee", "title": "mug"})
	robin.hands.grab(1, mug)
	robin.hands.take_up(1)
	await rest(0.8)
	robin.fall.forced = &"sit"
	robin.slip(&"puddle")
	await film("coffee", 0.9, 12, [[Vector3(-1.3, 0.35, -1.9), Vector3(0.0, 1.25, -0.5), 60.0]], 400)


const SIDE := [Vector3(2.6, 0.9, -0.3), Vector3(0.0, 0.75, -0.2), 45.0]
const FRONT := [Vector3(-0.9, 0.3, -2.7), Vector3(0.0, 0.75, 0.0), 48.0]


# =====================================================================  parts

const OPEN := Vector3(-3.0, 0.0, 0.5)            ## the free floor of the living room


## The lowest and the highest places of the body while something goes on.
func _limits(seconds: float, ends: Callable) -> Dictionary:
	var low := INF
	var hips := INF
	var slide := 0.0
	var foot := PackedVector3Array([Vector3.INF, Vector3.INF])
	var r := robin.motion.rig
	for i in int(seconds * 60.0):
		await get_tree().process_frame
		if ends.call(): break
		hips = minf(hips, r.hips_at.y)
		for k in 2:
			low = minf(low, minf(r.ankle[k].y, r.knee[k].y))
			var w: Vector3 = robin.motion._x * r.ankle[k]
			if robin.motion.falls.kind == &"rise" and robin.motion.shape[HumanMotionPoses.FREE][k] < 0.02 and foot[k] != Vector3.INF and robin.motion.feet.state[k] == 0 and robin.motion.feet._pitch[k] > -0.02: slide = maxf(slide, Vector2(w.x - foot[k].x, w.z - foot[k].z).length())
			foot[k] = w
	return {"low": low, "hips": hips, "slide": slide}


func _part_fall() -> void:
	await fresh(OPEN, 1.5)
	robin.fall.forced = &"sit"
	expect(robin.slip(&"puddle"), "Robin slips")
	expect(not robin.slip(&"puddle"), "but not twice at the same time")
	var t0 := robin.fall.time
	await until(func() -> bool: return robin.motion.rig.hips_at.y < 0.12, 2.0)
	var at := robin.fall.time - t0
	expect(at > 0.35 and at < 0.70, "on the seat after %.2f s" % at)
	var a := await _limits(3.0, func() -> bool: return not robin.fall.holds())
	expect(robin.fall.is_down() and a.hips > 0.08 and a.low > 0.035, "sits on the floor, hips %.3f, lowest joint %.3f" % [a.hips, a.low])
	robin.stand()
	var b := await _limits(4.0, func() -> bool: return not robin.busy() and robin.motion.settled())
	expect(robin.motion.posture == &"stand" and robin.motion.rig.hips_at.y > 0.86 and b.low > 0.035, "stands again, lowest joint %.3f" % b.low)
	expect(b.slide < 0.012, "a foot that stands does not slide on the way up: %.1f mm in one picture" % (b.slide * 1000.0))
	expect(tricks.size() == 1 and tricks[0][0] == &"slip" and tricks[0][2] == 70, "a trick: %s" % str(tricks))
	expect(not robin.slip(&"puddle"), "not again for 12 seconds")
	robin.fall._last_at = -1000.0
	robin.sit(Plan.stations.sofa.at)
	await until(func() -> bool: return not robin.busy(), 20.0)
	expect(not robin.slip(&"puddle"), "not while sitting")
	# an order in the middle of the fall
	await fresh(OPEN, 1.5)
	robin.fall.forced = &"sit"
	robin.slip(&"puddle")
	await rest(0.3)
	robin.go_to(&"kitchen_window" if Plan.stations.has(&"kitchen_window") else &"desk")
	expect(await until(func() -> bool: return not robin.busy(), 30.0), "an order in the middle of the fall is done afterwards")


func _part_windmill() -> void:
	await fresh(OPEN, 1.5)
	robin.fall.forced = &"windmill"
	expect(robin.slip(&"ball"), "windmill")
	var a := await _limits(4.0, func() -> bool: return not robin.fall.holds())
	expect(robin.motion.posture == &"stand" and a.hips > 0.70 and a.low > 0.035, "saved, hips never below %.2f" % a.hips)


func _part_skate() -> void:
	await fresh(OPEN, 1.5)
	robin.fall.forced = &"skate"
	expect(robin.slip(&"puddle"), "skates")
	var from := robin.global_position
	var then: bool = robin.fall._then_sit
	await until(func() -> bool: return not robin.fall.holds(), 4.0)
	var far := robin.global_position.distance_to(from)
	expect(far > 0.55 and far < 1.25, "%.2f m over the floor, %s" % [far, "and down" if then else "and saved"])


## 20 falls in all rooms: never into furniture, never stuck.
func _part_again() -> void:
	var places := []
	for x in range(-34, 34):
		for z in range(-26, 26):
			var p := Vector3(x * 0.2, 0.0, z * 0.2)
			if robin.map.can_stand(p) and robin.map.room(p) > 0.24: places.append(p)
	var rooms := {}
	var kinds := {}
	var bad := []
	var tries := 0
	var before := &""
	var twice := 0
	while slips.size() < 1000 and tries < 400 and _count(kinds) < 22:
		tries += 1
		var p: Vector3 = places.pick_random()
		if rooms.get(Plan.room_at(p), 0) > 4: continue
		await fresh(p, randf() * TAU)
		robin.speed = 0.8
		if not robin.slip([&"puddle", &"ball", &"cat"].pick_random()): continue
		var kind := robin.fall._kind
		kinds[kind] = kinds.get(kind, 0) + 1
		if kind == before: twice += 1
		before = kind
		rooms[Plan.room_at(p)] = rooms.get(Plan.room_at(p), 0) + 1
		if not await until(func() -> bool: return not robin.fall.holds(), 5.0): bad.append(["never ends", p, kind])
		var inside := _in_things()
		if inside != "": bad.append([inside, p.snappedf(0.1), kind])
		robin.go_to(OPEN)
		if not await until(func() -> bool: return not robin.busy() and robin.motion.posture == &"stand", 40.0): bad.append(["does not go on", p, kind])
		if robin.map.near(robin.global_position, 0.3) == Vector3.INF: bad.append(["outside of the map", robin.global_position, kind])
	expect(_count(kinds) >= 20, "%d falls %s in %s, the same kind twice in a row %d times" % [_count(kinds), str(kinds), str(rooms), twice])
	expect(bad.is_empty(), "never inside of a thing, never stuck %s" % str(bad))


func _count(d: Dictionary) -> int:
	var n := 0
	for v: int in d.values(): n += v
	return n


## Is a part of the body inside of something solid? The name of it, or "".
func _in_things() -> String:
	var r := robin.motion.rig
	var x := robin.motion._x
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.03
	q.shape = s
	q.collision_mask = World.SOLID
	q.exclude = [robin.sleeper.get_rid(), robin.lap.get_rid()]
	for p: Vector3 in [r.hips_at + Vector3.UP * 0.05, r.chest_at, r.head_at, r.knee[0] + Vector3.UP * 0.03, r.knee[1] + Vector3.UP * 0.03, r.ankle[0] + Vector3.UP * 0.05, r.ankle[1] + Vector3.UP * 0.05]:
		q.transform = Transform3D(Basis.IDENTITY, x * p)
		for h in robin.get_world_3d().direct_space_state.intersect_shape(q, 4):
			return "%s in %s" % [(h.collider as Node).name, (h.collider as Node).get_parent().name]
	return ""


## The mug.
func _part_drop() -> void:
	await fresh(OPEN, 1.5)
	var mug := Props.make(&"mug", Transform3D(Basis.IDENTITY, OPEN + Vector3(0.0, 1.0, 0.0)), {"holds": "coffee", "title": "mug"})
	robin.hands.grab(1, mug)
	robin.hands.take_up(1)
	await rest(0.8)
	robin.fall.forced = &"sit"
	var broke := []
	var on_broke := func(p: Node, _at: Vector3, by_cat: bool) -> void: broke.append([p, by_cat])
	var spilled := []
	var on_spill := func(kind: StringName, _p: Vector3, _l: float, by_cat: bool) -> void: spilled.append([kind, by_cat])
	Bus.prop_broke.connect(on_broke)
	Bus.spilled.connect(on_spill)
	robin.slip(&"puddle")
	var top := 0.0
	for i in 150:
		await get_tree().physics_frame
		if is_instance_valid(mug): top = maxf(top, mug.global_position.y)
	expect(slips.size() == 1 and slips[0][1].size() == 1, "one thing flew: %s" % str(slips))
	expect(top > 1.7, "the mug rises to %.2f m" % top)
	expect(not spilled.is_empty() and spilled[0] == [&"coffee", true], "the coffee is the crime of the cat: %s" % str(spilled))
	print("  broke %s, words %s" % [str(broke), tricks])
	Bus.prop_broke.disconnect(on_broke)
	Bus.spilled.disconnect(on_spill)


## The own feet find the reasons.
func _part_reasons() -> void:
	await fresh(OPEN + Vector3(0.4, 0.0, 0.0), PI * 0.5)
	robin.fall.lucky = true
	Spills.pour(&"water", OPEN + Vector3(-0.75, 0.3, 0.0), 0.45, Vector3.ZERO, true)
	await rest(1.6)
	robin.walk([OPEN + Vector3(-2.0, 0.0, 0.0)])
	await until(func() -> bool: return not slips.is_empty(), 6.0)
	expect(not slips.is_empty() and slips[0][0] == &"puddle", "a puddle on the way: %s" % str(slips))
	await until(func() -> bool: return not robin.fall.holds(), 5.0)
	# soap, and something that rolls
	for kind: StringName in [&"soap", &"ball"]:
		await fresh(OPEN + Vector3(0.0, 0.0, 0.75), PI)
		robin.fall.lucky = true
		var things := []
		for k in 5: things.append(Props.make(kind, Transform3D(Basis.IDENTITY, OPEN + Vector3(0.098 if k % 2 == 0 else -0.098, 0.0, 1.35 + k * 0.17)), {}))
		robin.walk([OPEN + Vector3(0.0, 0.0, 2.4)])
		await until(func() -> bool: return not slips.is_empty(), 5.0)
		if slips.is_empty(): print("  %s: Robin %s, things %s, can %s" % [kind, robin.global_position, str(things.map(func(p: Prop) -> Vector3: return p.global_position.snappedf(0.01))), robin.fall.can()])
		expect(not slips.is_empty() and slips[0][0] == kind, "%s under the foot: %s" % [kind, str(slips)])
		await until(func() -> bool: return not robin.fall.holds(), 5.0)
		for p: Prop in things: if is_instance_valid(p): p.vanish()
	# the cat comes flying
	await fresh(OPEN, PI * 0.5)
	cat.teleport(OPEN + Vector3(0.0, 0.05, 1.5), 0.0)
	await rest(0.2)
	cat.launch(Vector3(0.0, 2.2, -6.0), &"sofa")
	await until(func() -> bool: return not slips.is_empty(), 1.5)
	expect(not slips.is_empty() and slips[0][0] == &"cat", "a cat as a cannon ball: %s" % str(slips))
	await until(func() -> bool: return not robin.fall.holds(), 5.0)


## The cat as a curling stone against the shins, flat on its belly and without bones. With the real keys, out of a run. Twice within a minute is a dare.
func _part_shins() -> void:
	if Tricks.me: Tricks.me.dares.unpack({"open": ["robin2"]})
	for limp: bool in [false, true]:
		for p: Prop in Props.near(OPEN, 3.2): if p.kind in [&"soap", &"ball"]: p.queue_free()          # what is left from the part before lies in the way
		if SoapSlide.now: SoapSlide.now.dry()
		await fresh(OPEN + Vector3(0.0, 0.0, -1.0), PI * 0.5)
		cat.teleport(OPEN + Vector3(0.0, 0.02, 1.9), 0.0)
		await rest(0.4)
		World.cam.yaw = 0.0                      # only now: a camera that has time looks for a better side, and "forward" goes there
		hold("forward")
		hold("run")
		await until(func() -> bool: return cat.global_position.z < OPEN.z + (0.55 if limp else 0.75), 2.0)
		var v := cat.ground_move.vel.length()
		hold("flop" if limp else "sneak")
		await until(func() -> bool: return not slips.is_empty(), 1.5)
		for k: String in ["forward", "run", "sneak", "flop"]: release(k)
		expect(not slips.is_empty() and slips[0][0] == &"cat", "%s at %.1f m/s against the shins: %s, the cat at %s" % ["limp" if limp else "on its belly", v, str(slips), cat.global_position.snappedf(0.01)])
		await until(func() -> bool: return not robin.fall.holds(), 5.0)
		await rest(1.0)
		if cat.mode == Cat.Mode.FLOP: cat.stunt.rise()
		cat.teleport(OPEN + Vector3(1.6, 0.02, 1.6), 0.0)
	if Tricks.me: expect(Tricks.me.dares.done.has("robin2"), "twice in a minute, that was a dare")


## Numbers of the body over time.
func _part_trace() -> void:
	for kind: StringName in [&"sit", &"windmill"]:
		await fresh(OPEN, 1.5)
		robin.fall.forced = kind
		robin.slip(&"puddle")
		var r := robin.motion.rig
		var was := ""
		for i in 330:
			await get_tree().process_frame
			if i == 130 and robin.fall.is_down(): robin.stand()
			var now := "hips %.2f  knees %.2f %.2f  ankles %.2f %.2f  hands %.2f %.2f" % [r.hips_at.y, r.knee[0].y, r.knee[1].y, r.ankle[0].y, r.ankle[1].y, robin.motion.hand_at(0).y, robin.motion.hand_at(1).y]
			if i % 4 == 0 and now != was: print("  %s %.2f  %s" % [robin.motion.falls.kind, robin.motion.falls.t, now])
			was = now


## With a mind: the mug, the silence, the look at the cat, a line, up again, the puddle is wiped, and the day goes on.
func _part_scene() -> void:
	World.clock.set_time(11.0)
	await fresh(OPEN + Vector3(0.5, 0.0, 0.0), PI * 0.5, true)
	cat.teleport(OPEN + Vector3(-0.2, 0.02, 1.5), 0.0)
	cat.acts.rest = &"sit"
	mind.has_day = true
	robin.fall.lucky = true
	robin.fall.forced = &"sit"
	var row := mind.row
	Spills.pour(&"water", OPEN + Vector3(-0.25, 0.3, 0.0), 0.45, Vector3.ZERO, true)
	mind.senses.findings.clear()
	await rest(1.2)
	mind._cancel()
	robin.walk([OPEN + Vector3(-2.0, 0.0, 0.0)])
	mind._hold = mind.time + 4.0
	expect(await until(func() -> bool: return not slips.is_empty(), 6.0), "slips in the middle of the day")
	var t0 := mind.time
	expect(await until(func() -> bool: return mind.scene != null and mind.scene.id == &"pratfall", 1.0), "the scene begins")
	var turned := [0.0]
	var sat := [0.0]
	await until(func() -> bool:
		if robin.motion.face.target is Cat and turned[0] == 0.0: turned[0] = mind.time - t0
		if robin.fall.is_down(): sat[0] = mind.time - t0
		return mind.scene == null or mind.scene.id != &"pratfall", 14.0)
	expect(turned[0] > 1.2 and turned[0] < 3.0, "the head turns to the cat after %.1f s" % turned[0])
	expect(sat[0] < 6.6 and robin.motion.posture == &"stand" or robin.busy(), "on the floor for %.1f s, the scene lasts %.1f s" % [sat[0], mind.time - t0])
	expect(not said.is_empty(), "says %s" % str(said))
	var wiped := await until(func() -> bool: return mind.played.get(&"wipe", 0) > 0, 12.0)
	expect(wiped, "then Robin wipes the puddle, %s" % str(mind.played))
	expect(await until(func() -> bool: return mind.scene != null and mind.scene.level == HumanMind.DAY and mind.reached.get(mind.row, false), 150.0), "and reaches the next place of the day (row %d, %s)" % [mind.row, MindDay.ROWS[mind.row][1]])
	mind.has_day = false
	# broken off at every step
	var bad := []
	for k in 16:
		await fresh(OPEN + Vector3(0.5, 0.0, 0.0), PI * 0.5, true)
		robin.fall.forced = [&"sit", &"windmill"][k % 2]
		robin.slip(&"ball")
		await rest(0.2 + k * 0.42)
		mind._cancel()
		robin.go_to(OPEN + Vector3(-0.8, 0.0, 0.8))
		if not await until(func() -> bool: return not robin.busy() and not robin.fall.holds() and robin.motion.posture == &"stand", 15.0): bad.append(k)
	expect(bad.is_empty(), "can be broken off at every step %s" % str(bad))


func _cat_at(place: Vector3, yaw: float) -> void:
	robin.rodeo._end(&"lost")
	robin.rodeo._free_at = -1000.0
	cat.teleport(place, yaw)
	await rest(0.3)


## With the keys: jump at the leg, up, and there it sits.
func _part_climb() -> void:
	await fresh(OPEN, PI * 0.5, true)
	await _cat_at(OPEN + Vector3(0.0, 0.02, 0.65), 0.0)
	hold("forward")
	await rest(0.1)
	await press("jump")
	expect(await until(func() -> bool: return cat.mode == Cat.Mode.CLIMB, 1.0), "the claws hold on to Robin")
	expect(await until(func() -> bool: return robin.rodeo.on, 4.0), "and it climbs onto their head")
	release("forward")
	await rest(1.2)
	expect(cat.global_position.y > 1.5 and cat.pose == &"loaf", "sits at %.2f m as a %s" % [cat.global_position.y, cat.pose])
	expect(await until(func() -> bool: return said.any(func(w: String) -> bool: return w.contains("CLAWS")) or mind.played.get(&"claws", 0) > 0, 0.5), "Robin says %s" % str(said))
	expect(tricks.any(func(e: Array) -> bool: return e[1] == "Shoulder ride"), "a trick %s" % str(tricks))
	await press("jump")
	await rest(0.2)
	expect(not robin.rodeo.on and cat.mode != Cat.Mode.RIDE, "the jump key jumps off")
	await rest(1.5)
	expect(cat.mode == Cat.Mode.GROUND, "and it lands")
	expect(not robin.solid.is_in_group(&"climbable"), "not again for a minute")


## 12 rides from many places with a random driver.
func _part_rodeo() -> void:
	var bad := []
	var far := 0.0
	var ends := {}
	var bumps := 0
	var opened := 0
	var by := func(how: StringName) -> void: ends[how] = ends.get(how, 0) + 1
	robin.rodeo.ended.connect(by)
	var starts := [OPEN, Vector3(1.4, 0, -1.2), Vector3(4.6, 0, 3.0), Vector3(4.6, 0, -2.6), Vector3(-3.6, 0, -3.0), Vector3(1.2, 0, 1.2)]
	for k in 12:
		await fresh(starts[k % 6], randf() * TAU, k % 2 == 0)
		if k % 3 == 0: for d: Door in robin.doors.values(): if not d.locked: d.open_to(0.0, 9.0)
		await _cat_at(robin.global_position + Vector3(0.0, 0.02, 0.5), 0.0)
		robin.rodeo._mount(cat)
		var from := robin.global_position
		var side := 0.0
		var next := 0.0
		var going := true
		while robin.rodeo.on:
			if robin.rodeo.time > next:
				next += 0.6
				for a: String in ["left", "right", "forward"]: Input.action_release(a)
				side = randf()
				if side < 0.35: hold("left")
				elif side < 0.7: hold("right")
				else: hold("forward")
			var was := robin.global_position
			await get_tree().physics_frame
			far += was.distance_to(robin.global_position)
			if robin.map.near(robin.global_position, 0.13) == Vector3.INF: bad.append([k, "outside", robin.global_position.snappedf(0.01)])
			if robin.fall.holds() and going: going = false
		for a: String in ["left", "right", "forward"]: release(a)
		bumps += robin.rodeo.bumps
		opened += robin.rodeo.doors
		if not await until(func() -> bool: return not robin.busy() and cat.mode == Cat.Mode.GROUND and not robin.hands.cat_on_arm and robin.motion.posture == &"stand", 14.0): bad.append([k, "does not end", cat.mode, robin.order, robin.motion.posture, from])
	robin.rodeo.ended.disconnect(by)
	expect(bad.is_empty(), "never into furniture, always an end %s" % str(bad.slice(0, 5)))
	expect(far > 40.0, "%.0f m in 12 rides, %d bumps, %d doors, ends %s" % [far, bumps, opened, str(ends)])
	# into a puddle
	await fresh(OPEN + Vector3(0.6, 0.0, 0.0), PI * 0.5)
	robin.fall.lucky = true
	for k in 3: Spills.pour(&"milk", OPEN + Vector3(-0.6 - k * 0.35, 0.3, 0.0), 0.5, Vector3.ZERO, true)
	await rest(1.4)
	var flew := []
	var on_launch := func(who: StringName, v: Vector3) -> void: flew.append([who, v])
	Bus.cat_launched.connect(on_launch)
	await _cat_at(robin.global_position + Vector3(0.0, 0.02, 0.5), 0.0)
	robin.rodeo._mount(cat)
	await until(func() -> bool: return not slips.is_empty(), 5.0)
	expect(not slips.is_empty() and flew.size() == 1 and flew[0][0] == &"robin", "steered into the milk: Robin slips and the cat flies %s" % str(flew))
	Bus.cat_launched.disconnect(on_launch)
	await until(func() -> bool: return not robin.fall.holds() and cat.mode == Cat.Mode.GROUND, 5.0)


func _part_audience() -> void:
	await rest(8.0)                              # runs of the parts before are counted now
	World.clock.set_time(11.0)
	for e: Array in [[80, &""], [200, &"notice"], [500, &"applause"], [1500, &"applause"]]:
		await fresh(OPEN, PI * 0.5, true)
		mind.love = 0.4
		cat.teleport(OPEN + Vector3(-1.8, 0.02, 0.3), 0.0)
		await rest(0.8)
		mind.told.clear()
		mind.played.erase(&"stunt")
		var plays := {}
		Bus.run_banked.emit(e[0], ["Backflip"], &"living")
		await until(func() -> bool:
			if robin.playing() != &"": plays[robin.playing()] = true
			return false, 5.0)
		expect(mind.told.has(e[1]) if e[1] != &"" else not mind.played.has(&"stunt"), "%d points: %s, plays %s, says %s" % [e[0], str(mind.told), str(plays.keys()), str(said)])
	mind.played.erase(&"stunt")
	Bus.run_banked.emit(500, ["Backflip"], &"living")
	await rest(1.0)
	expect(not mind.played.has(&"stunt"), "not again for 25 seconds")


func _part_chase() -> void:
	World.clock.set_time(11.0)
	# the cat lets go of it
	await fresh(OPEN, PI * 0.5, true)
	cat.teleport(OPEN + Vector3(-1.6, 0.02, 0.0), PI * 0.5)
	await rest(0.4)
	var toy := Props.make(&"ball", Transform3D(Basis.IDENTITY, cat.global_position + Vector3(-0.25, 0.02, 0.0)), {})
	var mouth := cat.get_node(^"Mouth") as CatMouth
	mouth._grab(toy)
	await rest(0.3)
	expect(cat.holding == toy, "the cat has it")
	mind.want(&"chase", HumanMind.STERN, toy, 6.0)
	var ways := [Vector3(1.2, 0.0, -1.2), Vector3(1.4, 0.0, 1.6), Vector3(-3.4, 0.0, 0.8)]
	var fastest := 0.0
	var i := 0
	var t0 := mind.time
	while mind.time - t0 < 9.0:                # the cat runs from place to place
		await get_tree().physics_frame
		fastest = maxf(fastest, robin.speed)
		var to: Vector3 = ways[i] - cat.global_position
		to.y = 0.0
		if to.length() < 0.2: i = (i + 1) % 3
		else: cat.teleport(cat.global_position + to.normalized() * 2.4 / 60.0, atan2(-to.x, -to.z))
		if cat.holding != toy: mouth._grab(toy)
	expect(mind.scene != null and mind.scene.id == &"chase" and fastest > 1.7, "Robin runs after it, %.1f m/s, says %s" % [fastest, str(said)])
	cat.teleport(OPEN + Vector3(-0.6, 0.02, 0.0), PI * 0.5)
	await rest(0.1)
	mouth.drop()
	for k in 10:
		await rest(0.7)
		if World.args.has("trace"): print("    scene %s order %s lost %s busy %s toy %s robin %s hold %s" % [mind.scene.id if mind.scene else &"-", robin.order, mind.scene.lost if mind.scene else false, robin.busy(), toy.global_position.snappedf(0.01), robin.global_position.snappedf(0.01), cat.holding])
		if robin.held("r") == toy: break
	expect(await until(func() -> bool: return robin.held("r") == toy or mind.told.has(&"pick_up"), 14.0), "and takes it back when the cat lets go")
	await until(func() -> bool: return mind.scene == null, 30.0)
	if robin.held("r"): robin.drop("r")
	toy.vanish()
	# they give up
	await fresh(OPEN, PI * 0.5, true)
	cat.teleport(Vector3(4.6, 0.02, 3.2), 0.0)
	await rest(0.2)
	var other := Props.make(&"ball", Transform3D(Basis.IDENTITY, cat.global_position + Vector3(0.0, 0.02, -0.25)), {})
	mouth._grab(other)
	mind.want(&"chase", HumanMind.STERN, other, 6.0)
	await rest(3.0)
	mind.slapstick.chase_ends = mind.time + 1.0
	expect(await until(func() -> bool: return robin.playing() == &"pant", 6.0), "out of breath at last")
	expect(await until(func() -> bool: return mind.scene == null and robin.motion.posture == &"stand", 12.0), "and it ends")
	other.vanish()


## A thing that hits Robin, and a puddle that they have seen in time.
func _part_careful() -> void:
	await until(func() -> bool: return robin.fall.time > 1.2, 3.0)             # in their first second nothing hits Robin: things still come to rest
	cat.teleport(Vector3(4.6, 0.02, 3.2), 0.0)
	await fresh(OPEN, PI * 0.5, true)
	mind.played.erase(&"flinch")
	var ball := Props.make(&"ball", Transform3D(Basis.IDENTITY, OPEN + Vector3(-1.6, 1.2, 0.0)), {}, false)
	ball.touch(&"cat")
	ball.linear_velocity = Vector3(7.5, 1.2, 0.0)
	expect(await until(func() -> bool: return mind.played.get(&"flinch", 0) > 0, 1.5), "a ball at 7 m/s: Robin flinches")
	expect(await until(func() -> bool: return said.any(func(w: String) -> bool: return w.contains("HEY")), 2.5), "HEY: %s" % str(said))
	if is_instance_valid(ball): ball.queue_free()                               # vanish() only hides it, and Robin slips on what nobody sees
	for p in Props.near(OPEN, 3.0): if p.global_position.y < 0.1 and p.kind in HumanFall.ROLLS: p.queue_free()          # nor on the toys of the house: this is about the puddle
	await fresh(OPEN + Vector3(0.8, 0.0, 0.0), PI * 0.5)
	robin.fall.lucky = true
	Spills.pour(&"water", OPEN + Vector3(-0.6, 0.3, 0.0), 0.5, Vector3.ZERO, true)
	await rest(1.4)
	for n: Node in get_tree().get_nodes_in_group(&"mess"): if n is Puddle: robin.fall._careful[n.get_instance_id()] = true
	robin.go_to(OPEN + Vector3(-1.9, 0.0, 0.0))
	var off := [0.0]
	print("  danger ", robin.fall.danger())
	await rest(0.2)
	print("  way ", Array(robin.way._at).filter(func(p: Vector3) -> bool: return int(p.x * 25.0) % 8 == 0).map(func(p: Vector3) -> Vector3: return p.snappedf(0.01)) if robin.way else null)
	await until(func() -> bool:
		off[0] = maxf(off[0], absf(robin.global_position.z - OPEN.z))
		return not robin.busy(), 12.0)
	print("  now ", robin.global_position, robin.order, robin.busy())
	expect(slips.is_empty() and off[0] > 0.15, "a puddle that Robin has seen: %.2f m round it, no slip" % off[0])
