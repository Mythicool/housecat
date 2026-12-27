extends "res://tests/under_bench.gd"
## The first ten seconds: the velvet, the ball of yarn and its thread, the bunny, and small things that answer.
##   velvet   buttons lie where the folds meet, nobody floats or sinks         ball   one tap: it rolls, falls, and its thread shows the way
##   free1 free2   twenty pushes from all sides: the bridge and the bellows stay free         cat_below   the ball comes down on a cat, and nobody has to rescue it
##   bunny    it sits there, gets a fright and is gone after ten seconds       small   a landing lets small things hop          clean   three visits leave nothing behind
##   look     pictures of the cushion, --view=held,near.. chooses (WIN=1)      film    the ten seconds, a picture every half second, --who=runs for a player who runs at once (WIN=1)

const Velvet := preload("res://src/under/welcome/velvet.gd")
const Ball := preload("res://src/under/welcome/ball.gd")

const VIEWS := {
	"held": [Vector3(23.23, 2.62, 0.30), Vector3(33.23, 6.05, -0.40), 82.0], "slide": [Vector3(21.2, 3.9, 0.10), Vector3(24.6, 2.3, 0.0), 80.0],
	"near": [Vector3(24.35, 2.56, 0.62), Vector3(24.75, 2.40, 0.20), 50.0], "above": [Vector3(23.6, 4.2, 1.6), Vector3(24.0, 2.4, 0.0), 60.0],
	"button": [Vector3(23.95, 2.66, 0.50), Vector3(24.25, 2.36, 0.05), 45.0], "game": [Vector3(22.95, 2.95, 0.15), Vector3(26.0, 2.45, 0.0), 62.0],
	"thread": [Vector3(23.35, 2.62, 0.35), Vector3(24.6, 2.6, 1.3), 60.0], "road": [Vector3(25.2, 3.4, 0.9), Vector3(31.0, 0.5, 4.6), 70.0]}

var welcome: Node3D


func go() -> void:
	for part: StringName in [&"velvet", &"ball", &"free1", &"free2", &"cat_below", &"bunny", &"small", &"clean", &"look", &"film"]:
		if part in [&"look", &"film"] and World.arg("only") == "": continue          # they need a window
		if wants(part): await call("_" + part)


func _open(parts: Array) -> void:
	await there(parts)
	welcome = under.zone(&"overlook").get_node(^"Welcome")


func _cat() -> Cat: return World.cat as Cat


func _until(what: Callable, most: float) -> float:
	for i in int(most * 60.0):
		if what.call(): return i / 60.0
		await get_tree().physics_frame
	return -1.0


func _velvet() -> void:
	await _open([&"none"])
	var list := Velvet.buttons()
	expect(list.size() > 60, "%d buttons" % list.size())
	_cat().teleport(Vector3(24.03, 2.42, 0.0), Under.EAST)
	await secs(0.5)
	expect(absf(_cat().global_position.y - 2.4) < 0.02, "the cat stands on it at %.3f" % _cat().global_position.y)
	expect(welcome.velvet._dents[0].z > 0.0 or welcome.velvet._dents[1].z > 0.0, "and its paws press into it")
	_cat().acts.stop()
	print("  scripts: welcome %.3f ms" % (welcome.cost_usec / 1000.0))


func _ball() -> void:
	await _open([&"none"])
	var b: Ball = welcome.ball
	expect(b.state == Ball.NEST and b.middle().distance_to(Ball.LIES + Vector3.UP * Ball.R) < 0.05, "it lies in its hollow")
	b.rock(Vector3(0.24, 0, 0.24))
	await secs(2.5)
	expect(b.state == Ball.NEST, "it sways and stays: %s" % b.middle())
	_cat().teleport(Vector3(24.42, 2.42, 0.80), 0.0)
	_cat().yaw = atan2(-0.32, -0.66)
	await secs(0.4)
	var paw := _cat().get_node(^"Paw") as CatPaw
	paw.swatted.connect(func(what: Variant, _at: Vector3) -> void: print("  the paw has hit ", what))
	paw.swat(b.body)
	await secs(0.5)
	print("  paw: far %.2f, mode %d, cat %s looks %s, pushes %d" % [paw._touch_point(b.body).distance_to(paw._shoulder()), paw.mode, _cat().global_position, _cat().ahead(), b.pushes])
	var falls := await _until(func() -> bool: return b.state == Ball.FALLS, 8.0)
	expect(falls > 0.5, "one tap, and it goes over the edge after %.1f s at %s" % [falls, b.middle()])
	var lands := await _until(func() -> bool: return b.state == Ball.WAY, 4.0)
	expect(lands > 0.3, "it is on the floor %.1f s later" % lands)
	var there_ := await _until(func() -> bool: return b.state == Ball.FREE, 20.0)
	expect(there_ > 1.0, "and at the foot of the tower after %.1f s: %s" % [there_, b.middle()])
	await secs(2.0)
	var t: Node = b.thread
	expect(t.count > 140 and t.at(0).distance_to(Vector3(23.62, 2.42, 0.6)) < 0.15, "its thread has %d points, the first one lies at %s, the last at %s" % [t.count, t.at(0), t.last()])
	var bad := 0
	for i in t.count: bad += int(t.at(i).y < 0.49 or t.at(i).y > 2.6 or i > 0 and t.at(i).distance_to(t.at(i - 1)) > 0.16)
	expect(bad == 0, "none of them has torn or sunk (%d)" % bad)
	if DisplayServer.get_name() != "headless":
		DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
		for v: Array in [["road", Vector3(24.6, 3.5, 0.2), Vector3(31.0, 0.6, 4.4), 74.0], ["edge", Vector3(27.2, 1.5, 4.0), Vector3(25.4, 1.6, 2.2), 62.0]]:
			look(v[1], v[2], v[3])
			await wait(30)
			await snap("under/welcome_" + v[0])
	print("  thread %.2f ms at its worst now, bodies asleep: %s" % [t.cost_usec / 1000.0, b.body.sleeping])


func _free1() -> void: await _tries(0)
func _free2() -> void: await _tries(10)


func _tries(from: int) -> void:
	await _open([&"none"])
	_cat().teleport(Vector3(22.6, 2.42, -1.0), 0.0)
	var b: Ball = welcome.ball
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + from
	var near_bridge := 9.0
	var near_bellows := 9.0
	var stuck := 0
	for i in 10:
		b.home_again()
		await get_tree().physics_frame
		b.body.sleeping = false
		b.body.linear_velocity = Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 10.0 + rng.randf()) * rng.randf_range(0.6, 2.6)
		for k in 200:
			await get_tree().physics_frame
			var at := b.middle()
			if at.y < 2.5: break
			if at.x > 24.0: near_bridge = minf(near_bridge, at.z - Ball.R - 0.78)
			near_bellows = minf(near_bellows, Vector2(at.x - 24.2, at.z + 2.35).length() - Ball.R - 0.38)
		stuck += int(b.middle().y > 2.5 and b.body.linear_velocity.length() < 0.2)
	expect(near_bridge > -0.02 and near_bellows > 0.8, "ten pushes: %.2f m from the bridge, %.2f m from the bellows" % [near_bridge, near_bellows])
	expect(stuck == 0, "%d of them got stuck on the cushion" % stuck)


## It comes down on a cat that sleeps below the edge.
func _cat_below() -> void:
	await _open([&"none"])
	var b: Ball = welcome.ball
	for i in 3:
		b.home_again()
		_cat().teleport(Vector3(26.1 + i * 0.25, 0.52, 2.2 + i * 0.2), 0.0)
		await secs(0.3)
		b._swatted(b.body, b.middle())
		await _until(func() -> bool: return b.state == Ball.WAY, 8.0)
		await secs(1.5)
		var off := b.middle() - _cat().global_position
		expect(_cat().rescues == 0 and _cat().is_on_floor() and Vector2(off.x, off.z).length() > 0.45, "the ball has rolled off the cat: %.2f m beside it" % Vector2(off.x, off.z).length())


func _bunny() -> void:
	await _open([&"bunnies"])
	welcome._begins = true
	under.is_travelling = true
	await get_tree().physics_frame
	await get_tree().physics_frame
	under.is_travelling = false
	var b: Node3D = welcome.hello.bunny
	if not expect(b != null and b.global_position.distance_to(welcome.hello.SITS) < 0.25, "it sits at the end of the cushion"): return
	_cat().teleport(Vector3(24.03, 2.42, 0.0), Under.EAST)
	var farthest := [0.0]
	var gone := await _until(func() -> bool:
		if welcome.hello.bunny: farthest[0] = maxf(farthest[0], b.global_position.x)
		return welcome.hello.bunny == null, 14.0)
	expect(gone > 3.0 and gone < 10.0 and farthest[0] > 31.0, "it is gone after %.1f s, over the bridge up to x %.1f" % [gone, farthest[0]])


func _small() -> void:
	await _open([&"none"])
	await secs(1.0)
	var high := [0.0, 0.0, 0.0]
	var from: Array = welcome.small.map(func(p: Prop) -> float: return p.global_position.y)
	welcome.thump(Vector3(24.03, 2.4, 0.0), 1.0)
	for i in 90:
		await get_tree().physics_frame
		for k in 3: high[k] = maxf(high[k], welcome.small[k].global_position.y - from[k])
	expect(high.min() > 0.05, "coin, button and hair tie hop: %s" % [high.map(func(h: float) -> String: return "%.2f" % h)])
	expect(welcome.small.all(func(p: Prop) -> bool: return welcome.on_cushion(p.global_position)), "and stay on the cushion")
	_cat().teleport(Vector3(24.03, 2.42, 0.0), Under.EAST)
	await secs(0.6)
	var use := _cat().get_node_or_null(^"Use") as CatUse
	expect(use and use.words() == "Knead", "the cat may knead here: '%s'" % (use.words() if use else "?"))


func _clean() -> void:
	await _open([&"bunnies"])
	var counts: Array = []
	var seen := {}
	for i in 3:
		await secs(1.2)
		welcome.ball._swatted(welcome.ball.body, welcome.ball.middle())
		await secs(2.0)
		await home()
		expect(not welcome.is_visible_in_tree() and not welcome.can_process(), "asleep in the house")
		await secs(5.0)
		var lint := World.props.get_children().filter(func(n: Node) -> bool: return n is Grains).size()          # the game lets it lie for 45 s and takes it away itself
		counts.append([get_tree().get_node_count() - lint, Props.all.size(), under.things.count()])
		var now := {}
		for n in get_tree().root.find_children("*", "", true, false):
			now[n.get_instance_id()] = n
			if i > 0 and not seen.has(n.get_instance_id()) and not n is Grains: print("  new since the last visit: ", n.get_path(), "  ", n.get_class())
		seen = now
		await under.enter(&"test")
		await wait(5)
		expect(welcome.ball.state == Ball.NEST and welcome.ball.middle().distance_to(Ball.LIES + Vector3.UP * Ball.R) < 0.06, "the ball is there again")
	expect(counts[1] == counts[2], "nothing is left over: nodes, loose things, sleeping things %s" % [counts])
	await home()


# --- pictures ---

func _look() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
	await _open([&"none"] if World.arg("parts") == "" else [])
	await TexBaker.finish()
	_cat().teleport(Vector3(24.03, 2.42, 0.0), Under.EAST)
	await secs(0.6)
	for n: String in VIEWS:
		if World.args.has("view") and not World.arg("view").split(",").has(n): continue
		look(VIEWS[n][0], VIEWS[n][1], VIEWS[n][2])
		await wait(40)
		await snap("under/welcome_" + n)


## From the moment when the eyes open. The player runs to the ball and taps it, or does nothing.
func _film() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
	await load_place([] if World.arg("parts") == "" else World.arg("parts").split(","))
	await under.build(true)
	await TexBaker.finish()
	welcome = under.zone(&"overlook").get_node(^"Welcome")
	game_view()
	under.visits = 0
	under.enter(&"sofa")
	await _until(func() -> bool: return under.inside and under.way_in.travel.eyes.amount < 0.999, 30.0)
	var runs := World.arg("who") == "runs"
	var list: Array[Image] = []
	var from := Engine.get_process_frames()
	for i in 20:
		while Engine.get_process_frames() - from < i * 30:
			await get_tree().process_frame
			if runs: _run_to_the_ball((Engine.get_process_frames() - from) / 60.0)
		list.append(await picture(480))
	paste("under/welcome_film_" + ("runs" if runs else "rests"), list, 5)
	release("forward")


func _run_to_the_ball(t: float) -> void:
	var b: Ball = welcome.ball
	if t < 1.3 or b.state == Ball.WAY or b.state == Ball.FREE: return
	var to := b.middle() - _cat().global_position
	to.y = 0.0
	_cat().driver = (func(c: Cat) -> void: c.wish = to.normalized() if to.length() > 0.80 and b.state == Ball.NEST else Vector3.ZERO)
	if to.length() <= 0.82 and b.state == Ball.NEST and Engine.get_process_frames() % 40 == 0: (_cat().get_node(^"Paw") as CatPaw).swat(b.body)
