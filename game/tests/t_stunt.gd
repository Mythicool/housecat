extends CatBench
## The cat without dignity: turning over, going limp, trampolines, wall kicks, belly slide, camera, riding.
## In the gym:    TAG=g1 bash tools/gd.sh 300 --resolution 640x360 -- --auto=t_stunt --mods=core,cat
## In the house:  the same with --mods=core,gen,house,props,cat
## part:  --only=flip,flop,pop,speed,bounce,walls,slide,camera,ride,random,cost       other random keys: --seed=7

const GYM_PARTS := ["flip", "flop", "pop", "speed", "bounce", "walls", "slide", "camera", "ride", "random", "cost", "film", "try"]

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
	else: home = Vector3(-2.2, 0.02, 1.6)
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
	expect(Vector2(cat.global_position.x - p.x, cat.global_position.z - p.z).length() < 0.05, "the stick does not steer the hop while it turns the cat (%.2f m)" % cat.global_position.distance_to(p))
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
			if i > 25 and cat.air_left < 0.2: release("stalk")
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
	if in_gym:
		await stand(Vector3(0, 0.02, 0))
		cat.launch(Vector3(0, 6, 0))
		await bot.ticks(8)
		await press("flop", 0.03)
		await bot.ticks(4)
		expect(cat.mode == Cat.Mode.FLOP and cat.global_position.y > 0.4, "limp in the air")
		await press("jump", 0.03)
		expect(cat.mode == Cat.Mode.FALL, "the jump key gives the bones back in the air")
		await on_paws()


func _test_pop() -> void:
	if in_gym: await stand(Vector3(-6.3, 0.02, 0), -PI * 0.5)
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
	expect(after > limp_v * 0.85 and after > v * 0.7, "a run goes on after a flop: %.1f m/s, limp %.1f, then %.1f" % [v, limp_v, after])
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
	fast(false)
	expect(n >= 50 and stuck == 0 and slow == 0 and cat.rescues == lost, "%d times limp and back beside furniture: %d inside, %d not on its paws, %d rescues" % [n, stuck, slow, cat.rescues - lost])


## A free place on a floor or a piece of furniture, near something solid.
func _somewhere(rng: RandomNumberGenerator) -> Vector3:
	var box := AABB(Vector3(-9.0, 0, -5.5), Vector3(16.5, 2.4, 11.0))
	for i in 4000:
		var p := box.position + Vector3(rng.randf() * box.size.x, rng.randf_range(0.2, 2.2), rng.randf() * box.size.z)
		var h := cat.ray(p, p + Vector3.DOWN * 2.4)
		if h.is_empty() or h.normal.y < 0.95: continue
		var a: Vector3 = h.position + Vector3.UP * 0.01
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
	await press("jump", 0.2)
	var top := 0.0
	for i in 60:
		await get_tree().physics_frame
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


## Runs a piece of code from a file (--piece=path), like the live bench: a script with func run(t).
func _test_try() -> void:
	var s := GDScript.new()
	s.source_code = FileAccess.get_file_as_string(World.arg("piece"))
	if s.reload() == OK: await s.new().run(self)
