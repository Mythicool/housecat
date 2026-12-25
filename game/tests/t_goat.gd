extends CatBench
## The base of the nonsense: throwing, riding, keys, the place in the saved life, and the hooks that all packages share (docs/briefs/G0b.md). The parts have tests of their own (t_stunt, t_slapstick, t_run, t_toys ...).
##   TAG=goat bash tools/gd.sh 150 --resolution 320x180 -- --auto=t_goat --mind          everything
##   ... --only=weight,pace,look,float,claim --mods=core,gen,house,props,cat            some of it
## Parts: base scenes weight pace look float walls claim end mood voice cost

const PARTS := ["base", "weight", "pace", "look", "float", "walls", "claim", "end", "mood", "voice", "scenes", "cost"]
const HOME := Vector3(-2.2, 0.02, 1.6)

## A tray that goes round in a circle.
class Tray extends Node3D:
	var steered := Vector2.ZERO
	var t := 0.0
	func _physics_process(dt: float) -> void:
		t += dt
		position = Vector3(-2.2 + cos(t) * 0.6, 0.4, 1.6 + sin(t) * 0.6)
	func steer(_cat: Cat, stick: Vector2, _dt: float) -> void: steered = stick
	func get_off(_cat: Cat) -> Vector3: return Vector3(1.0, 0.0, 0.0)

class Keeper:
	var got := {"never": true}
	func pack() -> Dictionary: return {"bells": 3}
	func unpack(d: Dictionary) -> void: got = d

var cat: Cat
var thrown: Array = []
var ends: Array = []
var hits: Array = []


func go() -> void:
	cat = World.cat as Cat
	World.set_state(&"playing")
	Bus.cat_launched.connect(func(by: StringName, _v: Vector3) -> void: thrown.append(by))
	Bus.spells_end.connect(func(why: StringName) -> void: ends.append(why))
	cat.hit_wall.connect(func(n: Vector3, v: float) -> void: hits.append([n, v]))
	await secs(0.5)
	var only := World.arg("only").split(",", false)
	for p: String in PARTS:
		if not only.is_empty() and not only.has(p): continue
		print(" ", p)
		await stand(HOME)
		await call("_part_" + p)


func stand(at: Vector3, yaw := 0.0) -> void:
	for a: String in _down.keys(): release(a)
	cat.teleport(at, yaw)
	await secs(0.35)


## Robin thinks nothing, wants nothing and says nothing of their own.
func quiet(on: bool) -> void:
	var robin := World.human as Human
	if robin == null or robin.mind == null: return
	if on: robin.mind._cancel()
	robin.mind.set_physics_process(not on)


func ticks(n: int) -> void: for i in n: await get_tree().physics_frame


func until(test: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < end:
		if test.call(): return true
		await get_tree().physics_frame
	return test.call()


## A solid box for one part of the test.
func block(size: Vector3, at: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	b.add_child(c)
	b.collision_layer = World.L_WORLD
	b.position = at
	World.stage.add_child(b)
	return b


func _part_base() -> void:
	thrown.clear()
	cat.launch(Vector3(0.5, 6.0, 0.0), &"test")
	var top := 0.0
	var end := Time.get_ticks_msec() + 2500
	while Time.get_ticks_msec() < end:
		await get_tree().physics_frame
		top = maxf(top, cat.global_position.y)
	expect(top > 0.9 and top < 1.6 and cat.mode == Cat.Mode.GROUND, "thrown with 6 m/s it rises %.2f m and lands on its paws" % top)
	expect(thrown == [&"test"], "the others hear who threw it: %s" % [thrown])
	var tray := Tray.new()
	World.stage.add_child(tray)
	await secs(0.1)
	expect(cat.ride(tray, Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0)), &"loaf") and cat.mode == Cat.Mode.RIDE, "it rides")
	hold("forward")
	await secs(0.8)
	release("forward")
	expect(cat.global_position.distance_to(tray.global_position) < 0.12 and cat.pose == &"loaf" and tray.steered.y > 0.5, "it stays on the tray, as a loaf, and can steer it: %s" % tray.steered)
	await press("jump")
	await secs(0.15)
	expect(cat.mode == Cat.Mode.FALL and cat.velocity.x > 0.5, "the jump key takes it off, with the speed of the tray")
	tray.queue_free()
	await secs(1.5)
	expect(cat.mode == Cat.Mode.GROUND and cat.rescues == 0, "and it lands")
	if World.sim:
		var s := World.sim as Sim
		var k := Keeper.new()
		s.keepers["test"] = k
		var life: Dictionary = JSON.parse_string(JSON.stringify(s._pack()))
		expect(int(life.more.test.bells) == 3, "a part of its own goes into the saved life")
		s._unpack(life)
		expect(int(k.got.get("bells", 0)) == 3, "and comes back")
		s.begin_life()
		expect(k.got.is_empty(), "a new life begins without it")
		s.keepers.erase("test")
	expect(InputMap.has_action(&"flop") and InputMap.has_action(&"charm"), "the new keys are there")


# =====================================================================  the hooks

func _part_scenes() -> void:
	var robin := World.human as Human
	if robin == null or robin.mind == null:
		print("    no Robin with a mind here (--mind)")
		return
	var mind := robin.mind
	var log := []
	var all := [0]
	HumanMind.add_scene(&"t_goat", func(s: MindScene) -> void:
		log.append(["begins", s.about])
		await s.wait(0.5)
		if s.over: return
		log.append(["waited", null])
		await s.wait(robin.say("What did you EAT?", &"surprised"))
		if s.over: return
		log.append(["said", null])
		await s.wait(0.3)
		if s.over: return
		all[0] += 1)
	HumanMind.add_scene(&"t_louder", func(s: MindScene) -> void: await s.wait(0.2))
	mind.want(&"t_goat", HumanMind.STERN, cat, 6.0)
	await until(func() -> bool: return all[0] == 1, 9.0)
	expect(all[0] == 1 and log[0][1] == cat and int(mind.played.get(&"t_goat", 0)) == 1, "a scene from outside is played to its end, and knows what it is about")
	for step: String in ["begins", "waited", "said"]:
		await until(func() -> bool: return mind.scene == null or mind.scene.level < HumanMind.STERN, 4.0)
		log.clear()
		mind.want(&"t_goat", HumanMind.STERN, cat, 6.0)
		await until(func() -> bool: return not log.is_empty() and log[-1][0] == step, 9.0)
		var s := mind.scene
		mind.want(&"t_louder", HumanMind.PRATFALL)
		await until(func() -> bool: return s.over, 2.0)
		await secs(0.6)
		expect(s.id == &"t_goat" and s.over and log[-1][0] == step and all[0] == 1, "broken off after \"%s\" it does nothing more" % step)
	# two with one name, and one with the name of Robin's own scenes
	var second := [0]
	print("    (two red lines are right here)")
	HumanMind.add_scene(&"t_goat", func(s: MindScene) -> void: second[0] += 1)
	HumanMind.add_scene(&"stare", func(s: MindScene) -> void: second[0] += 1)
	expect(not World.scenes.has(&"stare"), "nobody takes a scene of Robin away")
	await until(func() -> bool: return mind.scene == null or mind.scene.level < HumanMind.STERN, 4.0)
	log.clear()
	mind.want(&"t_goat", HumanMind.STERN, cat, 6.0)
	await until(func() -> bool: return not log.is_empty(), 4.0)
	expect(second[0] == 0 and not log.is_empty(), "and the first one with a name keeps it")
	mind.want(&"t_louder", HumanMind.PRATFALL)
	await secs(0.6)
	# the module goes away while Robin plays its scene
	for lambda: bool in [false, true]:
		await until(func() -> bool: return mind.scene == null or mind.scene.level < HumanMind.STERN, 4.0)
		var owner_ := Module.new()
		add_child(owner_)
		HumanMind.add_scene(&"t_gone_%s" % lambda, owner_.other() if lambda else owner_.play)
		mind.want(&"t_gone_%s" % lambda, HumanMind.STERN, null, 6.0)
		await until(func() -> bool: return mind.scene != null and mind.scene.id == &"t_gone_%s" % lambda, 4.0)
		var s := mind.scene
		await secs(0.4)
		owner_.free()
		expect(s.id == &"t_gone_%s" % lambda and await until(func() -> bool: return s.over and mind.scene != s, 2.5), "its module is gone: Robin does not stand there for ever (%.1f s)" % s.age())
	mind._wants.clear()
	cat.teleport(Vector3(4.6, 0.02, 3.2), 0.0)             # or Robin pets it first
	var goes := await until(func() -> bool: return mind.scene != null and mind.scene.level == HumanMind.DAY or mind.scene == null and mind.row >= 0 and mind._seat_done, 25.0)
	expect(goes, "and Robin goes on with the day: %s" % mind.activity)


class Module extends Node:
	func play(s: MindScene) -> void:
		await s.wait(1.0)
		await s.wait(1.0)
		name = "Done"
	func other() -> Callable: return func(s: MindScene) -> void:
		await s.wait(1.0)
		await s.wait(1.0)
		name = "Done"


func _part_weight() -> void:
	expect(is_equal_approx(cat.weight, 4.2) and is_equal_approx(cat.stunt.limp.mass, 4.2), "a cat weighs 4.2 kg")
	var got := []
	var loud := []
	var hear := func(_p: Vector3, l: float, k: StringName, _s: Node) -> void: if k == &"land": loud.append(l)
	Bus.noise.connect(hear)
	for kg: float in [4.2, 40.0]:
		cat.weight = kg
		var box := RigidBody3D.new()
		var c := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = Vector3(0.3, 0.3, 0.3)
		c.shape = s
		box.add_child(c)
		box.mass = 4.0
		box.collision_layer = World.L_PROPS
		box.position = HOME + Vector3(0.75, 0.14, 0.0)
		World.stage.add_child(box)
		await stand(HOME, -PI * 0.5)
		cat.ground_move.start_with(Vector3(3.0, 0, 0), true)
		var fast := 0.0
		for i in 40:
			await get_tree().physics_frame
			fast = maxf(fast, box.linear_velocity.x)
		got.append(fast)
		box.free()
		await stand(HOME)
		loud.clear()
		cat.launch(Vector3(0, 3.0, 0), &"test")
		await until(func() -> bool: return not loud.is_empty(), 2.0)
		got.append(loud[0] if not loud.is_empty() else 0.0)
	Bus.noise.disconnect(hear)
	expect(got[2] > got[0] * 1.6 and got[0] > 0.05, "4 kg in the way get %.2f m/s from a cat, %.2f from forty kilograms" % [got[0], got[2]])
	expect(got[3] > got[1] * 2.0, "and it lands louder: %.2f instead of %.2f" % [got[3], got[1]])
	cat.flop()
	expect(is_equal_approx(cat.stunt.limp.mass, 40.0), "the limp body weighs it too")
	cat.weight = Cat.MASS
	expect(is_equal_approx(cat.stunt.limp.mass, 4.2), "and gives it back")


func _walk_speed() -> float:
	await stand(HOME, PI * 0.5)
	World.cam.snap()
	hold("forward")
	await secs(0.55)
	var v := cat.speed
	release("forward")
	return v


func _part_pace() -> void:
	var plain := await _walk_speed()
	cat.pace_by(&"chicken", 0.6)
	var slow := await _walk_speed()
	cat.pace_by(&"glue", 0.5)
	var slower := await _walk_speed()
	cat.pace = 0.9                               # the needs write this four times a second
	expect(is_equal_approx(cat.full_pace(), 0.27), "two of them and the needs multiply: %.2f" % cat.full_pace())
	cat.pace = 1.0
	cat.pace_by(&"glue", 1.0)
	cat.pace_by(&"chicken", 1.0)
	var again := await _walk_speed()
	expect(plain > 1.2 and absf(slow / plain - 0.6) < 0.08 and absf(slower / plain - 0.3) < 0.08, "with a chicken %.2f instead of %.2f m/s, and with glue %.2f" % [slow, plain, slower])
	expect(absf(again - plain) < 0.1, "without both as before: %.2f" % again)


func _part_look() -> void:
	var body := cat.get_meta("body") as CatBody
	if body == null: return
	await secs(1.0)
	var before := [body.puff, body.pupil]
	cat.look(&"static", {"puff": 1.0})
	cat.look(&"catnip", {"pupil": 1.0, "puff": 0.2})
	await secs(0.8)
	var least := [1.0, 1.0]
	for i in 40:
		await wait(1)
		least = [minf(least[0], body.puff), minf(least[1], body.pupil)]
	expect(least[0] > 0.97 and least[1] > 0.93, "every hair stands up (%.2f) and the pupils are wide (%.2f), in every picture" % least)
	cat.look(&"static", {})
	await secs(2.4)
	expect(body.puff < 0.25 and body.pupil > 0.9, "one lets go, the other one stays: %.2f %.2f" % [body.puff, body.pupil])
	cat.look(&"catnip", {})
	await secs(1.6)
	expect(body.puff < 0.1 + before[0] and absf(body.pupil - before[1]) < 0.12, "and the face is its own again: %.2f %.2f" % [body.puff, body.pupil])


func _part_float() -> void:
	var was := cat.rescues
	var over := [0]
	var keys := []
	var uses := [true]
	var how := {"who": &"toast", "kind": &"hover", "height": 0.5, "roll": 3.0, "on_end": func() -> void: over[0] += 1,
		"on_key": func(k: StringName) -> bool:
			keys.append(k)
			return uses[0]}
	expect(cat.float_on(how) and cat.mode == Cat.Mode.FLOAT, "it floats")
	await secs(1.0)
	var low := 9.0
	var high := 0.0
	for i in 300:                                # longer than the four seconds of a fall
		await get_tree().physics_frame
		low = minf(low, cat.global_position.y)
		high = maxf(high, cat.global_position.y)
	expect(cat.mode == Cat.Mode.FLOAT and low > 0.42 and high < 0.58 and cat.rescues == was, "for six seconds between %.2f and %.2f m above the floor, nobody rescues it" % [low, high])
	expect(cat.stunt.spin.off() > 0.0 and cat.pose == &"fall", "and turns round its long axis")
	var step := block(Vector3(0.7, 0.36, 1.4), HOME + Vector3(-0.9, 0.18, 0))
	World.cam.yaw = PI * 0.5
	hold("forward")
	var on_step := await until(func() -> bool: return cat.global_position.y > 0.78, 3.0)
	release("forward")
	expect(on_step, "it goes up with what is below: %.2f" % cat.global_position.y)
	step.queue_free()
	await press("flop")
	await press("jump")
	await ticks(3)
	expect(keys == [&"flop", &"jump"] and cat.mode == Cat.Mode.FLOAT, "the owner is asked first and may use up the keys: %s" % [keys])
	uses[0] = false
	await press("flop")
	await ticks(3)
	expect(cat.mode == Cat.Mode.FLOP and over[0] == 1, "or not, then it is a sack, and the owner has heard of the end once (%d)" % over[0])
	await stand(HOME)
	cat.float_on(how)
	await secs(0.5)
	cat.float_off(Vector3(0, 2.0, 0))
	expect(cat.mode == Cat.Mode.FALL and cat.stunt.by == &"toast" and over[0] == 2 and cat.motion_mode == CharacterBody3D.MOTION_MODE_GROUNDED, "let go it falls")
	await until(func() -> bool: return cat.mode == Cat.Mode.GROUND, 3.0)
	expect(cat.mode == Cat.Mode.GROUND, "on its paws")
	# against a wall
	await stand(HOME)
	var wall := block(Vector3(0.1, 2.4, 3.0), HOME + Vector3(-1.2, 1.2, 0))
	hits.clear()
	cat.float_on({"kind": &"hover", "height": 0.4})
	World.cam.yaw = PI * 0.5
	hold("forward")
	hold("run")
	await secs(2.0)
	expect(cat.global_position.x > wall.position.x + 0.1 and hits.size() == 1, "a wall stops it and is told once: x %.2f, %d" % [cat.global_position.x, hits.size()])
	wall.queue_free()
	# without weight
	await stand(HOME)
	World.cam.yaw = 0.0
	World.cam.pitch = -0.5
	cat.float_on({"kind": &"free", "who": &"catnip"})
	hold("forward")
	await secs(1.2)
	release("forward")
	expect(cat.global_position.y > 0.4, "without weight it swims to where the player looks: %.2f m high" % cat.global_position.y)
	await secs(4.0)
	expect(cat.mode == Cat.Mode.FLOAT and cat.rescues == was, "and stays up there")
	Bus.spells_end.emit(&"test")
	expect(cat.mode == Cat.Mode.FALL, "the end of all spells ends it at once")
	await until(func() -> bool: return cat.mode == Cat.Mode.GROUND, 3.0)
	# on a string
	await stand(HOME)
	cat.float_on({"kind": &"hang", "height": 1.3})
	await secs(3.0)
	var up := cat.global_position.y
	cat.floating.sink(0.5)
	await secs(1.5)
	expect(absf(up - 1.32) < 0.12 and absf(cat.global_position.y - 0.82) < 0.12, "a string pulls it to %.2f m, a step lower it hangs at %.2f" % [up, cat.global_position.y])
	cat.launch(Vector3(0, 1, 0), &"test")
	await ticks(2)
	expect(cat.floating.how.is_empty() and cat.mode == Cat.Mode.FALL, "a throw takes it off the string")
	await secs(1.0)
	await stand(HOME)
	cat.float_on({"who": &"test", "kind": &"hover", "height": 0.5, "roll": 3.0})
	await secs(0.6)
	cat.launch(Vector3(0, 4.5, 0), &"test", Vector2(12.0, 0.0))
	await ticks(3)
	expect(cat.floating.how.is_empty() and cat.stunt.spin.pace > 9.0, "a throw with a spin out of the floating turns it over: %.1f" % cat.stunt.spin.pace)
	await secs(1.2)


func _part_walls() -> void:
	var wall := block(Vector3(0.1, 2.4, 3.0), HOME + Vector3(-1.2, 1.2, 0))
	await stand(HOME, PI * 0.5)
	hits.clear()
	cat.launch(Vector3(-4.0, 3.0, 0), &"test")
	await until(func() -> bool: return cat.mode == Cat.Mode.GROUND, 2.5)
	expect(hits.size() == 1 and (hits[0][0] as Vector3).x > 0.95 and hits[0][1] > 3.0 and hits[0][1] < 4.6, "thrown at a wall: told once, with its normal and speed %s" % [hits])
	await stand(HOME, PI * 0.5)
	hits.clear()
	cat.flop()
	cat.launch(Vector3(-5.0, 1.5, 0), &"test")
	await secs(1.2)
	expect(hits.size() == 1 and hits[0][1] > 3.0, "limp too: %s" % [hits])
	await stand(HOME)
	hits.clear()
	cat.launch(Vector3(0, 4.0, 0), &"test")
	await secs(1.2)
	cat.flop()
	cat.launch(Vector3(0, 4.0, 0), &"test")
	await secs(1.2)
	expect(hits.is_empty(), "the floor is no wall")
	# a door comes into the way of a jump that has an aim
	var shelf := block(Vector3(0.8, 0.5, 0.6), HOME + Vector3(0, 0.25, -1.25))
	await stand(HOME)
	World.cam.yaw = 0.0
	await secs(0.3)
	hits.clear()
	await press("jump")
	var aims := await until(func() -> bool: return cat.mode == Cat.Mode.LEAP and cat.velocity.length() > 1.0, 1.0)
	wall.position = HOME + Vector3(0, 1.2, -0.75)
	wall.rotation.y = PI * 0.5
	var stopped := await until(func() -> bool: return cat.mode == Cat.Mode.FALL, 1.0)
	await ticks(2)
	expect(aims and stopped and hits.size() == 1 and (hits[0][0] as Vector3).z > 0.9 and hits[0][1] > 0.8, "an aimed jump against something new: %s %s told once %s, aimed at %s, now at %s %s" % [aims, stopped, hits, cat.jump.get("to", "nothing any more"), cat.global_position, Cat.Mode.keys()[cat.mode]])
	await secs(0.8)
	wall.queue_free()
	shelf.queue_free()


func _part_claim() -> void:
	if World.props == null: return
	var p := Props.make(&"ball", Transform3D(Basis.IDENTITY, HOME + Vector3(0, 0.04, -0.27)), {})
	await secs(0.4)
	var layers := [p.collision_layer, p.collision_mask, p.freeze_mode, p.gravity_scale]
	cat.teleport(p.global_position * Vector3(1, 0, 1) + Vector3(0, 0.01, 0.27))
	await secs(0.4)
	var mouth := cat.get_node("Mouth") as CatMouth
	var paw := cat.get_node("Paw") as CatPaw
	expect(mouth.near == p and paw.target == p, "a ball in front of the nose: mouth and paw want it")
	expect(p.claim(&"static") and p.claim(&"static") and not p.claim(&"catnip") and p.claimed_by == &"static", "it belongs to one, and to nobody else")
	await secs(0.4)
	expect(mouth.near == null and paw.target == null, "now they leave it alone")
	mouth._grab(p)
	expect(cat.holding == null, "even when they try")
	p.freeze = true
	p.collision_layer = 0
	p.collision_mask = 0
	p.gravity_scale = 0.0
	p.touch(&"cat")
	expect(p.freeze, "a touch does not wake it")
	p.global_position = Vector3(3.0, 0.8, 2.0)
	p.unclaim(&"catnip")
	expect(p.claimed_by == &"static", "only the owner gives it back")
	p.unclaim(&"static")
	expect([p.collision_layer, p.collision_mask, p.freeze_mode, p.gravity_scale] == layers and not p.freeze and not p.carried and p.room == Props.room_of(p.global_position), "given back in the %s with all its layers" % p.room)
	await secs(0.8)
	expect(p.global_position.y < 0.75, "it falls: %.2f" % p.global_position.y)
	p.freeze = true
	p.claim(&"static")
	p.unclaim(&"static")
	expect(p.freeze, "what nobody has moved stays as it was")
	p.freeze = false
	p.global_position = HOME + Vector3(0, 0.05, -0.27)
	p.linear_velocity = Vector3.ZERO
	p.reset_physics_interpolation()
	await stand(HOME)
	mouth._grab(p)
	expect(cat.holding == p and p.claimed_by == &"mouth" and not p.claim(&"static"), "in the mouth it belongs to the mouth")
	mouth.drop()
	expect(p.claimed_by == &"" and not p.freeze and p.collision_layer == layers[0], "and not after that")
	p.queue_free()
	var robin := World.human as Human
	if robin == null: return
	# Robin's fingers close around a thing that somebody else takes at this moment
	quiet(true)
	robin.stop()
	for i in 2: if robin.hands.held[i]: robin.hands.let_fall(i)            # the mug of the breakfast
	robin.teleport(HOME + Vector3(0, 0, -1.2), 0.0)
	await stand(HOME + Vector3(1.6, 0, 0.6))
	var mug := Props.make(&"mug", Transform3D(Basis.IDENTITY, HOME + Vector3(0.1, 0.04, -1.75)), {})
	await secs(0.5)
	robin.pick_up(mug, "r")
	var closing := await until(func() -> bool: return robin.order == &"pick_up" and robin._jobs.size() == 2 and robin._started and robin._job_time > 0.05, 9.0)
	var mine := mug.claim(&"static")
	await secs(1.0)
	var free := await until(func() -> bool: return not robin.busy(), 3.0)
	expect(closing and mine and free and robin.held("r") == null and mug.claimed_by == &"static", "what is taken before the nose of Robin stays with the one who was faster (%s %s %s %s)" % [closing, mine, free, robin.held("r")])
	mug.unclaim(&"static")
	robin.pick_up(mug, "r")
	expect(await until(func() -> bool: return robin.held("r") == mug, 9.0), "and now Robin gets it")
	robin.drop("r")
	quiet(false)
	await secs(0.3)
	mug.queue_free()


func _part_end() -> void:
	ends.clear()
	World.set_state(&"paused")
	World.set_state(&"playing")
	expect(ends == [&"paused"], "a pause ends all spells once: %s" % [ends])
	ends.clear()
	if World.sim: (World.sim as Sim).keep()
	expect(ends.is_empty(), "saving does not")
	Bus.event_started.emit(&"dinner")
	expect(ends.is_empty(), "dinner neither")
	cat.float_on()
	var arm := Node3D.new()
	World.stage.add_child(arm)
	arm.global_position = HOME + Vector3.UP
	cat.carry(arm)
	expect(ends == [&"carried"] and cat.floating.how.is_empty(), "a hand takes the cat: %s" % [ends])
	cat.release()
	arm.queue_free()
	await stand(HOME)
	ends.clear()
	cat.acts.rest = &"sleep"
	await until(func() -> bool: return cat.pose == &"sleep", 3.0)
	await secs(0.3)
	expect(ends == [&"sleep"], "it falls asleep: %s" % [ends])
	cat.acts.rest = &""
	ends.clear()
	World.main.get_node("Spells").notification(NOTIFICATION_WM_CLOSE_REQUEST)
	expect(ends == [&"quit"], "the window is closed: %s" % [ends])
	# the morning
	var c := World.clock
	var had := [c.hour, c.day, c.speed, c.running]
	var came := []
	var hear := func(d: int) -> void: came.append(d)
	Bus.morning.connect(hear)
	c.running = true
	c.set_time(6.4, 3)
	c._woke = 2
	c.speed = 60.0
	await secs(0.5)
	expect(came == [3], "half past six is the morning, once: %s" % [came])
	c.set_time(23.8, 3)
	await secs(0.6)
	expect(came == [3] and c.day == 4, "midnight is not")
	c.speed = 1.0
	c.unpack(JSON.parse_string(JSON.stringify({"woke": 3})))
	c.set_time(9.0, 4)
	await secs(0.2)
	expect(came == [3, 4], "a life that has missed it gets it later: %s" % [came])
	c.unpack({})
	await secs(0.2)
	expect(came == [3, 4] and int(c.pack().woke) == 4, "a new one does not")
	expect(World.sim == null or (World.sim as Sim).keepers.get("clock") == c, "it is kept in the life")
	Bus.morning.disconnect(hear)
	c.set_time(had[0], had[1])
	c.speed = had[2]
	c.running = had[3]


func _mean() -> Color:
	await wait(2)
	var i := await picture(0)
	i.resize(8, 8, Image.INTERPOLATE_TRILINEAR)
	var c := Color(0, 0, 0)
	for y in 8:
		for x in 8: c += i.get_pixel(x, y) / 64.0
	return c


func _longest(pictures: int) -> float:
	var worst := 0.0
	var last := Time.get_ticks_usec()
	for i in pictures:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		worst = maxf(worst, (now - last) / 1000.0)
		last = now
	return worst


func _part_mood() -> void:
	var l := World.light as HouseLight
	if l == null: return
	if DisplayServer.get_name() == "headless":     # it measures the brightness of the picture
		print("    mood: left out, a test without a window has no picture")
		return
	var hour := World.clock.hour
	var run := World.clock.running
	World.clock.running = false
	look(Vector3(-4.5, 1.2, 3.2), Vector3(-1.0, 0.6, 1.0), 60.0)
	await wait(90)
	var plain := await _mean()
	await wait(5)
	var before := await _longest(50)
	l.mood(&"party", Color(1.0, 0.2, 0.3), 1.0, 0.0)
	var worst := await _longest(50)
	await secs(HouseLight.FADE + 0.2)
	var red := await _mean()
	if World.args.has("pictures"): await snap("mood_red", 640)
	expect(absf(red.r - plain.r) < 0.03 and red.g < plain.g * 0.3 and red.b < plain.b * 0.4, "red lies over the room: %s, before %s" % [red, plain])
	print("    the longest picture while it came: %.1f ms, before %.1f ms" % [worst, before])
	l.mood(&"dark", Color(0.3, 0.3, 0.4), 1.0, 0.4)
	await secs(HouseLight.FADE + 0.1)
	var dark := await _mean()
	expect(dark.r < red.r * 0.55, "a second one at the same time makes it dark: %.2f instead of %.2f" % [dark.r, red.r])
	await secs(HouseLight.FADE + 0.6)
	expect(not l.has_mood(&"dark") and l.has_mood(&"party"), "it goes by itself, the first one stays")
	l.mood(&"party", Color.WHITE, 0.0, 0.0)
	await secs(HouseLight.FADE + 0.3)
	var back := await _mean()
	expect(absf(back.g - plain.g) < 0.02 and absf(back.r - plain.r) < 0.02 and not l.env.adjustment_enabled, "ended it leaves nothing: %s" % back)
	l.mood(&"night", Color(0.1, 0.1, 0.2), 1.0, 9.0)
	await secs(0.5)
	Bus.spells_end.emit(&"test")
	expect(not l.has_mood(&"night") and not l.env.adjustment_enabled, "the end of all spells ends it at once")
	expect(World.clock.hour == hour, "the hour is what it was")
	World.clock.running = run
	game_view()


func _part_voice() -> void:
	if not Sfx.ready_:
		print("    no sound here")
		return
	var can := Node3D.new()
	World.stage.add_child(can)
	can.position = HOME + Vector3.UP
	var robin: Node3D = World.human if World.human else Node3D.new()
	if World.human == null:
		World.stage.add_child(robin)
		World.human = robin
	quiet(true)
	Voice.hush()
	await secs(0.3)
	var most := [0.0, 0.0]
	Voice.say("Playing: METAL. Blah blah blah blah blah.", &"calm", can, 0.0, Voice.CAN)
	await until(func() -> bool: return Voice.speaks(can), 3.0)
	var end := Time.get_ticks_msec() + 700
	while Time.get_ticks_msec() < end:
		await wait(1)
		most = [maxf(most[0], Voice.mouth(can)), maxf(most[1], Voice.mouth())]
	expect(most[0] > 0.15 and most[1] == 0.0, "the can speaks (%.2f), the lips of Robin stay shut (%.2f)" % most)
	Voice.say("STOP. blah blah STOP it blah blah blah!", &"scold")
	var both := await until(func() -> bool: return Voice.speaks() and Voice.speaks(can), 2.0)
	var a: int = Voice._lines.get(Voice._face(can), 0)
	var b: int = Voice._lines.get(Voice.ROBIN, 0)
	expect(both and a != b and Sfx.is_on(a) and Sfx.is_on(b), "both speak at the same time")
	Voice.hush(can)
	await secs(0.25)
	expect(not Sfx.is_on(a) and not Voice.speaks(can) and Sfx.is_on(b) and Voice.speaks(), "the can can be hushed alone")
	Voice.hush()
	quiet(false)
	can.queue_free()
	if not robin is Human:
		World.human = null
		robin.queue_free()


func _part_cost() -> void:
	await secs(0.5)
	var a := 0
	for i in 120:
		await get_tree().physics_frame
		a += cat.cost_usec
	cat.float_on({"kind": &"hover", "roll": 3.0})
	cat.look(&"t", {"puff": 1.0, "pupil": 1.0})
	hold("forward")
	var b := 0
	for i in 120:
		await get_tree().physics_frame
		b += cat.cost_usec
	release("forward")
	cat.look(&"t", {})
	cat.float_off()
	var l := World.light as HouseLight
	var m := 0.0
	if l:
		l.mood(&"t", Color.RED, 1.0, 0.0)
		var t0 := Time.get_ticks_usec()
		for i in 100: l._fade_moods(0.001)
		m = (Time.get_ticks_usec() - t0) / 100000.0
		l.mood(&"t", Color.WHITE, 0.0, 0.0)
	print("    standing %.3f ms, floating %.3f ms, a mood %.3f ms" % [a / 120000.0, b / 120000.0, m])
	expect(b / 120000.0 < maxf(a / 120000.0 + 0.25, 0.5) and m < 0.1, "floating and a mood cost next to nothing")
