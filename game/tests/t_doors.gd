extends CatBench
## Doors (docs/briefs/G10.md): under them like a liquid, one paw, the door service.
##   BLIND=1 TAG=x bash tools/gd.sh 200 -- --auto=t_doors --mods=core,gen,house,props,cat --only=under,locked,half --rounds=2
##   under   every inner door from both sides, --rounds times: through it, on the paws, never inside of the leaf        locked  the same with a lock
##   half    it lies still in the middle, longer than the rescue of a lost cat takes, and every way out of there

var cat: Cat


func go() -> void:
	cat = World.cat as Cat
	World.set_state(&"playing")
	if DoorView.now == null: World.stage.add_child(DoorView.new())          # without the module "goat"
	await ticks(30)
	for part in World.arg("only", "under,locked,half").split(","):
		print("--- ", part)
		await call("_part_" + part)
		_let_go()


func ticks(n := 1) -> void: for i in n: await get_tree().physics_frame


func _let_go() -> void: for a: String in _down.keys(): release(a)


func inner() -> Array: return (World.house as House).doors.values().filter(func(d: Door) -> bool: return d.title != &"front")


func shut(d: Door) -> void:
	d.angle = 0.0
	d.speed = 0.0
	d._goal = -1.0
	d._apply()


## Before a shut door. side: 1 in the room into which it opens, -1 outside of it.
func stand(d: Door, side: float, along := 0.5) -> void:
	_let_go()
	shut(d)
	var p := d.place(d.wide * along, side * 0.36)
	var to := d.into() * -side
	cat.teleport(Vector3(p.x, 0.02, p.z), atan2(-to.x, -to.z))
	await ticks(10)
	shut(d)
	(World.cam as CatCamera).yaw = atan2(-to.x, -to.z)


## How deep the round body of the cat is inside of something solid.
func is_stuck() -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.055
	q.shape = s
	q.collision_mask = World.SOLID
	q.transform.origin = cat.global_position + Vector3.UP * 0.085
	return not cat.space.intersect_shape(q, 1).is_empty()


## Holds the keys until the cat is out again. [seconds, on the other side?, what is wrong]
func through(d: Door, side: float, along := 0.5) -> Array:
	await stand(d, side, along)
	var rescued := cat.rescues
	hold("sneak")
	hold("forward")
	var n := 0
	while cat.squeeze.door == null and n < 90:
		await ticks()
		n += 1
	if cat.squeeze.door == null: return [0.0, false, "it did not begin, wish %s, at %s" % [cat.wish.snappedf(0.1), d.beside(cat.global_position).snappedf(0.01)]]
	n = 0
	while cat.squeeze.door and n < 300:
		await ticks()
		n += 1
	_let_go()
	await ticks(12)
	var p := d.beside(cat.global_position)
	var wrong := ""
	if cat.mode != Cat.Mode.GROUND: wrong = "mode %d" % cat.mode
	elif is_stuck(): wrong = "it is stuck at %s" % cat.global_position.snappedf(0.01)
	elif not d.is_shut(): wrong = "the door stands open, %.2f" % d.angle
	elif d.is_held(): wrong = "the door is still held"
	elif cat.rescues != rescued: wrong = "it had to be rescued"
	return [n / 60.0, p.y * side < -0.2, wrong]


func _every_door(rounds: int, locked: bool) -> void:
	for d: Door in inner():
		var was := d.locked
		d.locked = locked
		for side: float in [1.0, -1.0]:
			var good := 0
			var bad: Array[String] = []
			var longest := 0.0
			for i in rounds:
				var r := await through(d, side, lerpf(0.2, 0.8, fposmod(i * 0.618 + 0.5, 1.0)))
				longest = maxf(longest, r[0])
				if r[1] and r[2] == "": good += 1
				else: bad.append("round %d: %s" % [i, r[2] if r[2] != "" else "it is not on the other side"])
			expect(good == rounds and longest < 1.6, "%s, %s: %d of %d, at most %.2f s %s" % [d.title, "out of the room" if side > 0.0 else "into the room", good, rounds, longest, "  ".join(bad.slice(0, 3))])
		d.locked = was


func _part_under() -> void: await _every_door(int(World.arg("rounds", "2")), false)
func _part_locked() -> void: await _every_door(int(World.arg("rounds", "1")), true)


## Into the middle, and there the hand lets go.
func _into_the_middle(d: Door, side: float) -> bool:
	await stand(d, side)
	hold("sneak")
	hold("forward")
	for i in 200:
		await ticks()
		if cat.squeeze.door and cat.squeeze.at > -0.03: break
	_let_go()
	await ticks(40)
	return cat.squeeze.is_half()


func _part_half() -> void:
	var d: Door = (World.house as House).doors[&"hall_bath"]
	var rescued := cat.rescues
	if not expect(await _into_the_middle(d, -1.0), "it lies still in the middle, %.2f m" % cat.squeeze.at): return
	await ticks(240)
	expect(cat.squeeze.is_half() and cat.rescues == rescued, "and four seconds later it still does, nobody has rescued it")
	expect(cat.squeeze.high_at(cat.squeeze.gap_at) < 0.09 or DisplayServer.get_name() == "headless", "in the gap it is as thin as the gap: %.3f" % cat.squeeze.high_at(cat.squeeze.gap_at))
	press("jump")
	await ticks(60)
	expect(cat.mode == Cat.Mode.GROUND and d.beside(cat.global_position).y > 0.2 and not is_stuck(), "jump: out on the side of the head, %s" % d.beside(cat.global_position).snappedf(0.01))
	await _into_the_middle(d, -1.0)
	hold("back")
	await ticks(70)
	_let_go()
	expect(cat.mode == Cat.Mode.GROUND and d.beside(cat.global_position).y < -0.2 and not is_stuck(), "back: out where it came from, %s" % d.beside(cat.global_position).snappedf(0.01))
	await _into_the_middle(d, 1.0)
	press("flop")
	await ticks(60)
	expect(cat.mode == Cat.Mode.FLOP and absf(d.beside(cat.global_position).y) > 0.15, "flop: limp beside the door, %s" % d.beside(cat.global_position).snappedf(0.01))
	press("jump")
	await ticks(50)
	await _into_the_middle(d, 1.0)
	cat.launch(Vector3(0, 3, 0), &"test")
	await ticks(90)
	expect(cat.mode == Cat.Mode.GROUND and not is_stuck() and not d.is_held(), "thrown out of the middle: %s" % d.beside(cat.global_position).snappedf(0.01))
	await _into_the_middle(d, -1.0)
	Bus.spells_end.emit(&"paused")
	await ticks(5)
	expect(cat.mode == Cat.Mode.GROUND and not is_stuck() and not d.is_held(), "the end of all spells: %s" % d.beside(cat.global_position).snappedf(0.01))
	await _into_the_middle(d, -1.0)
	d.open_to(80.0)
	await ticks(110)
	expect(cat.mode == Cat.Mode.GROUND and d.angle > 0.8 and not is_stuck(), "somebody opens the door: the cat is out, the door is open %.2f" % d.angle)
	expect(cat.rescues == rescued, "never rescued")


# --- pictures: WIN=1 SIZE=960x540 .. --only=film --views=side,behind --every=8 ---

## The eye beside the cat in the line of the wall, or behind it on the floor.
func _film_eye(view: String, d: Door, side: float) -> void:
	var lane := cat.squeeze._lane if cat.squeeze.door else d.beside(cat.global_position).x
	match view:
		"side":
			var left := -1.0 if lane > d.wide * 0.5 else 1.0
			look(d.place(lane + 0.85 * left, 0.0) + Vector3.UP * 0.17, d.place(lane, 0.0) + Vector3.UP * 0.07, 62.0)
			eye.near = 0.60
		"behind": look(d.place(lane + 0.12, side * 0.95) + Vector3.UP * 0.30, d.place(lane, 0.0) + Vector3.UP * 0.05, 52.0)
		"before": look(d.place(lane + 0.35, -side * 0.85) + Vector3.UP * 0.16, d.place(lane, -side * 0.1) + Vector3.UP * 0.06, 52.0)


func _part_film() -> void:
	var d: Door = (World.house as House).doors[StringName(World.arg("door", "hall_bath"))]
	var side := float(World.arg("side", "-1"))
	var every := int(World.arg("every", "8"))
	(World.house as House).view.on = false
	for view in World.arg("views", "side").split(","):
		await stand(d, side)
		hold("sneak")
		hold("forward")
		var list: Array[Image] = []
		await wait(int(World.arg("skip", "0")))
		for i in int(World.arg("shots", "12")):
			for k in every: await wait(1)
			if view != "game": _film_eye(view, d, side)
			if World.arg("still", "") != "" and cat.squeeze.door and cat.squeeze.at > float(World.arg("still", "")): _let_go()
			await wait(1)
			list.append(await picture(int(World.arg("wide", "480"))))
		_let_go()
		paste("doors_%s_%s" % [d.title, view], list, int(World.arg("columns", "3")))
		game_view()
		if eye: eye.near = 0.02
		await ticks(40)
