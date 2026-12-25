extends Bench
## G12: the other cat. Every part stands on its own, so they run side by side on the second computer:
##   WITH="src/goat/rival src/goat/boot.gd shaders/goat tests/t_rival.gd" bash tools/hp.sh <<< "x1 200 --auto=t_rival --mods=core,gen,house,props,cat,human,sim,goat --mind --only=body"
## --only=body,path,sills,duel,choir,robin,night,save,cost          --only=film draws sheets to look at (WIN=1)

const ALL := "body,path"

var cat: Cat
var bot: CatBot
var human: Human
var clock := 0.0
var tricks: Array[StringName] = []
var said: Array[String] = []
var guest := false               ## it plays inside of a bench that stays open


func _ready() -> void: if not guest: super()
func _physics_process(delta: float) -> void: clock += delta


func go() -> void: await play(World.arg("only", ALL))


func play(parts: String) -> void:
	cat = World.cat as Cat
	human = World.human as Human
	bot = CatBot.new(self) if cat else null
	Bus.trick.connect(func(id: StringName, _w: String, _p: int, _at: Vector3) -> void: tricks.append(id))
	Bus.human_said.connect(func(w: String, _m: StringName, _p: Vector3) -> void: said.append(w))
	World.set_state(&"playing")
	if World.sim: (World.sim as Sim).begin_life()
	await secs(0.3)
	for part: String in parts.split(","):
		tricks.clear()
		said.clear()
		var t := clock
		print(" ", part)
		await call(StringName("_" + part))
		print("     %s took %.1f s of the game" % [part, clock - t])


func until(test: Callable, seconds := 3.0) -> bool:
	var end := clock + seconds
	while clock < end:
		if test.call(): return true
		await get_tree().physics_frame
	return bool(test.call())


func duration(seconds: float) -> void:
	var end := clock + seconds
	while clock < end: await get_tree().physics_frame


# =====================================================================  the second body

const LAWN := Vector3(-1.2, 0.0, 7.2)

static func snow(x: float, z: float) -> float: return Garden.height(x, z) - 0.03


## It is there, it moves by itself, it is a stranger to all rules of the game, and it can be switched off.
func _body() -> void:
	var before := World.cat
	var c := SecondCat.make(World.stage, &"rival")
	await wait(3)
	expect(World.cat == before and c.cat != before, "the cat of the player is still the cat of the game")
	expect(c.body.skel.get_bone_count() == CatBodyBones.ORDER.size(), "it has %d bones" % c.body.skel.get_bone_count())
	expect(not c.body.collar, "nobody owns it: no collar")
	if World.house: c.ground = snow
	c.put(Vector3(LAWN.x, snow(LAWN.x, LAWN.z) if World.house else 0.0, LAWN.z), 0.0)
	await duration(0.3)
	# its layers are really fewer, not only hidden by the shader
	var fat: Array = RivalMake.meshes().get("coat", [])
	if not fat.is_empty():
		var mine: int = (c.body.coat.mesh as ArrayMesh).surface_get_array_len(0)
		var first: CatBody = cat.get_meta("body")
		expect(fat[2] == 8 and mine == int(fat[1]) * 8, "eight layers of fur: %d points, the coat of Smokey has %d" % [mine, (first.coat.mesh as ArrayMesh).surface_get_array_len(0)])
		var a := c.body.skin.mesh.get_aabb()
		var b := first.skin.mesh.get_aabb()
		expect(a.size.x > b.size.x * 1.15 and a.size.x < b.size.x * 1.6, "it is fat: %.0f mm wide, Smokey is %.0f" % [a.size.x * 1000.0 * c.big, b.size.x * 1000.0])
	# nothing of the game knows it
	expect(c.cat.collision_layer == 0 and c.cat.collision_mask == 0 and not c.cat.is_physics_processing() and not c.cat.is_processing_unhandled_input(), "no body in the physics, no keys")
	var meows := [0]
	var count := func(_k: StringName, _p: Vector3) -> void: meows[0] += 1
	Bus.cat_meowed.connect(count)
	c.speak()
	await duration(0.25)
	expect(c.body.jaw > 0.15 and meows[0] == 0, "it opens its mouth (%.2f) and the house has heard no meow" % c.body.jaw)
	await duration(1.0)
	Bus.cat_meowed.emit(&"ask", cat.global_position)
	await duration(0.2)
	expect(c.body.jaw < 0.1, "when Smokey calls, its mouth stays shut (%.2f)" % c.body.jaw)
	Bus.cat_meowed.disconnect(count)
	# faces
	c.mood(0.0, 0.9, 0.9)
	c.act(&"arch")
	c.hiss(1.5)
	await duration(0.7)
	expect(c.body.puff > 0.8 and c.body.jaw > 0.5 and c.body.ear_l.y < -0.5, "it hisses: fur %.2f, mouth %.2f, ears %.2f" % [c.body.puff, c.body.jaw, c.body.ear_l.y])
	expect(c.motion.title == &"arch", "with an arched back (%s)" % c.motion.title)
	c.mood(0.4, 0.0, 0.0)
	c.act(&"sit")
	await duration(1.2)
	expect(c.motion.title == &"sit", "it sits")
	c.act(&"groom")
	await duration(1.5)
	expect(c.motion.title == &"groom" and c.body.tongue > 0.1, "it washes a paw")
	# asleep: no script at all
	c.set_active(false)
	var bones := c.body.skel.get_bone_pose_rotation(c.body.skel.find_bone("head"))
	await duration(0.3)
	expect(not c.is_visible_in_tree() and not c.motion.can_process() and not c.body.can_process() and not c.can_process(), "switched off it is not drawn and has no script")
	expect(c.body.skel.get_bone_pose_rotation(c.body.skel.find_bone("head")) == bones, "and does not move")
	c.release()
	var d := SecondCat.make(World.stage, &"rival")
	expect(d == c and d.is_visible_in_tree(), "the next one that is asked for is the same, out of the pool")
	d.release()
	await _copy()


## A copy of Smokey, for the spare lives and the mirror.
func _copy() -> void:
	var first: CatBody = cat.get_meta("body")
	bot.put(Vector3(-3.0, 0.0, 2.6), 0.4)
	cat.acts.rest = &"sit"
	await duration(1.2)
	var t0 := Time.get_ticks_usec()
	var c := SecondCat.make(World.stage, &"smokey", 1 << 15)
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	expect(c.body.coat.mesh == first.coat.mesh and c.body.coat.material_override != first.coat.material_override, "a copy of Smokey shares the meshes and has colours of its own (made in %.1f ms)" % ms)
	expect(c.body.collar == first.collar, "with the same collar")
	var snap := SecondCat.snapshot(first)
	c.apply_pose(snap)
	await wait(2)
	var worst := 0.0
	for b: String in ["head", "toes_l", "foot_r", "tail6"]:
		var i := first.skel.find_bone(b)
		worst = maxf(worst, (first.skel.global_transform * first.skel.get_bone_global_pose(i)).origin.distance_to((c.body.skel.global_transform * c.body.skel.get_bone_global_pose(i)).origin))
	expect(worst < 0.02, "it shows exactly the pose of Smokey: %.1f mm apart" % (worst * 1000.0))
	var head := c.body.skel.get_bone_pose_rotation(first.skel.find_bone("head"))
	await duration(0.4)
	expect(head == c.body.skel.get_bone_pose_rotation(first.skel.find_bone("head")), "and holds still like a photograph")
	# from there it lives on
	c.wake(0.5)
	c.act(&"groom")
	await duration(1.6)
	expect(c.motion.title == &"groom" and c.at.distance_to(snap.at.origin) < 0.02, "then it goes on by itself at the same place (%s)" % c.motion.title)
	c.act(&"")
	var done := [false]
	c.arrived.connect(func() -> void: done[0] = true)
	c.go([c.at + Vector3(0.6, 0, 0.3), c.at + Vector3(1.4, 0, 0.2)], 0.9)
	expect(await until(func() -> bool: return done[0], 6.0) and absf(c.at.y - snap.at.origin.y) < 0.03, "and walks away on the floor of the room")
	# limp: the pose of a cat without bones is taken over, too
	cat.flop()
	await duration(0.8)
	c.apply_pose(SecondCat.snapshot(first))
	await wait(2)
	var h := (c.body.skel.global_transform * c.body.skel.get_bone_global_pose(first.skel.find_bone("spine3"))).origin
	expect(h.y < cat.global_position.y + 0.14, "a limp cat stays lying as a copy: its back is %.0f mm high" % ((h.y - cat.global_position.y) * 1000.0))
	c.wake(0.8)
	await duration(1.3)
	h = (c.body.skel.global_transform * c.body.skel.get_bone_global_pose(first.skel.find_bone("spine3"))).origin
	expect(h.y > c.at.y + 0.15, "and gets up from there: %.0f mm" % ((h.y - c.at.y) * 1000.0))
	# given back as a puppet, the next user gets one that lives
	c.apply_pose(SecondCat.snapshot(first))
	c.release()
	var d := SecondCat.make(World.stage, &"smokey", 1 << 15)
	expect(d == c and not d.is_puppet and d.motion.can_process(), "a puppet out of the pool moves by itself again")
	d.release()


# =====================================================================  round the house

## The lane touches nothing, and the cat really gets from window to window, on the snow and with paws that hold.
func _path() -> void:
	var things: Array = []                             # [place, radius]
	var bushes := (World.house.garden.get_node("Bushes") as MultiMeshInstance3D).multimesh
	for i in bushes.instance_count:
		var x := bushes.get_instance_transform(i)
		things.append([Vector2(x.origin.x, x.origin.z), 0.46 * x.basis.x.length()])
	for t: Array in Garden.BARE_SPOTS: things.append([Vector2(t[0].x, t[0].z), 0.24 * float(t[2])])
	things.append([Vector2(Garden.FEEDER.x, Garden.FEEDER.z), 0.25])
	var walls := Plan.BOUNDS.grow(Plan.OUTER)
	var deck := Rect2(Porch.X0, Porch.Z0, Porch.X1 - Porch.X0, Porch.Z1 - Porch.Z0)
	var ways := {}
	for a in RivalWay.WINDOWS:
		ways["fence to %s" % a] = RivalWay.from_fence(a)
		for b in RivalWay.WINDOWS: if a != b: ways["%s to %s" % [a, b]] = RivalWay.between(a, b)
	var tight := INF
	var where := ""
	for n: String in ways:
		var w: Array[Vector3] = ways[n]
		for i in range(1, w.size()):
			for k in 21:
				var q := w[i - 1].lerp(w[i], k / 20.0)
				var p := Vector2(q.x, q.z)
				var room := INF
				for t: Array in things: room = minf(room, p.distance_to(t[0]) - float(t[1]))
				if walls.has_point(p) or deck.has_point(p): room = -1.0
				if room < tight:
					tight = room
					where = "%s at %.1f, %.1f" % [n, p.x, p.y]
	expect(tight > 0.12, "%d ways are free: the narrowest place leaves %.2f m (%s)" % [ways.size(), tight, where])
	# one of them on foot
	var c := SecondCat.make(World.stage, &"rival")
	c.ground = RivalWay.snow
	var way := RivalWay.between(&"living_south", &"bedroom_south")
	c.put(way[0], PI)
	var done := [false]
	c.arrived.connect(func() -> void: done[0] = true)
	c.go(way, 1.6)
	var t0 := clock
	var off := 0.0
	var slip := 0.0
	var was := {}
	while not done[0] and clock - t0 < 20.0:
		await get_tree().process_frame
		off = maxf(off, absf(c.at.y - RivalWay.snow(c.at.x, c.at.z)))
		for i in 4:
			var p := c.motion.paws.at[i]
			if c.motion.paws.state[i] == CatMotionPaws.DOWN and was.has(i): slip = maxf(slip, p.distance_to(was[i]))
			if c.motion.paws.state[i] == CatMotionPaws.DOWN: was[i] = p
			else: was.erase(i)
	expect(done[0] and c.at.distance_to(way[-1]) < 0.12, "it walks %.1f m from the living room to the bedroom in %.1f s" % [RivalWay.length(way), clock - t0])
	expect(off < 0.06, "on the snow all the way, at most %.0f mm above or below" % (off * 1000.0))
	expect(slip < 0.012, "no paw slides: %.1f mm" % (slip * 1000.0))
	# up to the window
	var spot := RivalWay.spot(&"bedroom_south")
	var up := [false]
	c.landed.connect(func(_p: Vector3) -> void: up[0] = true)
	c.jump_to(spot.origin)
	c.ground = func(_x: float, _z: float) -> float: return spot.origin.y
	expect(await until(func() -> bool: return up[0], 3.0) and c.at.distance_to(spot.origin) < 0.01, "and jumps up to the window, %.2f m" % (spot.origin.y - way[-1].y))
	c.act(&"sit")
	await duration(1.0)
	expect(c.motion.title == &"sit" and absf(angle_difference(c.yaw, spot.basis.get_euler().y)) < 0.35, "there it sits with its face to the room")
	c.release()


# =====================================================================  to look at

## Pictures of the other cat: from the side, from ahead, the face, the ear, and what it does. WIN=1
func _film() -> void:
	World.clock.set_time(float(World.arg("hour", "11.0")))
	await World.light.settle()
	var c := SecondCat.make(World.stage, &"rival")
	c.ground = snow
	var p := Vector3(1.4, 0.0, 9.6)
	p.y = snow(p.x, p.z)
	c.put(p, PI * 0.5)
	c.look_to(p + Vector3(-1.5, 0.35, 1.2))
	await secs(1.0)
	await sheet("rival_a", [[p + Vector3(0.0, 0.35, 1.5), p + Vector3(0, 0.16, 0), 34.0], [p + Vector3(-1.2, 0.30, 0.55), p + Vector3(-0.1, 0.18, 0), 34.0],
		[p + Vector3(-0.72, 0.34, 0.25), p + Vector3(-0.22, 0.28, 0.0), 30.0], [p + Vector3(-1.1, 0.75, -0.9), p + Vector3(0, 0.16, 0), 36.0]], 2, 640, 20)
	c.act(&"sit")
	await secs(1.4)
	var list: Array[Image] = []
	look(p + Vector3(-1.05, 0.32, 0.75), p + Vector3(0, 0.17, 0), 32.0)
	await wait(20)
	list.append(await picture(640))
	c.act(&"arch")
	c.mood(0.0, 0.8, 1.0)
	c.hiss(2.0)
	await secs(0.9)
	look(p + Vector3(-0.55, 0.32, 1.1), p + Vector3(0, 0.18, 0), 36.0)
	await wait(4)
	list.append(await picture(640))
	c.mood(0.5, 0.0, 0.0)
	c.act(&"groom")
	await secs(1.8)
	look(p + Vector3(-1.05, 0.32, 0.55), p + Vector3(0, 0.17, 0), 34.0)
	await wait(4)
	list.append(await picture(640))
	c.act(&"")
	c.go([p + Vector3(-1.0, 0, 0.0), p + Vector3(-2.4, 0, 0.0)], 0.9)
	await secs(0.9)
	look(c.at + Vector3(-0.1, 0.35, 1.5), c.at + Vector3(0, 0.15, 0), 34.0)
	await wait(2)
	list.append(await picture(640))
	paste("rival_b", list, 2)
	c.release()
