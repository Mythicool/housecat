extends CatBench
## Teeth and claws, played with the real keys.   TAG=g5 bash tools/gd.sh 120 --resolution 320x180 -- --auto=t_bite --mods=core,gen,house,props,cat --only=drag,open
## Parts: see PARTS. sock, lift and bungee need the module human. cost: QUIET=1. --film=<part> takes pictures from the eye of the game, --side from beside the cat: shots/bite_<part>.jpg

const PARTS := ["drag", "tow", "throw", "open", "hang", "sock", "lift", "air", "rally", "cloth", "cape", "bungee", "seams", "calm", "cost"]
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


func go() -> void:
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
	fast(not _slow)
	var only := World.arg("only", ",".join(PARTS)).split(",")
	for part: String in PARTS:
		if not only.has(part): continue
		if NEED_HUMAN.has(part) and not World.human is Human:
			print("--- ", part, " needs Robin, left out")
			continue
		if not has_method("_" + part): continue
		print("--- ", part)
		tricks.clear()
		points.clear()
		crimes.clear()
		film.clear()
		every = int(World.arg("every", "12")) if World.arg("film").split(",").has(part) else 0
		await call("_" + part)
		every = 0
		_let_go()
		if not film.is_empty(): paste("bite_" + part, _some(int(World.arg("most", "20"))), 4)
		await ticks(20)
	fast(false)
	expect(cat.rescues == 0, "the cat was never lost: %d rescues" % cat.rescues)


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
	if World.args.has("beside"):
		var side := cat.global_basis.x if cat.mode != Cat.Mode.FLOP else Vector3.RIGHT
		var to := cat.global_position + Vector3.UP * 0.12 + cat.ahead() * 0.2
		var from := to + side.rotated(Vector3.UP, float(World.arg("beside", "0"))) * 1.15 + Vector3.UP * 0.22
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
		await ticks(4)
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
	var at := r.global_transform
	print("      robot at %s state %d" % [at.origin.snappedf(0.01), r.state])
	var side := -at.basis.z
	await start(at.origin + side * 0.42 + Vector3.UP * 0.01, atan2(side.x, side.z))
	hold("mouth")
	await until(func() -> bool: return bite.on, 1.0)
	expect(bite.on and bite.what == r, "teeth in the robot: %s" % [bite.what])
	hold("back")
	await until(func() -> bool: return r.state != RobotVac.DOCK, 2.0)
	release("back")
	expect(r.state != RobotVac.DOCK, "a pull wakes it up")
	await ticks(50)
	await tap("flop")
	expect(cat.mode == Cat.Mode.FLOP and bite.on, "limp, and the teeth hold")
	var rooms := {}
	var worst := 0.0
	var lost := ""
	bite.freed.connect(func(_w: Node3D, why: StringName) -> void: lost = String(why) if lost == "" else lost)
	await until(func() -> bool:
		rooms[Props.room_of(cat.global_position)] = true
		if bite.on: worst = maxf(worst, bite.anchor().distance_to(bite.mouth_at()))
		return not bite.on or bite.towed > far, float(World.arg("long", "60")))
	expect(bite.on and bite.towed > minf(far, 5.0), "towed %.1f m through %s, gap at most %.2f m, free by '%s'" % [bite.towed, rooms.keys(), worst, lost])
	expect(tricks.has(&"tow"), "the paper says it: %s" % [points])
	release("mouth")
	await tap("jump")
	r.go_home()


## Left, held: round and round, and off it goes.
func _throw() -> void:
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
		await ticks(3)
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
		expect(bite.on and cat.mode == Cat.Mode.FLOP and cat.global_position.y > 0.15, "in the air into the curtain: hangs %.2f m high (was %.2f), %s" % [cat.global_position.y, y, bite.on])
		release("mouth")
		await ticks(3)
		expect(cat.mode != Cat.Mode.FLOP, "letting go gives the bones back")
		await ticks(40)
	var t := FirTree.now
	if t:
		t.loose = 0.0
		var ok := false
		var took := 0.0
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
				took += 1.0 / 60.0
				return t.state != FirTree.STAND, 8.0)
			_let_go()
			break
		expect(ok, "the tree comes after %.1f s" % took)
		await until(func() -> bool: return t.is_down(), 6.0)
		await ticks(10)
