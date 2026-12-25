extends Bench
## The toys: toaster cucumber chair sled bowl robin gift cost. With the real keys.
##   TAG=toys bash tools/gd.sh 120 --resolution 320x180 -- --auto=t_toys --mods=core,gen,house,props,cat,goat --only=toaster,cucumber
##   robin needs human as well (--mods=core,gen,house,props,cat,human,goat), cost wants QUIET=1

var cat: Cat
var tricks: Array = []
var thrown: Array = []


func go() -> void:
	cat = World.cat as Cat
	World.set_state(&"playing")
	Bus.trick.connect(func(id: StringName, _w: String, _p: int, _at: Vector3) -> void: tricks.append(id))
	Bus.cat_launched.connect(func(by: StringName, _v: Vector3) -> void: thrown.append(by))
	await secs(0.5)
	var only := World.arg("only", "toaster,cucumber,chair,sled,bowl,cost").split(",")
	for part: String in only:
		tricks.clear()
		thrown.clear()
		print(" ", part)
		await call(StringName("_" + part))


func words() -> String: return (cat.get_node("Use") as CatUse).words()


func stand(at: Vector3, yaw: float, wait_for := 0.5) -> void:
	cat.teleport(at, yaw)
	World.cam.yaw = yaw
	await secs(wait_for)


# =====================================================================
func _toaster() -> void:
	var t := Toaster.now
	await stand(Vector3(-2.02, 0.93, -4.57), PI * 0.5)
	expect(words() == "Push the lever", "beside the toaster the screen says: %s" % words())
	await press("use")
	await secs(0.5)
	expect(t.left > 0.0, "the lever is down, it ticks")
	hold("left")
	World.cam.yaw = 0.0
	await secs(0.05)
	await press("jump", 0.15)
	release("left")
	await secs(0.7)
	expect(cat.floor_body == t and t.left > 0.0, "there is time to jump on top (%.1f s are left)" % t.left)
	var mug := Props.make(&"egg", t.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.10, 0.172, 0.0)), {}, false)
	var top := 0.0
	var egg := 0.0
	var steered := false
	var path := []
	for i in 330:
		await get_tree().physics_frame
		top = maxf(top, cat.global_position.y)
		if is_instance_valid(mug): egg = maxf(egg, mug.global_position.y)
		if t.pops > 0 and not steered:
			steered = true
			hold("forward")
		if steered and t.pops > 0 and cat.mode == Cat.Mode.GROUND and cat.global_position.y > Toaster.HIGH: release("forward")          # up there. Who goes on pushing walks off the end
		if steered and path.size() < 30 and i % 4 == 0: path.append("%s %s" % [(cat.global_position - t.global_position).snappedf(0.01), Cat.Mode.keys()[cat.mode]])
	release("forward")
	expect(t.pops == 1 and top > 2.0 and thrown.has(&"toaster") and tricks.count(&"toaster") == 1, "it throws the cat %.2f m high, once" % top)
	if not expect(cat.global_position.y > 2.0, "and with the stick it lands on the wall cupboards: %s" % cat.global_position): print("    beside the toaster, which looks to %s: %s" % [-t.global_basis.z, path])
	expect(egg > 1.6, "an egg goes with it, %.2f m" % egg)
	expect(Props.all.filter(func(p: Prop) -> bool: return p.kind == &"bread" and p.title.ends_with("toast")).size() >= 2, "and two slices of toast")
	await secs(1.0)
	expect(not t.is_physics_processing() and cat.rescues == 0, "then it sleeps")
	for i in 7:
		t.push()
		await secs(0.05)
		t.left = 0.01
		await secs(0.1)
		t._rest = 0.0
		await secs(0.1)
	expect(t._toast.size() <= Toaster.MOST, "the kitchen does not fill with toast: %d" % t._toast.size())
	# the stick comes at any moment of the flight, and never quite straight
	var up := 0
	var shots := 0
	for wait_for: float in [0.0, 0.1, 0.2, 0.3, 0.4, 0.5]:
		for off: float in [-0.45, 0.0, 0.45]:
			for side: float in [-0.08, 0.08]:
				t.left = 0.0
				t._rest = 0.0
				cat.teleport(t.to_global(Vector3(side, Toaster.TOP + 0.005, side * 0.4)), off)
				World.cam.yaw = off
				await secs(0.12)
				t.push()
				t.left = 0.02
				await secs(0.05 + wait_for)
				hold("forward")
				await secs(1.3 - wait_for)
				release("forward")
				shots += 1
				if cat.global_position.y > Toaster.HIGH: up += 1
				else: print("    missed: %.1f s, %.2f rad, side %.2f: %s" % [wait_for, off, side, cat.global_position.snappedf(0.01)])
	expect(up >= shots * 0.95, "with the stick it lands up there: %d of %d" % [up, shots])
	# who turns over in the air does not steer
	await secs(0.3)
	var far: Array[float] = []
	for turns: bool in [false, true]:
		cat.teleport(t.global_position + Vector3(0, 0.18, 0), 0.0)
		World.cam.yaw = PI                                # away from the cupboards, nothing is in the way there
		await secs(0.3)
		cat.leap.reset()
		cat.launch(Vector3.UP * 6.0 + -t.global_basis.z * 0.8, &"toaster")
		t.left = 0.0
		t._rest = Toaster.REST
		t.set_physics_process(true)
		hold("forward")
		if turns: hold("stalk")
		var fast := 0.0
		for i in 70:
			await get_tree().physics_frame
			if cat.mode == Cat.Mode.FALL: fast = maxf(fast, cat.leap.flat_speed().length())
		far.append(fast)
		release("forward")
		release("stalk")
		await secs(0.8)
	expect(far[1] < 1.0, "the stick turns the cat or steers it, not both: %.1f m/s with a flip, %.1f without" % [far[1], far[0]])
	# a landing on it is a push, too
	t._rest = 0.0
	await secs(0.3)
	cat.teleport(t.global_position + Vector3(0, 0.26, 0), 0.0)
	cat.leap.fall(Vector3.ZERO, 0.0)
	await secs(0.6)
	expect(t.left > 0.0, "a landing on top pushes the lever")
	await secs(4.0)


func _the_cucumber() -> Prop:
	for p in Props.all: if p.kind == &"cucumber" and not p.options.has("hanging"): return p
	return null


func _cucumber() -> void:
	expect(Props.all.filter(func(p: Prop) -> bool: return p.kind == &"cucumber").size() == 2, "two cucumbers are in the house")
	var c := _the_cucumber()
	expect(c.can_carry, "the cat can carry it")
	var mid := Vector3(-3.6, 0.0, -2.3)
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 4
	var good := 0
	var low := INF
	for i in 20:
		var yaw := rnd.randf() * TAU
		var d := Vector3(sin(yaw), 0, cos(yaw))
		_lay(c, mid + d * rnd.randf_range(0.30, 0.65))
		cat.teleport(mid + Vector3.UP * 0.01, yaw)
		World.cam.yaw = yaw
		await secs(1.6)
		var n := Cucumber.now.jumps
		var away := ["back", "left", "right"][i % 3] as String
		hold(away)
		await secs(0.12)
		if i % 3: World.cam.yaw = wrapf(yaw + PI * 0.75 * (1.0 if away == "left" else -1.0), -PI, PI)
		await secs(0.25)
		release(away)
		var top := 0.0
		for j in 55:
			await get_tree().physics_frame
			top = maxf(top, cat.global_position.y)
		if Cucumber.now.jumps == n + 1 and top > 0.8:
			good += 1
			low = minf(low, top)
		else: print("    no jump in turn %d: cat %s, cucumber %s, seen %.1f s ago" % [i, cat.global_position, c.global_position, Props.now() - float(Cucumber.now._seen.get(c.get_instance_id(), 0.0))])
		await secs(2.4)
	expect(good == 20, "it turns round and goes up: %d of 20, the lowest jump %.2f m" % [good, low])
	expect(tricks.count(&"cucumber") >= 20 and thrown.has(&"cucumber"), "everybody hears of it")
	var bad := 0
	for i in 20:
		var yaw := rnd.randf() * TAU
		var d := Vector3(sin(yaw), 0, cos(yaw))
		_lay(c, mid - d * 0.9)
		cat.teleport(mid + Vector3.UP * 0.01, yaw)
		World.cam.yaw = yaw
		Cucumber.now._seen[c.get_instance_id()] = Props.now()
		await secs(0.5)
		var n := Cucumber.now.jumps
		hold("forward")
		await secs(0.35)
		release("forward")
		await secs(1.6)
		if i % 2:                                        # a short look away does not make a stranger of it
			await press("back", 0.2)
			await secs(0.5)
			World.cam.yaw = cat.yaw
			await press("back", 0.2)
			await secs(0.6)
		bad += Cucumber.now.jumps - n
	expect(bad == 0, "when it has looked at it all the time it stays calm: %d of 20 jumps" % bad)
	# by mouth: put down, three steps, turn round
	_lay(c, mid)
	Cucumber.now._seen[c.get_instance_id()] = Props.now()
	await stand(mid + Vector3(0, 0.01, 0.30), 0.0, 0.6)
	await press("mouth")
	await secs(0.8)
	expect(cat.holding == c, "it takes it into its mouth")
	await press("mouth")
	await secs(0.6)
	var n := Cucumber.now.jumps
	await press("back", 0.45)
	await secs(1.5)
	World.cam.yaw = cat.yaw
	await press("back", 0.3)
	await secs(0.7)
	expect(Cucumber.now.jumps == n + 1, "put down, three steps, turn round: boing")
	await secs(2.0)
	expect(cat.attention == null and Toys.motion().mood_scared < 0.1 and cat.rescues == 0, "afterwards the cat is itself again")


func _lay(c: Prop, at: Vector3) -> void:
	c.freeze = false
	c.global_transform = Transform3D(Basis(Vector3.UP, 1.0), at + Vector3.UP * 0.003)
	c.linear_velocity = Vector3.ZERO
	c.angular_velocity = Vector3.ZERO
	c.start_again()
	Props.follow_room(c)


# =====================================================================
func _inside(p: Vector3) -> bool: return Props.INSIDE.has_point(p + Vector3.UP * 0.1)


func _chair() -> void:
	var c := SwivelChair.now
	expect(not c.awake and not c.is_physics_processing() and c.is_home(), "the chair stands still and costs nothing")
	var rnd := RandomNumberGenerator.new()
	rnd.seed = int(World.arg("seed", "3"))
	var fine := 0
	var fast := 0.0
	var far := 0.0
	for i in int(World.arg("rides", "15")):
		c._throw_off()
		await secs(0.1)
		if i % 4 == 0: c._put(c.home)
		elif c.awake:
			await secs(1.0)
		var front := c.seat.global_transform * Vector3(0, -0.42, -0.55)
		if i % 4 == 0:
			await stand(Vector3(4.45, 0.02, -3.75), -1.4)
			await press("use")
			await secs(0.9)
		else:                                            # beside the seat, wherever it has rolled to
			cat.teleport(c.seat.global_position + Vector3(0, 0.08, 0), rnd.randf() * TAU)
			await secs(0.3)
			c.mount(cat, 5.0)
			await secs(0.2)
		if c.rider != cat:
			print("    ride %d: not on it, %s, words '%s', front %s" % [i, cat.global_position, words(), front])
			continue
		var side := "left" if rnd.randf() < 0.5 else "right"
		var up := "forward" if rnd.randf() < 0.5 else "back"
		hold(side)
		if rnd.randf() < 0.6: hold(up)
		await secs(rnd.randf_range(1.5, 5.5))
		release(side)
		release(up)
		fast = maxf(fast, absf(c.spin))
		var from := cat.global_position
		var spin := absf(c.spin)
		await press("jump")
		await secs(0.05)
		var off := cat.mode != Cat.Mode.RIDE
		for j in 80:
			await get_tree().physics_frame
			far = maxf(far, Vector2(cat.global_position.x - from.x, cat.global_position.z - from.z).length())
		var ok := off and _inside(cat.global_position) and _inside(c.global_position) and cat.rescues == 0
		if ok: fine += 1
		else: print("    ride %d: off %s, spin %.1f, cat %s, chair %s, rescues %d" % [i, off, spin, cat.global_position, c.global_position, cat.rescues])
	expect(fine == int(World.arg("rides", "15")), "rides that end well: %d of %s" % [fine, World.arg("rides", "15")])
	expect(fast > 12.0 and far > 1.8 and tricks.has(&"chair") and thrown.has(&"chair"), "up to %.1f radians per second, and the cat flies %.1f m" % [fast, far])
	c._throw_off()
	await stand(Vector3(3.3, 0.02, -3.6), 0.0, 0.1)
	var t := 0.0
	while c.awake and t < 20.0:
		await secs(0.25)
		t += 0.25
	expect(not c.awake and not c.is_physics_processing(), "it comes to rest after %.1f s" % t)
	_judge_place(c)
	var d := c.pack()
	var was := c.global_position
	c._put(c.home)
	c.unpack(JSON.parse_string(JSON.stringify(d)))
	expect(c.global_position.distance_to(was) < 0.02, "a saved life knows where it stands")
	c.unpack({})
	expect(c.is_home(), "a new one begins at the desk")


func _judge_place(b: ToyBody) -> void:
	expect(_inside(b.global_position) and not b.is_stuck() and ToyBody.way_out(b.global_position, b.wide) == Vector3.ZERO, "%s rests in the open, not in a door: %s in %s" % [b.title, b.global_position.snappedf(0.01), b.room])


## Straight against a wall, and the stick ahead: after half a second a jerk of the whole cat.
func _wedged(b: Sled) -> void:
	var wall := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	(c.shape as BoxShape3D).size = Vector3(2.0, 1.0, 0.1)
	wall.add_child(c)
	wall.collision_layer = World.L_WORLD
	wall.position = Vector3(-3.4, 0.5, -0.45)
	World.stage.add_child(wall)
	b._put(Transform3D(Basis.IDENTITY, Vector3(-3.4, 0, 0.2)))
	cat.teleport(b.global_position + Vector3.UP * 0.02, 0.0)
	World.cam.yaw = 0.0
	await secs(0.2)
	b.mount(cat)
	hold("forward")
	await secs(1.2)
	var jerks := 0
	var up := false
	for i in 150:
		await get_tree().physics_frame
		if b.linear_velocity.y > 1.0 and not up: jerks += 1
		up = b.linear_velocity.y > 1.0
	release("forward")
	expect(b.rider == cat and jerks > 0, "a box that is wedged gets a jerk: %d in 2.5 s" % jerks)
	b._throw_off()
	wall.queue_free()
	await secs(0.8)


## A leaf that somebody moves already is not torn open by the box.
func _doors(b: Sled) -> void:
	var d: Door = (World.house.get("doors") as Dictionary).values().filter(func(e: Door) -> bool: return not e.locked)[0]
	var was := d.angle
	d.angle = 1.2
	d.speed = 0.0
	d._goal = -1.0
	b.global_position = d.pose_at(0.0) * Vector3(d.wide * 0.5, 0.0, 1.0)
	b._through_door()
	expect(d._goal > 1.7, "a door that stands half open is pushed wide open")
	d.open_to(20.0)
	b._through_door()
	expect(d._goal < 0.5, "not one that is shut at this moment")
	d._goal = -1.0
	var h := World.human as Human
	if h:
		var old := h.trip
		h.trip = HumanTrip.new(h, h.global_position)
		h.trip._door = d
		b._through_door()
		expect(d._goal < 0.0, "nor one in the hand of Robin")
		h.trip.end()
		h.trip = old
	else: print("    (no Robin here)")
	d.angle = was
	d._apply()


func _sled() -> void:
	var b: Sled = Sled.all.filter(func(s: Sled) -> bool: return s.title == "moving box")[0]
	b._put(b.home)                                        # the chair may have met it
	expect(not b.awake and b.is_home(), "the box stands in the office")
	await stand(b.global_position + Vector3(-0.03, 0.02, -0.60), PI)
	expect(words() == "Get in the box", "in front of it: %s" % words())
	await press("use")
	await secs(1.6)
	expect(cat.mode == Cat.Mode.RIDE and b.rider == cat, "it sits in it, ready to paddle")
	hold("rest")
	await secs(2.0)
	release("rest")
	await secs(1.0)
	expect(cat.pose == &"sleep" and b.rider == null, "the rest key sleeps in it")
	hold("forward")
	World.cam.yaw = 0.12                                  # past the chair, or the cat hits it and falls back into the box
	var fast := 0.0
	var paddles := false
	for i in 240:
		await get_tree().physics_frame
		fast = maxf(fast, b.linear_velocity.length())
		paddles = paddles or cat.pose == &"scratch"
		if i > 84 and b.gone > 1.2: break              # less than a metre is no ride
	release("forward")
	expect(cat.mode == Cat.Mode.RIDE and paddles and fast > 2.0, "the stick: it paddles, up to %.1f m/s" % fast)
	await press("jump")
	await secs(0.8)
	expect(cat.mode == Cat.Mode.GROUND and not b.holds(cat) or cat.global_position.y > b.global_position.y + 0.3, "the jump key takes it out: %s" % cat.global_position)
	expect(tricks.has(&"sled"), "the ride is a trick")
	var rnd := RandomNumberGenerator.new()
	rnd.seed = int(World.arg("seed", "3"))
	var starts := [Vector3(-3.4, 0, 0.2), Vector3(-3.6, 0, -2.4), Vector3(1.4, 0, 1.0), Vector3(4.0, 0, -2.6), Vector3(-0.4, 0, -1.7), Vector3(4.6, 0, 3.0)]
	var fine := 0
	var top := 0.0
	var tossed := 0
	var n := int(World.arg("rides", "15"))
	for i in n:
		b._throw_off()
		await secs(0.1)
		var yaw := rnd.randf() * TAU
		b._put(Transform3D(Basis(Vector3.UP, yaw), starts[i % starts.size()]))
		cat.teleport(b.global_position + Vector3.UP * 0.02, yaw)
		World.cam.yaw = yaw
		await secs(0.15)
		b.mount(cat)
		if b.rider != cat:
			print("    ride %d: not in it" % i)
			continue
		hold("forward")
		var gone := 0.0
		for j in 300:
			await get_tree().physics_frame
			if j % 40 == 0: World.cam.yaw = wrapf(World.cam.yaw + rnd.randf_range(-1.1, 1.1), -PI, PI)
			top = maxf(top, b.linear_velocity.length())
			gone += b.linear_velocity.length() / 60.0
			if b.rider == null: break
		release("forward")
		if b.rider == null: tossed += 1
		await press("jump")
		await secs(1.0)
		var ok := cat.mode != Cat.Mode.RIDE and _inside(cat.global_position) and _inside(b.global_position) and cat.rescues == 0
		if ok: fine += 1
		else: print("    ride %d: mode %d, cat %s, box %s, rescues %d" % [i, cat.mode, cat.global_position, b.global_position, cat.rescues])
	expect(fine == n, "rides that end well: %d of %d (thrown out %d times), up to %.1f m/s" % [fine, n, tossed, top])
	# every doorway: it does not stay there
	var stuck := 0
	for o: Dictionary in Plan.OPENINGS.values():
		if o.kind != "door" and o.kind != "arch": continue
		var mid := Vector3((o.from + o.to) * 0.5, 0, o.at) if o.run == "x" else Vector3(o.at, 0, (o.from + o.to) * 0.5)
		cat.teleport(Vector3(-3.4, 0.02, 2.6), 0.0)
		b._put(Transform3D(Basis.IDENTITY, mid))
		b._good = b.home
		b.shove(mid + Vector3.UP * 0.2, Vector3(0.05, 0, 0.05))
		for j in 900:
			await get_tree().physics_frame
			if not b.awake: break
		if b.awake or ToyBody.way_out(b.global_position, b.wide - 0.03) != Vector3.ZERO:
			stuck += 1
			print("    stays in the way: %s %s awake %s" % [mid, b.global_position, b.awake])
	expect(stuck == 0, "it does not stay in a doorway")
	_judge_place(b)
	expect(not b.is_physics_processing(), "and sleeps")
	await _wedged(b)
	await _doors(b)
	b._put(b.home)


func _bowl() -> void:
	var still := SaladBowl.all[-1]
	cat.teleport(still.global_position + Vector3.UP * 0.05, 0.0)
	await secs(0.2)
	still.mount(cat)
	await secs(1.5)
	var in_it := still.rider == cat and not still.awake
	await press("flop")
	await secs(0.5)
	var bones: Skeleton3D = (cat.get_meta("body") as CatBody).skel
	expect(in_it and still.rider == null and bones.get_bone_pose_scale(bones.find_bone("hips")).is_equal_approx(Vector3.ONE), "limp out of a bowl that stands still: it is free again, and the cat has its shape")
	await press("jump")
	await secs(1.0)
	still._put(still.home)
	tricks.clear()
	expect(SaladBowl.all.size() == 2, "two bowls stand in the house: %s" % [SaladBowl.all.map(func(b: SaladBowl) -> Vector3: return b.global_position.snappedf(0.01))])
	var way := {"kitchen": PI, "living": PI}
	for b in SaladBowl.all:
		var in_kitchen := b.title.ends_with("kitchen")
		if in_kitchen: await stand(b.global_position + Vector3(-0.38, 0.02, 0.10), -PI * 0.5)
		else: await stand(b.global_position + Vector3(0.05, 0.02 - b.global_position.y, 0.75), 0.0)
		expect(words() == "Pour yourself in", "%s: %s" % [b.title, words()])
		await press("use")
		await secs(2.6)
		expect(b.rider == cat and tricks.has(&"bowl") and not b.awake, "the cat fills it, and it stands still")
		var high := b.global_position.y
		World.cam.yaw = way["kitchen" if in_kitchen else "living"]
		hold("forward")
		var t := 0.0
		while t < 9.0 and b.rider and b.global_position.y > high - 0.26:
			await secs(0.1)
			t += 0.1
		await secs(1.2)
		release("forward")
		expect(b.global_position.y < high - 0.25 and b.rider == cat, "after %.1f s over the edge, with the cat in it: %s" % [t, b.global_position.snappedf(0.01)])
		await press("jump")
		await secs(1.2)
		expect(cat.mode != Cat.Mode.RIDE and cat.rescues == 0 and _inside(cat.global_position) and _inside(b.global_position), "out with the jump key: %s" % cat.global_position.snappedf(0.01))
		cat.teleport(Vector3(-3.4, 0.02, 2.6), 0.0)
		for j in 900:
			await get_tree().physics_frame
			if not b.awake: break
		var leans := not in_kitchen and Props.near(b.global_position, 0.7).any(func(p: Prop) -> bool: return p.kind == &"bauble")          # against the stand of the Christmas tree a bowl cannot lie flat
		expect(not b.awake and b.global_basis.y.y > (0.8 if leans else 0.9), "it lies still, the right way up (%.2f)" % b.global_basis.y.y)
		_judge_place(b)
		var skel: Skeleton3D = (cat.get_meta("body") as CatBody).skel
		expect(skel.get_bone_pose_scale(skel.find_bone("hips")).is_equal_approx(Vector3.ONE), "and the cat has its shape again")


func _robin() -> void:
	var h := World.human
	if not expect(h != null, "Robin is there"): return
	var c := SwivelChair.now
	if h.mind:                                     # or Robin has breakfast in the kitchen meanwhile
		h.mind._cancel()
		h.mind.set_physics_process(false)
	h.teleport(Vector3(4.6, 0, -2.2))
	cat.teleport(Vector3(3.3, 0.02, -4.2), 0.0)
	c._put(c.home)
	c.swat(c.global_position + Vector3(0.2, 0, 0), Vector3(0, 0, 3.0))
	c.linear_velocity = Vector3(1.2, 0, 1.2)
	await secs(1.0)
	h.call(&"use", &"desk")
	for i in 100:
		await secs(0.1)
		if h.motion.posture == &"sit": break
	expect(h.motion.posture == &"sit" and c.global_position.distance_to(c.home.origin) < 0.03, "Robin sits (%s), and the chair is below them: %s, its place %s" % [h.motion.posture, c.global_position.snappedf(0.01), c.home.origin])
	h.call(&"stand")
	await secs(3.0)
	var got := []
	Bus.human_slipped.connect(func(cause: StringName, _d: Array, _p: Vector3) -> void: got.append(cause))
	var b := Sled.all[0]
	h.teleport(Vector3(-3.4, 0, 2.0))
	await secs(0.4)
	b._put(Transform3D(Basis.IDENTITY, Vector3(-3.4, 0, -0.2)))
	await stand(Vector3(-3.4, 0.02, -0.2), PI, 0.2)
	b.mount(cat)
	hold("forward")
	await secs(1.6)
	release("forward")
	await secs(0.5)
	expect(got.has(&"sled"), "a box with a cat against the shins: %s" % [got])
	b._throw_off()
	await secs(4.0)
	var made: Object = h.map
	b._put(Transform3D(Basis.IDENTITY, Vector3(-3.4, 0, 0.3)))
	for i in 60:
		await secs(0.1)
		if h.map != made: break
	expect(h.map != made and not h.map.can_stand(Vector3(-3.4, 0, 0.3)), "Robin's map knows where the box stands now")
	b._put(b.home)
	c._put(c.home)
	await secs(4.0)
	made = h.map
	var was := c.global_position
	c.spin = 2.5                                         # it only turns
	c.wake()
	for i in 150:
		await secs(0.1)
		if h.map != made: break
	expect(not c.awake and c.global_position.distance_to(was) < 0.08 and h.map != made, "a chair that has only turned (%.0f degrees, %.2f m) is new on the map, too" % [rad_to_deg(c.angle) + 9.0, c.global_position.distance_to(was)])
	c._put(c.home)


## Needs sim: --mods=core,gen,house,props,cat,sim,goat
	if h.mind: h.mind.set_physics_process(true)

func _gift() -> void:
	var n := Sled.all.size()
	Gifts.give("box")
	await secs(1.0)
	if not expect(Sled.all.size() == n + 1, "a box for a big plan is a sled, too"): return
	var b := Sled.all[-1]
	expect(b.room == &"living" and b.is_home() and not b.awake, "it stands in the living room: %s" % b.global_position.snappedf(0.01))
	await stand(b.global_position + Vector3.UP * 0.02, 0.0, 0.3)
	b.mount(cat)
	hold("forward")
	await secs(1.2)
	release("forward")
	await press("jump")
	for j in 600:
		await get_tree().physics_frame
		if not b.awake: break
	var was := b.global_position
	var life: Dictionary = JSON.parse_string(JSON.stringify((World.sim as Sim)._pack()))
	b._put(b.home)
	(World.sim as Sim)._unpack(life)
	expect(was.distance_to(b.home.origin) > 0.3 and b.global_position.distance_to(was) < 0.03, "the saved life knows where it was left: %s" % was.snappedf(0.01))
	(World.sim as Sim).begin_life()
	expect(b.is_home(), "and a new life begins without that")


func _cost() -> void:
	await secs(7.5)
	var asleep: Array[Node] = [Toaster.now, SwivelChair.now, Cucumber.now]
	asleep.append_array(Sled.all)
	asleep.append_array(SaladBowl.all)
	cat.teleport(Vector3(4.4, 0.02, 3.2), 0.0)
	await secs(1.0)
	expect(asleep.all(func(n: Node) -> bool: return not n.is_processing() and not n.is_physics_processing()), "at rest no toy has a script that runs")
	var c := SwivelChair.now
	var b := Sled.all[0]
	b._put(Transform3D(Basis.IDENTITY, Vector3(-3.4, 0, 0.2)))
	cat.teleport(b.global_position + Vector3.UP * 0.02, 0.0)
	await secs(0.2)
	b.mount(cat)
	hold("forward")
	hold("left")
	var box_ms := await _spent(3.0)
	release("forward")
	release("left")
	expect(box_ms < 0.25, "a box with a cat in it: %.3f ms in a tick" % box_ms)
	c.spin = 15.0
	c.wake()
	b._throw_off()
	b._put(b.home)
	var chair_ms := await _spent(3.0)
	expect(chair_ms < 0.25, "a chair that spins and rolls: %.3f ms" % chair_ms)


## Milliseconds of all toys in one tick.
func _spent(seconds: float) -> float:
	ToyBody.cost_usec = 0
	var from := Engine.get_physics_frames()
	await secs(seconds)
	return ToyBody.cost_usec / 1000.0 / (Engine.get_physics_frames() - from)
