extends Bench
## G12: the other cat: Maple behind the glass. Every part stands on its own, so they run side by side on the second computer:
##   WITH="src/goat/rival src/goat/boot.gd shaders/goat tests/t_rival.gd" bash tools/hp.sh <<< "x1 200 --auto=t_rival --mods=core,gen,house,props,cat,human,sim,goat --mind --only=body"
## --only=body,path,sills,race,duel,peace,choir,robin,night,save,wild,review,cost          --only=film,play,song draws sheets to look at (WIN=1). cost needs this computer and QUIET=1
## QUIET=1 TAG=cat_meshes bash tools/gd.sh 180 --resolution 640x360 -- --auto=t_rival --mods=core,cat --only=meshes

const ALL := "body,path,sills,race,duel,peace,choir,robin,night,save,wild,review"

var cat: Cat
var bot: CatBot
var human: Human
var clock := 0.0
var tricks: Array[StringName] = []
var said: Array[String] = []
var guest := false               ## it plays inside of a bench that stays open


class Last extends Node:
	var each: Callable
	func _init() -> void: process_priority = 1000
	func _process(_dt: float) -> void: each.call()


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

const LAWN := Vector3(-0.4, 0.0, 7.4)


func maple() -> SecondCat:
	var c := GardenRivals.make(World.stage, 0, Vector3(LAWN.x, RivalWay.snow(LAWN.x, LAWN.z), LAWN.z))
	c.ground = RivalWay.floor_at
	return c


## It is there, it moves by itself, it is a stranger to all rules of the game, and it can be switched off.
func _body() -> void:
	var before := World.cat
	var c := maple()
	await wait(3)
	var first: CatBody = cat.get_meta("body")
	expect(World.cat == before and c.cat != before, "the cat of the player is still the cat of the game")
	expect(c.body.skel.get_bone_count() == CatBodyBones.ORDER.size() and not c.body.collar, "it has %d bones and no collar" % c.body.skel.get_bone_count())
	var red: Color = c.body.coat.material_override.get_shader_parameter("fur_color")
	expect(c.body.coat.mesh == first.coat.mesh and red.r > red.b * 2.0 and red != first.coat.material_override.get_shader_parameter("fur_color"), "it is orange and shares the meshes of Smokey")
	await duration(0.3)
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
	c.queue_free()
	await _copy()


## A copy of Smokey, for the spare lives and the mirror.
func _copy() -> void:
	var first: CatBody = cat.get_meta("body")
	cat.teleport(Vector3(-3.0, 0.0, 2.6), 0.4)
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
	expect(_bound(c.body, false) and _bound(first, true), "only the returned cat lets go of its skinning buffers")
	var d := SecondCat.make(World.stage, &"smokey", 1 << 15)
	expect(d == c and not d.is_puppet and d.motion.can_process(), "the next one that is asked for comes out of the pool, and it moves by itself again")
	expect(_bound(d.body, true) and _shared_meshes(first, d.body), "the borrowed cat is bound again with its own materials")
	d.release()


func _bound(b: CatBody, on: bool) -> bool:
	for title: String in RivalBody.SKINNED:
		var part := b.skel.get_node(title) as MeshInstance3D
		if (part.get_skin_reference() != null) != on: return false
	return true


func _shared_meshes(first: CatBody, other: CatBody) -> bool:
	if first.skel == other.skel or first.bell.mesh != other.bell.mesh: return false
	for title: String in RivalBody.SKINNED:
		var a := first.skel.get_node(title) as MeshInstance3D
		var b := other.skel.get_node(title) as MeshInstance3D
		if a.mesh != b.mesh or a.material_override == b.material_override: return false
	for k in 2:
		if first._eyes[k].mesh != other._eyes[k].mesh or first._eye_mats[k] == other._eye_mats[k]: return false
	for key: String in ["strands", "tufts"]:
		if first.coat.material_override.get_shader_parameter(key) != other.coat.material_override.get_shader_parameter(key): return false
	return true


func _mesh_memory(label: String) -> void:
	await wait(10)     # let the renderer retire buffers from earlier frames
	print("  ", label, " buffers ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED),
		" textures ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED))


## Run with --mods=core,cat --only=meshes to isolate the two extra bodies.
func _meshes() -> void:
	var first := RivalBody.first()
	var mode := cat.process_mode
	cat.process_mode = Node.PROCESS_MODE_DISABLED
	look(first.global_position + Vector3(0.0, 0.3, -1.4), first.global_position + Vector3.UP * 0.2)
	await _mesh_memory("player")
	var t := Time.get_ticks_usec()
	var maple_cat := GardenRivals.make(World.stage, 0, first.global_position + Vector3.RIGHT * 0.4, false)
	maple_cat.ground = Callable()
	print("  maple make us ", Time.get_ticks_usec() - t)
	expect(not maple_cat.is_on and _bound(maple_cat.body, false), "the window cat starts without skinning buffers")
	await _mesh_memory("hidden Maple")
	t = Time.get_ticks_usec()
	var copy := SecondCat.make(World.stage, &"smokey", NineLives.LAYER)
	copy.put(first.global_position - Vector3.RIGHT * 0.4, 0.0)
	print("  copy make us ", Time.get_ticks_usec() - t)
	await wait(3)
	copy.release()
	await _mesh_memory("plus pooled copy")
	expect(_bound(copy.body, false) and _bound(first, true), "returning a cat unbinds only that cat")
	expect(_shared_meshes(first, maple_cat.body) and _shared_meshes(first, copy.body) and _shared_meshes(maple_cat.body, copy.body),
		"all meshes and fur volumes are shared, but skeletons and materials are separate")

	t = Time.get_ticks_usec()
	maple_cat.body.bind_meshes(true)
	maple_cat.set_active(true)
	print("  rebind us ", Time.get_ticks_usec() - t)
	for i in 4:
		await wait()
		print("  show frame ", i, " us ", Time.get_ticks_usec() - t)
		t = Time.get_ticks_usec()
	await _mesh_memory("Maple active")
	maple_cat.set_active(false)
	expect(_bound(maple_cat.body, true), "a brief pause behind a wall keeps the bindings")
	maple_cat.set_active(true)
	# Simulate the stand-in player for just this synchronous build.
	cat.remove_meta("body")
	t = Time.get_ticks_usec()
	var other := SecondCat.make(World.stage, &"garden")
	cat.set_meta("body", first)
	print("  fallback make us ", Time.get_ticks_usec() - t)
	await _mesh_memory("plus fallback")
	expect(_shared_meshes(first, other.body), "even without the player to copy, the geometry is reused")
	other.free()
	t = Time.get_ticks_usec()
	var next := SecondCat.make(World.stage, &"smokey", 1 << 15)
	print("  borrow us ", Time.get_ticks_usec() - t)
	expect(next == copy and _bound(next.body, true) and next.body.coat.layers == 1 << 15, "a pooled cat is bound on its new layer immediately")
	next.apply_pose(SecondCat.snapshot(first))
	var jaw := first.skel.find_bone("jaw")
	var before := first.skel.get_bone_pose(jaw)
	next.body.jaw = 0.8
	next.body.wet = 0.7
	next.body.pupil = 0.9
	next.body._process(0.0)
	expect(first.skel.get_bone_pose(jaw) == before and next.body.skel.get_bone_pose(jaw) != before
		and is_equal_approx(next.body.coat.material_override.get_shader_parameter("wet"), 0.7)
		and is_equal_approx(first.coat.material_override.get_shader_parameter("wet"), first.wet)
		and is_equal_approx(next.body._eye_mats[0].get_shader_parameter("pupil"), 0.9)
		and is_equal_approx(first._eye_mats[0].get_shader_parameter("pupil"), first.pupil), "jaw, wet fur and pupils stay independent")
	next.free()
	maple_cat.park()
	expect(_bound(maple_cat.body, false) and _bound(first, true), "Maple releases the buffers between visits")
	maple_cat.free()
	await _mesh_memory("player alone")
	cat.process_mode = mode
	game_view()


# =====================================================================  round the house

## The lane touches nothing, and the cat really gets from window to window, over the fences, on the snow and with paws that hold. Also when nobody looks.
func _path() -> void:
	var things: Array = []                             # [place, radius]
	var bushes := (World.house.garden.get_node("Bushes") as MultiMeshInstance3D).multimesh
	for i in bushes.instance_count:
		var x := bushes.get_instance_transform(i)
		things.append([Vector2(x.origin.x, x.origin.z), 0.46 * x.basis.x.length()])
	for t: Array in Garden.BARE_SPOTS: things.append([Vector2(t[0].x, t[0].z), 0.24 * float(t[2])])
	things.append([Vector2(Garden.FEEDER.x, Garden.FEEDER.z), 0.25])
	var walls := Plan.BOUNDS.grow(Plan.OUTER)
	var deck := Rect2(Porch.X0, Porch.Z0, Porch.X1 - Porch.X0 + 1.25, Porch.Z1 - Porch.Z0)          # with the ramp
	var step := Rect2(0.6, 5.3, 1.6, 1.7)
	var ways := {}
	for a in RivalWay.WINDOWS:
		ways["fence to %s" % a] = RivalWay.from_fence(a)
		for b in RivalWay.WINDOWS: if a != b: ways["%s to %s" % [a, b]] = RivalWay.between(a, b)
	var tight := INF
	var where := ""
	var longest := 0.0
	for n: String in ways:
		var w: Array[Dictionary] = ways[n]
		longest = maxf(longest, RivalWay.length(w))
		for i in range(1, w.size()):
			if w[i].hop: continue
			for k in 21:
				var q := (w[i - 1].to as Vector3).lerp(w[i].to, k / 20.0)
				var p := Vector2(q.x, q.z)
				var room := INF
				for t: Array in things: room = minf(room, p.distance_to(t[0]) - float(t[1]))
				if walls.has_point(p) or deck.has_point(p) or step.has_point(p) or absf(p.y - Porch.Z0) < 0.12: room = -1.0
				if room < tight:
					tight = room
					where = "%s at %.1f, %.1f" % [n, p.x, p.y]
	expect(tight > 0.12, "%d ways are free, the longest has %.0f m. The narrowest place leaves %.2f m (%s)" % [ways.size(), longest, tight, where])
	var m := WindowCat.new()
	World.stage.add_child(m)
	expect(not m.is_here() and not m.c.is_visible_in_tree() and not m.can_process() or not m.is_processing(), "nobody is there, and there is no script")
	# seen from the garden: every step is a real one
	look(Vector3(0.0, 3.0, 13.0), Vector3(0, 0, 5.0))
	var came := [&""]
	m.there.connect(func(w: StringName) -> void: came[0] = w)
	for way: Array in [[&"", &"living_south", 9.0], [&"living_south", &"bedroom_south", 7.0], [&"bedroom_south", &"office_east", 8.0], [&"office_east", &"kitchen_west", 10.0], [&"kitchen_west", &"living_west", 6.0], [&"living_west", &"living_south", 8.0]]:
		came[0] = &""
		if way[0] == &"": m.come(way[1], way[2])
		else: m.run(way[1], way[2])
		var t0 := clock
		var off := 0.0
		var slips := 0
		var steps := 0
		var was := {}
		var cost := 0
		var n := 0
		while came[0] == &"" and clock - t0 < 25.0:
			await get_tree().process_frame
			if m.c.cat.mode == Cat.Mode.GROUND: off = maxf(off, absf(m.c.at.y - RivalWay.floor_at(m.c.at.x, m.c.at.z)))
			cost += m.cost_usec + m.c.cost_usec
			n += 1
			for i in 4:
				var p := m.c.motion.paws.at[i]
				if m.c.motion.paws.state[i] == CatMotionPaws.DOWN and was.has(i) and n > 3:          # before that the paws have no place yet
					steps += 1
					if p.distance_to(was[i]) > 0.012: slips += 1
				if m.c.motion.paws.state[i] == CatMotionPaws.DOWN: was[i] = p
				else: was.erase(i)
		var spot := RivalWay.spot(way[1])
		var took := clock - t0
		expect(came[0] == way[1] and m.at().distance_to(spot.origin) < 0.02 and absf(took - float(way[2])) < 3.0, "it comes to %s in %.1f s instead of %.1f, %.2f m high (walks at most %.0f mm above the snow, %d of %d steps slide, %d usec)" % [way[1], took, way[2], spot.origin.y - RivalWay.foot(way[1]).y, off * 1000.0, slips, steps, cost / maxi(n, 1)])
		await duration(0.8)
		expect(m.c.motion.title == &"sit" and absf(angle_difference(m.c.yaw, spot.basis.get_euler().y)) < 0.3, "and sits there with its face to the room")
	var gap := 0.0
	for i in range(1, mini(m.tracks.count, SnowTracks.MOST)): gap = maxf(gap, m.tracks.multimesh.get_instance_transform(i).origin.distance_to(m.tracks.multimesh.get_instance_transform(i - 1).origin))
	expect(m.tracks.count > 100 and gap < 2.2, "%d prints lead round the house, with no gap wider than a jump (%.2f m)" % [m.tracks.count, gap])
	# it falls off, and goes home
	var up := [false]
	m.up_again.connect(func() -> void: up[0] = true)
	m.tumble(true)
	expect(await until(func() -> bool: return up[0], 5.0) and m.at().distance_to(RivalWay.foot(&"living_south")) < 0.1, "thrown off it lies in the snow and gets up")
	var home := [false]
	m.gone.connect(func() -> void: home[0] = true)
	m.leave(7.0)
	expect(await until(func() -> bool: return home[0], 14.0) and not m.is_here() and not m.is_processing() and not m.c.can_process(), "then it goes home over the fence, and everything sleeps")
	# from inside, where nobody sees it: no body works, and it is as punctual
	look(Vector3(1.6, 1.0, -3.6), Vector3(1.6, 0.8, 0.0))
	came[0] = &""
	m.come(&"living_south", 6.0)
	var t1 := clock
	var ran := 0
	while came[0] == &"" and clock - t1 < 12.0:
		await get_tree().process_frame
		if m.c.can_process(): ran += 1
	expect(came[0] == &"living_south" and absf(clock - t1 - 6.0) < 0.3 and ran == 0, "from the bathroom nobody sees it: it comes after %.1f s, and its body has worked in %d pictures" % [clock - t1, ran])
	game_view()
	m.queue_free()


# =====================================================================  the five windows from inside

## Smokey gets up to each sill with its own jumps, the game knows that it is there, and Maple is in the picture of the player: beside Smokey, not behind the post.
const FLOOR := {&"living_south": Vector3(-1.0, 0, 3.6), &"bedroom_south": Vector3(4.9, 0, 4.1), &"office_east": Vector3(5.5, 0, -2.5), &"kitchen_west": Vector3(-6.2, 0, -1.75), &"living_west": Vector3(-5.5, 0, 0.7)}

func _up(w: StringName) -> int:
	cat.teleport(FLOOR[w], RivalWay.spot(w).basis.get_euler().y + PI)
	await bot.ticks(20)
	var sill := RivalWay.before(w, -0.03, float(Plan.OPENINGS[w].sill) + 0.03)
	for n in 5:
		if RivalWay.is_at(w, cat.global_position): return n
		await bot.look_at(sill + Vector3.UP * 0.03)
		await bot.jump(3.0)
		await bot.ticks(10)
	return -1


func _sills() -> void:
	var d := WindowDuel.now
	if not expect(d != null and not d.is_on() and not d.is_physics_processing(), "the duel is registered and sleeps"): return
	expect(_shared_meshes(RivalBody.first(), d.maple.c.body) and _bound(d.maple.c.body, false), "Maple waits with shared meshes and no skinning buffers")
	game_view()
	for w in RivalWay.WINDOWS:
		var jumps := await _up(w)
		expect(jumps >= 0, "%s: up on the sill with %d jumps (%s)" % [w, jumps, cat.global_position.snappedf(0.01)])
		if jumps < 0: cat.teleport(RivalWay.before(w, -0.03, float(Plan.OPENINGS[w].sill) + 0.03), RivalWay.spot(w).basis.get_euler().y + PI)
		d.maple.come(w, 5.0)
		expect(_bound(d.maple.c.body, true), "Maple is bound before coming into view")
		var end := clock + 14.0
		while not d.maple.is_settled() and clock < end:
			d.maple.sit_beside(cat)
			await get_tree().physics_frame
		await bot.look(RivalWay.spot(w).basis.get_euler().y + PI, CatCamera.RESTING)
		for i in 90:
			d.maple.sit_beside(cat)
			await get_tree().physics_frame
		await until(func() -> bool: return d.maple.is_settled(), 3.0)
		await duration(0.6)
		# from the eye of the player to its face there is only glass, and Smokey is not in the way
		var eye := World.cam.global_position
		var face: Vector3 = d.maple.c.motion.head_at() * d.maple.c.big
		var hit := cat.ray(eye, face, World.SOLID)
		var free: bool = hit.is_empty() or String(hit.collider.name).begins_with("Glass")
		var a := (face - eye).normalized()
		var worst := INF
		for p: Vector3 in (World.cam as CatCamera).places(): worst = minf(worst, rad_to_deg(a.angle_to((p - eye).normalized())))
		expect(free and d.maple.shown, "     the player sees its face through the glass (%s)" % ("free" if free else String(hit.collider.name)))
		expect(worst > 2.5 or eye.distance_to(face) < 0.9, "     and Smokey does not hide it: %.1f degrees beside, seat %.2f" % [worst, d.maple.seat])
		var nose := RivalWay.local(w, d.maple.c.nose())
		expect(nose.z < -0.17, "     its nose stays outside: %.0f mm before the pane" % ((-0.165 - nose.z) * 1000.0))
		if World.args.has("film"): await snap("rival_eye_%s" % w)
		d.maple.vanish()
		expect(_bound(d.maple.c.body, false), "leaving the window releases the buffers")


# =====================================================================  the duel

func _sit_at(w: StringName) -> void:
	cat.teleport(RivalWay.before(w, -0.03, float(Plan.OPENINGS[w].sill) + 0.03), RivalWay.spot(w).basis.get_euler().y + PI)
	await bot.ticks(12)


## Plays a contest with the keys, as somebody who looks at the cat and not at the numbers: 0.3 s after something begins, the key is down. good: false makes the wrong thing.
func _fight(d: WindowDuel, good := true, seconds := 40.0) -> void:
	hold("stalk")
	var act := -1
	var since := 0.0
	var end := clock + seconds
	var done := false
	while d.phase == WindowDuel.CONTEST and clock < end:
		if d.stare.act != act or d.stare._a < since:
			act = d.stare.act
			done = false
		since = d.stare._a
		if not done and since > (0.30 if act != StareDown.SLAP else d.stare._tell - 0.12) and act != StareDown.STARE:
			done = true
			if good: press("paw" if act in [StareDown.SLAP, StareDown.BLINK] else "meow", 0.07)
		await get_tree().physics_frame
	release("stalk")


func _phase(d: WindowDuel, what: int, seconds: float) -> bool: return await until(func() -> bool: return d.phase == what, seconds)


## Three meows, a contest that is won with the keys, two windows where Smokey is first: the house is mine.
func _duel() -> void:
	var d := WindowDuel.now
	game_view()
	World.clock.set_time(11.0)
	d.unpack({})
	await _sit_at(&"living_south")
	for i in 3:
		await press("meow", 0.05)
		await duration(0.5)
	human.mind.has_day = false
	expect(await _phase(d, WindowDuel.COMES, 4.0) and d.maple.window == &"living_south", "three meows at the window call it")
	var t := clock
	expect(await _phase(d, WindowDuel.WAITS, 12.0), "it comes through the snow in %.1f s" % (clock - t))
	d._robin = true                                     # Robin has a part of its own
	var cam := World.cam as CatCamera
	var guide := cam.guide
	expect(await _phase(d, WindowDuel.CONTEST, 5.0), "nose to nose it begins")
	var t0 := clock
	var cost := 0
	var worst := 0
	var before := d.stare.hers
	await duration(0.5)
	expect(d.stare.hers >= before - 0.001, "it does not lose its nerve because somebody is there")
	await duration(0.5)
	expect(d.stare.view.much > 0.99 and cam.global_position.distance_to(cat.global_position) < 0.95 and cam.fov < 50.0, "the eye leans over the shoulder of Smokey (%.2f m away)" % cam.global_position.distance_to(cat.global_position))
	await _fight(d)
	expect(d.mine == 1 and d.theirs == 0, "stare, slap and hiss at the right time win the window in %.1f s, %d high fives" % [clock - t0, d.stare.fives])
	expect(clock - t0 > 5.0 and clock - t0 < 30.0, "that is not over at once, and not endless")
	expect(cat.attention == null and cat.wanted_look("puff") < 0.0, "Smokey has its own face back")
	await duration(0.7)
	expect(d.stare.view.much == 0.0 and cam.guide == guide, "and the player the usual view")
	expect(RivalWay.is_at(&"living_south", cat.global_position), "and is still on the sill, nobody has pounced at the pane")
	# the race: Smokey is first
	for w: StringName in [&"bedroom_south", &"office_east"]:
		if not expect(await until(func() -> bool: return d.maple.doing == WindowCat.RUNS and d.maple.window == w, 6.0), "it runs to %s" % w): return
		var had := d.mine
		await _sit_at(w)
		var t1 := clock
		while d.mine == had and clock - t1 < 16.0:
			cost += d.cost_usec + d.maple.cost_usec + (d.maple.c.cost_usec if d.maple.shown else 0)
			worst = maxi(worst, d.cost_usec + d.maple.cost_usec)
			await get_tree().process_frame
		expect(d.mine == had + 1, "Smokey sits there first, after %.1f s it comes and gets a fright" % (clock - t1))
		expect(await until(func() -> bool: return d.maple.doing in [WindowCat.FALLEN, WindowCat.LEAVES], 2.0), "it falls into the snow")
	expect(d.wins == 1 and tricks.count(&"duel") == 1 and d.won and d.day == World.clock.day, "three windows: the house is mine, and it counts once")
	expect(await _phase(d, WindowDuel.NONE, 25.0) and not d.maple.is_here() and not d.is_physics_processing() and not d.maple.is_processing(), "it goes home, and everything sleeps")
	await _sit_at(&"living_south")
	for i in 3:
		await press("meow", 0.05)
		await duration(0.5)
	await duration(3.0)
	expect(d.phase == WindowDuel.NONE, "today it does not come again")
	# a life that does nothing
	d.unpack({"day": 0, "wins": 3})
	expect(d.wins == 3 and not d.won, "a saved life is read")
	d.visit(&"living_south", 4.0)
	d._robin = true                                     # nobody helps
	expect(await _phase(d, WindowDuel.CONTEST, 14.0), "it comes by itself")
	t0 = clock
	await _fight(d, false)
	expect(d.theirs == 1 and d.mine == 0, "who only stares and never answers loses the window in %.0f s (%d - %d)" % [clock - t0, d.mine, d.theirs])
	cat.teleport(Vector3(-3.0, 0, 2.5), 0.0)
	var t2 := clock
	expect(await _phase(d, WindowDuel.LEAVES, 60.0) and d.theirs == 3 and d.losses == 1 and not d.won, "who stays away loses the house in %.0f s" % (clock - t2))
	await _phase(d, WindowDuel.NONE, 25.0)
	# whoever turns away has looked away
	d.unpack({})
	await _sit_at(&"living_south")
	d.visit(&"living_south", 4.0)
	await _phase(d, WindowDuel.CONTEST, 14.0)
	cat.teleport(Vector3(-3.0, 0, 2.5), 0.0)
	expect(await until(func() -> bool: return d.theirs == 1, 3.0), "who walks away has looked away")
	d.end()
	d.end()
	expect(not d.is_on() and not d.maple.is_here() and not d.is_physics_processing() and cam.guide == guide, "ended twice, nothing is left")
	# whoever gets sick of cameras that move keeps the usual view
	var shake: float = Cfg.v("video/shake")
	Cfg.put("video/shake", 0.0)
	d.unpack({})
	await _sit_at(&"living_south")
	d.visit(&"living_south", 3.0)
	await _phase(d, WindowDuel.CONTEST, 14.0)
	await duration(1.0)
	expect(d.stare.view.much == 0.0 and cam.guide == guide, "with \"camera shake\" 0 the eye stays where it is")
	Cfg.put("video/shake", shake)
	d.end()


## A real run through the house with the keys, from sill to sill: is the time fair? The ways are those of Robin's map.
func _race() -> void:
	game_view()
	human.mind.has_day = false
	human.mind._cancel()
	human.teleport(Vector3(1.4, 0, 4.0), 0.0)
	for k in RivalWay.WINDOWS.size():
		var a := RivalWay.WINDOWS[k]
		var b := RivalWay.WINDOWS[(k + 1) % RivalWay.WINDOWS.size()]
		await _sit_at(a)
		await bot.look(RivalWay.spot(a).basis.get_euler().y + PI)
		var t := clock
		var from: Vector3 = FLOOR[a]
		var to: Vector3 = FLOOR[b]
		var r: Variant = human.map.way(human.map.near(from, 1.6), human.map.near(to, 1.6))
		await bot.go(from, 0.3, true, 6.0)
		for p: Vector3 in r.points: await bot.go(p, 0.35, true, 5.0)
		await bot.go(to, 0.2, true, 5.0)
		var run := clock - t
		var sill := RivalWay.before(b, -0.03, float(Plan.OPENINGS[b].sill) + 0.03)
		for n in 5:
			if RivalWay.is_at(b, cat.global_position): break
			await bot.look_at(sill + Vector3.UP * 0.03)
			await bot.jump(3.0)
		var took := clock - t
		expect(RivalWay.is_at(b, cat.global_position), "%s to %s: %.1f s on foot, on the sill after %.1f s. Maple needs %.1f s" % [a, b, run, took, WindowDuel.RUN[a]])


## The other ends: a flop, a thunder meow, the door to the garden, a pause and the title.
func _peace() -> void:
	var d := WindowDuel.now
	game_view()
	d.unpack({})
	await _sit_at(&"living_south")
	d.visit(&"living_south", 4.0)
	expect(await _phase(d, WindowDuel.CONTEST, 14.0), "it is there")
	cat.flop()
	expect(await _phase(d, WindowDuel.TRUCE, 2.0) and d.truces == 1 and tricks.has(&"truce"), "a flop is peace")
	await duration(5.0)
	expect(d.maple.c.motion.title == &"loaf" and d.maple.c.motion.mood_happy > 0.9, "it makes itself comfortable (%s)" % d.maple.c.motion.title)
	cat.stunt.rise()
	await duration(1.5)
	cat.teleport(Vector3(-3.0, 0, 2.5), 0.0)
	expect(await _phase(d, WindowDuel.LEAVES, 10.0), "when nobody is there any more it goes")
	d.end()
	# snow from above
	d.unpack({})
	await _sit_at(&"kitchen_west")
	d.visit(&"kitchen_west", 4.0)
	await _phase(d, WindowDuel.CONTEST, 14.0)
	Bus.cat_meowed.emit(&"thunder", cat.global_position)
	expect(d.mine == 1, "a thunder meow wins the window")
	expect(await until(func() -> bool: return d.maple.c.body.powder > 0.9, 2.0) and tricks.has(&"avalanche"), "the snow of the window lies on its head")
	expect(await _phase(d, WindowDuel.RACE, 1.0) and await until(func() -> bool: return d.maple.window == &"living_west", 6.0), "and it runs on from the snow")
	# out into the garden: there is only one Maple
	cat.teleport(Vector3(0.2, World.house.garden.snow_level(0.2, 9.5) + 0.02, 9.5), PI)
	var both := [0]
	var lawn := WindowDuel.lawn()
	var last := Last.new()                             # after everybody has had its turn in this picture
	last.each = func() -> void: if lawn and lawn.rival and d.maple.is_here(): both[0] += 1
	add_child(last)
	await duration(1.5)
	last.queue_free()
	expect(lawn != null and lawn.rival != null and both[0] == 0 and not d.is_on(), "in the garden Maple is on the lawn and nowhere else (%d pictures with two)" % both[0])
	expect(not d.may_come(), "and does not come to a window meanwhile")
	cat.teleport(Vector3(-3.0, 0, 2.5), 0.0)
	await duration(0.5)
	# everything ends in the same picture
	for why: StringName in [&"carried", &"title"]:
		d.unpack({})
		d.visit(&"living_south", 3.0)
		await duration(1.0)
		Bus.spells_end.emit(why)
		Bus.spells_end.emit(why)
		expect(not d.is_on() and not d.maple.is_here() and not d.maple.c.can_process(), "%s: it is gone at once" % why)


# =====================================================================  the choir

func lights() -> float: return float((World.house.garden._window_mat as ShaderMaterial).get_shader_parameter("lights"))


func _meow_times(n: int, gap := 0.35) -> void:
	for i in n:
		await press("meow", 0.05)
		await duration(gap)


## Four meows on a sill, five voices, one conductor. Nothing of it is left afterwards.
func _choir() -> void:
	var c := Choir.now
	var d := WindowDuel.now
	if not expect(c != null and not c.is_on() and not c.is_processing(), "the choir is registered and sleeps"): return
	game_view()
	d.unpack({})
	World.clock.set_time(11.0)
	World.clock.running = false
	await duration(0.3)
	var before := lights()
	cat.teleport(Vector3(-3.0, 0, 2.5), 0.0)
	await bot.ticks(20)
	await _meow_times(5)
	expect(not c.is_on(), "in the middle of the room nobody answers")
	await duration(6.5)
	await _sit_at(&"living_south")
	var glass := Props.make(&"glass", Transform3D(Basis.IDENTITY, Vector3(-1.45, 0.46, 4.62)))
	var heard := [0]
	var count := func(_k: StringName, _p: Vector3) -> void: heard[0] += 1
	Bus.cat_meowed.connect(count)
	await _meow_times(4)
	expect(c.is_on() and c.window == &"living_south" and d.phase != WindowDuel.CONTEST, "four meows on the sill wake the choir")
	# alone it drags, and it takes about two minutes
	var beats := 0.0
	for n in Choir.NOTES: beats += Choir.SONG[n % Choir.SONG.size()][1]
	var whole := beats * Choir.BEAT * Choir.DRAG
	expect(whole > 90.0 and whole < 130.0, "without a conductor the song takes %.0f s" % whole)
	expect(await until(func() -> bool: return c.i >= 4, 14.0), "they begin by themselves")
	var i := c.i
	await _meow_times(12, 0.45)
	expect(c.i - i >= 11 and c.beats >= 11, "every meow is a beat: %d notes with 12 meows" % (c.i - i))
	expect(lights() > before + 0.3, "windows of the neighbours light up: %.2f, before %.2f" % [lights(), before])
	Bus.hour_passed.emit(11, World.clock.day)
	await wait(2)
	expect(lights() > before + 0.3, "and a new hour does not put them out")
	expect(c._rings > 0, "a glass in the room rings (%d times)" % c._rings)
	expect(await until(func() -> bool: return d.sings(), 14.0) and d.maple.is_settled(), "Maple has come, sits at the pane and sings along")
	var open := 0.0
	for k in 40:
		open = maxf(open, d.maple.c.body.jaw)
		await get_tree().physics_frame
	await _meow_times(3, 0.4)
	open = maxf(open, d.maple.c.body.jaw)
	expect(open > 0.15, "with an open mouth (%.2f)" % open)
	var most := 0
	var cost := 0
	while c.stage == Choir.SINGS and c.i < Choir.NOTES - 1:
		press("meow", 0.03)
		for k in 15:
			await get_tree().physics_frame
			most = maxi(most, c._late.size())
			cost = maxi(cost, c.cost_usec)
	expect(most == Choir.VOICES.size(), "%d voices come in with one beat, %d usec at most" % [most, cost])
	expect(await until(func() -> bool: return c.stage == Choir.STOPS, 6.0) and tricks.count(&"choir") == 1 and c.sung == 1, "a snowball ends it, and there is applause")
	expect(await until(func() -> bool: return not c.is_on(), 6.0) and not c.is_processing(), "then it is quiet")
	expect(absf(lights() - before) < 0.001, "the neighbours have gone back to bed (%.2f)" % lights())
	expect(heard[0] > 30 and await until(func() -> bool: return d.phase == WindowDuel.NONE, 20.0), "and Maple goes home")
	Bus.cat_meowed.disconnect(count)
	# it falls apart without anybody, and ends at once when it has to
	await _sit_at(&"living_south")
	await duration(7.0)
	await _meow_times(4)
	expect(c.is_on(), "it can be woken again")
	cat.teleport(Vector3(-3.0, 0, 2.5), 0.0)
	expect(await until(func() -> bool: return not c.is_on(), Choir.LOST + 8.0) and c.sung == 1, "when Smokey goes away they lose heart")
	d.end()
	c.start(&"kitchen_west")
	await duration(2.0)
	Bus.spells_end.emit(&"carried")
	Bus.spells_end.emit(&"carried")
	expect(not c.is_on() and not d.is_on() and absf(lights() - before) < 0.001, "and it ends in the same picture")
	if is_instance_valid(glass): glass.queue_free()
	World.clock.running = true


# =====================================================================  Robin

## Robin has nothing in mind from the part before. day: they do what the plan of the day says, else they only answer.
func _free_robin(day := false) -> void:
	human.mind.has_day = day
	human.mind._wants.clear()
	human.mind._cancel()
	human.sleep(false)


func _mind_until(test: Callable, seconds: float) -> bool: return await until(test, seconds)


## Robin runs after it from window to window, and the pillow goes round the ears and comes off again.
func _robin() -> void:
	var d := WindowDuel.now
	var c := Choir.now
	game_view()
	World.clock.set_time(11.0)
	_free_robin()
	human.teleport(Vector3(-4.6, 0, 0.6), 0.0)
	d.unpack({})
	await duration(0.5)
	await _sit_at(&"living_south")
	d.visit(&"living_south", 3.0)
	await _phase(d, WindowDuel.WAITS, 14.0)
	_free_robin()
	expect(await _phase(d, WindowDuel.CONTEST, 14.0), "it is there")
	expect(await _mind_until(func() -> bool: return human.mind.scene != null and human.mind.scene.id == &"rival_shoo", 6.0), "Robin has seen it")
	d.stare._next = 99.0                                # Maple only stares, and Smokey, too
	hold("stalk")
	var t := clock
	var her := 1.0
	var jump := 0.0
	while clock - t < 14.0 and jump < 0.2:
		await get_tree().physics_frame
		jump = her - d.stare.hers
		her = d.stare.hers
	release("stalk")
	var far := Vector2(human.global_position.x, human.global_position.z).distance_to(Vector2(-1.0, 4.6))
	expect(jump > 0.2 and d.phase == WindowDuel.CONTEST and far < 1.6, "Robin comes to the window in %.1f s and claps: Maple winces, and the contest goes on (Robin is %.1f m away)" % [clock - t, far])
	d.stare.hers = 0.0
	expect(await until(func() -> bool: return d.maple.doing == WindowCat.RUNS, 4.0), "it has lost and runs on")
	cat.teleport(Vector3(-3.0, 0, 2.5), 0.0)
	var score := []
	Bus.human_reacted.connect(func(kind: StringName, _a: Node) -> void: if kind == &"shoo": score.append([d.maple.window, d.mine]))
	expect(await until(func() -> bool: return human.mind.scene == null, 80.0) and said.size() > 1, "Robin runs after it and gives up: %s" % " | ".join(said.slice(0, 9)))
	expect(d.mine <= 2 and d.theirs >= 1, "Robin wins at most one window for Smokey, the others are lost (%d - %d)" % [d.mine, d.theirs])
	expect(human.motion.plays.title == &"", "nobody claps any more")
	d.end()
	# the pillow
	_free_robin()
	c.start(&"living_south")
	c._t = 14.0
	expect(await until(func() -> bool: return human.mind.scene != null and human.mind.scene.id == &"choir_please", 4.0), "the singing calls Robin")
	expect(await until(func() -> bool: return human.body.skel.find_child("EarPillow", true, false) != null, 4.0), "with a pillow")
	await duration(1.6)
	var head := human.motion.head_at()
	var hands := []
	for i in 2: hands.append((human.global_transform * human.motion.rig.grip(i)).distance_to(head))
	expect(hands[0] < 0.34 and hands[1] < 0.34, "both hands press it to the ears (%.2f and %.2f m from the head)" % hands)
	t = clock
	var lines := said.size()
	expect(await until(func() -> bool: return human.global_position.distance_to(Vector3(-1.0, 0, 4.6)) < 1.9, 30.0), "and comes to the window with it in %.1f s" % (clock - t))
	expect(await until(func() -> bool: return said.size() > lines, 6.0), "\"%s\"" % said[-1])
	c._stop(false)
	expect(await until(func() -> bool: return human.mind.scene == null and human.body.skel.find_child("EarPillow", true, false) == null, 24.0), "when it is quiet the pillow comes off")
	# broken off in the middle
	c.start(&"living_south")
	c._t = 14.0
	await until(func() -> bool: return human.body.skel.find_child("EarPillow", true, false) != null, 6.0)
	human.mind.want(&"choir_please", HumanMind.PRATFALL, null, 0.0)
	human.mind._cancel()
	await duration(0.3)
	expect(human.body.skel.find_child("EarPillow", true, false) == null, "and also when somebody calls Robin away")
	c.end()
	human.mind.has_day = true


## Three in the morning. Robin sleeps, the street is dark.
func _night() -> void:
	var d := WindowDuel.now
	var c := Choir.now
	game_view()
	d.unpack({})
	for side: String in ["l", "r"]: if human.held(side): human.drop(side)          # with a mug in the hand Robin sits on the edge of the bed all night (open_faults, G12)
	_free_robin(true)
	World.clock.set_time(3.0)
	var mind := human.mind
	var t := clock
	if not expect(await until(func() -> bool: return mind.acts.asleep() and human.motion.posture == &"lie", 150.0), "Robin sleeps after %.0f s (%s, %s)" % [clock - t, mind.scene.id if mind.scene else &"nothing", human.motion.posture]): return
	await duration(1.0)
	expect(lights() < 0.1, "the street is dark (%.2f)" % lights())
	d.by_itself = true
	d._hours(3, World.clock.day)
	expect(not d.is_on(), "Maple does not come by itself at night")
	await _sit_at(&"bedroom_south")
	await _meow_times(4)
	expect(c.is_on(), "the choir sings at any hour")
	expect(await until(func() -> bool: return not mind.acts.asleep() and mind.scene != null and mind.scene.id == &"choir_please", 30.0), "it gets Robin out of bed")
	expect(await until(func() -> bool: return human.body.skel.find_child("EarPillow", true, false) != null, 12.0), "with a pillow")
	expect(await until(func() -> bool: return lights() > 0.4, 60.0), "one window after the other lights up (%.2f)" % lights())
	c.end()
	d.end()
	expect(lights() < 0.1, "then it is dark again")
	expect(await until(func() -> bool: return mind.acts.asleep() and human.motion.posture == &"lie", 90.0), "and Robin goes back to bed")
	# it can be called at night, too. A hungry Smokey meows by itself: that counts for nothing
	await duration(6.5)
	for i in 5: cat.meow()
	await duration(0.5)
	expect(not c.is_on() and not d.is_on() and d._calls.is_empty(), "meows of hunger call nobody")
	var sat := cat.global_position
	await _meow_times(3)
	expect(await until(func() -> bool: return d.phase in [WindowDuel.WAITS, WindowDuel.CONTEST], 16.0), "three meows call Maple at night (phase %d, Smokey %s was %s, mode %d, pose %s, choir %s)" % [d.phase, cat.global_position.snappedf(0.01), sat.snappedf(0.01), cat.mode, cat.pose, c.is_on()])
	d.end()


## The saved life, a pause, and a life that is opened in the middle of a duel.
func _save() -> void:
	var sim := World.sim as Sim
	var d := WindowDuel.now
	d.unpack({"day": 3, "won": true, "wins": 4, "losses": 2, "truces": 1, "sung": 5})
	var life: Dictionary = JSON.parse_string(JSON.stringify(sim._pack()))
	expect(Save.valid(life) and Save.fault(life.more.rival, Save.MORE.rival) == "", "it fits into the saved life: %s" % life.more.rival)
	d.unpack({})
	expect(d.wins == 0 and Choir.now.sung == 0 and not d.won, "a new life knows nothing")
	d.unpack(life.more.rival)
	expect(d.day == 3 and d.won and d.wins == 4 and d.losses == 2 and d.truces == 1 and Choir.now.sung == 5, "and it is all there again")
	d.unpack({})
	await _sit_at(&"living_south")
	d.visit(&"living_south", 3.0)
	await _phase(d, WindowDuel.CONTEST, 14.0)
	World.set_state(&"paused")
	await wait(5)
	World.set_state(&"playing")
	expect(d.phase == WindowDuel.CONTEST and d.maple.is_here(), "a pause only stops the clock")
	life = JSON.parse_string(JSON.stringify(sim._pack()))
	expect(Save.valid(life) and int(life.more.rival.day) == 0, "a duel that is not over is not in the saved life")
	sim._unpack(life)
	await wait(3)
	expect(not d.is_on() and not d.maple.is_here(), "and is gone when it is opened")
	# the day: once, at a good hour
	d.by_itself = true
	d._hour = 10
	cat.teleport(Vector3(4.5, 0, 2.9), 0.0)
	await bot.ticks(5)
	d._hours(9, World.clock.day)
	expect(not d.is_on(), "too early")
	d._hours(10, World.clock.day)
	expect(d.is_on() and d.maple.window == &"bedroom_south", "at its hour it comes to the window of the room where Smokey is")
	d.mine = 2
	await _phase(d, WindowDuel.WAITS, 14.0)
	d._to(WindowDuel.RACE)
	d._first()
	expect(d.won and d.day == World.clock.day, "the house is mine")
	d.end()
	d._hours(11, World.clock.day)
	expect(not d.is_on(), "once a day is enough")
	d.unpack({})


## Somebody plays both games badly: any key at any time, from sill to sill, on the floor, limp, in the garden, and everything breaks off in the middle. Afterwards nothing may be left. --seed=
func _wild() -> void:
	var d := WindowDuel.now
	var c := Choir.now
	var cam := World.cam as CatCamera
	game_view()
	World.clock.set_time(18.5)
	await duration(0.5)
	var guide := cam.guide
	var before := lights()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(World.arg("seed", "7"))
	var seen := {}
	var songs := 0
	var out := 0
	for round_ in 14:
		d.unpack({"wins": rng.randi_range(0, 6)})
		var w := RivalWay.WINDOWS[rng.randi() % 5]
		await _sit_at(w)
		c.by_itself = round_ % 2 == 0                   # else four meows in a row would make it a choir almost every time
		if rng.randf() < 0.6: d.visit(w if rng.randf() < 0.7 else RivalWay.WINDOWS[rng.randi() % 5], rng.randf_range(1.0, 5.0))
		var end := clock + rng.randf_range(6.0, 24.0)
		while clock < end:
			seen[d.phase] = int(seen.get(d.phase, 0)) + 1
			if c.is_on(): songs += 1
			if RivalWay.floor_at(d.maple.at().x, d.maple.at().z) > d.maple.at().y + 0.35: out += 1
			match rng.randi() % 14:
				0, 1, 2: press("meow", 0.04)
				3, 4, 5: press("paw", 0.05)
				6, 7: hold("stalk")
				8: release("stalk")
				9: if rng.randf() < 0.3: await _sit_at(d.maple.window if d.is_on() else RivalWay.WINDOWS[rng.randi() % 5])
				10: if rng.randf() < 0.15: cat.flop()
				11: if rng.randf() < 0.15: Bus.cat_meowed.emit(&"thunder", cat.global_position)
				12: if rng.randf() < 0.12: cat.teleport(Vector3(-3.0, 0, 2.5), 0.0)
				13: if rng.randf() < 0.08: cat.teleport(Vector3(0.2, World.house.garden.snow_level(0.2, 9.5) + 0.02, 9.5), PI)
			await duration(rng.randf_range(0.05, 0.4))
		release("stalk")
		if cat.mode == Cat.Mode.FLOP: cat.stunt.rise()
		match rng.randi() % 3:
			0: Bus.spells_end.emit(&"carried")
			1: d.unpack({})
			2:
				d.end()
				c.end()
		await bot.ticks(4)
		cat.teleport(Vector3(-3.0, 0, 2.5), 0.0)
		await bot.ticks(8)
		var rests := []
		if d.is_on() or d.is_physics_processing() or d.is_processing(): rests.append("duel")
		if d.maple.is_here() or d.maple.is_processing() or d.maple.c.can_process() or d.maple.c.is_visible_in_tree(): rests.append("Maple")
		if c.is_on() or c.is_processing(): rests.append("choir")
		if cat._looks.has(&"rival"): rests.append("the face of Smokey")
		if cat.attention is Node3D and d.maple.is_ancestor_of(cat.attention): rests.append("its eyes")
		if cam.guide != guide: rests.append("the camera")
		if absf(lights() - before) > 0.001: rests.append("the lights %.2f" % lights())
		if not rests.is_empty():
			expect(false, "round %d leaves %s" % [round_, ", ".join(rests)])
			return
	c.by_itself = true
	expect(true, "14 wild rounds leave nothing behind")
	expect(seen.size() >= 6 and songs > 0, "they have seen %d of %d states, and %d looks at the choir" % [seen.size(), WindowDuel.LEAVES + 1, songs])
	expect(out == 0, "Maple was never below the snow (%d)" % out)


# =====================================================================  review

func _review_maple(w: StringName, phase: int) -> void:
	var d := WindowDuel.now
	d.end()
	d.visit(w, 1.0)
	d.maple._at = RivalWay.spot(w).origin
	d.maple.doing = WindowCat.SITS
	d.maple._wake()
	d._to(phase)


func _review() -> void:
	var d := WindowDuel.now
	var c := Choir.now
	var cam := cat.camera
	var running := World.clock.running
	var visits := d.by_itself
	World.clock.running = false
	d.by_itself = false
	c.end()
	d.end()
	_free_robin()
	for side: String in ["l", "r"]: if human.held(side): human.drop(side)
	# 1: All eight windows can call Robin, including those outside the route.
	var places := true
	for w: StringName in Plan.OPENINGS:
		var o: Dictionary = Plan.OPENINGS[w]
		if o.kind != "window": continue
		var q := RivalWay.local(w, RivalWay.before(w, -0.5, 0.4))
		places = places and absf(q.z - 0.5) < 0.001 and absf(q.y - 0.4) < 0.001 and absf(q.x) < Shell.width(o) * 0.5
		if not RivalWay.ASIDE.has(w): places = places and absf(q.x) < 0.001
	expect(places, "review 1: Robin has a place before every choir window")
	# 2: The timeout includes the slow song, quiet, the last wait and thanks.
	var s := MindScene.new(human.mind, &"choir_please", HumanMind.REACT, c)
	s.over = true
	await RivalScenes.please(s)
	var longest := 0.7 - 15.0 + 3.0 + 9.0 + 5.0
	for i in Choir.NOTES: longest += float(Choir.SONG[i % Choir.SONG.size()][1]) * Choir.BEAT * Choir.DRAG
	expect(s.most > longest, "review 2: Robin can stay until the slowest song is over")
	# 3: Sleep lets visible Maple leave in every settled phase; carrying still clears it.
	var leaves := true
	for phase: int in [WindowDuel.WAITS, WindowDuel.CONTEST, WindowDuel.BREAK, WindowDuel.TRUCE, WindowDuel.SINGS]:
		_review_maple(&"living_south", phase)
		Bus.spells_end.emit(&"sleep")
		leaves = leaves and d.phase == WindowDuel.LEAVES and d.maple.shown and d.maple.doing == WindowCat.LEAVES
		Bus.spells_end.emit(&"carried")
		leaves = leaves and not d.is_on() and not d.maple.is_here()
	expect(leaves, "review 3: sleep gives Maple time to walk home, carrying clears it")
	await _review_handoff()
	_review_pillow()
	# 6: Both a normal result and cleanup consume the stare without a pounce.
	_review_maple(&"living_south", WindowDuel.CONTEST)
	cat.stalking = true
	cat.wiggle = 1.0
	d.stare._end(1, "It looked away!")
	var unstalked := not cat.stalking and cat.wiggle == 0.0
	cat.stalking = true
	cat.wiggle = 1.0
	d.end()
	expect(unstalked and not cat.stalking and cat.wiggle == 0.0, "review 6: the end of a stare cannot release a pounce")
	# 7: A contest cannot renew its camera guide through the cat's eyes.
	_review_maple(&"living_south", WindowDuel.CONTEST)
	var eyes := cam.eyes
	var guide := cam.guide
	var led := d.stare.view._led
	var shake: float = Cfg.v("video/shake")
	Cfg.put("video/shake", 1.0)
	cam.eyes = true
	d.stare.view.lead(d.maple.window, cat, d.maple.c)
	expect(cam.guide == guide and d.stare.view._led == led, "review 7: the cat's eyes do not acquire the shoulder view")
	cam.eyes = eyes
	Cfg.put("video/shake", shake)
	# 8: Inspect the look while Robin is still on the way to the window.
	human.teleport(Vector3(-4.6, 0, 0.6), 0.0)
	s = MindScene.new(human.mind, &"rival_shoo", HumanMind.REACT, d)
	RivalScenes.shoo(s)
	expect(is_same(human.motion.face.target, d.maple.c.body), "review 8: Robin looks at Maple's moving body on the way")
	s.over = true
	human.stop()
	human.look(null)
	# 9: Showing a back at the sill does not suspend either deadline.
	_review_maple(&"living_south", WindowDuel.WAITS)
	cat.teleport(RivalWay.before(&"living_south", -0.03, RivalWay.sill(&"living_south")), 0.0)
	cam.yaw = cat.yaw
	d._here = WindowDuel.CLAIM
	d._t = WindowDuel.PATIENCE + 0.1
	d._wait(0.01)
	var waited := d.phase == WindowDuel.LEAVES
	_review_maple(&"living_south", WindowDuel.WAITS)
	d.mine = 1
	d._here = WindowDuel.CLAIM
	d._t = WindowDuel.CLAIM + 0.1
	d._wait(0.01)
	expect(waited and d.phase == WindowDuel.BREAK and d.theirs == 1, "review 9: Maple leaves or claims the window while Smokey looks away")
	d.end()
	# 10: The two reachable boxes have solid tops just below their snow.
	var boards := true
	for w: StringName in [&"living_south", &"bedroom_south"]:
		var p := RivalWay.spot(w).origin
		var hit := cat.ray(p + Vector3.UP * 0.2, p - Vector3.UP * 0.2, World.L_WORLD)
		boards = boards and not hit.is_empty() and d.maple.is_ancestor_of(hit.collider) and absf(float(hit.position.y) - p.y) < 0.06
	expect(boards, "review 10: a jump from the garden finds both south window boxes")
	# 11: A snowball uses the choir's pane and leaves Maple's window alone.
	_review_maple(&"kitchen_west", WindowDuel.SINGS)
	c.start(&"kitchen_north")
	c._stop(true)
	var fog := d.maple._fog.back() as PaneFog
	var normal := Shell.frame(Plan.OPENINGS[&"kitchen_north"]).basis.z
	expect(d.maple.window == &"kitchen_west" and absf(fog.global_basis.z.normalized().dot(normal)) > 0.99, "review 11: the snowball lies on the choir's pane")
	c.end()
	d.end()
	_review_pause()
	await _review_papers()
	_review_clothes()
	_review_door()
	_review_can()
	_free_robin(true)
	d.by_itself = visits
	World.clock.running = running


func _review_handoff() -> void:
	var d := WindowDuel.now
	var g := WindowDuel.lawn()
	cat.teleport(Vector3(-3, 0, 2.5), 0.0)
	g._sleep(&"review")
	await wait(1)
	g._wake()
	var one := g.rival if String(g.rival.name).begins_with("Maple") else g.watcher
	var to := one.at
	var safe := true
	for p: Vector3 in [RivalWay.spot(&"office_east").origin, Vector3(-9.2, 0.2, 7.75)]:
		_review_maple(&"office_east", WindowDuel.WAITS)
		d.maple.c.put(p, 0.0)
		d._to_the_lawn()
		safe = safe and one.at.is_equal_approx(to) and not one.goes()
	for w: StringName in [&"living_south", &"bedroom_south"]:
		_review_maple(w, WindowDuel.WAITS)
		d._to_the_lawn()
		safe = safe and one.at.is_equal_approx(RivalWay.spot(w).origin)
		one.put(to, 0.0)
	var west := RivalWay.on_snow(Vector2(-8.5, 9.7))
	_review_maple(&"living_west", WindowDuel.WAITS)
	d.maple.c.put(west, 0.0)
	d._to_the_lawn()
	expect(safe and one._way.size() == 1 and one._way[0].is_equal_approx(to), "review 4: the lawn handoff avoids fences and porch without hiding south boxes")
	g._sleep(&"review")


func _review_pillow() -> void:
	var s := MindScene.new(human.mind, &"choir_please", HumanMind.REACT, Choir.now)
	var pillow := EarPillow.new()
	pillow.put_on(s)
	var arms := human.motion.arms
	arms.give(0, HumanMotionArms.PLAY, 0.1)
	var target := Vector3(1, 1, 1)
	human.reach("r", target)
	pillow.take_off()
	var kept: bool = arms.job[0] == HumanMotionArms.PLAY and arms.job[1] == HumanMotionArms.REACH and arms.target[1] == target
	pillow.free()
	pillow = EarPillow.new()
	pillow.put_on(s)
	pillow.take_off()
	expect(kept and arms.job[0] != HumanMotionArms.REACH and arms.job[1] != HumanMotionArms.REACH and arms.grip[0] < 0.0 and arms.grip[1] < 0.0, "review 5/39: the pillow preserves new arm jobs and returns empty hands to their pose")
	pillow.free()
	human.stop_play()


func _review_pause() -> void:
	var g := WindowDuel.lawn()
	g._wake()
	g.mine = 1
	g.theirs = 0
	g.phase = GardenDuel.Phase.POINT
	var rival := g.rival
	var watcher := g.watcher
	Bus.spells_end.emit(&"paused")
	expect(g.phase == GardenDuel.Phase.POINT and g.mine == 1 and g.theirs == 0 and is_same(g.rival, rival) and is_same(g.watcher, watcher) and not rival.is_queued_for_deletion(), "review 29: a pause preserves the lawn rivals, phase and score")
	g._sleep(&"review")


func _review_papers() -> void:
	var had_ui := World.args.has("ui")
	World.args["ui"] = ""
	var ui := World.ui as Ui
	var cue := DuelCue.new()
	cue.show("Hiss back!", "meow", "Me 1 - 0 Maple")
	var tally := WallTally.new()
	ui.root.add_child(tally)
	await wait(1)
	var below := cue._note.position.y >= 124.0
	var life := LifeSlip.new(9)
	ui.hud.add_child(life)
	await wait(1)
	below = below and cue._note.position.y >= 236.0
	life.free()
	tally.free()
	await wait(1)
	below = below and cue._note.position.y == 34.0
	cue.clear()
	expect(below and not ui.root.child_entered_tree.is_connected(cue._papers) and not ui.hud.child_entered_tree.is_connected(cue._papers), "review 31: existing cues make room for wall and life slips, then return their place and hooks")
	if not had_ui: World.args.erase("ui")


func _review_clothes() -> void:
	var original := Gifts._worn
	var worn := Charms.me.worn.duplicate()
	var hat := BoneAttachment3D.new()
	(cat.get_meta("body") as CatBody).skel.add_child(hat)
	hat.bone_name = "head"
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	hat.add_child(mesh)
	Gifts._worn = hat
	Charms.me.worn = [&"thunder"]
	var copy := SecondCat.make(World.stage, &"smokey", 1 << 15)
	var dressed := is_instance_valid(copy.body._hat) and copy.body._hat != hat and copy.body._hat.bone_name == "head"
	dressed = dressed and copy.body._hat.get_parent() == copy.body.skel and is_instance_valid(copy.body._pendants) and copy.body._pendants._hung.size() == 1
	for v: Node in copy.body.find_children("*", "VisualInstance3D", true, false): dressed = dressed and (v as VisualInstance3D).layers == (1 << 15)
	copy.release()
	dressed = dressed and not copy.body._pendants.can_process()
	Gifts._worn = null
	Charms.me.worn = []
	copy = SecondCat.make(World.stage, &"smokey", 1 << 15)
	expect(dressed and not is_instance_valid(copy.body._hat) and not is_instance_valid(copy.body._pendants) and is_instance_valid(hat), "review 34: copies wear hats and charms on their own layer, and pooled copies take them off")
	copy.release()
	Gifts._worn = original
	Charms.me.worn = worn
	hat.free()


func _review_door() -> void:
	var door := Porch.now.door
	door.shut_now()
	door._asked = -99.0
	door._meows.clear()
	cat.teleport(Vector3(-2.5, 0.43, 4.85), 0.0)
	var calls := door.asks
	for i in 4: door._heard(&"ask", cat.global_position + Vector3.UP * 0.22)
	var quiet := door.asks == calls and door._meows.is_empty()
	cat.teleport(Vector3(-2.5, 0.15, 4.85), 0.0)
	for i in 2: door._heard(&"ask", cat.global_position + Vector3.UP * 0.22)
	expect(quiet and door.asks == calls + 1, "review 36: sill meows leave the door alone, floor meows still ask for it")
	door._asked = -99.0
	door._meows.clear()
	human.mind._wants.clear()


func _review_can() -> void:
	var offer := Hours.me.can
	var can := Node3D.new()
	World.stage.add_child(can)
	can.position = Vector3(-5, 1, -4)
	offer.stop()
	offer.rest = 0.0
	var guarded := true
	for phase: int in [WindowDuel.CONTEST, WindowDuel.RACE]:
		_review_maple(&"living_south", phase)
		offer.opened(can, &"human")
		guarded = guarded and offer.left == 0.0
	WindowDuel.now.end()
	Choir.now.start(&"living_south")
	offer.opened(can, &"human")
	guarded = guarded and offer.left == 0.0
	Choir.now.end()
	WindowDuel.now.end()
	var g := WindowDuel.lawn()
	g.phase = GardenDuel.Phase.TELL
	offer.opened(can, &"human")
	guarded = guarded and offer.left == 0.0
	offer.what = can
	offer.left = OpenCan.WINDOW
	expect(guarded and not offer.takes(&"meow") and not offer.takes(&"jump"), "review 37: contests offer no can travel and reject offers made before they began")
	g.phase = GardenDuel.Phase.IDLE
	offer.stop()
	can.free()


# =====================================================================  what it costs (this computer, QUIET=1, 2560 x 1440)

func _cost() -> void:
	var d := WindowDuel.now
	game_view()
	World.clock.set_time(float(World.arg("hour", "11.0")))
	await World.light.settle()
	d.unpack({})
	await _sit_at(&"living_south")
	await secs(1.0)
	await perf("the window, nobody there", 3.0)
	d.visit(&"living_south", 3.0)
	await _phase(d, WindowDuel.CONTEST, 14.0)
	d.stare._next = 999.0
	hold("stalk")
	await secs(1.0)
	var r := await perf("both cats in the picture", 3.0)
	expect(r.fps > 60.0, "living room with both cats: %.0f pictures per second at %s" % [r.fps, get_viewport().get_visible_rect().size])
	var sum := 0
	for i in 120:
		await get_tree().process_frame
		sum += d.cost_usec + d.maple.cost_usec + d.maple.c.cost_usec
	print("     rules and body %.2f ms without the motion of the bones" % (sum / 120000.0))
	release("stalk")
	# the body at 3 m, seen and not seen
	get_tree().paused = true
	var p := d.maple.at()
	look(p + Vector3(0.9, 0.35, 2.85), p + Vector3.UP * 0.15, 45.0)
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	Engine.max_fps = 0
	var best := [1e9, 1e9]
	for k in 10:
		d.maple.c.body.visible = k % 2 == 0
		await wait(8)
		for f in 40:
			await wait(1)
			best[k % 2] = minf(best[k % 2], RenderingServer.viewport_get_measured_render_time_gpu(vp))
	d.maple.c.body.visible = true
	get_tree().paused = false
	expect(best[0] - best[1] < 1.5, "at 3 m its body costs %.2f ms of %.2f ms" % [best[0] - best[1], best[0]])
	game_view()
	d.end()
	await wait(3)
	expect(not d.is_physics_processing() and not d.is_processing() and not d.maple.is_processing() and not d.maple.c.can_process() and not Choir.now.is_processing(), "when nothing happens there is no script at all")


# =====================================================================  to look at

## A duel through the eye of the player: the moments that count. WIN=1 --hour= --at=
func _play() -> void:
	var d := WindowDuel.now
	World.clock.set_time(float(World.arg("hour", "11.0")))
	await World.light.settle()
	game_view()
	d.unpack({})
	var w := StringName(World.arg("at", "living_south"))
	await _sit_at(w)
	d.visit(w, 5.0)
	var list: Array[Image] = []
	await until(func() -> bool: return d.maple.doing == WindowCat.COMES and d.maple._i >= 2, 8.0)
	await duration(1.2)
	list.append(await picture(640))
	await _phase(d, WindowDuel.CONTEST, 14.0)
	hold("stalk")
	await duration(1.0)
	list.append(await picture(640))
	d.stare._start(StareDown.SLAP)
	await until(func() -> bool: return d.stare._a > d.stare._tell - 0.13, 2.0)
	list.append(await picture(640))
	press("paw", 0.05)
	await until(func() -> bool: return d.stare.fives > 0, 1.0)
	list.append(await picture(640))
	await duration(1.2)
	d.stare._start(StareDown.HISS)
	await until(func() -> bool: return d.stare._a > 0.75, 2.0)
	list.append(await picture(640))
	press("meow", 0.05)
	await duration(1.3)
	if d.phase == WindowDuel.CONTEST:
		d.stare._start(StareDown.BLINK)
		await duration(0.6)
		list.append(await picture(640))
	release("stalk")
	paste("rival_play_a_%s" % w, list, 2)
	list.clear()
	if d.phase == WindowDuel.CONTEST: d.stare.hers = 0.0
	await _phase(d, WindowDuel.BREAK, 2.0)
	await duration(0.5)
	list.append(await picture(640))
	await until(func() -> bool: return d.maple.doing == WindowCat.RUNS and d.maple._i >= 1, 4.0)
	await duration(0.5)
	list.append(await picture(640))
	await _sit_at(d.maple.window)
	await until(func() -> bool: return d.mine == 2, 14.0)
	await duration(0.2)
	list.append(await picture(640))
	await duration(0.42)
	list.append(await picture(640))
	await duration(0.7)
	list.append(await picture(640))
	await until(func() -> bool: return d.maple.doing == WindowCat.RUNS, 6.0)
	await _sit_at(d.maple.window)
	await until(func() -> bool: return d.phase == WindowDuel.LEAVES, 14.0)
	await duration(0.3)
	list.append(await picture(640))
	paste("rival_play_b_%s" % w, list, 2)
	d.end()


## The choir through the eye of the player, Robin with the pillow, and the street that lights up. WIN=1 --hour=
func _song() -> void:
	var c := Choir.now
	var d := WindowDuel.now
	World.clock.set_time(float(World.arg("hour", "19.0")))
	await World.light.settle()
	d.unpack({})
	human.mind.has_day = false
	human.mind._cancel()
	human.teleport(Vector3(-3.4, 0, 2.2), 0.0)
	var w := StringName(World.arg("at", "living_south"))
	await _sit_at(w)
	game_view()
	var list: Array[Image] = []
	await secs(0.5)
	list.append(await picture(640))
	c.start(w)
	await until(func() -> bool: return d.sings() and d.maple.is_settled(), 16.0)
	for i in 14: await press("meow", 0.03)
	await duration(0.4)
	c._t = 14.9
	await _meow_times(2, 0.5)
	list.append(await picture(640))
	await until(func() -> bool: return human.body.skel.find_child("EarPillow", true, false) != null, 6.0)
	await duration(1.8)
	var h := human.motion.head_at()
	var front := -human.global_basis.z
	look(h + front * 1.0 + Vector3(0.25, 0.05, 0.0), h, 40.0)
	await wait(12)
	list.append(await picture(640))
	await until(func() -> bool: return not human.busy(), 14.0)
	await duration(1.5)
	h = human.global_position
	look(h + Vector3(-1.9, 1.35, -1.9), h.lerp(cat.global_position, 0.5) + Vector3.UP * 0.75, 58.0)
	await wait(12)
	list.append(await picture(640))
	paste("rival_song", list, 2)
	game_view()
	c.end()
	d.end()


## Pictures of Maple at each window (--at=living_south only that one): from inside, as the player sees it, and from outside. WIN=1 --hour=
func _film() -> void:
	World.clock.set_time(float(World.arg("hour", "11.0")))
	await World.light.settle()
	var m := WindowDuel.now.maple
	for w in RivalWay.WINDOWS:
		if World.arg("at", String(w)) != String(w): continue
		look(RivalWay.before(w, 3.0, 0.8), RivalWay.spot(w).origin)
		m.come(w, 1.0)
		var came := [false]
		m.there.connect(func(_w: StringName) -> void: came[0] = true, CONNECT_ONE_SHOT)
		await until(func() -> bool: return came[0], 16.0)
		cat.teleport(RivalWay.before(w, -0.02, float(Plan.OPENINGS[w].sill) + 0.02), RivalWay.spot(w).basis.get_euler().y + PI)
		cat.acts.rest = &"sit"
		m.c.look_to(cat)
		await secs(1.2)
		var s := m.at()
		var side := RivalWay.before(w, 0.165, s.y).cross(Vector3.UP).normalized()
		await sheet("rival_%s" % w, [[RivalWay.before(w, -0.95, s.y + 0.42) + side * 0.25, s + Vector3.UP * 0.18, 52.0], [RivalWay.before(w, 1.3, s.y + 0.35) + side * 0.7, s + Vector3.UP * 0.14, 46.0],
			[RivalWay.before(w, -0.30, s.y + 0.30) + side * 0.30, s + Vector3.UP * 0.20, 48.0], [RivalWay.before(w, 5.0, s.y + 0.5) - side * 2.0, s + Vector3.UP * 0.1, 50.0]], 2, 640, 20)
		m.vanish()
