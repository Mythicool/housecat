extends CatBench
## The set pieces, played with real keys.   TAG=set bash tools/gd.sh 90 --audio-driver Dummy --resolution 640x360 -- --auto=t_set --mods=core,gen,house,props,cat --only=tree
## --only=tree,robot,curtain,paper,tap ...   --look: only pictures of the piece (sheet set_<name>)   --film: pictures while it is played   --hour=13

var cat: Cat
var bot: CatBot
var points := {}                 ## kind of mischief -> points
var film: CatFilm


func go() -> void:
	cat = World.cat
	bot = CatBot.new(self)
	film = CatFilm.new(self)
	World.set_state(&"playing")
	Bus.mischief.connect(func(kind: StringName, _w: Node, p: int, _at: Vector3) -> void: points[kind] = points.get(kind, 0) + p)
	await ticks(20)
	for part in World.arg("only", "tree").split(","): await call(("_look_" if World.args.has("look") else "_") + part)


func ticks(n: int) -> void:
	for i in n: await get_tree().physics_frame


func stand(at: Vector3, look_at_: Vector3) -> void:
	var d := look_at_ - at
	cat.teleport(at, atan2(-d.x, -d.z))
	World.cam.yaw = cat.yaw
	World.cam.pitch = -0.2
	await ticks(16)


## Script time of one object while it works, milliseconds per tick.
func cost(what: Node, delta := 1.0 / 60.0, count := 60) -> float:
	var t := Time.get_ticks_usec()
	for i in count: what._physics_process(delta * 0.001)
	return (Time.get_ticks_usec() - t) / 1000.0 / count


# =====================================================================  fir tree

func _look_tree() -> void:
	var t := FirTree.now.global_position
	cat.teleport(t + Vector3(-1.1, 0.02, -0.5), 1.2)
	await sheet("set_tree", [
		[t + Vector3(-2.3, 0.45, -0.35), t + Vector3(0, 0.95, 0), 62.0], [t + Vector3(-0.95, 0.30, -0.45), t + Vector3(0, 0.75, 0), 62.0],
		[t + Vector3(-0.62, 0.55, -0.42), t + Vector3(-0.1, 0.60, 0), 45.0], [t + Vector3(-0.7, 0.16, 0.1), t + Vector3(0, 0.12, 0), 55.0],
	], 2, 960)
	print("  twigs %d, balls %d, lights %d" % [(FirTree.now.find_child("Shade", true, false) as MultiMeshInstance3D).multimesh.instance_count, FirTree.now.hooks.size(), (FirTree.now.find_child("Bulbs", true, false) as MultiMeshInstance3D).multimesh.instance_count])


func _tree() -> void:
	var tree := FirTree.now
	if not expect(tree != null, "there is a tree"): return
	var at := tree.global_position
	await ticks(60)
	expect(not tree._awake, "nobody near: it sleeps")
	# a ball in reach of the paw
	var low: Prop = null
	for h in tree.hooks:
		if FirTree._hangs(h) and (h.ball as Prop).global_position.y < 0.47 and (low == null or (h.ball as Prop).global_position.x < low.global_position.x): low = h.ball
	if expect(low != null, "a ball hangs low enough for the paw"):
		var out := (low.global_position - at) * Vector3(1, 0, 1)
		await stand(low.global_position * Vector3(1, 0, 1) + out.normalized() * 0.22, at)
		await ticks(10)
		print("        the paw would take: ", cat.get_node("Paw").target)
		await press("paw", 0.06)
		await ticks(70)
		expect(not low.freeze, "one swat takes it off")
	# climbing until it falls
	points.clear()
	await stand(at + Vector3(-0.95, 0.0, -0.1), at)
	await bot.look_at(at + Vector3(0, 0.75, 0))
	hold("forward")
	await ticks(8)
	hold("jump")
	await ticks(20)
	release("jump")
	var up := 0.0
	var most := 0.0
	var seconds := 0.0
	var held := false
	for i in 900:
		await ticks(1)
		if tree.climber():
			held = true
			up = maxf(up, cat.global_position.y)
		if World.args.has("film") and i % 60 == 0: _shots.append(await picture(480))
		most = maxf(most, tree.lean.length())
		if tree.state == FirTree.FALL:
			seconds = i / 60.0
			break
	release("forward")
	expect(held, "the cat climbs it")
	expect(tree.state == FirTree.FALL, "it falls after %.1f s, the cat was %.2f m high, lean %.3f" % [seconds, up, most])
	var t0 := Engine.get_physics_frames()
	for i in 600:
		await ticks(1)
		if World.args.has("film") and i % 14 == 0 and _shots.size() < 24: _shots.append(await picture(480))
		if tree.is_down(): break
	expect(tree.is_down(), "it lies after %.1f s, lean %.2f, direction %.0f degrees" % [(Engine.get_physics_frames() - t0) / 60.0, tree._far, rad_to_deg(tree._way)])
	expect(points.get(&"tree_down", 0) == 100, "100 points, all: %s" % points)
	await ticks(150)
	expect(tree.loose_balls().size() > 8, "%d balls lie around whole" % tree.loose_balls().size())
	expect(cat.global_position.y > -0.05 and cat.mode == Cat.Mode.GROUND, "the cat is on its feet at %s" % cat.global_position)
	print("  cost %.3f ms per tick while it works" % cost(tree))
	tree.raise(1.5)
	await ticks(120)
	expect(tree.state == FirTree.STAND, "it stands again")
	var b: Prop = tree.loose_balls()[0]
	expect(tree.hang(b) and b.freeze, "a ball hangs again")
	if not _shots.is_empty(): paste("set_tree_film", _shots, 4)


var _shots: Array[Image] = []
