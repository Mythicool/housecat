extends CatBench
## The cat without dignity: turning over, going limp, trampolines, wall kicks, belly slide, camera, riding.
## In the gym:    TAG=g1 bash tools/gd.sh 300 --resolution 640x360 -- --auto=t_stunt --mods=core,cat
## In the house:  the same with --mods=core,gen,house,props,cat
## part:  --only=flip,flop,pop,speed,bounce,walls,slide,camera,ride,random,cost       other random keys: --seed=7

const GYM_PARTS := ["flip", "flop", "pop", "throws", "speed", "bounce", "walls", "slide", "camera", "ride", "chain", "slow", "random", "cost", "film", "try"]

var cat: Cat
var bot: CatBot
var home := Vector3.ZERO         ## a free place on a wooden floor
var tricks: Array = []           ## [id, words, points]
var thrown: Array[StringName] = []
var in_gym := false


func go() -> void:
	cat = World.cat as Cat
	bot = CatBot.new(self)
	World.set_state(&"playing")
	in_gym = World.stage.get_node_or_null("House") == null and not World.arg("mods").contains("house")
	if in_gym: World.stage.add_child(GymRoom.new())
	else: home = Vector3(-3.3, 0.02, 0.4)          # in the house the jump key goes to the place that the eye looks at, so a hop on the spot can only be judged in the gym
	Bus.trick.connect(func(id: StringName, words: String, points: int, _p: Vector3) -> void: tricks.append([id, words, points]))
	Bus.cat_launched.connect(func(by: StringName, _v: Vector3) -> void: thrown.append(by))
	await secs(0.3)
	var only := World.arg("only").split(",", false)
	for part: String in GYM_PARTS:
		if not has_method("_test_" + part) or not only.is_empty() and not only.has(part) or part in ["film", "try"] and only.is_empty(): continue
		print("-- ", part)
		await stand()
		await call("_test_" + part)
		bot.let_go_all()


## Back on its paws at a place, nothing is pressed.
func stand(at := Vector3.INF, yaw := 0.0) -> void:
	bot.let_go_all()
	cat.teleport(home if at == Vector3.INF else at, yaw)
	await bot.ticks(12)
	tricks.clear()
	thrown.clear()


func on_paws(seconds := 2.0) -> bool:
	return await bot.until(func() -> bool: return cat.mode == Cat.Mode.GROUND, seconds)


func count(id: StringName) -> int:
	return tricks.filter(func(t: Array) -> bool: return t[0] == id).size()


# --- turning over ---

func _test_flip() -> void:
	var s := cat.stunt.spin
	s._begin(Vector3.RIGHT, &"flip")
	s._turn(deg_to_rad(180.0))
	s._turn(deg_to_rad(179.0))
	expect(tricks.is_empty(), "359 degrees are nothing")
	s._turn(deg_to_rad(1.01))
	expect(tricks.size() == 1 and tricks[0][1] == "Backflip" and tricks[0][2] == 40, "360 degrees are one trick: %s" % [tricks])
	s.reset()
	for row: Array in [[["back"], &"flip", "Backflip"], [["forward"], &"flip", "Front flip"], [["left"], &"roll", "Barrel roll"], [["right", "forward"], &"corkscrew", "Corkscrew"]]:
		await stand()
		await press("jump", 0.12)
		for k: String in row[0]: hold(k)
		hold("stalk")
		await on_paws()
		var up := rad_to_deg(s.off())
		expect(tricks.size() == 1 and tricks[0][0] == row[1] and tricks[0][1] == row[2], "one hop is enough for a %s: %s, %.0f degrees off" % [row[2], tricks, up])
	await stand()
	var p := cat.global_position
	await press("jump", 0.12)
	hold("stalk")
	hold("back")
	await on_paws()
	if in_gym: expect(Vector2(cat.global_position.x - p.x, cat.global_position.z - p.z).length() < 0.05, "the stick does not steer the hop while it turns the cat (%.2f m)" % cat.global_position.distance_to(p))
	expect(not cat.stalking, "the key that turned the cat does not make it stalk after the landing")
	for fps: int in [30, 60, 144]:
		Engine.max_fps = fps
		await stand()
		cat.launch(Vector3(0, 7.0, 0), &"test")
		await bot.ticks(2)
		hold("stalk")
		var sum := 0.0
		var first := 0
		for i in 200:
			await get_tree().physics_frame
			if s.on: sum += s.pace / 60.0
			if first == 0 and sum > 0.05: first = i
			if i > 25 and cat.air_left < 0.3: release("stalk")          # the key arrives with the next picture
			if cat.mode == Cat.Mode.GROUND: break
		expect(count(&"flip") == int(sum / TAU) and first <= 5, "%d pictures per second: %.0f degrees are %d flips, it starts after %d ticks" % [fps, rad_to_deg(sum), count(&"flip"), first])
		expect(cat.mode == Cat.Mode.GROUND and s.off() < 0.05, "it rights itself in time")
	Engine.max_fps = 0


# --- without bones ---

## Is the middle of the cat inside of a wall or a piece of furniture?
func is_inside() -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.035
	q.shape = s
	q.collision_mask = World.SOLID
	q.transform.origin = cat.global_position + Vector3.UP * Cat.RADIUS
	return not cat.space.intersect_shape(q, 1).is_empty()


func _test_flop() -> void:
	await press("flop")
	expect(cat.mode == Cat.Mode.FLOP and cat.pose == &"flop", "one key and the bones are gone")
	await bot.ticks(90)
	var b := cat.stunt.limp
	expect(b.global_position.y - cat.global_position.y > 0.03 and b.linear_velocity.length() < 0.1 and b.global_position.y < home.y + 0.11, "it lies on the floor (middle %.3f m high)" % (b.global_position.y - home.y))
	await secs(1.5)
	expect(cat.mode == Cat.Mode.FLOP, "and stays there when nobody does anything")
	await press("flop", 0.03)
	var t := 0
	while cat.mode != Cat.Mode.GROUND and t < 60:
		await get_tree().physics_frame
		t += 1
	expect(t <= 13 and cat.mode == Cat.Mode.GROUND, "the same key: on its paws after %.2f s" % (t / 60.0))
	await bot.ticks(20)
	var motion: CatMotion = cat.get_node_or_null(^"Motion")
	if motion: expect(motion.title == &"stand" and motion.root_x == Transform3D.IDENTITY and motion.rig._old == 0.0, "nothing of the sack is left in the pose (%s)" % motion.title)
	# X, X, X in a row
	for i in 6: await press("flop", 0.05)
	await bot.ticks(3)
	expect(cat.mode != Cat.Mode.FLOP and await on_paws(1.0), "six quick keys end on the paws")
	if not in_gym: return
	# out of a run
	await stand(home, 0.0)
	hold("forward")
	hold("run")
	await bot.ticks(50)
	var v := cat.speed
	var p := cat.global_position
	await press("flop", 0.03)
	release("run")
	release("forward")
	await bot.ticks(100)
	var far := cat.global_position.distance_to(p)
	expect(cat.mode == Cat.Mode.FLOP and far > 0.7 and far < 4.0, "limp at %.1f m/s it tumbles on for %.1f m" % [v, far])
	await stand(Vector3(0, 0.02, 0))
	cat.launch(Vector3(0, 7.5, 0))
	await bot.ticks(6)
	await press("flop", 0.03)
	await bot.ticks(3)
	expect(cat.mode == Cat.Mode.FLOP and cat.global_position.y > 0.4, "limp in the air")
	hold("jump")
	await bot.until(func() -> bool: return cat.mode != Cat.Mode.FLOP, 0.4)
	release("jump")
	expect(cat.mode == Cat.Mode.FALL, "the jump key gives the bones back in the air")
	await on_paws()


## [place, yaw, metres] of the longest straight way that is free for a whole cat.
func _lane() -> Array:
	var best := [home, 0.0, 0.0]
	for x in range(-11, 12):
		for z in range(-8, 9):
			var p := Vector3(x * 0.5, 0.02, z * 0.5)
			if Plan.room_at(p) == &"outside" or not World.ray(p + Vector3.UP * 0.9, p + Vector3.UP * 0.06).is_empty(): continue
			for i in 16:
				var yaw := i * PI / 8.0
				var d := Vector3(-sin(yaw), 0, -cos(yaw))
				var far := 9.0
				for side: float in [-0.16, 0.0, 0.16]:
					for y: float in [0.07, 0.2, 0.34]:
						var from := p + d.rotated(Vector3.UP, PI * 0.5) * side + Vector3.UP * y
						var hit := World.ray(from, from + d * far)
						if not hit.is_empty(): far = from.distance_to(hit.position)
				if far > best[2]: best = [p, yaw, far]
	return best


func _test_pop() -> void:
	if in_gym: await stand(Vector3(-6.3, 0.02, 0), -PI * 0.5)
	else:                                          # the longest free way through the house, or the cat runs into a table and that is what stops it
		var way := _lane()
		print("    a free lane of %.1f m from %s" % [way[2], way[0]])
		await stand(way[0], way[1])
		World.cam.yaw = way[1]
	hold("forward")
	hold("run")
	await bot.ticks(60)
	var v := cat.ground_move.vel.length()
	cat.stunt.flop_key()
	await bot.ticks(6)
	var limp_v := Vector2(cat.velocity.x, cat.velocity.z).length()
	cat.stunt.flop_key()
	for i in 30:
		await get_tree().physics_frame
		if cat.mode == Cat.Mode.GROUND: break
	var after := cat.ground_move.vel.length()
	expect(after > limp_v * 0.8 and after > v * 0.7, "a run goes on after a flop: %.1f m/s, limp %.1f, then %.1f" % [v, limp_v, after])
	bot.let_go_all()
	await stand()
	# beside furniture, a hundred times. It never comes back inside of something
	var rng := RandomNumberGenerator.new()
	rng.seed = int(World.arg("seed", "3"))
	var lost := cat.rescues
	var stuck := 0
	var slow := 0
	var n := 0
	fast(true)
	while n < int(World.arg("times", "100")):
		var at := _somewhere(rng)
		if at == Vector3.INF: break
		n += 1
		var before := cat.rescues
		cat.teleport(at, rng.randf() * TAU)
		await bot.ticks(4)
		cat.ground_move.start_with(cat.ahead() * rng.randf_range(0.0, 6.0), true)
		if rng.randf() < 0.3: cat.launch(cat.ahead() * rng.randf_range(0.0, 6.0) + Vector3.UP * rng.randf_range(0.0, 5.0))
		await bot.ticks(rng.randi_range(1, 8))
		cat.flop()
		await bot.ticks(rng.randi_range(2, 50))
		cat.stunt.rise()
		if is_inside():
			stuck += 1
			print("     inside at ", cat.global_position)
		if not await on_paws(1.6):
			slow += 1
			print("     not on its paws at ", cat.global_position, " mode ", cat.mode)
		await bot.ticks(20)
		if is_inside():
			stuck += 1
			print("     inside later at ", cat.global_position)
		if cat.rescues > before: print("     lost, number ", n, " from ", at)
	fast(false)
	expect(n >= 50 and stuck == 0 and slow == 0 and cat.rescues == lost, "%d times limp and back beside furniture: %d inside, %d not on its paws, %d rescues" % [n, stuck, slow, cat.rescues - lost])


## As fast as it gets, limp and with bones, against everything: nothing lets it through.
func _test_throws() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(World.arg("seed", "5"))
	var lost := cat.rescues
	var out := 0
	fast(true)
	for k in int(World.arg("times", "60")):
		var at := _somewhere(rng)
		cat.teleport(at, rng.randf() * TAU)
		await bot.ticks(3)
		var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.1, 0.9), rng.randf_range(-1, 1)).normalized()
		if k % 2 == 0: cat.flop()
		cat.launch(d * 11.0, &"test")
		await bot.ticks(110)
		var p := cat.global_position
		if is_inside() or p.y < -0.1 or not in_gym and Plan.room_at(p) == &"outside" and (absf(p.x) > 6.75 or absf(p.z) > 5.15):
			out += 1
			print("     out at ", p, " from ", at, " limp " if k % 2 == 0 else " with bones ", d)
		if cat.mode == Cat.Mode.FLOP: cat.stunt.rise()
	fast(false)
	expect(out == 0 and cat.rescues == lost, "thrown with 11 m/s against everything: %d out or inside, %d rescues" % [out, cat.rescues - lost])


## A free place on a floor or a piece of furniture, near something solid.
func _somewhere(rng: RandomNumberGenerator) -> Vector3:
	var box := AABB(Vector3(-9.0, 0, -5.5), Vector3(16.5, 2.4, 11.0))
	for i in 4000:
		var p := box.position + Vector3(rng.randf() * box.size.x, rng.randf_range(0.2, 2.2), rng.randf() * box.size.z)
		var h := cat.ray(p, p + Vector3.DOWN * 2.4)
		if h.is_empty() or h.normal.y < 0.95: continue
		var a: Vector3 = h.position + Vector3.UP * 0.01
		if not in_gym and (Plan.room_at(a) == &"outside" or absf(a.x) > 6.5 or absf(a.z) > 4.9): continue
		if a.distance_to(p) < 0.1 or cat.ray(p + Vector3.UP * 0.1, p + Vector3.UP * 4.0).is_empty(): continue
		var free := cat.finder.on_top(a, a, h.collider, Vector3.FORWARD, false)
		if free == null: continue
		var close := false
		for k in 8:
			var d := Vector3(cos(k * PI / 4.0), 0, sin(k * PI / 4.0)) * 0.5
			close = close or not cat.ray(a + Vector3.UP * 0.1, a + Vector3.UP * 0.1 + d).is_empty()
		if close: return free.at + Vector3.UP * 0.01
	return Vector3.INF


# --- speed from outside ---

func _test_speed() -> void:
	var run: Array[float] = []
	for keys: Array in [[], ["forward"]]:
		await stand(home, 0.0)
		World.cam.yaw = 0.0
		cat.leap.pop(Vector3(0, 0, -6.0))
		for k: String in keys: hold(k)
		await bot.until(func() -> bool: return cat.mode == Cat.Mode.GROUND, 0.6)
		var v0 := cat.ground_move.vel.length()
		await bot.ticks(12)
		var v1 := cat.ground_move.vel.length()
		run.append(v1)
		expect(v0 > 5.4 and v1 > 4.2 and v1 < v0, "thrown at 6 m/s %s: %.1f on the floor, %.1f after 0.2 s" % ["with the stick ahead" if keys else "without a key", v0, v1])
		await bot.ticks(150)
		expect(cat.ground_move.vel.length() < 2.0, "and it runs out (%.1f)" % cat.ground_move.vel.length())
	await stand()
	cat.light_bones = 1.0
	hold("jump")
	var top := 0.0
	for i in 80:                                              # counted from the key on, a busy computer is late
		await get_tree().physics_frame
		if i == 12: release("jump")
		top = maxf(top, cat.global_position.y - home.y)
	expect(top > 0.5, "with light bones a hop rises %.2f m" % top)
	cat.light_bones = 0.0
	await on_paws()
	await stand()
	cat.slick = 1.0
	hold("forward")
	hold("run")
	await bot.ticks(40)
	expect(cat.ground_move.vel.length() < 1.6, "on soap the paws find no hold: %.1f m/s after 0.7 s" % cat.ground_move.vel.length())
	cat.slick = 0.0


# --- trampolines ---

## A soft block in the gym. In the house: the real bed.
func _soft(much := 1.0) -> Vector3:
	if not in_gym: return _find_soft()
	var gym: GymRoom = World.stage.get_node("Gym")
	var b := gym.box(Vector3(1.6, 0.5, 2.0), Vector3(-3.6, 0.25, 0.3), Color(0.5, 0.6, 0.8), &"fabric")
	b.set_meta("bounce", much)
	b.name = "Soft"
	await bot.ticks(2)
	return Vector3(-3.6, 0.5, 0.3)


func _find_soft() -> Vector3:
	for b: Node in World.stage.find_children("*", "StaticBody3D", true, false):
		if b.has_meta("bounce") and float(b.get_meta("bounce")) == 1.0:
			var p: Vector3 = b.global_position
			var h := cat.ray(p + Vector3.UP * 0.8, p)
			if not h.is_empty(): return h.position
	return Vector3.INF


func _test_bounce() -> void:
	var top := await _soft()
	if not expect(top != Vector3.INF, "there is a bed at %s" % top): return
	await stand(top + Vector3.UP * 0.8)
	await bot.ticks(40)
	expect(cat.mode == Cat.Mode.GROUND and cat.global_position.distance_to(top) < 0.2 and thrown.is_empty(), "a drop on the bed without a key ends there")
	await stand(top + Vector3.UP * 0.02)
	hold("jump")
	var best := 0.0
	for i in 200:
		await get_tree().physics_frame
		best = maxf(best, cat.global_position.y - top.y)
	release("jump")
	var list := tricks.filter(func(t: Array) -> bool: return t[0] == &"bounce").map(func(t: Array) -> int: return t[2])
	expect(best > (1.55 if in_gym else 1.2) and best < 2.3, "with the key held it rises %.2f m above the bed" % best)
	expect(list.slice(0, 3) == [15, 25, 35] and thrown.has(&"bed"), "bounces in a row are worth more: %s" % [list])
	await on_paws(3.0)
	await bot.ticks(10)
	expect(cat.mode == Cat.Mode.GROUND, "and it ends when the key is up")
	# the key held bounces also when the player looks straight at a place beside the bed, a tap jumps there
	if in_gym:
		var gym: GymRoom = World.stage.get_node("Gym")
		gym.box(Vector3(0.5, 0.75, 0.5), top + Vector3(0, -0.125, -1.5), Color.GRAY, &"wood").name = "Stand"
		await bot.ticks(3)
		for taps: bool in [false, true]:
			await stand(top + Vector3.UP * 0.02)
			await bot.look_at(top + Vector3(0, 0.25, -1.5))
			await bot.ticks(25)
			var mark := cat.finder.spot
			await press("jump", 0.08 if taps else 1.2)
			await on_paws(2.0)
			var there := cat.global_position.z < top.z - 1.1
			expect(mark != null and there == taps and (count(&"bounce") > 0) == not taps, "%s: %s, %d bounces" % ["a tap" if taps else "the key held", "on the stand" if there else "on the bed", count(&"bounce")])
		gym.get_node("Stand").queue_free()
	await stand(top + Vector3.UP * 0.02)
	cat.launch(Vector3(0, 6.0, 0), &"test")
	await bot.ticks(5)
	cat.flop()
	thrown.clear()
	var ticks := 0
	while cat.stunt.limp.lies < 0.3 and ticks < 600:
		await get_tree().physics_frame
		ticks += 1
	expect(thrown.size() >= 1 and thrown.size() <= 5 and cat.stunt.limp.lies >= 0.3, "limp from a height it bounces %d times and then lies still after %.1f s" % [thrown.size(), ticks / 60.0])
	if in_gym: World.stage.get_node("Gym/Soft").queue_free()


# --- walls ---

func _test_walls() -> void:
	var a := Vector3(-3.0, 0.02, 0.0)
	if in_gym:
		var gym: GymRoom = World.stage.get_node("Gym")
		gym.box(Vector3(0.1, 2.6, 2.0), Vector3(2.5, 1.3, 0), Color.GRAY, &"stone", World.L_WORLD).name = "WallA"
		gym.box(Vector3(0.1, 2.6, 2.0), Vector3(3.6, 1.3, 0), Color.GRAY, &"stone", World.L_WORLD).name = "WallB"
		a = Vector3(2.75, 0.02, 0)
	else: a = home
	await stand(a, -PI * 0.5)
	if not in_gym: return
	cat.launch(Vector3(4.0, 4.4, 0), &"test")
	var top := 0.0
	for i in 240:
		await get_tree().physics_frame
		top = maxf(top, cat.global_position.y)
		if cat.mode == Cat.Mode.GROUND: break
	expect(count(&"wall_kick") == 4 and cat.mode == Cat.Mode.GROUND, "from wall to wall: %s, %.2f m high" % [tricks.map(func(t: Array) -> String: return t[1]), top])
	await stand(a, -PI * 0.5)
	await press("jump", 0.1)
	await bot.ticks(4)
	hold("right")
	await press("jump", 0.05)
	expect(count(&"wall_kick") >= 1, "a hop beside a wall and the jump key again: %s" % [tricks])
	bot.let_go_all()
	await on_paws()
	for n: String in ["WallA", "WallB"]: World.stage.get_node("Gym/" + n).queue_free()


# --- flat on the belly ---

func _test_slide() -> void:
	if not in_gym: return                        # it needs six metres of bare floor
	for jumps: bool in [false, true]:
		await stand(Vector3(-6.3, 0.02, 0) if in_gym else home, -PI * 0.5 if in_gym else 0.0)
		World.cam.snap()
		hold("forward")
		hold("run")
		await bot.ticks(55)
		var v := cat.ground_move.vel.length()
		hold("sneak")
		await bot.ticks(8)
		expect(cat.pose == &"slide" and cat.ground_move.slides, "sneak at %.1f m/s: flat on the belly" % v)
		if jumps:
			var before := cat.ground_move.vel.length()
			await press("jump", 0.05)
			await bot.ticks(6)
			expect(cat.mode != Cat.Mode.GROUND and not cat.ground_move.slides and cat.leap.flat_speed().length() > before * 0.7, "the jump key ends the slide in a jump with its speed (%.1f)" % cat.leap.flat_speed().length())
			continue
		bot.let_go_all()
		await bot.until(func() -> bool: return not cat.ground_move.slides, 4.0)
		var m := cat.ground_move.slid
		expect(m > 2.4 and m < 5.5 and count(&"slide") == 1, "it slides %.1f m: %s" % [m, tricks])


# --- slow motion ---

## The strings of a limp cat run by the same clock as its body. A paw that hangs free falls in slow motion as slowly as everything else.
func _test_slow() -> void:
	var m := cat.get_node("Motion") as CatMotion
	var way: Array[float] = []
	for slow: float in [1.0, 0.25]:
		await stand()
		cat.launch(Vector3(0, 3.0, 0), &"test")
		await bot.ticks(3)
		cat.flop()
		cat.stunt.limp.angular_velocity = Vector3.ZERO
		await bot.ticks(4)
		Engine.time_scale = slow
		await bot.ticks(3)
		var x := CatMotionFlop.space_of(cat.stunt.limp.global_transform)
		cat.stunt.limp.linear_velocity = Vector3.ZERO
		for i in CatMotionTail.COUNT: m.limp._p[CatMotionFlop.TAIL + i] = x * (m.rig.tail_at + CatMotionTail.REST * CatMotionTail.LONG * (i + 1))
		var goal := PackedVector3Array()
		var free := PackedByteArray()
		goal.resize(64)
		free.resize(64)
		var gone := 0.0
		for i in 12:                             # without a pause, or a busy computer puts several ticks into one picture and the sum is chance
			if i == 7: for k in CatMotionTail.COUNT: m.limp._old[CatMotionFlop.TAIL + k] = m.limp._p[CatMotionFlop.TAIL + k] - x.basis.x * 0.25 * (k + 1) * m.limp._long          # after seven ticks of rest the tail gets a push to the side
			m.limp._tick = Engine.get_physics_frames() - 1
			m.limp.shape(goal, free, x, 1.0 / 60.0)
			if i >= 7: gone += (m.limp._p[CatMotionFlop.COUNT - 1] - m.limp._was[CatMotionFlop.COUNT - 1]).length()
		way.append(gone)
		Engine.time_scale = 1.0
		await bot.ticks(40)
		cat.stunt.rise()
		await on_paws()
	expect(way[1] < way[0] * 0.45, "in slow motion the tail swings slowly too: %.3f m in 5 ticks, %.3f with a quarter of the speed" % way)


# --- one after the other, without a pause ---

func _test_chain() -> void:
	if not in_gym: return
	var gym: GymRoom = World.stage.get_node("Gym")
	var top := await _soft()
	var wall := gym.box(Vector3(0.1, 2.6, 2.0), Vector3(-2.55, 1.3, 0.3), Color.GRAY, &"stone", World.L_WORLD)
	var more := gym.box(Vector3(2.6, 0.5, 2.0), Vector3(-5.7, 0.25, 0.3), Color(0.5, 0.6, 0.8), &"fabric")
	more.set_meta("bounce", 1.0)
	await stand(top + Vector3(0.5, 0.02, 0), -PI * 0.5)
	cat.launch(Vector3(1.5, 5.5, 0), &"test")
	await bot.ticks(4)
	cat.stunt.flop_key()                         # limp. The keys themselves are tested elsewhere, here every tick counts
	await bot.ticks(3)
	var was_limp := cat.mode == Cat.Mode.FLOP
	cat._jump_wait = Cat.BUFFER                  # bones back
	await bot.ticks(3)
	cat._jump_wait = Cat.BUFFER                  # off the wall
	await bot.ticks(3)
	var kicked := count(&"wall_kick")
	hold("stalk")                                # over
	await bot.until(func() -> bool: return count(&"flip") > 0, 1.5)
	release("stalk")
	hold("jump")                                 # and up from the bed
	await bot.until(func() -> bool: return count(&"bounce") > 0, 2.0)
	release("jump")
	await bot.ticks(3)
	cat.stunt.flop_key()
	expect(was_limp and kicked == 1 and count(&"flip") >= 1 and count(&"bounce") >= 1 and cat.mode == Cat.Mode.FLOP, "limp, wall, flip, bed, limp in one flight: %s" % [tricks.map(func(t: Array) -> String: return t[1])])
	wall.queue_free()
	more.queue_free()
	World.stage.get_node("Gym/Soft").queue_free()


# --- riding ---

class Tray extends Node3D:
	var t := 0.0
	var way := 0.7
	func _physics_process(dt: float) -> void:
		t += dt
		position = Vector3(cos(t * 3.5) * way, 0.3, sin(t * 3.5) * way)
		rotation.y = -t * 3.5 - PI


func _test_ride() -> void:
	var tray := Tray.new()
	World.stage.add_child(tray)
	await bot.ticks(3)
	var motion: CatMotion = cat.get_node(^"Motion")
	for how: StringName in [&"loaf", &"sit", &"stand"]:
		cat.ride(tray, Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0)), how)
		await secs(0.7)
		var worst := 0.0
		var p0 := motion._x.affine_inverse() * motion.paw_at(1)
		for i in 40:
			await get_tree().process_frame
			worst = maxf(worst, p0.distance_to(motion._x.affine_inverse() * motion.paw_at(1)))
		expect(worst < 0.03, "%s: its paws stay on the thing (%.3f m)" % [how, worst])
	expect(absf(motion.shape[CatMotionPoses.TURN].z) > 0.05, "it leans against the curve (%.2f)" % motion.shape[CatMotionPoses.TURN].z)
	cat.flop()
	expect(cat.mode == Cat.Mode.FLOP and cat.stunt.limp.linear_velocity.length() > 1.5, "limp it flies off with %.1f m/s" % cat.stunt.limp.linear_velocity.length())
	tray.queue_free()
	await bot.ticks(30)
	cat.stunt.rise()
	await on_paws()


# --- the eye ---

func _test_camera() -> void:
	var cam := World.cam as CatCamera
	var roll := 0.0
	var out := 0.0
	var inside := 0
	var high := 0.0
	var step := 0.0
	var old := cam.global_transform
	for how: int in 4:
		await stand()
		cat.launch(Vector3(1.0, 6.5, -1.0), &"test")
		await bot.ticks(3)
		if how == 0: hold("stalk")
		if how == 1: cat.flop()
		if how == 2:
			cam.look_through(true)
			await bot.ticks(3)
			hold("stalk")
			hold("left")
			await bot.ticks(5)
			expect(cam.global_position.distance_to(cat.global_position + Vector3.UP * 0.2) > 0.3, "through its eyes: the view goes out while it turns over (%.2f m away)" % cam.global_position.distance_to(cat.global_position))
		old = cam.global_transform
		for i in 90:
			await get_tree().process_frame
			await get_tree().process_frame
			roll = maxf(roll, absf(cam.global_basis.x.y))
			high = maxf(high, cam.global_position.y)
			var p := cam.unproject_position(cat.global_position + Vector3.UP * 0.12) / get_viewport().get_visible_rect().size
			if how != 2: out = maxf(out, maxf(absf(p.x - 0.5), absf(p.y - 0.5)))
			step = maxf(step, absf(angle_difference(old.basis.get_euler().y, cam.global_basis.get_euler().y)))
			old = cam.global_transform
			if not cam._is_free(cam.global_position) and not cam._inside: inside += 1
		if how == 2:
			bot.let_go_all()
			await on_paws()
			await bot.ticks(50)
			expect(cam.global_position.distance_to(cat.global_position + Vector3.UP * 0.2) < 0.3, "and in again when it stands")
			cam.look_through(false)
	expect(roll < 0.03, "the horizon stays level (%.3f)" % roll)
	expect(out < 0.42, "the cat stays in the picture (at most %.2f from the middle)" % out)
	expect(inside == 0 and high < 2.62, "the eye is never inside of something and stays below the ceiling (%.2f m, %d)" % [high, inside])
	var s0 := cam._shake
	var before: float = Cfg.v("video/shake")
	Cfg.put("video/shake", 0.0)
	cam._shake = 0.0
	cam.kick(0.5)
	expect(cam._shake == 0.0, "the shake can be switched off")
	Cfg.put("video/shake", before)
	cam._shake = s0


# --- everything at once ---

func _test_random() -> void:
	fast(true)
	var lost := cat.rescues
	var n := int(World.arg("times", "3"))
	for k in n:
		var rng := RandomNumberGenerator.new()
		rng.seed = int(World.arg("seed", "11")) + k
		await stand()
		var bad := 0
		var modes := {}
		var end := 40.0 * 60.0
		var keys := ["forward", "back", "left", "right", "run", "stalk", "sneak", "jump", "flop", "jump", "flop", "forward"]
		while end > 0.0:
			var key: String = keys[rng.randi() % keys.size()]
			if rng.randf() < 0.6: hold(key)
			else: release(key)
			if rng.randf() < 0.02: cat.launch(Vector3(rng.randf_range(-5, 5), rng.randf_range(2, 7), rng.randf_range(-5, 5)), &"test")
			if rng.randf() < 0.05: mouse(Vector2(rng.randf_range(-400, 400), 0))
			var wait_for := rng.randi_range(1, 14)
			await bot.ticks(wait_for)
			end -= wait_for
			modes[cat.mode] = true
			if not cat.global_position.is_finite() or cat.global_position.y < -0.3: bad += 1
			if rng.randf() < 0.01:                      # now and then: back on the paws within a second
				bot.let_go_all()
				await wait(2)                       # keys that are still on their way
				await bot.ticks(2)
				var way := ["%d %s" % [cat.mode, cat.leap.kind]]
				if cat.mode == Cat.Mode.FLOP: cat.stunt.flop_key()
				var ok := false
				for i in 84:
					await get_tree().physics_frame
					var now := "%d %s %.0f" % [cat.mode, cat.leap.kind, rad_to_deg(cat.stunt.spin.off())]
					if way[-1] != now: way.append(now)
					if cat.mode in [Cat.Mode.GROUND, Cat.Mode.CLIMB]:
						ok = true
						break
				if not ok:
					bad += 1
					print("     not back at ", cat.global_position, " mode ", cat.mode, " way ", way.slice(0, 12), " held ", _down_keys(), " last ", tricks.slice(-2), " spin ", cat.stunt.spin.on)
		bot.let_go_all()
		expect(bad == 0 and cat.rescues == lost and modes.size() >= 4, "40 s of all keys, seed %d: %d bad moments, %d rescues, %d tricks, modes %s" % [rng.seed, bad, cat.rescues - lost, tricks.size(), modes.keys()])
		lost = cat.rescues
	fast(false)


func _down_keys() -> Array:
	return ["jump", "stalk", "flop", "sneak"].filter(func(a: String) -> bool: return Input.is_action_pressed(a))


func _test_cost() -> void:
	var motion: CatMotion = cat.get_node(^"Motion")
	var sums := {}
	for what: String in ["stands", "limp", "flips"]:
		await stand()
		if what == "limp": cat.launch(Vector3(0, 6.5, 0))
		if what == "limp": cat.flop()
		if what == "flips":
			cat.launch(Vector3(0, 7.0, 0))
			hold("stalk")
		var a := 0
		var b := 0
		for i in 60:
			await get_tree().process_frame
			a += motion.cost_usec
			b += cat.cost_usec
		sums[what] = [a / 60000.0, b / 60000.0]
	print("     milliseconds of the scripts of motion and cat: ", sums)
	var more: float = sums.limp[0] + sums.limp[1] - sums.stands[0] - sums.stands[1]
	expect(more < 0.45, "a limp cat costs %.2f ms more than a standing one" % more)


# --- films, only when they are asked for: --only=film --film=flop,edge ... and --fixed-fps 60 ---

func _film(file: String, count := 12, every := 4, view := [], wide := 320) -> void:
	await CatFilm.new(self).series("g1_" + file, count, every, view, 4, wide)


func _test_film() -> void:
	for name_of: String in World.arg("film", "flop").split(","):
		await stand()
		World.cam.yaw = 0.3
		await call("_film_" + name_of)
		bot.let_go_all()


func _side(at: Vector3, far := 1.1) -> Array:
	return [at + Vector3(far, 0.25, 0.25 * far), at + Vector3(0, 0.08, 0), 42.0]


func _film_flop() -> void:
	hold("flop")
	await _film("flop", 12, 4, _side(cat.global_position))
	release("flop")
	await bot.ticks(40)
	hold("flop")
	await _film("rise", 8, 2, _side(cat.global_position))


func _film_run() -> void:
	await stand(Vector3(-5.0, 0.02, 0) if in_gym else home, -PI * 0.5)
	World.cam.snap()
	hold("forward")
	hold("run")
	await bot.ticks(50)
	hold("flop")
	await _film("run", 16, 5)
	release("flop")


## Limp over the edge of a table, seen from the side.
func _film_edge() -> void:
	var edge := Vector3(-4.2, 0.75, -3.2)
	for step in 3:
		await stand(Vector3(-4.2, 0.76, -3.36 + step * 0.05), PI)
		cat.flop()
		await bot.ticks(70)
		await _film("edge%d" % step, 2, 10, [edge + Vector3(1.0, 0.0, 0.7), edge, 42.0], 480)


func _film_bounce() -> void:
	var top := await _soft()
	await stand(top + Vector3.UP * 0.02, 0.5)
	hold("jump")
	await bot.ticks(75)
	hold("stalk")
	await _film("bounce", 16, 5)


func _film_walls() -> void:
	var gym: GymRoom = World.stage.get_node("Gym")
	gym.box(Vector3(0.1, 2.6, 2.0), Vector3(2.5, 1.3, 0), Color.GRAY, &"stone", World.L_WORLD)
	gym.box(Vector3(0.1, 2.6, 2.0), Vector3(3.6, 1.3, 0), Color.GRAY, &"stone", World.L_WORLD)
	await stand(Vector3(2.75, 0.02, 0), -PI * 0.5)
	cat.launch(Vector3(4.0, 4.4, 0), &"test")
	await _film("walls", 16, 4, [Vector3(3.05, 1.0, 2.6), Vector3(3.05, 0.9, 0), 62.0])


func _film_slide() -> void:
	await stand(Vector3(-6.0, 0.02, 0) if in_gym else home, -PI * 0.5)
	World.cam.snap()
	hold("forward")
	hold("run")
	await bot.ticks(50)
	hold("sneak")
	await _film("slide", 12, 5)
	bot.let_go_all()
	await stand(Vector3(-6.0, 0.02, 0) if in_gym else home, -PI * 0.5)
	cat.ground_move.start_with(Vector3(4.6, 0, 0), true)
	await bot.ticks(2)
	cat.ground_move._begin_slide()
	await bot.ticks(14)
	var p := cat.global_position + Vector3(0.6, 0, 0)
	await _film("slide_side", 4, 6, [p + Vector3(0.5, 0.3, 1.3), p, 42.0], 480)


func _film_ride() -> void:
	var tray := Tray.new()
	World.stage.add_child(tray)
	await bot.ticks(3)
	cat.ride(tray, Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0)), &"loaf")
	await bot.ticks(40)
	await _film("ride", 8, 6, [Vector3(1.4, 0.8, 0.6), Vector3(0, 0.35, 0), 42.0])
	tray.queue_free()


## Runs a piece of code from a file (--piece=path), like the live bench: a script with func run(t).
func _test_try() -> void:
	var s := GDScript.new()
	s.source_code = FileAccess.get_file_as_string(World.arg("piece"))
	if s.reload() == OK: await s.new().run(self)
