extends "res://tests/under_bench.gd"
## The great suck. The parts do not need each other:  --only=keys,ring,answer,rise,steer,ride,hold,rain,sock,others,leave,claims,back
## With a window (WIN=1): look (the keys), film (the whole event), up (from the column). cost: with QUIET=1 on the computer of the user

const Way := preload("res://src/under/storm/way.gd")
const Bits := preload("res://src/under/storm/bits.gd")
const Storm := preload("res://src/under/parts/storm.gd")
const KeyShapes := preload("res://src/under/storm/key_shapes.gd")
const CROWN := Vector3(36.0, 18.25, 0.0)

var part: Node3D
var words := []


func go() -> void:
	Bus.trick.connect(func(id: StringName, _w: String, _p: int, _at: Vector3) -> void: words.append(id))
	# The bench installs the requested parts once. Ask for every dependency before
	# entering, then start each case in a fresh visit so one storm cannot leak into another.
	var ids := [&"spire", &"sneeze", &"storm"]
	if wants(&"answer"): ids.append(&"above")
	if wants(&"others"): ids.append_array([&"cliffs", &"bunnies", &"sleeper"])
	if World.arg("only") != "" and (wants(&"film") or wants(&"up") or wants(&"cost")): ids.clear()
	await load_place(ids)
	for n: StringName in [&"keys", &"ring", &"answer", &"rise", &"steer", &"ride", &"hold", &"rain", &"sock", &"others", &"leave", &"claims", &"back", &"look", &"film", &"up", &"cost", &"spill"]:
		if n in [&"look", &"film", &"up", &"cost", &"spill"] and World.arg("only") == "": continue
		if not wants(n): continue
		if under.inside: await home()
		words.clear()
		await there()
		part = under.part(&"storm")
		await call("_" + n)


func _claims() -> void:
	var answer := Storm.Answer.new(null, null)
	var ref := weakref(answer) as WeakRef
	answer = null
	expect(ref.get_ref() == null, "the timeline does not retain its owner")
	var f: Node = part.flock
	var button: Prop = f.own[0]
	f.catch(button)
	expect(part.cat_air._sit(_cat(), button), "the cat rides the flying button")
	f.fall()
	expect(button.claim(&"test"), "another owner takes the seat during rain")
	var push := Vector3(2.0, -7.0, 0.0)
	button.linear_velocity = push
	part.cat_air.after(1.0 / 60.0)
	expect(_cat().mode == Cat.Mode.FALL and f.ridden == null, "the cat lets go of the claimed button")
	expect(button.linear_velocity.is_equal_approx(push), "the new owner controls the button's motion")
	button.unclaim(&"test")
	button.linear_velocity = Vector3.ZERO
	button.angular_velocity = Vector3.ZERO
	button.sleeping = true
	var mouth := _cat().get_node(^"Mouth") as CatMouth
	var p := Props.make(&"coin", Transform3D(Basis.IDENTITY, _cat().global_transform * Vector3(0, 0.03, -0.22)), {}, false)
	var gravity := p.gravity_scale
	for rain in [false, true]:
		p.global_position = _cat().global_transform * Vector3(0, 0.03, -0.22)
		f.again()
		f.catch(p)
		if rain: f.fall()
		expect(not is_equal_approx(p.gravity_scale, gravity), "the wind changed the body's gravity")
		mouth._grab(p)
		expect(_cat().holding == p, "the flying coin can be picked up")
		f.hang(0.5)
		f.fall()
		expect(is_equal_approx(p.gravity_scale, gravity), "a claim restores normal gravity immediately")
		if rain:
			await under.leave(&"bellows")
			expect(_cat().holding == p and Props.INSIDE.has_point(p.global_position), "the mouth keeps the coin through the bellows")
		mouth.drop()
		expect(is_equal_approx(p.gravity_scale, gravity), "the storm cannot reapply its gravity on drop")
	# The disposable coin is back in the house. Finish its cleanup
	# before the next visit counts props for five consecutive storms.
	p.queue_free()
	await get_tree().process_frame


func _cat() -> Cat: return World.cat as Cat


func ticks(n: int) -> void: for i in n: await get_tree().physics_frame
## The storm counts in ticks. When the pictures are slow the clock of the computer runs ahead of them, and a wait by that clock looks too early.
func secs(s: float) -> void: await ticks(roundi(s * Engine.physics_ticks_per_second))


func _put(p: Vector3, yaw := 0.0) -> void:
	_cat().teleport(p, yaw)
	await ticks(3)
	_cat().camera.yaw = yaw
	await ticks(8)


## The eye looks at a place.
func _aim(at: Vector3) -> void:
	var c := _cat().camera
	for i in 30:
		var d := at - c.aim_from()
		c.yaw = atan2(-d.x, -d.z)
		c.pitch = clampf(-atan2(d.y, Vector2(d.x, d.z).length()) if CatCamera.LOWEST > 0.0 else atan2(d.y, Vector2(d.x, d.z).length()), minf(CatCamera.HIGHEST, CatCamera.LOWEST), maxf(CatCamera.HIGHEST, CatCamera.LOWEST))
		await get_tree().physics_frame


## With the keys of a player: jump at the tassel from the crown and bite. True when it hangs.
func _leap_and_bite() -> bool:
	await _put(CROWN, 0.0)
	await _aim(part.keys.end())
	press("jump", 0.05)
	await ticks(6)
	hold("mouth")
	for i in 90:
		await get_tree().physics_frame
		if part.keys.has_cat(): return true
	return false


## Pushes in the direction in which it swings already. Returns the seconds until all keys ring.
func _swing(most := 20.0) -> float:
	var t := 0.0
	while t < most and part.phase == Storm.REST:
		var v: float = part.keys._tv.y * signf(cos(_cat().camera.yaw))
		if v <= 0.02:
			release("back")
			hold("forward")
		else:
			release("forward")
			hold("back")
		await get_tree().physics_frame
		t += 1.0 / 60.0
	release("forward")
	release("back")
	return t


func _outside() -> int:
	var n := 0
	for p in Props.all: if is_instance_valid(p) and p.global_position.x > 12.0 and not Under.BOX.has_point(p.global_position): n += 1
	return n


# --- the parts ---

func _keys() -> void:
	expect(is_equal_approx(part.keys.end().y, 20.4), "the tassel ends 2.2 m above the crown: %.2f" % part.keys.end().y)
	var ok := 0
	for i in 5:
		if await _leap_and_bite(): ok += 1
		await secs(0.8)
		if ok == 1 and i == 0: expect(_cat().bite.hangs and _cat().global_position.y > 19.3, "it hangs on its teeth, %.2f m high" % _cat().global_position.y)
		release("mouth")
		await secs(0.5)
	expect(ok == 5, "bitten %d of 5 times from the crown" % ok)
	# past it, without teeth
	words.clear()
	_cat().teleport(CROWN + Vector3(0, 1.2, 2.6), 0.0)
	await ticks(2)
	_cat().launch(Vector3(0, 3.0, -6.4), &"test")
	await secs(4.0)
	expect(words.has(&"under_postponed"), "missed: %s, now at %s" % [words, _cat().global_position])
	expect(_cat().rescues == 0, "no rescue")


func _ring() -> void:
	expect(await _leap_and_bite(), "it hangs")
	var t := await _swing()
	expect(t > 2.0 and t < 14.0 and part.phase == Storm.ANSWER, "all forty ring after %.1f s of swinging" % t)
	release("mouth")
	await secs(4.0)
	expect(words.has(&"under_keys"), "paid")
	expect(not part.keys.may_ring, "not again at once")


func _answer() -> void:
	var on := []
	under.connect(&"storm", func(yes: bool, n: Node3D) -> void: on.append([yes, n]))
	await _put(CROWN)
	part.begin(&"rung")
	await secs(11.0)
	var above: Node = under.part(&"above")
	expect(above.walk.steps >= 4, "somebody has come: %d steps" % above.walk.steps)
	expect(part.bits._landed_on == part.bits.bits.size(), "all small things know their places")
	expect(not part.bits.visible, "no invisible instances submitted during the answer")
	expect(on.is_empty(), "nothing falls up yet")
	await secs(3.4)
	expect(part.phase == Storm.STORM and on.size() == 1 and on[0][0] and on[0][1] == part.nozzle, "now it does")
	expect(above.level() == 0.0, "the ladder is quiet")
	expect(under.air._shade[0] > 0.8, "the first crack goes dark")
	await secs(4.0)
	expect(above.boards.gaping() > 0.2, "the boards gape: %.2f" % above.boards.gaping())


func _rise() -> void:
	await _put(Vector3(23.0, 2.45, 3.0))
	part.begin(&"up")
	var most := 0
	var top := 0.0
	for i in 60 * 24:
		await get_tree().physics_frame
		most = maxi(most, part.flock.awake())
		for f in part.flock.list: if is_instance_valid(f.p): top = maxf(top, f.p.global_position.y)
	expect(part.flock.list.size() >= 8, "%d things fly" % part.flock.list.size())
	expect(top > 18.0 and top < 24.3, "the highest at %.1f m" % top)
	expect(most <= 60, "at most %d bodies awake" % most)
	expect(_outside() == 0, "nobody has left the hall")


func _steer() -> void:
	await _put(Vector3(34.5, 0.6, -8.6))
	part.begin(&"up")
	part.now = 1.0
	await secs(0.1)
	_cat().teleport(Vector3(35.5, 0.6, -7.6), 0.0)
	await secs(2.0)
	expect(part.cat_air.floats(), "the cat falls up, %.1f m high" % _cat().global_position.y)
	await secs(3.0)
	var h := _cat().global_position.y
	expect(h > 6.0, "and up: %.1f m" % h)
	var most := 0.0
	var worst := 0.0
	for i in 60 * 6:
		await get_tree().physics_frame
		most = maxf(most, _cat().global_position.y)
		var a := Way.lean(part.now, _cat().global_position.y)
		worst = maxf(worst, Vector2(a.x - _cat().global_position.x, a.z - _cat().global_position.z).length())
	expect(most > 17.0 and most < 24.0, "the sky, %.1f m" % most)
	expect(part.cat_air.floats(), "whoever does nothing is taken along (at most %.1f m from the axis)" % worst)
	# swim out of it
	_cat().camera.yaw = PI * 0.5
	hold("forward")
	var t := 0.0
	while part.cat_air.floats() and t < 5.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	release("forward")
	expect(t < 4.5, "it can leave the wind, after %.1f s" % t)
	await secs(4.0)
	expect(_cat().rescues == 0 and Under.BOX.has_point(_cat().global_position), "no rescue, at %s" % _cat().global_position)


func _ride() -> void:
	part.begin(&"up")
	part.now = 1.0
	_cat().teleport(Vector3(35.5, 0.6, -6.6), 0.0)
	await secs(2.5)
	var p: Prop = part.flock.own[0]
	if not part.flock.has(p): part.flock.catch(p)
	p.global_position = _cat().global_position + Vector3(0.6, -0.3, -0.5)
	await ticks(2)
	press("jump", 0.05)
	await ticks(8)
	expect(part.cat_air.rides_now(), "it sits on the button")
	var from := _cat().global_position
	hold("forward")
	await secs(2.5)
	release("forward")
	expect(_cat().global_position.distance_to(from) > 4.0, "and steers it, %.1f m" % _cat().global_position.distance_to(from))
	expect(words.has(&"under_carpet"), "paid")
	part.now = Way.LONG - 0.1
	await secs(9.0)
	expect(_cat().mode == Cat.Mode.GROUND, "down again and off it (mode %d) at %s" % [_cat().mode, _cat().global_position])
	expect(_cat().rescues == 0, "no rescue")
	# the paw
	part.begin(&"up")
	part.now = 1.0
	_cat().teleport(Vector3(35.5, 0.6, -6.6), 0.0)
	await secs(2.5)
	var n: int = part.cat_air.swats
	for i in 6:
		var q: Prop = part.flock.own[4 + i % 3]
		if not part.flock.has(q): part.flock.catch(q)
		q.global_position = _cat().global_position + Vector3.UP * 0.15 + _cat().ahead() * 0.6
		# Both are rising. Pass the coin towards the paw in the cat's own frame.
		q.linear_velocity = _cat().velocity - _cat().ahead()
		await ticks(7)
		press("paw", 0.05)
		await ticks(20)
	expect(part.cat_air.swats - n >= 3, "swatted %d of 6" % (part.cat_air.swats - n))


func _hold() -> void:
	# The first straight has z = -3.2. Keep the paws inside the 4.6 m column
	# for long enough that letting go of the floor would have lifted the cat.
	await _put(Vector3(35.5, 0.55, -7.3))
	hold("sneak")
	await ticks(3)
	part.begin(&"up")
	part.now = 1.0
	await secs(3.0)
	expect(_cat().global_position.y < 1.0 and part.cat_air.clung > 1.0, "flat on the floor it stays: %.2f m, %.1f s" % [_cat().global_position.y, part.cat_air.clung])
	release("sneak")
	part.over()
	# below a roof: the round room in the plinth
	part.begin(&"up")
	part.now = 1.0
	_cat().teleport(Vector3(36.0, 0.55, 0.0), 0.0)
	await secs(4.0)
	expect(_cat().global_position.y < 1.0, "in the round room nobody is lifted: %.2f m" % _cat().global_position.y)


## A new flight, shower around the cat or cleanup swap must move both
## meshes together. The rest of their motion comes from the same shader.
func _same_flights(bits: Bits) -> bool:
	for n in bits._shows.size():
		var full := bits._shows[n].multimesh
		var shadow := bits._casters[n].multimesh
		if full.visible_instance_count != shadow.visible_instance_count: return false
		for i in full.visible_instance_count:
			if full.get_instance_transform(i) != shadow.get_instance_transform(i): return false
			if full.get_instance_custom_data(i) != shadow.get_instance_custom_data(i): return false
	return true


func _rain() -> void:
	part.begin(&"up")
	part.now = 1.0
	_cat().teleport(Vector3(35.5, 0.6, -7.6), 0.0)
	await secs(3.0)
	expect(_same_flights(part.bits), "each rising piece casts its own moving shadow")
	part.now = 21.0
	_cat().teleport(Vector3(33.0, 8.0, -22.4), 0.0)
	await secs(3.8)
	expect(part.phase == Storm.STORM and part.cat_air.floats(), "still up")
	expect(part.bits.showered > 150, "%d small things gather over the cat" % part.bits.showered)
	while part.phase == Storm.STORM: await get_tree().physics_frame
	await secs(1.0)
	var slow := 0
	for f in part.flock.list: slow += int(is_instance_valid(f.p) and f.p.linear_velocity.length() < 0.4)
	expect(part.phase == Storm.HANG and slow >= part.flock.list.size() - 1, "for one breath %d of %d hang still" % [slow, part.flock.list.size()])
	while part.phase == Storm.HANG: await get_tree().physics_frame
	expect(words.has(&"great_suck"), "paid")
	var under_it := 0
	for b in part.bits.bits:
		var p: Vector3 = part.bits.place_at(b, Way.LONG + 1.0)
		if Vector2(p.x - _cat().global_position.x, p.z - _cat().global_position.z).length() < 8.5: under_it += 1
	expect(under_it > 200, "it rains on the cat: %d within 8.5 m" % under_it)
	# Rain advances in physics time. An unscaled process timer can
	# expire during a slow rendering frame before the last tick.
	await ticks(roundi(7.0 * Engine.physics_ticks_per_second))
	expect(part.bits.landed > 500, "%d small things have landed" % part.bits.landed)
	expect(_cat().mode == Cat.Mode.GROUND or _cat().mode == Cat.Mode.FLOP, "the cat too, mode %d at %s" % [_cat().mode, _cat().global_position])
	expect(is_equal_approx(_cat().light_bones, 0.35), "its bones weigh what they did: %.2f" % _cat().light_bones)
	await ticks(roundi(5.0 * Engine.physics_ticks_per_second))
	var last: float = part.bits._order.back().rings
	print("  rain clock %.3f s, last scheduled landing %.3f s" % [part.gone, last])
	expect(last <= 12.0 and absf(part.gone - 12.0) < 0.025, "the rain completes in twelve seconds of physics")
	expect(part.bits.landed == part.bits.bits.size(), "after 12 s the last one: %d" % part.bits.landed)
	expect(_same_flights(part.bits), "all shadows followed the shower to the floor")
	expect(part.bits._feet.visible_instance_count > 0, "contacts on the boards")
	expect(_outside() == 0 and _cat().rescues == 0, "nobody is lost")
	expect(not part.nozzle.visible, "the nozzle is gone")
	# Skip the quiet wait. The actual cleanup still runs for every instance.
	part.gone = 50.0
	await ticks(4)
	var count := 0
	for s: MultiMeshInstance3D in part.bits._shows: count += s.multimesh.visible_instance_count
	expect(count > 0 and count < part.bits.landed, "shrinking batches leave %d visible" % count)
	expect(_same_flights(part.bits), "the shadows followed the swaps")
	await ticks(70)
	for s: MultiMeshInstance3D in part.bits._shows:
		expect(s.multimesh.visible_instance_count == 0, "%s are all away" % s.name)
	expect(part.bits._feet.visible_instance_count == 0, "the floor is clear of contacts")
	expect(_same_flights(part.bits), "no shadows left behind")
	part.gone = Storm.RAINS + 31.0
	await ticks(2)
	expect(part.phase == Storm.REST and not part.keys.may_ring, "the room has settled, the keys still need a rest")
	expect(is_equal_approx(roundf(part._wait + part.gone), Storm.AGAIN), "the cooldown includes the rain")


func _sock() -> void:
	await _put(Vector3(30.0, 0.55, 6.0))
	part.begin(&"up")
	part.now = Way.SNAG.x - 2.6
	await secs(3.2)
	expect(part.sock.state == part.sock.STUCK and part.sock.thing.global_position.y > 22.5, "the sock is stuck at %.1f m" % part.sock.thing.global_position.y)
	expect(Way.pulls(part.now) < 0.0, "everything sinks")
	await secs(2.6)
	expect(part.sock.state == part.sock.INSIDE, "plop")
	part.now = Way.LONG - 0.1
	_cat().teleport(Vector3(30.0, 0.55, 6.0), 0.0)
	await secs(12.0)
	expect(part.sock.state == part.sock.DOWN and part.sock.hits == 1, "it falls on the cat (state %d), %.1f m away" % [part.sock.state, part.sock.thing.global_position.distance_to(_cat().global_position)])


func _others() -> void:
	await _put(Vector3(23.0, 2.45, 3.0))
	part.begin(&"up")
	var most := 0
	var high := 0.0
	var nap := 0.0
	for i in 60 * 24:
		await get_tree().physics_frame
		most = maxi(most, part.others.ribbon)
		for b in under.part(&"bunnies").herd.list: high = maxf(high, b.global_position.y)
		nap = maxf(nap, under.part(&"sleeper").where().y)
		if i % 240 == 239: print("wind %.1f s, first bunny %s, sleeper %s" % [part.now, under.part(&"bunnies").herd.list[0].global_position, under.part(&"sleeper").where()])
	expect(most >= 12, "%d bunnies in the ribbon" % most)
	expect(high > 15.0, "up to %.1f m" % high)
	expect(nap > 8.0, "the sleeper sleeps at %.1f m" % nap)
	while part.phase != Storm.RAIN: await get_tree().physics_frame
	await secs(20.0)
	expect(part.others.ribbon == 0, "all of them are down, %d not" % part.others.ribbon)
	expect(under.part(&"sleeper").state != under.part(&"sleeper").FLIES, "he too")


func _leave() -> void:
	var before := {}
	for p in Props.all: if Under.is_in(p.global_position): before[p] = p.global_transform
	part.begin(&"up")
	part.now = 1.0
	_cat().teleport(Vector3(35.5, 0.6, -7.6), 0.0)
	await secs(5.0)
	expect(part.cat_air.floats(), "in the middle of it")
	var caught := {}
	for f in part.flock._moved: caught[f.p] = f.start.origin
	await home()
	var reset := {}
	for p: Variant in before: if is_instance_valid(p): reset[p] = p.global_position
	expect(not under.inside and _cat().mode == Cat.Mode.GROUND and not _cat().has_meta(&"taste"), "home, on its paws")
	await secs(1.0)
	expect(is_equal_approx(_cat().light_bones, 0.0), "bones as at home")
	await under.enter(&"test")
	await ticks(5)
	var wrong := []
	for p: Variant in before:
		if not is_instance_valid(p):
			wrong.append(&"?")
			continue
		var delta: float = p.global_position.distance_to(before[p].origin)
		if delta > 0.15: wrong.append(p.kind)
		if delta > 0.15 or p.kind == &"yarn_ball":
			print("  %s (%s) before %s, caught %s, reset %s, back %s, offset %.3f m" % [p.kind, p.get_path(),
				before[p].origin, caught.get(p, "no"), reset.get(p), p.global_position, delta])
	expect(wrong.is_empty(), "everything lies where it lay (%d things): %s" % [before.size(), wrong])
	expect(part.phase == Storm.REST and part.keys.may_ring, "and the keys can be rung")


## Five storms one after the other, with a player who presses whatever there is.
func _back() -> void:
	var original := {}
	var broken := []
	for p in Props.all: original[p.get_instance_id()] = "%s at %s" % [p.kind, p.global_position.snappedf(0.1)]
	var breaks := func(p: Prop, at: Vector3, _by: bool) -> void:          # china that the cat knocks down is broken, not lost
		if original.has(p.get_instance_id()): broken.append("%s, broken at %s" % [original[p.get_instance_id()], at.snappedf(0.1)])
		original.erase(p.get_instance_id())
	Bus.prop_broke.connect(breaks)
	for n in 5:
		part.begin(&"up")
		_cat().teleport(Vector3(35.5, 0.6, -7.0), 0.0)
		while part.phase == Storm.STORM:
			_cat().camera.yaw += randf_range(-0.7, 0.7)
			hold(["forward", "back", "left", "right"].pick_random())
			if randf() < 0.3: press(["jump", "paw", "flop", "meow"].pick_random(), 0.05)
			await ticks(20)
			for k: String in ["forward", "back", "left", "right"]: release(k)
		while part.phase == Storm.HANG: await get_tree().physics_frame
		await secs(6.0)
		print("storm %d: %d flown, %d lost outside, rescues %d, cat at %s" % [n + 1, part.flock._moved.size(), _outside(), _cat().rescues, _cat().global_position])
	expect(_cat().rescues == 0, "the cat was never rescued: %d" % _cat().rescues)
	expect(_outside() == 0, "no thing has left the hall")
	Bus.prop_broke.disconnect(breaks)
	print("  broken: ", broken)
	for p in Props.all: original.erase(p.get_instance_id())
	expect(original.is_empty(), "none is lost: %s" % [original.values()])


# --- pictures ---

## Fixed seeds make the same coins and buttons land on the same plank.
## The production shader handles their rotation, bounce and final drift.
func _spill() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
	await TexBaker.finish()
	var bits: Bits = part.bits
	var centre := Vector3(27.94, 0.504, -0.64)
	var batch := [0, 0, 0]
	for row: Array in [[0, 19, 0.136, 0, 0.05, 0.02], [0, 44, 0.102, 2, 0.33, -0.04],
			[0, 12, 0.091, 3, -0.089, 0.251],
			[1, 871, 0.153, 0, -0.26, 0.04], [1, 56, 0.103, 1, 0.15, -0.24],
			[1, 65, 0.081, 2, 0.22, 0.22], [2, 723, 0.184, 0, -0.12, -0.21]]:
		var b := Bits.Bit.new()
		b.many = row[0]
		b.i = batch[b.many]
		batch[b.many] += 1
		b.no = row[1]
		b.size = row[2]
		b.dye = Bits.COINS[row[3]] if b.many == 0 else (Bits.BUTTONS[row[3]] if b.many == 1 else Color(0.66, 0.66, 0.65))
		b.taken = -5.0
		b.land = centre.y
		b.final_at = centre + Vector3(row[4], 0, row[5])
		b.from = b.final_at - Bits.drift(b.no)
		bits._write(b)
		bits._mark(b)
	expect(bits._feet.visible_instance_count == 7, "one contact for each piece on bare wood")
	for n in 3:
		var mm := bits._shows[n].multimesh
		bits._count(n, batch[n])
		expect(mm.mesh.get_surface_count() == 1, "%s use one surface" % Bits.NAMES[n])
		var mesh := mm.mesh as ArrayMesh
		var shade := bits._casters[n].multimesh.mesh as ArrayMesh
		var visible_faces := mesh.surface_get_array_index_len(0) / 3
		var shadow_faces := shade.surface_get_array_index_len(0) / 3
		expect(bits._shows[n].cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				and bits._casters[n].cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				and mesh.surface_get_material(0) == shade.surface_get_material(0)
				and shadow_faces > 0 and shadow_faces < visible_faces,
			"%s: %d visible triangles, %d per shadow, shared motion" % [Bits.NAMES[n], visible_faces, shadow_faces])
	expect(_same_flights(bits), "all seven shadows in place")
	bits.visible = true
	bits.show_at(Way.LONG + 1.0, 20.0)
	for pose: Array in [["plank", Vector3(0.12, 0.42, 0.74), Vector3.ZERO, 52.0],
			["button", Vector3(-0.38, 0.28, 0.24), Vector3(-0.26, 0.02, 0.04), 50.0],
			["coin", Vector3(0.11, 0.26, 0.20), Vector3(0.05, 0.01, 0.02), 49.0],
			["edge", Vector3(0.36, 0.092, 0.37), Vector3(0.06, 0.016, 0.015), 40.0]]:
		look(centre + pose[1], centre + pose[2], pose[3])
		await wait(10)
		await snap("under/spill_" + pose[0])
	# Release the synthetic batch and restore the normal camera before
	# leaving the hall. Exercise the same swap as real rain cleanup.
	while not bits._on_floor.is_empty(): bits._unmark(bits._on_floor.front())
	expect(bits._feet.visible_instance_count == 0, "the board is clear after the last piece")
	for n in 3: bits._count(n, 0)
	bits.visible = false
	game_view()
	await home()
	await wait(3)


func _look() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
	await TexBaker.finish()
	var bunch := part.keys.get_node(^"Ring/FortyKeys") as MeshInstance3D
	var mesh := bunch.mesh as ArrayMesh
	expect(mesh.get_surface_count() == 1, "the ring and all keys still share a surface")
	var tags := {}
	var arrays := mesh.surface_get_arrays(0)
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var wire := KeyShapes.THICK * 0.5
	var clearance := INF
	for i in colors.size():
		var key := roundi(colors[i].a * 255.0)
		tags[key] = true
		if key == 255 or absf(vertices[i].y) > KeyShapes.THICK: continue
		var v := vertices[i]
		var radial := Vector2(v.x, v.z).length() - KeyShapes.RING
		clearance = minf(clearance, Vector2(radial, absf(v.y) - wire).length() - wire)
	expect(is_finite(clearance) and clearance > -0.002, "key heads clear the split ring at rest (%.1f mm)" % (clearance * 1000.0))
	var complete := tags.size() == 41 and tags.has(255)
	for j in 40: complete = complete and tags.has(j)
	expect(complete, "all forty pendulums and the fixed ring have distinct tags")
	print("  ring with keys: %d triangles" % (mesh.surface_get_array_index_len(0) / 3))
	look(Vector3(36.0, 18.6, 4.6), part.keys.end() + Vector3.UP * 0.1, 55.0)
	await wait(40)
	await snap("under/storm_keys")
	look(Vector3(36.9, 19.6, 2.9), Vector3(35.4, 20.2, 1.0), 45.0)
	await wait(20)
	await snap("under/storm_keys_near")
	# The part the cat bites and the faces passing either side of its ears.
	var tip: Vector3 = part.keys.end()
	await sheet("under/storm_detail", [
		[tip + Vector3(0.08, -0.68, 0.27), tip, 49.0],
		[tip + Vector3(0.45, -0.20, 1.22), tip + Vector3.UP * 0.54, 53.0],
		[Vector3(35.62, 20.22, 2.27), Vector3(36.27, 20.55, 1.68), 45.0],
		[Vector3(36.79, 20.15, 2.55), Vector3(36.05, 20.38, 1.68), 57.0],
	], 2, 720, 10)
	look(Vector3(25.0, 2.8, 0.0), Vector3(36.0, 14.0, 0.0), 65.0)
	await wait(20)
	await snap("under/storm_from_below")
	part.begin(&"up")
	# Look up through the crack between the joists at 33 and 39. At 2.5 s
	# the centre of the nozzle is almost over the second joist.
	part.now = 1.25
	await ticks(2)
	var slot: Vector3 = part.nozzle.global_position
	var brush := part.nozzle.get_node(^"Brush") as MeshInstance3D
	var roll := brush.mesh as ArrayMesh
	var radius := 0.0
	for v: Vector3 in roll.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		radius = maxf(radius, Vector2(v.y, v.z).length())
	var gap := minf(brush.position.y - Storm.Nozzle.GUARD_TOP, Storm.Nozzle.WELL - 0.02 - brush.position.y) - radius
	expect(roll.get_surface_count() == 1 and gap > 0.0, "roller clears the guards and case by %.1f mm on a full turn" % (gap * 1000.0))
	var before := brush.basis
	look(slot + Vector3(0.05, -2.4, 0.18), slot, 45.0)
	await wait(6)
	await snap("under/storm_slot")
	expect(not brush.basis.is_equal_approx(before), "the motor turns the brush")
	look(Vector3(36.0, 19.0, -3.1), slot, 47.0)
	await wait(5)
	await snap("under/storm_joists")
	part.now = 2.0
	await secs(0.5)
	look(Vector3(36.5, 17.5, 1.4), part.nozzle.global_position, 60.0)
	await wait(8)
	await snap("under/storm_nozzle")
	game_view()
	await home()
	await wait(3)


## The whole event as the player sees it, a picture every half second: storm_ring (swing, peal, answer), storm_fly (everything falls up), storm_rain. Every fourth one also large, storm_big_*.
func _film() -> void:
	var cat := _cat()
	game_view()
	var film := {"ring": [] as Array[Image], "fly": [] as Array[Image], "rain": [] as Array[Image]}
	if not await _leap_and_bite(): await _leap_and_bite()
	var t := 0.0                  # seconds of the film
	var taken := 0
	var first := Engine.get_physics_frames()
	while t < 75.0:
		var name_ := "ring" if part.phase in [Storm.REST, Storm.ANSWER] else ("fly" if part.phase == Storm.STORM else "rain")
		if part.phase == Storm.REST and film.rain.size() > 0: break
		if part.phase == Storm.RAIN and part.gone > 11.0: break
		var i := await picture(960)
		var list: Array[Image] = film[name_]
		if list.size() % 4 == 0: i.save_jpg(dir.path_join("under/storm_big_%s_%02d.jpg" % [name_, list.size() / 4]), 0.86)
		i.resize(240, 135, Image.INTERPOLATE_LANCZOS)
		list.append(i)
		t += 0.5
		while Engine.get_physics_frames() - first < int(t * 60.0):
			_play(cat)
			await get_tree().physics_frame
		taken += 1
	for n: String in film: paste("under/storm_" + n, film[n], 4)
	print("film: %d pictures, cat at %s, rescues %d, landed %d, sock %d" % [taken, cat.global_position, cat.rescues, part.bits.landed, part.sock.hits])


## What somebody does who has never seen it: swings, lets go when it is silent, stares, and swims a little.
func _play(cat: Cat) -> void:
	match part.phase:
		Storm.REST:
			var v: float = part.keys._tv.y * signf(cos(cat.camera.yaw))
			release("back" if v <= 0.02 else "forward")
			hold("forward" if v <= 0.02 else "back")
		Storm.ANSWER:
			release("forward")
			release("back")
			if part.answer.time > 4.0: release("mouth")
			if part.answer.time > 6.0 and cat.global_position.y < 17.0 and cat.mode == Cat.Mode.GROUND: cat.teleport(CROWN, 0.0)          # the film needs it up there
			if part.answer.time > 7.0: _turn_to(cat, part.nozzle.global_position if part.nozzle.visible else Vector3(33.0, 24.0, -3.2))
		Storm.STORM:
			var p := Way.lean(part.now, cat.global_position.y)
			_turn_to(cat, Vector3(p.x, 11.0, p.z) if fmod(part.now, 8.0) < 4.0 else Vector3(36.0, 4.0, 0.0))
			if fmod(part.now, 6.0) > 4.5: hold("forward")
			else: release("forward")
		_: release("forward")


func _turn_to(cat: Cat, at: Vector3) -> void:
	var c := cat.camera
	var d := at - c.aim_from()
	c.yaw = lerp_angle(c.yaw, atan2(-d.x, -d.z), 0.05)
	c.pitch = lerpf(c.pitch, clampf(-atan2(d.y, Vector2(d.x, d.z).length()), CatCamera.HIGHEST, CatCamera.LOWEST), 0.05)


## As the player sees it.
func _up() -> void:
	part.begin(&"up")
	_cat().teleport(Vector3(35.0, 0.6, -7.6), 0.0)
	await secs(2.0)
	for i in 7:
		await snap("under/storm_up_%d" % i)
		await secs(3.4)
	while part.phase != Storm.HANG: await get_tree().physics_frame
	await secs(1.0)
	await snap("under/storm_up_7")
	while part.phase != Storm.RAIN: await get_tree().physics_frame
	await secs(1.3)
	await snap("under/storm_up_8")
	await secs(6.5)
	await snap("under/storm_up_9")


func _cost() -> void:
	part.begin(&"up")
	_cat().teleport(Vector3(35.0, 0.6, -7.6), 0.0)
	for t: float in [4.0, 12.0, 20.0]:
		while part.now < t: await get_tree().process_frame
		await perf("storm %d s" % int(t))
		print("scripts %d us, flock %d, cat %d, %d fly, %d awake" % [part.cost_usec, part.flock.cost_usec, part.cat_air.cost_usec, part.flock.list.size(), part.flock.awake()])
	while part.phase != Storm.RAIN: await get_tree().process_frame
	await secs(1.0)
	await perf("rain")
	print("scripts %d us" % part.cost_usec)
