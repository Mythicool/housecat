extends CatBench
## Teeth and claws, played with the real keys.   TAG=g5 bash tools/gd.sh 120 --resolution 320x180 -- --auto=t_bite --mods=core,gen,house,props,cat --only=drag,open
## Parts: see PARTS. sock, lift and bungee need the module human. cost: QUIET=1. --film=<part> takes pictures from the eye of the game, --side from beside the cat: shots/bite_<part>.jpg

const PARTS := ["drag", "tow", "throw", "open", "hang", "paper", "sock", "lift", "air", "rally", "cloth", "cape", "bungee", "seams", "calm", "cost"]
const NEED_HUMAN := ["sock", "lift", "cape", "rally"]

var cat: Cat
var bite: CatBite
var tricks: Array = []
var points := {}
var crimes: Array = []
var film: Array[Image] = []
var every := 0
var _tick := 0
var _slow := false


## From the live bench: var b = load("res://tests/t_bite.gd").new(); b.by_hand = true; t.add_child(b); b.ready_up(); await b.part("drag")
var by_hand := false

func _run() -> void:
	if not by_hand: await super()


func go() -> void:
	ready_up()
	var only := World.arg("only", ",".join(PARTS)).split(",")
	for p: String in PARTS: if only.has(p): await part(p)
	fast(false)
	expect(cat.rescues == 0, "the cat was never lost: %d rescues" % cat.rescues)


func ready_up() -> void:
	cat = World.cat as Cat
	bite = cat.bite
	seed(int(World.arg("seed", "3")))
	World.set_state(&"playing")
	World.clock.set_time(float(World.arg("hour", "11")))
	World.clock.running = false
	Bus.trick.connect(func(id: StringName, words: String, p: int, _at: Vector3) -> void:
		tricks.append(id)
		points[id] = int(points.get(id, 0)) + p
		print("      trick %s: %s %d" % [id, words, p]))
	Bus.mischief.connect(func(kind: StringName, _w: Node, p: int, _at: Vector3) -> void:
		crimes.append(kind)
		if World.args.has("trace"): print("      crime %s %d" % [kind, p]))
	Bus.human_slipped.connect(func(c: StringName, _d: Array, _p: Vector3) -> void: print("      Robin slips: ", c))
	bite.bit.connect(func(w: Node3D) -> void: if World.args.has("trace"): print("      bites ", w))
	bite.freed.connect(func(_w: Node3D, why: StringName) -> void: if World.args.has("trace"): print("      free: ", why))
	if World.human and World.human is Human and (World.human as Human).mind: (World.human as Human).mind.has_day = false
	_slow = World.args.has("film") or World.args.has("slow")
	fast(not _slow and not by_hand)


func part(name_of: String) -> void:
	if NEED_HUMAN.has(name_of) and not World.human is Human:
		print("--- ", name_of, " needs Robin, left out")
		return
	if not has_method("_" + name_of): return
	print("--- ", name_of)
	tricks.clear()
	points.clear()
	crimes.clear()
	film.clear()
	every = int(World.arg("every", "12")) if World.arg("film").split(",").has(name_of) else 0
	await call("_" + name_of)
	every = 0
	_let_go()
	if not film.is_empty(): paste("bite_" + name_of, _some(int(World.arg("most", "20"))), 4)
	await ticks(20)


## Films what a piece does. beside: from beside the cat, radians round it. "": the eye of the game
func roll(every_ticks: int, beside := "") -> void:
	film.clear()
	every = every_ticks
	_beside = beside


func cut(name_of: String, most := 12, columns := 4) -> void:
	every = 0
	await get_tree().process_frame
	paste(name_of, _some(most), columns)
	game_view()
var _beside := ""
var subject: Node3D
var subject_yaw := 0.0


func _some(most: int) -> Array[Image]:
	if film.size() <= most: return film
	var l: Array[Image] = []
	for i in most: l.append(film[i * (film.size() - 1) / (most - 1)])
	return l


func _physics_process(dt: float) -> void:
	super(dt)
	_tick += 1
	if every > 0 and _tick % every == 0 and film.size() < 240: _shoot()


func _shoot() -> void:
	if subject:                                      # a person, whole, from the height of a cat on a chair
		var to := subject.global_position + Vector3.UP * 1.0
		var from := to + Vector3(sin(subject_yaw), -0.1, cos(subject_yaw)) * 2.4
		var h := World.ray(to, from)
		if not h.is_empty(): from = (h.position as Vector3).lerp(to, 0.08)
		look(from, to, 52.0)
		await get_tree().process_frame
	elif _beside != "" or World.args.has("beside"):
		var side := cat.global_basis.x if cat.mode != Cat.Mode.FLOP else Vector3.RIGHT
		var to := cat.global_position + Vector3.UP * 0.12 + cat.ahead() * 0.2
		var from := to + side.rotated(Vector3.UP, float(_beside if _beside != "" else World.arg("beside", "0"))) * 1.15 + Vector3.UP * 0.22
		var h := World.ray(to, from)
		if not h.is_empty(): from = (h.position as Vector3).lerp(to, 0.08)
		look(from, to, 50.0)
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var i := get_viewport().get_texture().get_image()
	i.convert(Image.FORMAT_RGB8)
	i.resize(400, i.get_height() * 400 / i.get_width(), Image.INTERPOLATE_BILINEAR)
	film.append(i)


func _let_go() -> void:
	for a: String in ["forward", "back", "left", "right", "run", "jump", "stalk", "sneak", "use", "paw", "flop", "mouth"]: release(a)


func ticks(n := 1) -> void:
	for i in n: await get_tree().physics_frame


func until(test: Callable, seconds: float) -> bool:
	for i in int(seconds * 60.0):
		if test.call(): return true
		await get_tree().physics_frame
	return test.call()


func tap(key: String, n := 4) -> void:
	hold(key)
	await ticks(n)
	release(key)
	await ticks(2)


## The cat stands here and the eye looks where its nose points.
func start(at: Vector3, yaw := 0.0) -> void:
	_let_go()
	cat.teleport(at, yaw)
	cat.camera.yaw = yaw
	cat.camera.snap()
	await ticks(25)


## Away with all loose things around a place.
func clear(at: Vector3, r := 1.0) -> void:
	for p in Props.near(at, r): p.queue_free()
	await ticks(3)


const FREE := Vector3(-3.3, 0.005, 0.4)          ## free floor in the living room

# =====================================================================

## Heavy things over the floor, backwards, and none of them trembles.
func _drag() -> void:
	await clear(FREE, 2.0)
	for one: Array in [[&"milk_carton", 0.5], [&"cushion", 0.5], [&"book", 0.5], [&"shoe", 0.5], [&"plant_pot", 0.35]]:
		var p := Props.make(one[0], Transform3D(Basis.IDENTITY, FREE + Vector3(0, 0.0, -0.36)), {}, false)
		await ticks(20)
		await start(FREE)
		var from := p.global_position
		hold("mouth")
		await ticks(24)
		var got := bite.on and bite.what == p
		hold("back")
		var worst := 0.0
		for i in 80:
			await ticks()
			if bite.on: worst = maxf(worst, bite.anchor().distance_to(bite.mouth_at()))
		release("back")
		var way := p.global_position.z - from.z if is_instance_valid(p) else 0.0
		var face := cat.ahead().dot(Vector3.FORWARD)
		expect(got and way > one[1] and bite.on, "%s (%.2f kg) dragged %.2f m backwards, face to it %.2f, gap at most %.2f m, bitten %s" % [one[0], p.mass, way, face, worst, got])
		release("mouth")
		await ticks(8)
		expect(not bite.on, "the key up, and it is over")
		if is_instance_valid(p): p.queue_free()
		await ticks(3)
	# a tap still takes, and only a small thing
	var toy := Props.make(&"toy_mouse", Transform3D(Basis.IDENTITY, FREE + Vector3(0, 0, -0.30)), {}, false)
	await start(FREE)
	await tap("mouth", 4)
	await ticks(45)
	expect(cat.holding == toy and not bite.on, "a tap takes the toy mouse")
	await tap("mouth", 4)
	expect(cat.holding == null, "and the next one drops it")
	toy.queue_free()


## The robot pulls a cat without bones.
func _tow() -> void:
	var r := RobotVac.now
	if r == null: return
	var far := float(World.arg("far", "6"))
	for p: Prop in Props.all.duplicate(): if is_instance_valid(p) and p.kind in RobotVac.JAMS and p.global_position.y < 0.15: p.queue_free()          # or it chokes on a sock in one of four runs and stands still
	var at := r.global_transform
	print("      robot at %s state %d" % [at.origin.snappedf(0.01), r.state])
	var side := -at.basis.z
	await start(at.origin + side * 0.42 + Vector3.UP * 0.01, atan2(side.x, side.z))
	hold("mouth")
	await until(func() -> bool: return bite.on, 1.0)
	expect(bite.on and bite.what == r, "teeth in the robot: %s" % [bite.what])
	r.stay = float(World.arg("stay", "24"))
	hold("back")
	await until(func() -> bool: return r.state != RobotVac.DOCK, 2.0)
	release("back")
	expect(r.state != RobotVac.DOCK, "a pull wakes it up")
	await ticks(50)
	await tap("flop")
	expect(cat.mode == Cat.Mode.FLOP and bite.on, "limp, and the teeth hold")
	var rooms := {}
	var worst := [0.0]
	var lost := []
	bite.freed.connect(func(_w: Node3D, why: StringName) -> void: lost.append(why))
	await until(func() -> bool:
		if not rooms.has(Props.room_of(cat.global_position)): print("      in the ", Props.room_of(cat.global_position), " after %.1f m" % bite.towed)
		rooms[Props.room_of(cat.global_position)] = true
		if bite.on: worst[0] = maxf(worst[0], bite.anchor().distance_to(bite.mouth_at()))
		return not bite.on or bite.towed > far, float(World.arg("long", "60")))
	expect(bite.on and bite.towed > minf(far, 5.0), "towed %.1f m through %s, gap at most %.2f m, free by %s" % [bite.towed, rooms.keys(), worst[0], lost])
	expect(tricks.has(&"tow"), "the paper says it: %s" % [points])
	release("mouth")
	await tap("jump")
	r.go_home()


## Left, held: round and round, and off it goes.
func _throw() -> void:
	if World.human:                                # Robin and the robot of the part before cross this floor, and Robin falls over the cat
		if World.human.mind: World.human.mind.set_physics_process(false)
		World.human.stop()
		World.human.teleport(Vector3(4.6, 0, -2.2))
	await clear(FREE, 2.5)
	for kind: StringName in [&"cushion", &"shoe", &"milk_carton"]:
		var p := Props.make(kind, Transform3D(Basis.IDENTITY, FREE + Vector3(0, 0, -0.36)), {}, false)
		await ticks(15)
		await start(FREE)
		hold("mouth")
		await until(func() -> bool: return bite.on, 0.6)
		tricks.clear()
		hold("left")
		await ticks(85)
		var spin := absf(cat.turn)
		var still := bite.on
		release("mouth")
		await until(func() -> bool: return not bite.on, 0.5)          # the key arrives with the next picture, not with the next tick
		await ticks(1)
		var v := p.linear_velocity.length() if is_instance_valid(p) else 0.0
		release("left")
		await ticks(70)
		var far := p.global_position.distance_to(FREE) if is_instance_valid(p) else 9.0
		expect(still and spin > 7.0 and v > 4.0 and v <= 12.0 and tricks.has(&"throw"), "%s: %.1f rad/s, away with %.1f m/s, %.1f m far, held on %s, %s" % [kind, spin, v, far, still, tricks])
		if is_instance_valid(p): p.queue_free()
		await ticks(3)


## Drawers, doors, the refrigerator: pull until they give in.
func _open() -> void:
	var done := []
	var bad := []
	for l: Leaf in World.stage.find_children("*", "Leaf", true, false):
		if l.locked or l.value > 0.0: continue
		var way := (l.global_basis * l._axis).normalized() if l.slides else Vector3.ZERO
		var mid := CatGrips.near_point(l, l.global_position)
		var box := l._shapes[0] if not l._shapes.is_empty() else null
		if box == null: continue
		var c := box.global_position
		var half := (box.shape as BoxShape3D).size.y * 0.5
		if c.y - half > 0.32: continue
		if not l.slides:
			if absf((l.global_basis * l._axis).normalized().y) < 0.9: continue
			way = (l.global_basis * l._axis).normalized().cross(c - l.global_position).normalized()
		var stand := Vector3(c.x, 0.01, c.z) + way * 0.36 + (Vector3.UP.cross(way) * 0.0)
		if not l.slides:                          # at the side of the handle
			var out := c - l.global_position
			stand += Vector3(out.x, 0, out.z) * 0.6
		var h := cat.ray(stand + Vector3.UP * 0.3, stand + Vector3.DOWN * 0.1)
		if h.is_empty() or h.position.y > 0.05 or not cat.ray(stand + Vector3.UP * 0.12, stand + Vector3.UP * 0.12 + way * 0.7).is_empty(): continue
		await start(stand, atan2(way.x, way.z))
		if cat.global_position.distance_to(stand) > 0.12: continue
		hold("mouth")
		await ticks(22)
		if bite.what != l:
			print("      %s: bites %s" % [l.name, bite.what])
			release("mouth")
			continue
		cat.camera.yaw = atan2(way.x, way.z)
		hold("back")
		await ticks(75)
		(done if l.amount > 0.25 else bad).append("%s %.2f" % [l.name, l.amount])
		release("back")
		release("mouth")
		await ticks(2)
		l.place(0.0)
		if done.size() + bad.size() >= int(World.arg("doors", "8")): break
	expect(done.size() >= 4 and bad.size() <= done.size() / 4, "opened by the teeth: %s, not: %s" % [done, bad])


## Curtain and tree: rings off, tree down. And a cat that bites in the air hangs there.
func _hang() -> void:
	var c: Curtain = null
	for k in Curtain.all:
		if k.global_position.y - k.high < 0.2 and not k.is_down() and k.room == &"living": c = k
	if c:
		var in_ := c.global_basis.z
		var foot := c.global_position + Vector3.DOWN * c.high
		await start(Vector3(foot.x, 0.02, foot.z) + in_ * 0.42, atan2(in_.x, in_.z))
		hold("mouth")
		await until(func() -> bool: return bite.on, 0.7)
		var got := bite.what == c
		cat.camera.yaw = atan2(in_.x, in_.z)
		hold("back")
		await until(func() -> bool: return c.rings_off >= 2, 5.0)
		var two := c.rings_off
		await until(func() -> bool: return c.is_down(), 6.0)
		await ticks(3)
		expect(got and two >= 2 and c.is_down() and not bite.on, "curtain: bitten %s, %d rings, down %s" % [got, c.rings_off, c.is_down()])
		_let_go()
		await ticks(60)
		c.hang_up()
		await ticks(50)
		# a jump at it, teeth first
		await start(Vector3(foot.x, 0.02, foot.z) + in_ * 0.75, atan2(in_.x, in_.z))
		cat.leap.fall(-in_ * 2.4, 4.4)
		hold("mouth")
		await until(func() -> bool: return bite.on, 0.9)
		var y := cat.global_position.y
		await ticks(40)
		expect(bite.on and cat.mode == Cat.Mode.FLOP and cat.global_position.y > 0.05, "in the air into the curtain: hangs %.2f m high (was %.2f), %s" % [cat.global_position.y, y, bite.on])
		release("mouth")
		await until(func() -> bool: return not bite.on, 0.3)
		await ticks(1)
		expect(cat.mode != Cat.Mode.FLOP, "letting go gives the bones back")
		await ticks(40)
	var t := FirTree.now
	if t:
		t.loose = 0.0
		var ok := false
		var took := [0.0]
		for a in 8:
			var d := Vector3(cos(a * PI / 4.0), 0, sin(a * PI / 4.0))
			var p := t.global_position + d * 0.95
			p.y = 0.02
			if not cat.ray(p + Vector3.UP * 0.12, p + Vector3.UP * 0.12 + d * 0.7).is_empty() or cat.ray(p + Vector3.UP * 0.3, p + Vector3.DOWN * 0.1).get("position", Vector3.UP).y > 0.05: continue
			await start(p, atan2(d.x, d.z))
			hold("forward")
			await until(func() -> bool: return Vector2(cat.global_position.x - t.global_position.x, cat.global_position.z - t.global_position.z).length() < 0.62, 1.0)
			release("forward")
			hold("mouth")
			await until(func() -> bool: return bite.on, 0.7)
			if not bite.what == t:
				print("      %s bites %s" % [cat.global_position.snappedf(0.01), bite.what])
				_let_go()
				continue
			cat.camera.yaw = atan2(d.x, d.z)
			hold("back")
			ok = await until(func() -> bool:
				took[0] += 1.0 / 60.0
				return t.state != FirTree.STAND, 8.0)
			_let_go()
			break
		expect(ok, "the tree comes after %.1f s" % took[0])
		await until(func() -> bool: return t.is_down(), 6.0)
		await ticks(10)


## The paw in the air, in a run and in the zoomies, at things that fly and at things that stand.
func _air() -> void:
	await clear(FREE, 2.5)
	if World.human is Human: quiet_robin(Vector3(-5.0, 0, 2.6))
	var paw := cat.get_node("Paw") as CatPaw
	# twenty mugs fly past a cat that jumps, always a little different. The key comes when a person would press it
	var hit := 0
	var speeds := []
	for k in 20:
		var p := Props.make(&"ball" if k % 2 else &"mug", Transform3D(Basis.IDENTITY, FREE + Vector3(randf_range(-0.25, 0.25), 0.75 + randf() * 0.35, -0.75 - randf() * 0.35)), {}, false)
		await start(FREE)
		p.global_position = FREE + Vector3(randf_range(-0.25, 0.25), 0.75 + randf() * 0.35, -0.75 - randf() * 0.35)
		p.start_again()
		p.freeze = false
		p.linear_velocity = Vector3(randf_range(-0.4, 0.4), 1.4, randf_range(0.3, 1.0))
		cat.leap.fall(Vector3(0, 0, -0.5), 3.6)          # not the key: it would aim at the counter
		await ticks(6)
		var n := points.get(&"midair_bat", 0) as int
		var near := [9.0, Vector3.ZERO]
		await until(func() -> bool:
			if not is_instance_valid(p): return true
			var d := p.center() - (cat.global_transform * Vector3(0, 0.17, -0.1))
			if d.length() < near[0]:
				near[0] = d.length()
				near[1] = cat.global_basis.inverse() * d
			return d.length() < 0.55, 0.6)
		hold("paw")
		var fast := [0.0]
		await until(func() -> bool:
			if is_instance_valid(p): fast[0] = maxf(fast[0], p.linear_velocity.length())
			return int(points.get(&"midair_bat", 0)) > n, 0.3)
		await ticks(2)
		if is_instance_valid(p): fast[0] = p.linear_velocity.length()
		release("paw")
		if int(points.get(&"midair_bat", 0)) > n:
			hit += 1
			speeds.append(snappedf(fast[0], 0.1))
		else: print("      missed: %.2f m, %s, cat mode %d" % [near[0], (near[1] as Vector3).snappedf(0.01), cat.mode])
		await ticks(20)
		if is_instance_valid(p): p.queue_free()
	expect(hit >= 14, "%d of 20 flying things are hit in the jump, away with %s m/s" % [hit, speeds])
	expect(speeds.all(func(v: float) -> bool: return v < 12.5), "none is faster than 12 m/s")
	# the key, and in the next moment no bones: a cat without bones hits nothing
	var limp_ball := Props.make(&"ball", Transform3D(Basis.IDENTITY, FREE + Vector3(0, 1.0, -1.6)), {}, false)
	await start(FREE)
	cat.leap.fall(Vector3.ZERO, 3.6)
	await ticks(4)
	var had := int(points.get(&"midair_bat", 0))
	hold("paw")
	await until(func() -> bool: return paw._look_air > 0.0, 0.3)
	cat.flop()
	limp_ball.global_position = cat.global_position + cat.ahead() * 0.35 + Vector3.UP * 0.2
	limp_ball.linear_velocity = -cat.ahead() + Vector3.UP
	limp_ball._air = 1.0
	await ticks(12)
	release("paw")
	expect(int(points.get(&"midair_bat", 0)) == had, "a swat ends when the bones go")
	cat.stunt.rise()
	limp_ball.queue_free()
	await ticks(40)
	# past a mug at a run, and in the zoomies
	var got := []
	for how: String in ["walk", "run", "zoom"]:
		var p := Props.make(&"tin_can", Transform3D(Basis.IDENTITY, FREE + Vector3(0.14, 0, -1.3)), {}, false)
		await start(FREE + Vector3(0, 0, 0.9 if how != "walk" else -0.98))
		if how == "zoom":
			cat.energy_burst = 1.0
			cat.start_zoomies()
		if how != "walk":
			hold("forward")
			hold("run")
			await until(func() -> bool: return cat.global_position.distance_to(p.global_position) < 0.62, 2.0)
		await tap("paw", 3)
		var top := [0.0]
		await until(func() -> bool:
			top[0] = maxf(top[0], p.linear_velocity.length())
			return false, 0.35)
		_let_go()
		got.append(top[0])
		cat.zooming = false
		cat.zoom_left = 0.0
		p.queue_free()
		await ticks(5)
	expect(got[1] > got[0] * 1.5 and got[2] > got[1], "a can: standing %.1f m/s, in a run %.1f, in the zoomies %.1f" % got)
	# the rally: a ball that comes back
	var ball := Props.make(&"ball", Transform3D(Basis.IDENTITY, FREE + Vector3(0, 0.5, -0.4)), {}, false)
	await start(FREE)
	var v := []
	for k in 4:
		ball.global_position = cat.global_position + Vector3(0, 0.42, -0.42)
		ball.linear_velocity = Vector3(0, 0.9, 0.6)
		await ticks(8)
		await tap("paw", 2)
		v.append(ball.linear_velocity.length())
		await ticks(16)
	expect(paw.hits >= 3 and v[2] > v[0] + 1.5 and v[-1] <= 12.5, "a rally of %d, each one faster: %s" % [paw.hits, v])
	await until(func() -> bool: return paw.rally == null, 8.0)
	expect(paw.rally == null and paw.hits == 0, "it is over when the ball lies still")
	ball.queue_free()


## The quiet life stays as it was: a tap and a slow push at a glass, and nobody bites who only taps.
func _calm() -> void:
	await clear(FREE, 2.0)
	var paw := cat.get_node("Paw") as CatPaw
	var n := [0, 0]
	paw.swatted.connect(func(_w: Node, _a: Vector3) -> void: n[0] += 1)
	paw.batted.connect(func(_w: Prop, _c: int) -> void: n[1] += 1)
	var p := Props.make(&"tin_can", Transform3D(Basis.IDENTITY, FREE + Vector3(0, 0, -0.32)), {}, false)
	await start(FREE)
	await tap("paw", 4)
	await ticks(30)
	expect(n[0] == 1 and n[1] == 0, "a tap swats once, in the old way: %s" % [n])
	p.global_transform = Transform3D(Basis.IDENTITY, FREE + Vector3(0, 0, -0.32))
	p.linear_velocity = Vector3.ZERO
	await ticks(20)
	hold("paw")
	await ticks(30)
	expect(paw.mode == CatPaw.PUSH and n[0] == 1, "held it pushes")
	release("paw")
	await ticks(20)
	hold("mouth")
	await ticks(40)
	expect(bite.on and bite.what == p, "the can is held by the teeth: %s" % [bite.what])
	# every end of the world, in the middle of a bite
	Bus.spells_end.emit(&"paused")
	expect(not bite.on and cat._paces.is_empty(), "a pause ends the bite")
	release("mouth")
	p.queue_free()
	await ticks(5)


## Whatever happens to the cat or to the thing in the middle of it: no trembling, no thing without layers, no slow cat, no lost cat.
func _seams() -> void:
	await clear(FREE, 2.5)
	var ends := {
		"limp": func(_p: Prop) -> void: cat.flop(),
		"thrown": func(_p: Prop) -> void: cat.launch(Vector3(0, 6, 2), &"sofa"),
		"carried": func(_p: Prop) -> void: cat.carry(World.stage, cat.global_transform),
		"teleport": func(_p: Prop) -> void: cat.teleport(FREE + Vector3(0.6, 0, 0.6)),
		"freed": func(p: Prop) -> void: p.queue_free(),
		"claimed": func(p: Prop) -> void: p.claim(&"static"),
		"sleep": func(_p: Prop) -> void: cat.acts.rest = &"sleep",
		"ride": func(_p: Prop) -> void: cat.ride(World.stage, cat.global_transform),
		"float": func(_p: Prop) -> void: cat.float_on({"who": &"test", "kind": &"hover", "height": 0.4}),
		"pause": func(_p: Prop) -> void: World.set_state(&"paused"),
		"spinning": func(_p: Prop) -> void: hold("left"),
	}
	for name: String in ends:
		var p := Props.make(&"shoe", Transform3D(Basis.IDENTITY, FREE + Vector3(0, 0, -0.36)), {}, false)
		await start(FREE)
		hold("mouth")
		await until(func() -> bool: return bite.on, 0.8)
		var was := bite.on
		(ends[name] as Callable).call(p)
		await ticks(40)
		var holds := bite.on
		if name == "limp": expect(was and holds, "limp: the teeth hold on")
		elif name == "thrown": expect(was and cat.mode != Cat.Mode.CARRIED, "thrown with the shoe in the teeth: still held %s" % holds)
		elif name == "spinning": expect(was and holds and cat.cost_usec < 3000, "spinning: held")
		else: expect(was and not holds, "%s ends it" % name)
		if World.state != &"playing": World.set_state(&"playing")
		_let_go()
		await ticks(8)
		if cat.mode == Cat.Mode.CARRIED: cat.release()
		if cat.mode == Cat.Mode.RIDE: cat.get_off()
		if cat.mode == Cat.Mode.FLOP: cat.stunt.rise()
		cat.float_off()
		cat.acts.stop()
		await ticks(45)
		var layers := not is_instance_valid(p) or p.claimed_by != &"" or p.collision_layer == World.L_PROPS and not p.carried and not p.freeze
		expect(not bite.on and cat.get_collision_exceptions().all(func(o: Variant) -> bool: return not o is Prop) and is_equal_approx(cat.full_pace(), cat.pace) and layers and cat.mode == Cat.Mode.GROUND, "after it all is as before (mode %d, pace %.2f, layers %s)" % [cat.mode, cat.full_pace(), layers])
		if is_instance_valid(p): p.queue_free()
		await ticks(3)


## Robin is calm and gives no orders to themselves.
func quiet_robin(at: Vector3, yaw := 0.0) -> Human:
	var r := World.human as Human
	if r.mind:
		r.mind.has_day = false
		r.mind._cancel()
		r.mind.set_physics_process(false)
	r.let_all_go()
	if r.hands.broom: r.hands.take_broom(false)
	r.stand()
	r.teleport(at, yaw)
	r.fall._last_at = -1000.0
	r.fall._on = false
	return r


func wake_robin() -> void:
	var r := World.human as Human
	if r.mind: r.mind.set_physics_process(true)


## Teeth in the sock of a Robin who stands: off it comes. In the trousers of one who walks: down they go.
func _sock() -> void:
	await clear(FREE, 1.6)
	var r := quiet_robin(FREE + Vector3(0, 0, -0.44), PI)
	await start(FREE)
	hold("mouth")
	await until(func() -> bool: return bite.on, 0.8)
	var got := bite.grip is CatGrips.Sock
	hold("back")
	await until(func() -> bool: return tricks.has(&"sock"), 4.0)
	var p := bite.what as Prop
	expect(got and tricks.has(&"sock") and p != null and p.kind == &"sock" and not (CatGrips.Sock.has_sock(r, 0) and CatGrips.Sock.has_sock(r, 1)), "the sock is in the mouth: %s, %s" % [bite.what, tricks])
	await ticks(60)
	_let_go()
	await ticks(200)
	CatGrips.new_socks()
	expect(CatGrips.Sock.has_sock(r, 0) and CatGrips.Sock.has_sock(r, 1), "new socks in the morning")
	tricks.clear()
	r = quiet_robin(FREE + Vector3(0, 0, -0.42), -PI * 0.5)
	await start(FREE)
	hold("mouth")
	await until(func() -> bool: return bite.on, 0.8)
	r.walk([FREE + Vector3(0, 0, -0.42), FREE + Vector3(0.45, 0, -0.3), FREE + Vector3(0.5, 0, 0.9), FREE + Vector3(0.3, 0, 2.4)])
	var down := await until(func() -> bool: return tricks.has(&"slip"), 5.0)
	if not down: print("      can %s, on %s, last %.1f, posture %s, speed %.2f, low %s, bite %s, door %s" % [r.fall.can(), r.fall._on, r.fall.time - r.fall._last_at, r.motion.posture, r.speed, r.motion.low.at, bite.on, r.fall._in_door(r.global_position)])
	expect(down, "a Robin who walks with a cat on the leg falls: %s, towed %.1f m" % [tricks, bite.towed])
	_let_go()
	await ticks(60)
	wake_robin()


## Robin picks up a shoe with a cat on it.
func _lift() -> void:
	await clear(FREE, 1.6)
	var p := Props.make(&"shoe", Transform3D(Basis.IDENTITY, FREE + Vector3(0, 0, -0.36)), {}, false)
	var r := quiet_robin(FREE + Vector3(-0.9, 0, -0.9), -2.4)
	await ticks(15)
	await start(FREE)
	hold("mouth")
	await until(func() -> bool: return bite.on, 0.8)
	var got := bite.what == p
	r.pick_up(p)
	var up := [0.0]
	await until(func() -> bool:
		up[0] = maxf(up[0], cat.global_position.y)
		return tricks.has(&"lift"), 8.0)
	await until(func() -> bool:
		up[0] = maxf(up[0], cat.global_position.y)
		return cat.mode == Cat.Mode.GROUND, 3.0)
	expect(got and tricks.has(&"lift") and up[0] > 0.7 and not p.carried and p.collision_layer == World.L_PROPS, "room service: %s, the cat flew %.2f m high, the shoe is free %s" % [tricks, up[0], not p.carried])
	_let_go()
	await ticks(30)
	p.queue_free()
	wake_robin()


## All of the toilet paper through the house.
func _paper() -> void:
	var r := PaperRoll.now
	if r == null: return
	r.replace()
	var out := r.global_basis.z
	var foot := Vector3(r.global_position.x, r.global_position.y + r._floor + 0.02, r.global_position.z)
	await start(foot + out * 0.42, atan2(out.x, out.z))
	hold("mouth")
	await until(func() -> bool: return bite.on, 0.8)
	var got := bite.what == r
	cat.camera.yaw = atan2(-out.x, -out.z)
	var before := r.left
	hold("forward")
	hold("run")
	await ticks(int(World.arg("run", "90")))
	var trail := PaperTrail.all[-1] if not PaperTrail.all.is_empty() else null
	expect(got and trail != null and trail.long > 1.0 and absf((before - r.left) - trail.long) < 0.6, "the paper runs behind the cat: %.1f m gone from the roll, %.1f m lie there, cat at %s" % [before - r.left, trail.long if trail else 0.0, cat.global_position.snappedf(0.1)])
	_let_go()
	await ticks(50)
	expect(trail.is_in_group(&"mess"), "somebody has to clean that up")
	while not trail.clean(0.34): pass
	await ticks(3)
	expect(PaperTrail.all.is_empty(), "and it can be cleaned")
	r.replace()


## Breakfast for a cloth: six things that can fall.
func breakfast() -> Array:
	var c := TableCloth.now
	for p in Props.near(c.table + Vector3.UP * 0.8, 0.75): p.queue_free()
	var top := c.table + Vector3.UP * 0.747
	var l := []
	for one: Array in [[&"vase", -0.1, -0.14], [&"plate", 0.1, 0.27], [&"mug", 0.31, 0.1], [&"bowl", 0.33, -0.16], [&"cereal_box", 0.1, -0.3], [&"glass", -0.25, 0.17]]:
		l.append(Props.make(one[0], Transform3D(Basis.IDENTITY, top + Vector3(one[1], 0, one[2])), {}, false))
	await ticks(40)
	return l


func still_there(l: Array) -> int:
	return l.filter(func(p: Variant) -> bool: return is_instance_valid(p) and not (p as Prop).is_broken and (p as Prop).global_position.y > 0.70).size()


func breakfast_lost(l: Array) -> Array:
	return l.filter(func(p: Variant) -> bool: return not is_instance_valid(p) or (p as Prop).is_broken or (p as Prop).global_position.y <= 0.70).map(func(p: Variant) -> String: return String(p.kind) if is_instance_valid(p) else "gone")


## At a run the cloth goes alone, at a walk everything comes along.
func _cloth() -> void:
	var c := TableCloth.now
	if c == null: return
	# at a run, ten times, from the wall under the table
	var fine := 0
	var tries := int(World.arg("tries", "5"))
	var stands := []
	for k in tries:
		c.state = TableCloth.LIES
		c.lay()
		var l: Array = await breakfast()
		var n := tricks.count(&"tablecloth")
		await start(Vector3(-6.3, 0.01, -3.25 + randf_range(-0.12, 0.12)), -PI * 0.5 + randf_range(-0.12, 0.12))
		hold("forward")
		hold("run")
		await until(func() -> bool: return cat.global_position.x > -6.0, 2.0)
		hold("mouth")
		await ticks(45)
		if tricks.count(&"tablecloth") > n: fine += 1
		_let_go()
		await ticks(40)
		stands.append(still_there(l))
		if stands[-1] != 6: print("      try %d, %.1f m/s, magic %s, fallen: %s" % [k, c._fastest, c._magic, breakfast_lost(l)])
	expect(fine >= tries - 1, "Magician %d of %d at a run" % [fine, tries])
	expect(stands.count(6) >= tries - 1, "and everything stands: %s of 6" % [stands])
	# from a standstill
	c.state = TableCloth.LIES
	c.lay()
	var l: Array = await breakfast()
	crimes.clear()
	await start(Vector3(-5.5, 0.01, -3.25), -PI * 0.5)
	hold("mouth")
	await until(func() -> bool: return bite.on, 0.8)
	hold("forward")
	await ticks(110)
	expect(still_there(l) <= 3 and crimes.has(&"tablecloth"), "at a walk %d of 6 are left, crime %s" % [still_there(l), crimes.has(&"tablecloth")])
	_let_go()
	await until(func() -> bool: return c.is_in_group(&"mess"), 8.0)
	await until(func() -> bool: return c._t > 6.2, 8.0)
	var busy := 0
	for i in 90:
		await ticks()
		busy += int(c.cost_usec > 0)
	expect(c.is_in_group(&"mess") and not c.is_processing() and busy < 8, "the cloth lies still and costs nothing: at work in %d of 90 ticks" % busy)
	c._t = TableCloth.AGAIN + 1.0
	await start(Vector3(3.9, 0.01, -1.9))
	await ticks(30)
	expect(c.state == TableCloth.LIES and not c.is_physics_processing(), "nobody looks: it is back on the table")


## Over Robin's head.
func _cape() -> void:
	var c := TableCloth.now
	if c == null: return
	await clear(FREE, 1.6)
	var r := quiet_robin(FREE + Vector3(0, 0, -0.75), 0.4)
	wake_robin()
	await start(FREE)
	c.state = TableCloth.FLOOR
	for i in c._p.size():
		c._p[i] = FREE + Vector3(c._uv[i].x, 0.02, c._uv[i].y + 0.45)
		c._old[i] = c._p[i]
	hold("mouth")
	await until(func() -> bool: return bite.on and bite.what == c, 1.2)
	expect(bite.what == c, "the cloth from the floor into the mouth")
	hold("forward")
	hold("jump")
	await ticks(10)
	await until(func() -> bool: return cat.mode != Cat.Mode.GROUND and cat.global_position.distance_to(r.global_position) < 0.9, 1.0)
	release("mouth")
	release("forward")
	release("jump")
	await until(func() -> bool: return not bite.on, 0.3)
	expect(c.state == TableCloth.HEAD and tricks.has(&"lights_out"), "over the head: state %d, %s" % [c.state, tricks])
	await ticks(60)
	var id: StringName = r.mind.scene.id if r.mind and r.mind.scene else &""
	expect(r.mind == null or id == &"lights_out", "Robin walks blind: %s" % id)
	await until(func() -> bool: return c.state != TableCloth.HEAD, 8.0)
	expect(c.state == TableCloth.FLOOR and r.playing() != &"blind" or c.state == TableCloth.LIES, "and takes it off again")
	await ticks(60)
	c.state = TableCloth.LIES
	c.lay()


## Yarn, a knot, and off.
func _bungee() -> void:
	await clear(FREE, 1.6)
	if World.human is Human: quiet_robin(Vector3(-5.0, 0, 2.6))
	var yarn := Props.make(&"yarn_ball", Transform3D(Basis.IDENTITY, FREE + Vector3(0, 0, -0.30)), {}, false)
	await ticks(10)
	await start(FREE)
	await tap("mouth", 4)
	await ticks(45)
	expect(cat.holding == yarn, "the yarn is in the mouth")
	var box: Sled = null
	for s in Sled.all: if s.title == "moving box": box = s
	for one: String in ["fixed", "box", "drop"]:
		if cat.holding != yarn:
			yarn.global_position = cat.global_position
			(cat.get_node("Mouth") as CatMouth)._grab(yarn)
		tricks.clear()
		if one == "box":
			if box == null: continue
			box._put(Transform3D(Basis.IDENTITY, FREE + Vector3(0, 0.0, -0.65)))
			await start(FREE)
		else:                                        # the leg of the coffee table, or what else stands there: a post for the test
			_post = Kit.solid(World.stage, Vector3(0.05, 0.6, 0.05), Transform3D(Basis.IDENTITY, FREE + Vector3(0, 0.3, -0.35)), &"wood")
			await start(FREE)
		if cat.holding != yarn:
			yarn.global_position = cat.global_position
			(cat.get_node("Mouth") as CatMouth)._grab(yarn)
		hold("mouth")
		await ticks(28)
		release("mouth")
		var line := Bungee.now
		var ok := line != null and cat.holding == yarn
		var how := [&""]
		if line: line.ended.connect(func(w: StringName) -> void: how[0] = w)
		cat.camera.yaw = PI
		hold("forward")
		hold("run")
		await until(func() -> bool: return Bungee.now == null or Bungee.now.stretch > 1.6, 2.5)
		var tight := Bungee.now.stretch if Bungee.now else 0.0
		var from := cat.global_position
		var box_from := box.global_position if box else Vector3.ZERO
		if one == "drop": await tap("mouth", 3)
		else: await tap("jump", 6)
		var fast := [0.0, 0.0, 0.0]
		await until(func() -> bool:
			fast[0] = maxf(fast[0], -cat.velocity.z)
			fast[1] = maxf(fast[1], box.linear_velocity.length() if box else 0.0)
			fast[2] = maxf(fast[2], box.global_position.distance_to(box_from) if box else 0.0)          # on the way: the cat that flies back may push it away again
			return false, 0.6)
		_let_go()
		await ticks(60)
		if one == "fixed": expect(ok and tight > 1.2 and fast[0] > 4.0 and how[0] == &"shot" and tricks.has(&"bungee"), "tied to a post: tight by %.1f m, the cat goes back with %.1f m/s (%s)" % [tight, fast[0], how[0]])
		elif one == "box": expect(ok and fast[1] > 2.0 and fast[2] > 0.4, "tied to a box: it comes with %.1f m/s, %.1f m, and lies at %s, before at %s" % [fast[1], fast[2], box.global_position.snappedf(0.01), box_from.snappedf(0.01)])
		else: expect(ok and how[0] == &"dropped" and cat.holding == null, "the ball is let go and flies: %s" % how[0])
		if _post: _post.queue_free()
		_post = null
		await ticks(5)
	if box: box._put(box.home)
	expect(Bungee.now == null, "no line is left")
	if is_instance_valid(yarn): yarn.queue_free()
var _post: Node3D


## Milliseconds a tick, and the longest picture, while the teeth, the cloth and the line are at work.
func _cost() -> void:
	var c := TableCloth.now
	var spent := func(seconds: float) -> Array:
		var sum := 0.0
		var most := 0.0
		var n := 0
		var long := 0.0
		var last := Time.get_ticks_usec()
		var end := Engine.get_physics_frames() + int(seconds * 60.0)
		var tick := Engine.get_physics_frames()
		while Engine.get_physics_frames() < end:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			long = maxf(long, (now - last) / 1000.0)
			last = now
			if Engine.get_physics_frames() == tick: continue
			tick = Engine.get_physics_frames()
			var one := (bite.cost_usec + (c.cost_usec if c and c.is_physics_processing() else 0)) / 1000.0
			sum += one
			most = maxf(most, one)
			n += 1
		return [sum / maxi(n, 1), most, long]
	await clear(FREE, 2.0)
	await start(FREE)
	await ticks(60)
	var rest: Array = await spent.call(3.0)
	print("      nothing in the teeth: %.3f ms, at most %.2f, longest picture %.1f ms" % rest)
	var p := Props.make(&"cushion", Transform3D(Basis.IDENTITY, FREE + Vector3(0, 0, -0.36)), {}, false)
	await ticks(15)
	hold("mouth")
	await until(func() -> bool: return bite.on, 0.8)
	hold("left")
	var whirl: Array = await spent.call(2.0)
	print("      a cushion goes round: %.3f ms, at most %.2f, longest picture %.1f ms" % whirl)
	_let_go()
	await ticks(60)
	if is_instance_valid(p): p.queue_free()
	expect(rest[0] < 0.1 and whirl[0] < 1.0, "the teeth cost %.3f ms at rest and %.3f at work" % [rest[0], whirl[0]])
	if c == null: return
	c.state = TableCloth.LIES
	c.lay()
	await breakfast()
	await start(Vector3(-5.5, 0.01, -3.25), -PI * 0.5)
	hold("mouth")
	await until(func() -> bool: return bite.on, 0.8)
	hold("forward")
	var cloth: Array = await spent.call(3.0)
	_let_go()
	print("      the cloth with the breakfast: %.3f ms, at most %.2f, longest picture %.1f ms" % cloth)
	expect(cloth[0] < 1.6, "the cloth costs %.2f ms while it is pulled" % cloth[0])
	expect(maxf(whirl[2], cloth[2]) < 50.0 or not World.args.has("quiet"), "no picture is longer than 50 ms: %.0f, %.0f" % [whirl[2], cloth[2]])
	c.state = TableCloth.LIES
	c.lay()
