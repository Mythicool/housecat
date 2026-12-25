extends CatBench
## The gym of the cat. A bot plays with key and mouse events only and checks speeds, jumps, climbing, tight places and the camera.
## run (about 4 minutes):   TAG=gym bash tools/gd.sh 500 --resolution 960x540 -- --auto=t_gym --mods=core,cat --standin
## part:  --only=speeds,jumps,random,ways,tight,climb,strange,edges,floor,acts,view,gone        other random jumps: --seed=7

var gym: GymRoom
var bot: CatBot
var cat: Cat
var cam: CatCamera
var watch: CatWatch


func go() -> void:
	gym = GymRoom.new()
	World.stage.add_child(gym)
	cat = World.cat
	cam = World.cam
	bot = CatBot.new(self)
	watch = CatWatch.new()
	watch.home = AABB(Vector3(-10.05, -0.05, -6.05), Vector3(18.1, 2.75, 12.1))
	add_child(watch)
	await bot.ticks(5)
	cat.teleport(Vector3.ZERO, 0.0)
	await bot.ticks(20)
	watch.on = true
	var only := World.arg("only").split(",", false)
	for part: String in ["speeds", "jumps", "tight", "climb", "strange", "edges", "floor", "acts", "random", "ways", "view", "gone"]:
		if not only.is_empty() and not only.has(part): continue
		print("-- ", part)
		fast(not part in ["speeds", "edges", "floor", "view"] and World.arg("slow") == "")       # these measure time
		await call("_test_" + part)
		bot.let_go_all()
		if cat.global_position.y > 0.05: await bot.go(Vector3(cat.global_position.x, 0, 0), 0.3)
	fast(false)
	watch.on = false
	watch.report(self)


static func _v(p: Vector3) -> String:
	return CatWatch.v(p)


# --- speeds ---

func _test_speeds() -> void:
	await bot.visit(Vector3(-6.3, 0, 0))
	await bot.go(Vector3(-5.8, 0, 0))                    # so that it looks along the way
	await bot.look(-PI * 0.5)
	await bot.ticks(30)
	# from the key to the first motion, and to a full trot
	var p := cat.global_position
	hold("forward")
	await bot.arrived(true)
	var first := 1 if cat.global_position.distance_to(p) > 0.0008 else 0
	var full := 0
	for i in 60:
		await bot.ticks()
		if first == 0 and cat.global_position.distance_to(p) > 0.0008: first = i + 2
		if full == 0 and cat.speed > CatGround.TROT * 0.95: full = i + 2
	release("forward")
	expect(first > 0 and first <= 2, "first motion %d ms after the key has reached the game (less than 50)" % (first * 1000 / 60))
	expect(full > 0 and full <= 16, "full trot after %d ms (about 250)" % (full * 1000 / 60))
	await bot.arrived(false)
	var before := cat.global_position
	await bot.ticks(40)
	expect(cat.global_position.distance_to(before) < 0.25 and cat.pose == &"stand", "stops from a trot within %.2f m" % cat.global_position.distance_to(before))
	for row: Array in [["sneak", "sneak", 1.0, 0.35, &"sneak"], ["a third of the stick", "", 0.55, 0.7, &"walk"], ["trot", "", 1.0, 1.8, &"trot"], ["run", "run", 1.0, 5.0, &"run"]]:
		await bot.visit(Vector3(-6.3, 0, 0))
		await bot.look(-PI * 0.5)
		if row[1] != "": hold(row[1])
		hold("forward", row[2])
		var want: float = row[3]
		var name_of: StringName = row[4]
		var steady := [0]
		var ok := await bot.until(func() -> bool:
			steady[0] = steady[0] + 1 if absf(cat.speed - want) < 0.05 * want + 0.02 and cat.pose == name_of else 0
			return steady[0] >= 12, 2.3)
		var v := cat.speed
		var pose := cat.pose
		bot.let_go_all()
		expect(ok, "%s: steady at %.2f metres per second, pose %s" % [row[0], v, pose])
		await bot.ticks(50)
	cat.energy_burst = 1.0
	await bot.visit(Vector3(-6.3, 0, 0))
	await bot.look(-PI * 0.5)
	await press("zoomies", 0.05)
	hold("forward")
	var top := 0.0
	for i in 95:
		await bot.ticks()
		top = maxf(top, cat.speed)
	release("forward")
	expect(cat.zooming and top > 6.6, "zoomies: %.2f metres per second" % top)
	cat.zoom_left = 0.01
	await bot.ticks(70)
	expect(not cat.zooming, "zoomies end")
	# half a turn on the spot
	await bot.visit(Vector3(0, 0, 0))
	await bot.look(cat.yaw)
	await bot.ticks(20)
	var y := cat.yaw
	hold("back")
	await bot.arrived(true)
	var turned := 0
	for i in 60:
		await bot.ticks()
		if turned == 0 and absf(wrapf(cat.yaw - y, -PI, PI)) > 2.8: turned = i + 1
	release("back")
	expect(turned > 0 and turned < 30, "half a turn after %d ms" % (turned * 1000 / 60))
	await bot.ticks(30)


# --- jumps ---

func _test_jumps() -> void:
	for key: StringName in [&"chair", &"table", &"counter", &"fridge", &"shelf", &"sill"]:
		var s: Dictionary = gym.stations[key]
		if key != &"fridge":
			await bot.visit(s.stand)
		else: await bot.go(s.stand, 0.05)
		await _jump_to(key, s)
	# over a gap, from block to block
	await bot.visit(gym.stations[&"block"].stand)
	await _jump_to(&"block", gym.stations[&"block"])
	await bot.look_at(Vector3(3.5, 0.5, -2.3))
	await bot.ticks(20)
	var over := await bot.jump()
	expect(over != null and absf(cat.global_position.y - 0.5) < 0.01 and cat.global_position.x > 3.25, "leaps over a gap of 1.1 m: %s" % _v(cat.global_position))
	# in full run onto the table and onto the counter
	for row: Array in [[Vector3(-4.2, 0, 1.2), Vector3(-4.2, 0.75, -3.35), 0.75], [Vector3(0.2, 0, -1.2), Vector3(0.2, 0.92, -5.5), 0.92]]:
		await bot.visit(row[0], 0.2)
		await bot.look_at(row[1])
		hold("run")
		hold("forward")
		var goal: Vector3 = row[1]
		await bot.until(func() -> bool:
			bot.nudge_view(CatBot.yaw_to(cat.global_position, goal), 0.0, 0.3)
			return cat.global_position.z < goal.z + 1.5, 3.0)
		var v := cat.speed
		press("jump", 0.05)
		await bot.ticks(5)
		bot.let_go_all()
		await bot.until(func() -> bool: return bot.is_calm(), 2.5)
		expect(absf(cat.global_position.y - float(row[2])) < 0.015, "jumps up %.2f m in full run (%.1f metres per second): %s" % [row[2], v, _v(cat.global_position)])
	# a high edge: the front paws catch it
	var high: Dictionary = gym.stations[&"too_high"]
	await bot.visit(high.stand)
	await bot.look_at((high.at as Vector3) + Vector3(0, 0.05, 0.35))
	await bot.ticks(16)
	var spot := cat.finder.spot
	var caught := [false]
	var note := func(_b: Object, _at: Vector3, _s: float) -> void: caught[0] = true
	cat.clawed.connect(note)
	await bot.jump(3.5)
	cat.clawed.disconnect(note)
	expect(caught[0] and absf(cat.global_position.y - high.top) < 0.02, "catches the edge at %.2f m and pulls itself up, stands at %s, mark %s" % [high.top, _v(cat.global_position), spot.kind if spot else &"none"])
	# and down from there: always on the feet
	var heard := [0.0]
	var ear := func(_p: Vector3, loud: float, kind: StringName, _s: Node) -> void:
		if kind == &"land": heard[0] = maxf(heard[0], loud)
	Bus.noise.connect(ear)
	await bot.look(PI)
	hold("forward")
	await bot.until(func() -> bool: return cat.mode != Cat.Mode.GROUND, 3.0)
	release("forward")
	await bot.until(func() -> bool: return bot.is_calm(), 3.0)
	Bus.noise.disconnect(ear)
	expect(cat.global_position.y < 0.02 and cat.global_basis.y.y > 0.999, "comes down from %.2f m on its feet at %s, loudness %.2f" % [high.top, _v(cat.global_position), heard[0]])


func _jump_to(key: StringName, s: Dictionary) -> void:
	await bot.look_at(s.at)
	await bot.ticks(16)
	var spot := await bot.jump()
	var p := cat.global_position
	var off := p.distance_to(spot.at) if spot else 9.0
	expect(spot != null and off < 0.03 and absf(p.y - float(s.top)) < 0.015 and bot.is_calm(), "%s %.2f m: stands at %s, %.0f mm from the mark" % [key, s.top, _v(p), off * 1000.0])
	if spot == null: print("        no mark. cat %s, eye %s, look %s" % [_v(p), _v(cam.global_position), _v(cam.aim_dir())])


func _test_random() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = int(World.arg("seed", "5"))
	var keys: Array = [&"chair", &"table", &"counter", &"shelf", &"sill", &"sofa", &"stairs", &"post"]
	var done_jumps := 0
	var misses := 0
	var tries := 0
	while done_jumps < 20 and tries < 60:
		tries += 1
		var key: StringName = keys[r.randi() % keys.size()]
		var s: Dictionary = gym.stations[key]
		var stand: Vector3 = s.stand + Vector3(r.randf_range(-0.4, 0.4), 0, 0)
		if tries % 3 == 1 or cat.global_position.distance_to(stand) > 2.5: await bot.visit(stand, 0.15)
		await bot.look_at((s.at as Vector3) + Vector3(r.randf_range(-0.3, 0.3), r.randf_range(-0.3, 0.1), 0))
		await bot.ticks(r.randi_range(12, 20))             # the mark needs 8 ticks after the view has come to rest
		var spot := cat.finder.spot
		if spot == null or spot.is_floor() or spot.kind == &"cling": continue
		done_jumps += 1
		var from := cat.global_position
		spot = await bot.jump(3.5)
		var p := cat.global_position
		var off := p.distance_to(spot.at)
		if off > 0.03 or not bot.is_calm():
			misses += 1
			print("        miss: %s from %s to %s, stands at %s, mode %d, pose %s" % [key, _v(from), _v(spot.at), _v(p), cat.mode, cat.pose])
	expect(done_jumps == 20 and misses == 0, "%d random jumps, %d missed" % [done_jumps, misses])
	# wild: any keys at all for 15 seconds
	var stuck := 0
	var last := cat.global_position
	for i in 30:
		var keys2 := ["forward", "back", "left", "right"]
		var k: String = keys2[r.randi() % 4]
		hold(k)
		if r.randf() < 0.5: hold("run")
		if r.randf() < 0.6: press("jump", 0.05)
		mouse(Vector2(r.randf_range(-400, 400), r.randf_range(-60, 60)))
		await bot.ticks(30)
		bot.let_go_all()
		stuck = stuck + 1 if cat.global_position.distance_to(last) < 0.02 else 0
		last = cat.global_position
		if stuck > 5: break
	await bot.ticks(60)
	expect(stuck <= 5 and cat.mode != Cat.Mode.FALL, "15 seconds of wild keys, the cat stands at %s, mode %d" % [_v(cat.global_position), cat.mode])


# --- tight places ---

func _test_tight() -> void:
	# under the sofa and out on the other side of the room
	await bot.visit(Vector3(-5.4, 0, 4.1))
	await bot.look(PI)
	hold("forward")
	var under := await bot.until(func() -> bool: return cat.global_position.z > 5.3, 5.0)
	await bot.ticks(30)
	release("forward")
	await bot.ticks(20)
	expect(under and cat.crouch > 0.8 and cat.is_hidden(), "squeezes under the sofa: %s, crouch %.2f, free height %.3f" % [_v(cat.global_position), cat.crouch, cat.roof])
	await press("jump", 0.1)
	await bot.ticks(50)
	expect(cat.roof < 0.2 and cat.global_position.y < 0.03, "cannot jump up under it")
	hold("back")
	var out := await bot.until(func() -> bool: return cat.global_position.z < 4.3, 6.0)
	release("back")
	await bot.ticks(30)
	expect(out and cat.crouch < 0.05, "comes out again and stands up: %s" % _v(cat.global_position))
	# the narrow gap
	await bot.visit(Vector3(2.35, 0, 3.4))
	await bot.look(PI)
	hold("forward")
	var through := await bot.until(func() -> bool: return cat.global_position.z > 5.5, 5.0)
	release("forward")
	expect(through, "walks through a gap of 30 cm: %s" % _v(cat.global_position))
	await bot.go(Vector3(2.35, 0, 3.0))
	# under the bench
	await bot.visit(Vector3(6.6, 0, 1.2))
	await bot.look(PI)
	hold("forward")
	var ducked := [0.0]
	var past := await bot.until(func() -> bool:
		ducked[0] = maxf(ducked[0], cat.crouch)
		return cat.global_position.z > 2.7, 4.0)
	release("forward")
	expect(past and ducked[0] > 0.25, "ducks under a bench of 24 cm (crouch %.2f)" % ducked[0])
	# nose at the wall
	await bot.visit(Vector3(4.2, 0, 0))
	await bot.look(0.0)
	await bot.go(Vector3(4.2, 0, -4.5))
	await bot.look(0.0)
	hold("forward")
	await bot.ticks(70)
	var gap := cat.global_position.z + 6.0
	var turned := absf(wrapf(cat.yaw, -PI, PI))
	release("forward")
	expect(gap > Cat.NOSE - 0.02 and gap < Cat.NOSE + 0.06 and turned < 0.3, "stops with its nose at the wall: %.3f m from it" % gap)
	# the door
	await bot.visit(Vector3(-6.7, 0, 0))
	await bot.go(Vector3(-6.7, 0, 3.39))
	await bot.look(PI * 0.5)
	hold("forward")
	var opened := await bot.until(func() -> bool: return cat.global_position.x < -8.3, 6.0)
	release("forward")
	expect(opened, "pushes a door open: %s, door at %.0f degrees" % [_v(cat.global_position), rad_to_deg(gym.door.rotation.y)])
	await bot.go(Vector3(-8.4, 0, 3.39), 0.1)
	await bot.go(Vector3(-6.6, 0, 3.39), 0.15)
	expect(cat.global_position.x > -7.2, "and comes back: %s" % _v(cat.global_position))


# --- climbing ---

func _test_climb() -> void:
	var s: Dictionary = gym.stations[&"post"]
	await bot.visit(s.stand)
	await bot.look_at(Vector3(4.9, 0.6, 4.55))
	await bot.ticks(16)
	var spot := cat.finder.spot
	expect(spot != null and spot.kind == &"cling", "the mark is on the post: %s" % ("%s at %s" % [spot.kind, _v(spot.at)] if spot else "none"))
	hold("jump")
	await bot.ticks(4)
	release("jump")
	var held := await bot.until(func() -> bool: return cat.mode == Cat.Mode.CLIMB, 1.5)
	await bot.ticks(30)
	var y := cat.global_position.y
	expect(held and cat.pose == &"climb", "hangs on the post at %s" % _v(cat.global_position))
	await bot.ticks(90)
	var slid := y - cat.global_position.y
	expect(slid > 0.02 and slid < 0.12, "slides down slowly while it hangs still: %.0f mm in 1.5 s" % (slid * 1000.0))
	hold("right")
	var n := cat.global_basis.y
	await bot.ticks(30)
	release("right")
	expect(cat.mode == Cat.Mode.CLIMB and n.dot(cat.global_basis.y) < 0.6, "climbs around the post")
	await bot.ticks(5)
	hold("back")
	var stands := await bot.until(func() -> bool: return cat.mode == Cat.Mode.GROUND, 3.0)
	release("back")
	await bot.ticks(20)
	expect(stands and cat.global_position.y < 0.02, "climbs down and stands on the floor: %s" % _v(cat.global_position))
	await bot.go(s.stand)
	await bot.look_at(Vector3(4.9, 0.6, 4.55))
	await bot.ticks(16)
	hold("jump")
	await bot.ticks(4)
	release("jump")
	await bot.until(func() -> bool: return cat.mode == Cat.Mode.CLIMB, 1.5)
	hold("forward")
	var top := await bot.until(func() -> bool: return cat.mode == Cat.Mode.GROUND, 6.0)
	await bot.ticks(25)                                 # the key is still down: the cat waits on the small platform
	release("forward")
	await bot.ticks(20)
	expect(top and absf(cat.global_position.y - 1.54) < 0.02, "climbs up around the platform and stands on it: %s, mode %d" % [_v(cat.global_position), cat.mode])
	await bot.go(Vector3(4.9, 0, 3.2), 0.2)
	# the curtain: up, sideways, and off
	var c: Dictionary = gym.stations[&"curtain"]
	await bot.visit(c.stand)
	await bot.look_at(Vector3(7.2, 0.9, 5.88))
	await bot.ticks(16)
	hold("jump")
	await bot.ticks(4)
	release("jump")
	var on := await bot.until(func() -> bool: return cat.mode == Cat.Mode.CLIMB, 1.5)
	hold("forward")
	await bot.ticks(70)
	release("forward")
	var high := cat.global_position.y
	hold("left")
	var x := cat.global_position.x
	await bot.ticks(40)
	release("left")
	expect(on and high > 1.2 and absf(cat.global_position.x - x) > 0.12, "climbs the curtain to %.2f m and %.2f m sideways" % [high, absf(cat.global_position.x - x)])
	await press("jump", 0.05)
	hold("back")
	await press("jump", 0.05)
	release("back")
	var down := await bot.until(func() -> bool: return bot.is_calm(), 3.0)
	expect(down and cat.global_basis.y.y > 0.999, "jumps off the curtain and lands on its feet at %s" % _v(cat.global_position))


# --- things that move, and other shapes to climb ---

func _test_strange() -> void:
	# ride the robot
	await bot.visit(Vector3(-0.4, 0, -1.5))
	await bot.look(0.0)
	hold("forward")
	var up := await bot.until(func() -> bool: return cat.global_position.y > 0.08 and cat.mode == Cat.Mode.GROUND, 3.0)
	release("forward")
	await bot.ticks(30)
	gym.moving = true
	await bot.ticks(30)
	var place := gym.robot.global_transform.affine_inverse() * cat.global_position
	var angle := wrapf(cat.yaw - gym.robot.global_basis.get_euler().y, -PI, PI)
	await bot.ticks(300)
	var now := gym.robot.global_transform.affine_inverse() * cat.global_position
	var turned := absf(wrapf(cat.yaw - gym.robot.global_basis.get_euler().y - angle, -PI, PI))
	expect(up and now.distance_to(place) < 0.03 and turned < 0.1, "rides on the robot for 5 seconds: slipped %.0f mm, turned %.2f radians against it" % [now.distance_to(place) * 1000.0, turned])
	gym.moving = false
	await bot.go(Vector3(-1.0, 0, 0), 0.2)
	# up the leg of a person who walks
	await bot.visit(Vector3(5.4, 0, 0.1))
	await bot.look_at(Vector3(gym.leg.global_position.x, 0.5, 0.85))
	await bot.ticks(16)
	await _cling()
	expect(cat.mode == Cat.Mode.CLIMB and cat.climb.on == gym.leg, "climbs the leg of a person")
	var side := cat.global_position.x - gym.leg.global_position.x
	gym.moving = true
	await bot.ticks(150)
	var off := absf(cat.global_position.x - gym.leg.global_position.x - side)
	expect(cat.mode == Cat.Mode.CLIMB and off < 0.02, "and stays on it while the person walks (%.0f mm beside)" % (off * 1000.0))
	gym.moving = false
	hold("back")
	await press("jump", 0.05)
	release("back")
	await bot.until(func() -> bool: return bot.is_calm(), 2.0)
	# a curtain without a body, a square post, a fir tree
	for key: StringName in [&"square", &"tree", &"area"]:
		var s: Dictionary = gym.stations[key]
		if cat.global_position.x > -7.5:
			await bot.visit(Vector3(-6.7, 0, 0))
			await bot.go(Vector3(-6.7, 0, 3.39))
			await bot.go(Vector3(-8.3, 0, 3.39), 0.12)
		await bot.go(Vector3(-8.2, 0, (s.stand as Vector3).z), 0.12)
		await bot.go(s.stand, 0.08)
		await bot.look_at(s.at)
		await bot.ticks(16)
		await _cling()
		var on := cat.mode == Cat.Mode.CLIMB
		hold("forward")
		await bot.ticks(75)
		release("forward")
		var high := cat.global_position.y
		var n := cat.global_basis.y
		hold("right")
		await bot.ticks(60)
		release("right")
		var around := rad_to_deg(n.angle_to(cat.global_basis.y))
		expect(on and high > 1.0 and cat.mode == Cat.Mode.CLIMB, "climbs the %s to %.2f m, then around it (%.0f degrees)" % [key, high, around])
		hold("back")
		await press("jump", 0.05)
		release("back")
		var down := await bot.until(func() -> bool: return bot.is_calm(), 3.0)
		expect(down and cat.global_position.y < 0.02, "and jumps off it: %s" % _v(cat.global_position))
	# down a curtain behind a sofa: no room to step off, so the cat stops just above the floor and does not go through the board
	cat.teleport(Vector3(-9.0, 0.61, -1.77), 0.0)
	await bot.ticks(10)
	await bot.look_at(Vector3(-9.0, 1.2, -1.98))
	await bot.ticks(16)
	await _cling()
	var held := cat.mode == Cat.Mode.CLIMB
	hold("back")
	await bot.ticks(150)
	var low := cat.global_position
	release("back")
	expect(held and cat.mode == Cat.Mode.CLIMB and low.y > 0.02 and low.y < 0.2, "climbs down behind a board and stops above the floor: %s" % _v(low))
	hold("forward")
	await bot.ticks(90)
	release("forward")
	expect(cat.mode == Cat.Mode.CLIMB and cat.global_position.y > 0.5, "and can climb up again: %s" % _v(cat.global_position))
	hold("back")
	await press("jump", 0.05)
	release("back")
	await bot.until(func() -> bool: return bot.is_calm(), 3.0)
	cat.teleport(Vector3(-8.4, 0, 3.39), 0.0)
	await bot.ticks(10)
	await bot.go(Vector3(-6.6, 0, 3.39), 0.15)


func _cling() -> void:
	hold("jump")
	await bot.ticks(4)
	release("jump")
	await bot.until(func() -> bool: return cat.mode == Cat.Mode.CLIMB, 1.5)
	await bot.ticks(15)


# --- edges and steps ---

func _test_edges() -> void:
	# up the stairs without a jump, the drawn body moves softly
	await bot.visit(Vector3(-2.6, 0, 1.5))
	await bot.look(PI)
	hold("forward")
	var rough := [0.0, cat.global_position.y, 9.0]
	var path: Array[String] = []
	var up := await bot.until(func() -> bool:
		var y := cat.global_position.y + cat.lift
		if Engine.get_physics_frames() % 12 == 0: path.append("%s cat %.2f view %.2f %s" % [_v(cat.global_position), cat.yaw, cam.yaw, cat.pose])
		if cat.global_position.z > 2.3: rough[2] = minf(rough[2], cat.speed if cat.mode == Cat.Mode.GROUND else 0.0)
		rough[0] = maxf(rough[0], absf(y - rough[1]))
		rough[1] = y
		return cat.global_position.z > 4.3, 5.0)
	release("forward")
	await bot.ticks(20)
	expect(up and absf(cat.global_position.y - 0.52) < 0.01, "walks up 8 steps of 6.5 cm: %s" % _v(cat.global_position))
	expect(rough[0] < 0.045, "the body rises softly: at most %.0f mm in one tick" % (rough[0] * 1000.0))
	expect(rough[2] > 1.3, "and over a gap of 12 cm without a stop: never slower than %.2f" % rough[2])
	if absf(cat.global_position.x + 2.6) > 0.2: print("        the bot went another way: ", ", ".join(path))
	hold("forward")
	var hopped := await bot.until(func() -> bool: return cat.global_position.z > 5.12 and cat.mode == Cat.Mode.GROUND, 3.0)
	release("forward")
	await bot.ticks(20)
	expect(hopped and absf(cat.global_position.y - 0.52) < 0.01, "hops over a gap of 20 cm by itself: %s" % _v(cat.global_position))
	await bot.look(0.0)
	hold("forward")
	await bot.until(func() -> bool: return cat.global_position.z < 4.55, 3.0)
	release("forward")
	await bot.ticks(20)
	# stops at the edge, then goes down when the player keeps on
	await bot.look(-PI * 0.5)
	hold("forward", 0.7)
	var stopped := await bot.until(func() -> bool: return cat.at_edge and absf(cat.speed) < 0.1, 2.0)
	release("forward")
	await bot.ticks(30)
	expect(stopped and cat.global_position.y > 0.5, "stops at an edge: %s" % _v(cat.global_position))
	hold("sneak")
	hold("forward")
	await bot.ticks(90)
	bot.let_go_all()
	expect(cat.global_position.y > 0.5, "a sneaking cat never goes over the edge by itself")
	await bot.ticks(20)
	hold("forward", 0.7)
	var went := await bot.until(func() -> bool: return cat.mode == Cat.Mode.LEAP, 1.5)
	var kind: StringName = cat.jump.kind if went else &"none"
	release("forward")
	await bot.until(func() -> bool: return bot.is_calm(), 2.0)
	expect(went and kind == &"down" and cat.global_position.y < 0.02, "goes down with the front paws first: %s, %s" % [kind, _v(cat.global_position)])
	# low boxes
	for row: Array in [[4.6, 0.06], [5.8, 0.095], [7.0, 0.18]]:
		await bot.visit(Vector3(row[0], 0, -1.3))
		await bot.look(0.0)
		hold("forward")
		var y := [0.0]
		await bot.until(func() -> bool:
			y[0] = maxf(y[0], cat.global_position.y)
			return cat.global_position.z < -2.15, 2.5)
		release("forward")
		await bot.ticks(25)
		expect(absf(cat.global_position.y - float(row[1])) < 0.012, "gets onto a thing of %.1f cm without a jump: %s" % [float(row[1]) * 100.0, _v(cat.global_position)])
	# in full run over a box of 18 cm, without a stop
	await bot.visit(Vector3(6.9, 0, 1.0), 0.15)
	await bot.look(0.0)
	hold("run")
	hold("forward")
	var slowest := [9.0]
	await bot.until(func() -> bool: return cat.global_position.z < -1.4, 2.0)
	var past := await bot.until(func() -> bool:
		slowest[0] = minf(slowest[0], Vector2(cat.speed, cat.side).length())
		return cat.global_position.z < -2.9, 2.0)
	bot.let_go_all()
	expect(past and slowest[0] > 1.8, "runs over a box of 18 cm, never slower than %.1f" % slowest[0])
	await bot.ticks(40)
	# the stairs again from many slightly different starts, so that the paws meet the steps at every moment of a tick
	var aside := 0.0
	var slow := [9.0, 9.0]
	var bad := 0
	fast(true)
	for k in 24:
		var run := k % 2 == 1
		cat.teleport(Vector3(-2.6, 0, 1.2 + 0.007 * k), PI)
		await bot.ticks(12)
		if run: hold("run")
		hold("forward")
		var least := [9.0]
		var top := await bot.until(func() -> bool:
			if cat.global_position.z > 1.95 and cat.global_position.z < 3.6: least[0] = minf(least[0], cat.speed)
			return cat.global_position.z > 3.7, 3.0)
		bot.let_go_all()
		slow[int(run)] = minf(slow[int(run)], least[0])
		aside = maxf(aside, absf(cat.global_position.x + 2.6))
		if not top or cat.global_position.y < 0.4: bad += 1
		await bot.ticks(10)
	fast(false)
	expect(bad == 0 and aside < 0.03, "up the stairs 24 times, %d times not, at most %.0f mm to the side" % [bad, aside * 1000.0])
	expect(slow[0] > 1.6 and slow[1] > 2.5, "and never slower than %.2f in a trot, %.2f in a run" % slow)
	cat.teleport(Vector3.ZERO, 0.0)
	await bot.ticks(10)
	# jumps just after an edge, and a little too early
	# up to three tries each, because a slow picture can bring the key too late
	var jumped := [0]
	var count := func(verb: StringName, _what: Node) -> void: jumped[0] += 1 if verb == &"jump" else 0
	Bus.cat_did.connect(count)
	var tries := 0
	while tries < 3 and jumped[0] == 0:
		tries += 1
		await bot.visit(Vector3(-2.6, 0, 1.5))
		await bot.look(PI)
		await bot.go(Vector3(-2.6, 0, 4.4))
		await bot.look(PI * 0.5)
		jumped[0] = 0
		hold("run")
		hold("forward")
		await bot.until(func() -> bool: return cat.mode == Cat.Mode.FALL, 2.0)
		await bot.ticks(2)
		hold("jump")
		await bot.ticks(10)
		bot.let_go_all()
		await bot.until(func() -> bool: return bot.is_calm(), 2.0)
	expect(jumped[0] == 1, "a jump just after the edge still counts (try %d)" % tries)
	jumped[0] = 0
	tries = 0
	while tries < 3 and jumped[0] < 2:
		tries += 1
		await bot.visit(Vector3(2.0, 0, 0))
		await bot.look(cat.yaw)
		jumped[0] = 0
		await press("jump", 0.05)
		await bot.until(func() -> bool: return cat.mode == Cat.Mode.FALL and cat.air_left < 0.07, 1.5)
		var early := cat.air_left
		await press("jump", 0.03)
		await bot.ticks(12)
		await bot.until(func() -> bool: return bot.is_calm(), 2.0)
		if jumped[0] != 2: print("        try %d: %d jumps, key %.3f s before the landing, mode %d, at %s, yaw %.2f, kind %s" % [tries, jumped[0], early, cat.mode, _v(cat.global_position), cat.yaw, cat.leap.kind])
	expect(jumped[0] == 2, "a jump key just before the landing still counts (try %d)" % tries)
	Bus.cat_did.disconnect(count)
	# a low table with a board at the height of the head: a trotting and a running cat hop onto it, a slow one feels it like a wall
	for way: String in ["trot", "run", "walk"]:
		cat.teleport(gym.low_table + Vector3(0.1, 0, -1.35), PI)
		await bot.ticks(20)
		if way == "run": hold("run")
		if way == "walk": hold("sneak")
		hold("forward")
		var least := [9.0]
		await bot.until(func() -> bool:
			if cat.global_position.z > gym.low_table.z - 0.7 and cat.mode == Cat.Mode.GROUND: least[0] = minf(least[0], cat.speed)
			return cat.global_position.y > 0.12 and cat.mode == Cat.Mode.GROUND, 1.6 if way != "walk" else 4.5)
		var on := cat.global_position.y > 0.12
		var wall := cat.ground_move.wall
		bot.let_go_all()
		await bot.ticks(15)
		if way == "walk": expect(not on and wall.z < -0.9, "a sneaking cat feels a low board like a wall: %s" % _v(cat.global_position))
		else: expect(on, "%s: hops onto a board 15 cm up below a table: %s, never slower than %.1f before it" % [way, _v(cat.global_position), least[0]])
	# hops against a closed cupboard: the paws must not take the edge of the floor behind the thin wall
	for side: Vector3 in [Vector3(0, 0, -1), Vector3(1, 0, 0)]:
		cat.teleport(gym.closed + side * 0.6, atan2(side.x, side.z))
		await bot.ticks(20)
		hold("forward")
		await bot.ticks(20)
		for i in 3:
			await press("jump", 0.05)
			await bot.ticks(10)
			await bot.until(func() -> bool: return bot.is_calm(), 2.0)
		release("forward")
		await bot.ticks(10)
		var off := cat.global_position - gym.closed
		expect(maxf(absf(off.x), absf(off.z)) > 0.3, "stays outside of a closed cupboard: %s" % _v(cat.global_position))
	cat.teleport(Vector3.ZERO, 0.0)
	await bot.ticks(10)


# --- every way through the air ---

func _test_ways() -> void:
	await watch.check_ways(self, 400, int(World.arg("seed", "5")))
	cat.teleport(Vector3.ZERO, 0.0)
	await bot.ticks(10)


# --- floors ---

func _test_floor() -> void:
	var slides := {}
	for row: Array in [["wood", -1.5, 0.0], ["carpet", 4.4, 2.4]]:
		var x: float = row[1]
		var z: float = row[2]
		await bot.visit(Vector3(x - 4.4 if row[0] == "wood" else x - 5.0, 0, z), 0.1)
		await bot.look(-PI * 0.5)
		hold("run")
		hold("forward")
		await bot.until(func() -> bool: return cat.global_position.x > x - 1.2, 3.0)
		bot.let_go_all()
		await bot.arrived(false)
		var surf := cat.floor_surf
		var v := cat.speed
		var p := cat.global_position
		var most := [0.0]
		var skidded := [false]
		await bot.until(func() -> bool:
			most[0] = maxf(most[0], cat.skid)
			skidded[0] = skidded[0] or cat.pose == &"skid"
			return bot.is_calm(), 2.0)
		slides[row[0]] = cat.global_position.distance_to(p)
		print("        %s (%s): from %.1f metres per second to a stop in %.2f m, skid %.2f, pose skid %s" % [row[0], surf, v, slides[row[0]], most[0], skidded[0]])
	expect(slides.wood > 0.65 and slides.wood < 1.3 and slides.carpet < slides.wood * 0.65, "slides on wood (%.2f m), grips on carpet (%.2f m)" % [slides.wood, slides.carpet])
	# a sharp turn in full run on wood
	await bot.visit(Vector3(-5.5, 0, 0))
	await bot.look(-PI * 0.5)
	hold("run")
	hold("forward")
	await bot.ticks(60)
	release("forward")
	hold("left")
	var side := [0.0, 0.0]
	await bot.until(func() -> bool:
		side[0] = maxf(side[0], absf(cat.side))
		side[1] = maxf(side[1], cat.skid)
		return absf(wrapf(cat.yaw, -PI, PI)) < 0.1, 1.5)
	bot.let_go_all()
	expect(side[0] > 0.8 and side[1] > 0.3, "drifts in a sharp turn on wood: %.1f metres per second sideways, skid %.2f" % [side[0], side[1]])
	await bot.ticks(60)
	# off the wall: in the zoomies by itself, else with a hop in full run
	var kicks := [0]
	var count := func(verb: StringName, _what: Node) -> void: kicks[0] += 1 if verb == &"wall_kick" else 0
	Bus.cat_did.connect(count)
	for wild: bool in [true, false]:
		await bot.visit(Vector3(4.6, 0, 0), 0.15)
		await bot.look(-PI * 0.5)
		kicks[0] = 0
		if wild:
			cat.energy_burst = 1.0
			press("zoomies", 0.05)
		hold("run")
		hold("forward")
		await bot.until(func() -> bool: return cat.global_position.x > 7.15, 2.0)
		if not wild: press("jump", 0.1)
		await bot.until(func() -> bool: return kicks[0] > 0, 1.0)
		bot.let_go_all()
		cat.zoom_left = minf(cat.zoom_left, 0.01)
		await bot.until(func() -> bool: return bot.is_calm(), 3.0)
		expect(kicks[0] == 1 and cat.global_position.x < 7.3 and cat.global_position.y < 0.02, "kicks off from the wall (%s) and lands at %s" % ["zoomies" if wild else "hop", _v(cat.global_position)])
	Bus.cat_did.disconnect(count)
	# toys roll away and do not stop the cat
	var slow := [9.0]
	var least := 9.0
	for k in 5:
		cat.teleport(Vector3(-1.6, 0, 0.9), -PI * 0.5)        # it looks along the line already. A turn at the start would move the line by 10 cm
		for i in gym.toys.size():
			gym.toys[i].linear_velocity = Vector3.ZERO
			gym.toys[i].angular_velocity = Vector3.ZERO
			gym.toys[i].global_position = Vector3(-0.7 + 0.4 * i, 0.05, 0.86 + 0.02 * k)
		await bot.ticks(20)
		var toy := gym.toys[0].global_position
		hold("forward")
		await bot.ticks(25)
		await bot.until(func() -> bool:
			slow[0] = minf(slow[0], cat.speed)
			return cat.global_position.x > 1.0, 3.0)
		release("forward")
		least = minf(least, gym.toys[0].global_position.distance_to(toy))
	expect(least > 0.3 and slow[0] > 1.0, "pushes toys away 5 times, at least %.2f m, never slower than %.2f" % [least, slow[0]])


# --- poses ---

func _test_acts() -> void:
	await bot.visit(Vector3(1.0, 0, 0))
	await bot.ticks(20)
	var seen: Array[StringName] = []
	for i in 3:
		await press("rest", 0.08)
		await bot.ticks(12)
		seen.append(cat.pose)
	expect(str(seen) == str([&"sit", &"loaf", &"lie"]), "rest: %s" % [seen])
	hold("rest")
	await bot.ticks(50)
	release("rest")
	await bot.ticks(5)
	expect(cat.pose == &"sleep", "hold rest: %s" % cat.pose)
	var p := cat.global_position
	hold("forward")
	await bot.ticks(45)
	release("forward")
	expect(cat.global_position.distance_to(p) > 0.05, "a step wakes the cat up")
	await bot.ticks(20)
	await press("groom", 0.05)
	await bot.ticks(10)
	expect(cat.pose == &"groom", "grooms")
	hold("forward")
	await bot.ticks(20)
	release("forward")
	# left alone, the cat sits down by itself
	await bot.ticks(60)
	await bot.ticks(12 * 60)
	expect(cat.pose == &"sit", "left alone for 13 seconds: %s" % cat.pose)
	# stalk and pounce onto a point
	await bot.visit(Vector3(-1.0, 0, -1.0))
	await bot.look(0.0)
	hold("stalk")
	await bot.ticks(10)
	var prey := Vector3(-1.0, 0.0, -2.5)
	await bot.look_at(prey)
	await bot.ticks(50)
	expect(cat.pose == &"stalk" and cat.wiggle > 0.8, "stalks, wiggle %.2f" % cat.wiggle)
	var aim: Vector3 = cat.acts.prey
	release("stalk")
	var flew := await bot.until(func() -> bool: return cat.pose == &"pounce", 0.5)
	var air := 0
	while cat.mode == Cat.Mode.LEAP and air < 90:
		air += 1
		await bot.ticks()
	var off := Vector2(cat.global_position.x - aim.x, cat.global_position.z - aim.z).length()
	expect(flew and off < 0.04 and air < 28, "pounces %.2f m in %d ms, %.0f mm beside the point" % [Vector2(aim.x + 1.0, aim.z + 1.0).length(), air * 1000 / 60, off * 1000.0])
	# an action at a thing
	var bowl := FakeBowl.new()
	bowl.spot = Transform3D(Basis(Vector3.UP, 1.0), Vector3(-0.4, 0, -1.4))
	World.stage.add_child(bowl)
	await bot.ticks(20)
	var began := cat.do_verb(&"eat", bowl)
	await bot.until(func() -> bool: return bowl.state == "end", 6.0)
	expect(began and bowl.poses.has(&"eat") and bowl.state == "end" and bowl.place.distance_to(bowl.spot.origin) < 0.01, "eats at a bowl: %d ticks, stood %.0f mm beside the spot" % [bowl.count, bowl.place.distance_to(bowl.spot.origin) * 1000.0])
	bowl.queue_free()
	# carried by a person and let go in the air, upside down
	var hands := Node3D.new()
	World.stage.add_child(hands)
	hands.global_position = Vector3(0, 1.5, 0)
	cat.carry(hands, Transform3D(Basis(Vector3.RIGHT, 2.8), Vector3.ZERO))
	await bot.ticks(20)
	expect(cat.pose == &"carried" and cat.global_basis.y.y < -0.8, "is carried upside down")
	cat.release()
	var fell := await bot.until(func() -> bool: return bot.is_calm(), 3.0)
	expect(fell and cat.global_basis.y.y > 0.999 and cat.global_position.y < 0.02, "turns to its feet in the fall")
	hands.queue_free()


class FakeBowl extends Node3D:
	var spot := Transform3D.IDENTITY
	var state := ""
	var count := 0
	var poses := {}
	var place := Vector3.ZERO
	func begin(_c: Cat) -> void: state = "begin"
	func tick(c: Cat, _dt: float) -> bool:
		count += 1
		poses[c.pose] = true
		place = c.global_position
		return count < 60
	func end(_c: Cat) -> void: state = "end"


# --- the eye ---

func _test_view() -> void:
	# even motion must look even at every frame rate: the cat on screen may not tremble
	for rate: int in [60, 120, 144]:
		await bot.visit(Vector3(-6.5, 0, 0))
		await bot.look(-PI * 0.5)
		Engine.max_fps = rate
		hold("run")
		hold("forward")
		await bot.ticks(50)
		var shake := 0.0
		var n := 0
		var last := 0.0
		var step := 0.0
		for i in int(rate * 0.8):
			await get_tree().process_frame
			if DisplayServer.get_name() != "headless": await RenderingServer.frame_pre_draw          # without a window nothing is drawn, and the state of the picture before is as good
			if get_process_delta_time() > 0.04:             # the PC was busy, this says nothing about the eye
				last = 0.0
				continue
			var d := (cat.get_global_transform_interpolated().origin - cam.global_position).length()
			if last > 0.0 and step != 0.0: shake = maxf(shake, absf((d - last) - step))
			step = d - last if last > 0.0 else 0.0
			last = d
			n += 1
		bot.let_go_all()
		expect(shake < 0.004, "%d pictures per second: the cat trembles at most %.2f mm between two pictures (%d)" % [rate, shake * 1000.0, n])
		await bot.ticks(60)
	Engine.max_fps = int(World.arg("fps", "60"))
	# swings behind the cat without a hand on the mouse
	await bot.visit(Vector3(-6.0, 0, 0))
	await bot.look(-PI * 0.5 + 0.9)
	await bot.ticks(10)
	var before := cam.yaw
	hold("right", 0.75)
	hold("forward")
	await bot.ticks(150)
	var swung := wrapf(before - cam.yaw, -PI, PI)
	bot.let_go_all()
	expect(swung > 0.5 and swung < 3.0, "the eye swings behind the trotting cat: %.2f radians in 2.5 s" % swung)
	await bot.ticks(30)
	# the mark follows a slow turn of the view at once
	await bot.visit(Vector3(-0.2, 0, -4.7))
	await bot.look_at(Vector3(-0.2, 0.92, -5.5))
	await bot.ticks(20)
	var first := cat.finder.spot
	for i in 50:
		mouse(Vector2(0.012 / CatCamera.MOUSE, 0.0))
		await bot.ticks()
	await bot.ticks(9)
	var second := cat.finder.spot
	expect(first != null and second != null and second.at.x - first.at.x > 0.3, "the mark follows a slow turn: %.2f m along the counter" % (second.at.x - first.at.x if first and second else 0.0))
	# through the cat's own eyes
	await press("view", 0.05)
	await bot.ticks(20)
	var eye := cam.global_position.y - cat.global_position.y
	expect(cam.eyes and eye > 0.2 and eye < 0.3, "the cat's own eyes are %.2f m high" % eye)
	await press("view", 0.05)
	await bot.ticks(20)
	expect(not cam.eyes, "and back behind the cat")


# --- things that disappear or come into the way ---

func _catch_spot(shelf: Node3D, at: Vector3) -> CatFinder.Spot:
	var s := CatFinder.Spot.new()
	s.kind = &"catch"
	s.hold(shelf, at)
	s.normal = Vector3.BACK
	return s


## High above the room, where nothing else stands.
func _test_gone() -> void:
	watch.on = false
	var y := 10.0
	gym.box(Vector3(4, 0.2, 4), Vector3(0, y - 0.1, 0), Color.GRAY)
	var shelf := gym.box(Vector3(1.0, 1.0, 0.8), Vector3(0, y + 0.5, -1.4), Color.GRAY)      # its front is at z = -1
	# the post is gone while the cat leaps up on it
	var post := gym.box(Vector3(0.12, 2.0, 0.12), Vector3(1.5, y + 1.0, 0.0), Color.GRAY, &"fabric")
	post.add_to_group(&"climbable")
	cat.teleport(Vector3(1.5, y + 0.6, 0.06), 0.0)
	cat.mode = Cat.Mode.CLIMB
	cat.leap.scramble(Transform3D(CatLeap.on_wall(Vector3.BACK), Vector3(1.5, y + 0.9, 0.06)), post, Vector3.BACK)
	await bot.ticks(4)
	post.free()
	await bot.ticks(120)
	expect(cat.mode == Cat.Mode.GROUND and cat.climbing.is_empty(), "the post is gone in the middle of a leap: mode %d at %s" % [cat.mode, _v(cat.global_position)])
	# a door swings between the cat and the edge that it flies to
	for free_way: bool in [true, false]:
		cat.teleport(Vector3(0, y + 0.002, -0.15), 0.0)
		await bot.ticks(20)
		cat.leap.go(_catch_spot(shelf, Vector3(0, y + 1.0, -1.0 - CatFinder.INSET)))
		await bot.until(func() -> bool: return cat.mode == Cat.Mode.LEAP and cat.leap._in_air, 1.0)
		var flies := cat.leap.kind == &"catch"
		var door := gym.box(Vector3(1.4, 2.0, 0.03), Vector3(0 if not free_way else 3, y + 1.0, -0.62), Color.GRAY, &"wood")
		var far := 0.0
		for i in 120:
			await bot.ticks()
			far = minf(far, cat.global_position.z)
		if free_way: expect(flies and cat.global_position.z < -1.0 and cat.mode == Cat.Mode.GROUND, "catches the edge and pulls itself up: %s" % _v(cat.global_position))
		else: expect(flies and far > -0.62 and cat.mode == Cat.Mode.GROUND, "a door that comes into the way of a jump to an edge stops the cat (it came to z %.2f, the door is at -0.62)" % far)
		door.free()
	# a board stands behind the edge while the cat pulls itself up
	cat.teleport(Vector3(0, y + 0.78, -0.96), 0.0)
	cat.leap.hang(_catch_spot(shelf, Vector3(0, y + 1.0, -1.0 - CatFinder.INSET)), 0.14, 0.36)
	await bot.ticks(5)
	var board := gym.box(Vector3(1.0, 0.8, 0.02), Vector3(0, y + 1.4, -1.05), Color.GRAY)
	await bot.ticks(120)
	expect(cat.global_position.z > -1.0 and cat.mode == Cat.Mode.GROUND, "a board that comes behind the edge stops the pull: %s" % _v(cat.global_position))
	board.free()
	cat.teleport(Vector3.ZERO, 0.0)
	await bot.ticks(10)
