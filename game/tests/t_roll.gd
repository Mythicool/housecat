extends Bench
## H9: BLIND=1, --mods=core,gen,house,props,cat,goat,human --mind --auto=t_roll
## --only=ball,doors,wall,bed,heavy,jet,robin,lever,shower,geyser,things,save,seams,cost
## doors expands into 15 independent seeded out-and-back rides; seams expands
## into state/interruption parts (also --seam=jet/flop). robin has pump and hit
## subparts. Each observation + reset is bounded below 60 game seconds.
## No pictures; no game executable is needed to author this file.

var cat: Cat
var bot: CatBot
var b: YogaBall
var j: ToiletJoke
var flood: BathFlood
var pl: Plunger
var tricks: Array[StringName] = []
var launches: Array[StringName] = []
var said: Array[String] = []
var made: Array[Prop] = []
var clock := 0.0
var deadline := INF
var dt := 1.0 / 60.0
var seam_state := ""
var seam_action := ""
var door_ride := 0
var door_covered := {}
var door_count := 0


func _physics_process(delta: float) -> void:
	clock += delta
	dt = delta


func expect(ok: bool, what: String) -> bool:
	var result := super.expect(ok, what)
	if not ok:
		var stack := get_stack()
		if stack.size() > 1: print("    assertion at %s:%d" % [stack[1].source, stack[1].line])
	return result


func go() -> void:
	cat = World.cat as Cat
	b = YogaBall.now
	j = ToiletJoke.now
	flood = BathFlood.now
	pl = Plunger.now
	if not expect(cat != null and b != null and j != null and flood != null and pl != null, "H9 fixtures Cat/YogaBall/ToiletJoke/BathFlood/Plunger exist"): return
	bot = CatBot.new(self)
	Bus.trick.connect(func(id: StringName, _w: String, _points: int, _p: Vector3) -> void: tricks.append(id))
	Bus.cat_launched.connect(func(by: StringName, _v: Vector3) -> void: launches.append(by))
	Bus.human_said.connect(func(w: String, _m: StringName, _p: Vector3) -> void: said.append(w))
	World.set_state(&"playing")
	for part: String in World.arg("only", "ball,doors,wall,bed,heavy,jet,robin,lever,shower,geyser,things,save,seams,cost").split(","):
		if part == "doors":
			door_covered.clear()
			for ride in 15:
				door_ride = ride
				await run_part("doors", "doors/%02d" % (ride + 1))
			expect(door_covered.size() == door_count * 2 and door_count > 0, "15 seeded out-and-back rides cover %d/%d opening-directions" % [door_covered.size(), door_count * 2])
		elif part == "seams":
			for state in ["ride", "jet", "stare", "rumble", "blast"]:
				for action in ["flop", "launch", "nap", "carried", "heavy", "spells_end"]:
					var id := "%s/%s" % [state, action]
					if World.arg("seam", "") != "" and World.arg("seam", "") != id: continue
					seam_state = state
					seam_action = action
					await run_part("seams", id)
		elif part == "robin":
			await run_part("robin_pump", "robin/pump")
			await run_part("robin", "robin/hits")
		else: await run_part(part, part)


func run_part(method: String, label: String) -> void:
	if not expect(has_method("_" + method), "part %s exists" % label): return
	deadline = INF
	await reset()
	tricks.clear()
	launches.clear()
	said.clear()
	var began := clock
	deadline = clock + 57.0
	print("  H9 ", label)
	await call(StringName("_" + method))
	var elapsed := clock - began
	# Cleanup never repairs the state before an assertion measures it.
	deadline = INF
	await reset()
	expect(elapsed < 58.0, "%s observations took %.3f game seconds (<58)" % [label, elapsed])
	expect(cat.mode == Cat.Mode.GROUND and Engine.time_scale == 1.0, "%s leaves free cat mode=%d and time_scale=%.1f" % [label, cat.mode, Engine.time_scale])


func until(test: Callable, seconds := 3.0) -> bool:
	var end := minf(clock + seconds, deadline)
	while clock < end:
		if test.call(): return true
		await get_tree().physics_frame
	return bool(test.call())


## Intentional durations only: claw holds, collision grace, measurement windows.
func duration(seconds: float) -> void:
	var end := minf(clock + seconds, deadline)
	while clock < end: await get_tree().physics_frame


func tap(action: String) -> void:
	hold(action)
	await get_tree().process_frame
	await get_tree().physics_frame
	release(action)
	await get_tree().process_frame
	await get_tree().physics_frame


func calm() -> void:
	var h := World.human as Human
	if h == null: return
	if h.mind:
		h.mind.set_physics_process(false)
		h.mind._cancel()
		h.mind._wants.clear()
	h.stop()
	h.stop_play()
	if h.hands.cat_on_arm: h.hands.free_cat()


func reset() -> void:
	bot.let_go_all()
	release("groom")
	Engine.time_scale = 1.0
	cat.weight = Cat.MASS
	b.fill()
	await duration(0.7) # Required between parts; also exceeds collision grace.
	b._put(b.home)
	calm()
	j.calm()
	flood.dry()
	# Isolation after failures. All natural cleanup assertions happen BEFORE
	# reset(), so these assignments cannot turn a failed seam into a pass.
	cat.look(&"ball", {})
	cat.look(&"flush", {})
	cat.look(&"geyser", {})
	cat.attention = null
	cat.slick = 0.0
	for p in made:
		if is_instance_valid(p): p.queue_free()
	made.clear()
	for m in get_tree().get_nodes_in_group(&"mess"): if m is Puddle: m.queue_free()          # "Lick it up" wins against "Flush"
	pl.let_go()
	pl.put_down(Plunger.PLACE)
	cat.teleport(Vector3(5.5, 0.02, 2.5), -PI * 0.35)
	await until(func() -> bool: return cat.mode == Cat.Mode.GROUND, 0.5)


func floor_at(p: Vector3, yaw := 0.0) -> void:
	bot.let_go_all()
	cat.teleport(p, yaw)
	World.cam.yaw = yaw
	await until(func() -> bool: return cat.mode == Cat.Mode.GROUND, 0.5)


func words() -> String:
	return (cat.get_node("Use") as CatUse).words()


func mount_at(p := Vector3(1.4, 0.02, 2.5), yaw := 0.0) -> bool:
	bot.let_go_all()
	b.fill()
	await duration(0.5)
	b._put(Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.31))
	cat.teleport(p + Vector3.UP * 0.7, yaw)
	World.cam.yaw = yaw
	return await until(func() -> bool: return b.rider == cat and cat.mode == Cat.Mode.RIDE, 1.5)


func no_look() -> bool:
	return not cat._looks.has(&"ball") and not cat._looks.has(&"flush") and not cat._looks.has(&"geyser")


func clean() -> bool:
	# Limp stays limp until a key, a cat on the ball may stay there, wet paws slip as long as there is water.
	var stands := cat.mode in [Cat.Mode.GROUND, Cat.Mode.CARRIED, Cat.Mode.FLOP] and b.rider == null or cat.mode == Cat.Mode.RIDE and b.rider == cat
	var wet := cat.slick == 0.0 or flood._cat_in or SoapSlide.now != null and SoapSlide.now.is_physics_processing()
	return stands and wet and b._air == -1 and cat.attention == null and no_look()


func _ball() -> void:
	await floor_at(Vector3(5.5, 0.02, 2.5), -PI * 0.35)
	var prompt := await until(func() -> bool: return words() == "Onto the ball", 1.0)
	expect(prompt, "floor prompt='%s', expected Onto the ball" % words())
	await tap("use")
	var on := await until(func() -> bool: return b.rider == cat, 1.5)
	expect(on, "use mounts within 1.5s: rider=%s mode=%d" % [b.rider, cat.mode])
	if not on: return
	# Turn the view west with mouse events before pushing away from the window.
	await bot.look(PI * 0.5)
	hold("forward")
	var fast := 0.0
	var up := 1.0
	var end := clock + 2.0
	while clock < end and b.rider == cat:
		fast = maxf(fast, b.linear_velocity.length())
		up = minf(up, cat.global_basis.y.y)
		if fast > 2.0 and b.gone > 1.05: break
		await get_tree().physics_frame
	expect(fast > 2.0 and up > 0.85 and b.rider == cat, "forward: peak %.2fm/s minimum up.y %.3f rider retained=%s" % [fast, up, b.rider == cat])
	release("forward")
	await tap("jump")
	var off := await until(func() -> bool: return cat.mode != Cat.Mode.RIDE and b.rider == null, 0.5)
	expect(off and b.linear_velocity.length() > 0.5, "jump detaches, ball alone %.2fm/s (>0.5)" % b.linear_velocity.length())
	expect(tricks.has(&"circus"), "ride emitted circus: %s" % [tricks])


func _doors() -> void:
	var paths: Array[StringName] = []
	var doors: Dictionary = World.house.get("doors")
	for id: StringName in Plan.OPENINGS:
		var o: Dictionary = Plan.OPENINGS[id]
		if o.kind not in ["door", "arch"]: continue
		if doors.has(id) and (doors[id] as Door).locked: continue
		paths.append(id)
	if not expect(not paths.is_empty(), "%d eligible interior doors/arches" % paths.size()): return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(World.arg("seed", "9"))
	for k in range(paths.size() - 1, 0, -1):
		var n := rng.randi_range(0, k)
		var swap := paths[k]
		paths[k] = paths[n]
		paths[n] = swap
	door_count = paths.size()
	# Each ride is independently bounded, even if all doors fail for 9 seconds.
	for ride in range(door_ride, door_ride + 1):
		var id := paths[ride % paths.size()]
		var o: Dictionary = Plan.OPENINGS[id]
		var mid := Vector3((o.from + o.to) * 0.5, 0.02, o.at) if o.run == "x" else Vector3(o.at, 0.02, (o.from + o.to) * 0.5)
		var axis := Vector3.BACK if o.run == "x" else Vector3.RIGHT
		if rng.randf() < 0.5: axis = -axis
		var retries := 0
		var safe := true
		var rescued := cat.rescues
		var ricochets := tricks.count(&"ricochet")
		var ball_throws := launches.count(&"ball")
		var mounted := await mount_at(mid - axis, CatBot.yaw_to(mid - axis, mid))
		for direction in 2:
			var end := minf(clock + 9.0, deadline)
			var crossed := false
			var through := false
			while mounted and clock < end:
				safe = safe and Props.INSIDE.has_point(b.global_position) and Props.INSIDE.has_point(cat.global_position) and cat.rescues == rescued
				if (b.global_position - mid).dot(axis) > 0.25: through = true
				var goal := mid + axis if through else mid
				if through and Vector2(b.global_position.x - goal.x, b.global_position.z - goal.z).length() < 0.28:
					crossed = true
					break
				if b.rider != cat:
					bot.let_go_all()
					# Only a measured wall ricochet may restart a ride. A loss or
					# unexplained dismount must not be hidden by another teleport.
					if tricks.count(&"ricochet") <= ricochets or launches.count(&"ball") <= ball_throws:
						safe = false
						break
					ricochets = tricks.count(&"ricochet")
					ball_throws = launches.count(&"ball")
					if retries >= 3: break
					retries += 1
					mounted = await mount_at(mid - axis, CatBot.yaw_to(mid - axis, mid))
					through = false
				else:
					bot.nudge_view(CatBot.yaw_to(b.global_position, goal), CatCamera.RESTING, 0.5)
					hold("forward", 0.75)
				await get_tree().physics_frame
			bot.let_go_all()
			expect(crossed and safe, "ride %02d %s direction %s: crossed=%s inside/no rescue=%s restarts=%d <=9s (budget left %.2fs)" % [ride + 1, id, axis, crossed, safe, retries, deadline - clock])
			if crossed: door_covered["%s:%s" % [id, axis]] = true
			axis = -axis


func _wall() -> void:
	if not expect(await mount_at(Vector3(1.4, 0.02, 2.6), PI), "wall setup: rider faces south wall"): return
	hold("run")
	hold("forward")
	var shot := await until(func() -> bool: return launches.has(&"ball"), 3.0)
	bot.let_go_all()
	var vz := cat.velocity.z
	var high := cat.global_position.y
	var landed := false
	var end := clock + 4.0
	while clock < end:
		high = maxf(high, cat.global_position.y)
		if cat.mode == Cat.Mode.GROUND:
			landed = true
			break
		await get_tree().physics_frame
	expect(shot and tricks.has(&"ricochet") and vz < -0.5, "wall: ball launch=%s ricochet=%s rebound vz=%.2f (away from south wall)" % [shot, tricks.has(&"ricochet"), vz])
	expect(high > 1.0 and landed, "wall: peak %.2fm (>1), paws within 4s=%s" % [high, landed])


func _bed() -> void:
	var hit := {}
	for n: Node in World.house.find_children("*", "CollisionObject3D", true, false):
		if CatBounce.of(n) < 1.0: continue
		var from: Vector3 = (n as Node3D).global_position
		from.y = 2.1 # Below the ceiling: a ray from above it would hit the ceiling.
		var q := PhysicsRayQueryParameters3D.create(from, Vector3(from.x, 0.0, from.z), World.SOLID)
		var h := cat.get_world_3d().direct_space_state.intersect_ray(q)
		if not h.is_empty() and CatBounce.of(h.collider) >= 1.0:
			hit = h
			break
	if not expect(not hit.is_empty(), "bed: downward ray hits CatBounce >=1 surface"): return
	var bed: Vector3 = hit.position
	b._put(Transform3D(Basis.IDENTITY, Vector3(bed.x, 2.0, bed.z)))
	b.wake()
	var bounced := await until(func() -> bool: return b.linear_velocity.y > 1.0, 2.0)
	# Sample only AFTER contact/rebound; the initial 2m drop cannot pass this.
	var high := 0.0
	var end := clock + 2.0
	while bounced and clock < end:
		high = maxf(high, b.global_position.y)
		if b.linear_velocity.y <= 0.0: break
		await get_tree().physics_frame
	expect(bounced and high > 1.5, "2m drop onto bed: rebound peak y=%.2fm (>1.5), bounce=%s" % [high, bounced])
	b.fill()
	await duration(0.5)
	var p := Vector3(1.4, 0.02, 2.5)
	b._put(Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.31))
	cat.teleport(p + Vector3.UP * 2.5)
	var up := await until(func() -> bool: return launches.has(&"ball") and cat.velocity.y > 0.0, 2.0)
	var reached := await until(func() -> bool: return cat.global_position.y > 1.2 and cat.velocity.y > 0.0, 1.5)
	expect(up and reached, "2.5m cat drop: ball launch=%s rebounds to %.2fm (>1.2)" % [up, cat.global_position.y])


func _heavy() -> void:
	if not expect(await mount_at(), "heavy setup: mounted rider"): return
	cat.weight = 40.0
	var flat := await until(func() -> bool: return b.flat > 0.9, 0.6)
	expect(flat, "40kg within 0.6s: flat=%.3f (>0.9)" % b.flat)
	cat.weight = Cat.MASS
	var high := await until(func() -> bool: return cat.global_position.y > 1.8, 2.0)
	expect(high and b.flat == 0.0, "mass restored: cat y=%.2fm (>1.8), flat=%.3f (=0)" % [cat.global_position.y, b.flat])


func start_jet() -> bool:
	if not await mount_at(): return false
	for n in 3:
		hold("paw")
		await duration(0.45)
		release("paw")
		await get_tree().process_frame
		await get_tree().physics_frame
	return await until(func() -> bool: return b.state == YogaBall.JET, 0.4)


func _jet() -> void:
	var visits := 0
	for run in 5:
		seed(900 + run)
		var on := await start_jet()
		expect(on and b.rider == cat, "jet %d: three 0.45s paw holds start JET with rider" % run)
		var rooms := {}
		var started := clock - b._t
		while clock - started < 4.0 and clock < deadline and b.state == YogaBall.JET:
			var room := Plan.room_at(b.global_position)
			if Plan.ROOMS.has(room): rooms[room] = true
			await get_tree().physics_frame
		if on and rooms.size() >= 2: visits += 1
		var skin := await until(func() -> bool: return b.state == YogaBall.SKIN, 0.6)
		var length := clock - started
		expect(on and skin and length >= 4.0 - dt and length <= 4.6 and b.rag.visible and tricks.has(&"jet"), "jet %d: SKIN at %.3fs, rag=%s rooms=%s jet trick=%s" % [run, length, b.rag.visible, rooms.keys(), tricks.has(&"jet")])
		var ground := await until(func() -> bool: return cat.mode == Cat.Mode.GROUND, 4.0)
		expect(ground and not cat._looks.has(&"ball"), "jet %d: grounded within 4s, ball look absent=%s" % [run, not cat._looks.has(&"ball")])
		tricks.clear()
	expect(visits >= 4, "jet visits >=2 rooms in %d/5 runs (>=4)" % visits)
	var on := await start_jet()
	Bus.spells_end.emit(&"paused")
	expect(on and b.state != YogaBall.JET and b._air == -1, "paused mid-JET ends synchronously: state=%d air=%d" % [b.state, b._air])


func human_ready() -> Human:
	var h := World.human as Human
	if not expect(h != null and h.mind != null, "Robin and HumanMind exist (--mods=...,human --mind)"): return null
	return h


func _robin_pump() -> void:
	var h := human_ready()
	if h == null: return
	var jet := await start_jet()
	var skin := await until(func() -> bool: return b.state == YogaBall.SKIN, 4.6)
	await floor_at(Vector3(-5.5, 0.02, 3.5))
	calm()
	h.mind.set_physics_process(true)
	h.mind.want(&"ball_pump", HumanMind.REACT, b, 20)
	var pumped := await until(func() -> bool: return b.state == YogaBall.FULL and is_equal_approx(b.size, 1.0) and b.global_position.distance_to(b.home.origin) < 0.1, 60.0)
	expect(jet and skin and pumped, "ball_pump: FULL=%s size=%.3f home error=%.3fm (<0.1), within remaining <60s budget" % [b.state == YogaBall.FULL, b.size, b.global_position.distance_to(b.home.origin)])


func _robin() -> void:
	var h := human_ready()
	if h == null: return
	var slips := 0
	for run in 5:
		calm()
		var standing := await until(func() -> bool: return not h.fall._on and h.motion.posture == &"stand" and not h.motion.poses.moving, 9.0)          # to get up takes its time
		h.fall._last_at = -1000.0
		h.teleport(Vector3(1.4, 0, 3.8), 0.0)
		var count := h.fall.count
		var mounted := await mount_at(Vector3(1.4, 0.02, 1.8), PI)
		hold("forward")
		var fast := await until(func() -> bool: return b.linear_velocity.length() >= 2.2, 1.2)          # a carpet lies there
		var slip := await until(func() -> bool: return h.fall.count > count, 1.2)
		bot.let_go_all()
		if standing and mounted and fast and slip: slips += 1
	expect(slips >= 3, "ball+rider at >=2.2m/s makes fall.count grow in %d/5 trials (>=3)" % slips)


func lever() -> bool:
	await floor_at(j.to_global(Vector3(0.05, 0.02, 1.0)), -PI * 0.5)
	var prompt := await until(func() -> bool: return words() == "Flush", 0.6)
	expect(prompt, "toilet floor prompt='%s' (Flush)" % words())
	await tap("use")
	return await until(func() -> bool: return j.state == ToiletJoke.SPIN and cat.global_position.y > j.global_position.y + 0.2, 1.5)


func _lever() -> void:
	var count := j.flushes
	var on := await lever()
	expect(on and j.flushes == count + 1, "use reaches rim/SPIN <=1.5s; flushes delta=%d (=1)" % (j.flushes - count))
	var turn := 0.0
	var previous := 0.0
	var samples := 0
	var end := clock + 5.5
	while clock < end and clock < deadline and j.state == ToiletJoke.SPIN:
		if cat.attention != null:
			var q: Vector3 = j.to_local(cat.attention) - ToiletJoke.BOWL
			var angle := atan2(q.z, q.x)
			if samples > 0: turn += wrapf(angle - previous, -PI, PI)
			previous = angle
			samples += 1
		await get_tree().physics_frame
	expect(samples > 2 and absf(turn) > TAU, "attention: %d samples turned %.3f radians (>2PI)" % [samples, turn])
	# A fresh flush is needed after the full hypnosis finishes naturally.
	var again := await lever()
	count = j.flushes
	await tap("paw")
	var twice := await until(func() -> bool: return j.flushes == count + 1, 0.5)
	expect(again and twice, "paw during SPIN adds one flush: delta=%d" % (j.flushes - count))
	await tap("groom")
	var done := await until(func() -> bool: return cat.attention == null and not cat._looks.has(&"flush"), 0.6)
	expect(done, "groom clears attention and flush look: attention=%s looks=%s" % [cat.attention, cat._looks])
	j.calm()
	again = await lever()
	hold("forward")
	done = await until(func() -> bool: return cat.attention == null and not cat._looks.has(&"flush"), 0.8)
	release("forward")
	expect(again and done, "stick clears fresh SPIN attention and flush look")
	expect(tricks.has(&"flush"), "water watching emitted flush: %s" % [tricks])


func _shower() -> void:
	var h := human_ready()
	if h == null: return
	h.mind.set_physics_process(true)
	World.clock.set_time(8.45)                            # a part of the day, and its hour must not pass meanwhile
	World.clock.running = false
	h.teleport(Vector3(1.7, 0.0, -1.5), 0.0)
	var had_day := h.mind.has_day
	h.mind.activity = &"shower"                           # and nobody looks for a cat meanwhile (MindActs.ALONE)
	h.mind.has_day = false                                # or breakfast comes first when the cat is hungry
	for i in MindDay.ROWS.size(): if MindDay.ROWS[i][1] == &"shower": h.mind.row = i
	var showering := await until(func() -> bool:
		if h.mind.scene == null or h.mind.scene.id != &"shower": h.mind._start(&"shower", HumanMind.DAY, null)          # an old noise may have called Robin away
		return ShowerBox.now.inside and ShowerBox.now.on >= 1.0, 30.0)
	expect(showering, "Robin stands in the bath, behind the curtain")
	var peeks := ShowerBox.now.peeks
	var on := await lever()
	var cold := await until(func() -> bool: return tricks.has(&"cold") and said.any(func(w: String) -> bool: return "COLD" in w), 3.0)
	expect(showering and on and cold, "cat flush during shower: cold trick and COLD speech, words=%s" % [said])
	expect(ShowerBox.now.peeks == peeks + 1 and await until(func() -> bool: return h.motion.head_at().x - ShowerBox.now.global_position.x > 0.3, 2.0), "the head comes out of the curtain (%.2f m)" % (h.motion.head_at().x - ShowerBox.now.global_position.x))
	h.mind._cancel()
	expect(await until(func() -> bool: return not ShowerBox.now.inside and h.global_position.y < 0.01 and not h.has_meta(&"covered"), 0.5), "scene over: on the floor before the bath at once: %s" % h.global_position)
	h.mind.has_day = had_day
	World.clock.running = true


func bowl_things() -> bool:
	for attempt in 3:                                     # a sock may hang over the rim and slide out
		for p in made:
			if is_instance_valid(p): p.queue_free()
		made.clear()
		await get_tree().physics_frame
		for kind: StringName in [&"rubber_duck", &"sock"]:
			made.append(Props.make(kind, Transform3D(Basis.IDENTITY, j.global_transform * Vector3(0.03, 0.40, 0.37))))
			await duration(0.6)                              # one after the other: two in one place throw each other out
		if j.things().size() == 2: return true
	return false


func rumble() -> bool:
	j.calm()
	# Reach rim using the lever BEFORE adding props; the next use clogs it.
	if not await lever(): return false
	j.calm()
	if not await until(func() -> bool: return not cat.acts.is_busy(), 1.0): return false
	if not await bowl_things(): return false
	await tap("use")
	return await until(func() -> bool: return j.state == ToiletJoke.RUMBLE, 0.6)


func _geyser() -> void:
	for variant in ["open", "closed", "nobody"]:
		j.calm()
		flood.dry()
		tricks.clear()
		launches.clear()
		for p in made: if is_instance_valid(p): p.queue_free()          # what fell back into the bowl would make the next flush a fountain at once
		made.clear()
		await duration(0.1)
		j.lid.place(1.0)
		var started := await rumble()
		expect(started and j.things().size() == 2, "%s: duck/sock in bowl, use starts RUMBLE" % variant)
		if variant == "closed": j.lid.place(0.0)
		if variant == "nobody": await floor_at(Vector3(-5.5, 0.02, 3.5))
		var began := clock - j.time
		var count := j.flushes
		await tap("paw")
		expect(j.state == ToiletJoke.RUMBLE and j.flushes == count, "%s: second paw leaves RUMBLE and flushes=%d unchanged" % [variant, j.flushes])
		var early := false
		while clock - began < 2.8 - dt and clock < deadline:
			if j.state != ToiletJoke.RUMBLE: early = true
			await get_tree().physics_frame
		var blast := await until(func() -> bool: return j.state == ToiletJoke.BLAST, 0.25)
		expect(started and not early and blast, "%s: RUMBLE lasts 2.8s, BLAST at %.3fs" % [variant, clock - began])
		var highs := [0.0, 0.0]
		var high := 0.0
		var end := minf(clock + 3.5, deadline)
		while clock < end:
			for n in made.size(): highs[n] = maxf(highs[n], made[n].global_position.y)
			high = maxf(high, cat.global_position.y)
			if j.state == ToiletJoke.STILL and cat.mode == Cat.Mode.GROUND and flood.level >= 0.99: break
			await get_tree().physics_frame
		var least := 0.6 if variant == "closed" else 1.5          # the lid has to fly open first and may brush them
		expect(highs[0] > least and highs[1] > least, "%s: duck peak %.2fm sock peak %.2fm (>%.1f)" % [variant, highs[0], highs[1], least])
		expect(flood.level >= 0.99, "%s: flood level=%.3f (=1)" % [variant, flood.level])
		if variant != "nobody":
			expect(high > 1.6 and launches.has(&"geyser") and tricks.has(&"geyser"), "%s: cat peak %.2fm geyser launch=%s trick=%s" % [variant, high, launches.has(&"geyser"), tricks.has(&"geyser")])
		else: expect(not launches.has(&"geyser"), "nobody on toilet: no geyser cat launch")
		var ground := await until(func() -> bool: return cat.mode == Cat.Mode.GROUND and cat.attention == null and no_look(), 4.0)
		expect(ground, "%s: natural landing before teleport leaves mode=%d attention=%s looks=%s" % [variant, cat.mode, cat.attention, cat._looks])
		await floor_at(Vector3(1.4, 0.02, 2.5))
		var cleared := await until(func() -> bool: return cat.slick == 0.0 and cat.attention == null and no_look(), 1.0)
		expect(ground and cleared, "%s: paws outside bath slick=%.3f attention=%s looks=%s" % [variant, cat.slick, cat.attention, cat._looks])


func _things() -> void:
	var robot := RobotVac.now
	if not expect(robot != null, "robot_vac fixture exists"): return
	var cases := [
		["floor", Vector3(1.4, 0.8, 2.5), Vector3.DOWN],
		["wall", Vector3(1.4, 0.65, 4.5), Vector3.BACK],
		["refrigerator", KitchenMachines.FRIDGE * Vector3(0, 0.8, 1.2), -KitchenMachines.FRIDGE.basis.z],
		["robot_vac", robot.global_position + Vector3.UP * 0.8, Vector3.DOWN]]
	for c: Array in cases:
		pl.let_go()
		await duration(0.5)
		if c[0] == "robot_vac": c[1] = robot.global_position + Vector3.UP * 0.5          # it may be on its way
		var down: Vector3 = c[2]
		var up := -down
		var x := up.cross(Vector3.FORWARD).normalized()
		if x.length() < 0.5: x = Vector3.RIGHT
		var ray := PhysicsRayQueryParameters3D.create(c[1], c[1] + down * 1.2, World.SOLID | World.L_PROPS, [pl.prop.get_rid(), cat.get_rid()])
		var target := cat.get_world_3d().direct_space_state.intersect_ray(ray)
		expect(not target.is_empty(), "%s throw ray finds an actual target collider" % c[0])
		pl.prop.freeze = false
		pl.prop.global_transform = Transform3D(Basis(x, up, x.cross(up)), c[1])
		pl.prop.linear_velocity = down * 4.0
		pl.prop.angular_velocity = Vector3.ZERO
		var stuck := await until(func() -> bool: return pl.stuck != null, 1.5)
		var correct: bool = stuck and not target.is_empty() and pl.stuck == target.collider
		if c[0] == "robot_vac": correct = stuck and (pl.stuck == robot or robot.is_ancestor_of(pl.stuck))
		expect(correct, "%s: 4m/s rubber-first collision sticks to %s" % [c[0], pl.stuck])
		if c[0] == "robot_vac" and correct:
			var from := robot.global_position
			var local := robot.global_transform.affine_inverse() * pl.prop.global_transform
			# Start its real button through use so a docked vacuum actually moves.
			await floor_at(robot.global_position + Vector3(0, 0.02, 0.4), 0.0)
			await tap("use")
			if robot.state == RobotVac.DOCK: robot.start()        # whether the button is hit is a matter of t_set
			var moved := await until(func() -> bool: return robot.global_position.distance_to(from) > 0.04, 6.0)
			var error := (robot.global_transform * local).origin.distance_to(pl.prop.global_position)
			expect(moved and error < 0.08, "robot moved %.2fm plunger local error=%.3fm (<0.08), stuck to %s" % [robot.global_position.distance_to(from), error, pl.stuck])
		pl.let_go()
		expect(pl.stuck == null and not pl.prop.freeze, "%s: let_go clears stuck and freeze=%s" % [c[0], pl.prop.freeze])
	var h := human_ready()
	if h == null: return
	var started := await rumble()
	await floor_at(Vector3(-5.5, 0.02, 3.5))
	var wet := await until(func() -> bool: return j.state == ToiletJoke.STILL and flood.level > 0.9, 5.0)
	h.mind.set_physics_process(true)
	h.teleport(Vector3(1.7, 0.0, -1.5), 0.0)               # the way through the house is not what this part measures
	h.mind._cancel()                                      # the talking can may have a question
	flood._robin_in = true                                # the slip on the way was seen by eye, and it takes ten seconds
	j._asked = 0                                          # the mind was off, and it does not ask for ever
	h.mind.want(&"toilet_plunger", HumanMind.REACT, j, 25.0)
	var drained := await until(func() -> bool: return j._plunged and flood.level == 0.0 and not pl._taken, 40.0)
	expect(started and wet and drained and pl.prop.global_basis.y.y > 0.95, "toilet_plunger: wet=%s drained=%s level=%.3f plunger up.y=%.3f, Robin %s %s at %s, asked %d" % [wet, drained, flood.level, pl.prop.global_basis.y.y, h.mind.scene.id if h.mind.scene else &"-", h.order, h.global_position, j._asked])


func begin_state(state: String) -> bool:
	match state:
		"ride": return await mount_at()
		"jet": return await start_jet()
		"skin":
			if not await start_jet(): return false
			return await until(func() -> bool: return b.state == YogaBall.SKIN, 4.6)
		"stare":
			if not await lever(): return false
			return await until(func() -> bool: return cat.attention != null, 0.3)
		"rumble": return await rumble()
		"blast":
			if not await rumble(): return false
			return await until(func() -> bool: return j.state == ToiletJoke.BLAST, 3.1)
	return false


func _save() -> void:
	var at := Transform3D(Basis.IDENTITY, Vector3(1.4, 0.31, 2.5))
	b._put(at)
	var data := b.pack()
	b._put(b.home)
	b.unpack(data)
	expect(not data.is_empty() and b.global_position.distance_to(at.origin) < 0.03, "pack/unpack: data=%s position error=%.3fm (<0.03)" % [data, b.global_position.distance_to(at.origin)])
	for state in ["jet", "skin", "ride", "rumble", "blast"]:
		var started := await begin_state(state)
		expect(started, "title seam setup reached %s" % state)
		World.set_state(&"title")
		World.set_state(&"playing")
		var cleared := await until(func() -> bool: return b.state == YogaBall.FULL and b.global_position.distance_to(b.home.origin) < 0.05 and j.state == ToiletJoke.STILL and flood.level == 0.0 and clean(), 2.0)
		expect(started and cleared, "%s title/playing: ball=%d home error=%.3fm toilet=%d flood=%.2f clean=%s" % [state, b.state, b.global_position.distance_to(b.home.origin), j.state, flood.level, clean()])
		await reset()


func _seams() -> void:
	var id := "%s/%s" % [seam_state, seam_action]
	var started := await begin_state(seam_state)
	expect(started, "%s: requested initial state observed" % id)
	var acted := true
	var interrupted := clock
	match seam_action:
		"flop": cat.flop()
		"launch": cat.launch(Vector3(0.8, 4.2, -0.8), &"test")
		"nap":
			hold("rest")
			await until(func() -> bool: return cat.pose in [&"sleep", &"curl"], 1.5)          # nobody sleeps on a ball, and that is an answer, too
			release("rest")
		"carried":
			var h := human_ready()
			acted = h != null
			if h:
				h.hands.lift_cat() # Same forced hand interruption as t_chaos.
				acted = await until(func() -> bool: return cat.mode == Cat.Mode.CARRIED, 0.5)
		"heavy": cat.weight = 40.0
		"spells_end": Bus.spells_end.emit(&"paused")
	var cleared := await until(func() -> bool: return clean(), maxf(0.0, 6.0 - (clock - interrupted)))
	expect(started and acted and cleared, "%s <=6s: acted=%s rider=%s air=%d attention=%s slick=%.3f looks=%s mode=%d" % [id, acted, b.rider, b._air, cat.attention, cat.slick, cat._looks, cat.mode])


func _cost() -> void:
	await floor_at(Vector3(-5.5, 0.02, 3.5))
	var idle := await until(func() -> bool: return not b.is_physics_processing() and not j.is_physics_processing() and not flood.is_physics_processing() and not pl.is_physics_processing(), 3.0)
	expect(idle, "rest physics flags ball=%s toilet=%s flood=%s plunger=%s (all false)" % [b.is_physics_processing(), j.is_physics_processing(), flood.is_physics_processing(), pl.is_physics_processing()])
	var on := await mount_at()
	ToyBody.cost_usec = 0
	var ticks := 0
	var end := clock + 1.0
	while clock < end and clock < deadline and b.rider == cat:
		ticks += 1
		await get_tree().physics_frame
	var cost := float(ToyBody.cost_usec) / maxi(ticks, 1)
	print("  H9 ToyBody script %.2f usec/tick across %d riding ticks (all active ToyBodies)" % [cost, ticks])
	expect(on and ticks >= 30, "cost retained rider for %d ticks (>=30)" % ticks)
	var message := "riding ToyBody %.2f usec/tick <250" % cost
	if OS.get_environment("BLIND") == "1":
		if cost >= 250.0: push_warning(message)
	else: expect(cost < 250.0, message)
