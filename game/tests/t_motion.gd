extends CatBench
## Films and measures the motion of the cat with the real body, on a studio floor with lines every 10 cm.
## The time runs in fixed steps of 1/60 s, so a slow computer changes nothing. Pictures land in shots/motion.
##   all sheets and all measures:  TAG=motion bash tools/gd.sh 400 --fixed-fps 60 --resolution 960x540 -- --mods=core,cat --auto=t_motion
##   some sheets only:             ... --film=walk,run      only the measures:  --film=none      no measures: --quick
## Measure with --fixed-fps 240: a real jump of a joint stays a jump at any picture rate, while a fast but smooth motion gets small.

const LOW_AT := Vector3(0.0, 0.09, 0.0)
const OFF_FLOOR := 0.005         ## a paw that stands may move this much, and go into the floor this much, metres

var cat: Cat
var body: CatBody
var m: CatMotion
const SIDE := [Vector3(-2.6, 0.30, -0.25), 12.5]
var side_view := SIDE      ## place of the eye beside the cat, and its angle
var per := 1               ## pictures in 1/60 s
var _follow := true


func go() -> void:
	dir = dir.path_join("motion")
	DirAccess.make_dir_recursive_absolute(dir)
	cat = World.cat
	body = cat.get_meta("body")
	m = cat.get_node("Motion")
	_stage()
	World.cam.set_process(false)
	await ticks(5)
	per = clampi(roundi(1.0 / 60.0 / get_process_delta_time()), 1, 8)
	var only := World.arg("film").split(",", false)
	for name_of: String in ["stand", "walk", "trot", "run", "sneak", "stop", "turn", "sit", "loaf", "lie", "curl", "jump", "leap", "down", "fall", "land",
			"swat", "rise", "push", "groom", "eat", "drink", "scratch", "stalk", "stretch", "dig", "climb", "edge", "face", "more", "close"]:
		if not only.is_empty() and not only.has(name_of): continue
		release_all()
		await ticks(3)
		await call("_film_" + name_of)
	if World.args.has("quick"): return
	release_all()
	await _measure()
	_rates()                         # last, it bends the inside of the motion by hand


func ticks(n := 1) -> void:
	for i in n * per:
		await get_tree().process_frame
		if _follow: _eye()


func release_all() -> void:
	for a: String in ["forward", "back", "left", "right", "run", "sneak", "jump", "stalk", "rest"]: release(a)
	cat.attention = null
	cat.gesture = &""
	m.paw_target = null


## The eye goes along beside the cat.
func _eye() -> void:
	var at := cat.global_position
	var from: Vector3 = side_view[0]
	look(at + from, at + (Vector3(0.0, 0.185, 0.05) if side_view.size() < 3 else side_view[2] as Vector3), side_view[1])


## Puts the cat somewhere, looking along -z, and lets it stand for a moment.
func place(at := Vector3(0, 0, 0), yaw := 0.0, wait_ticks := 40) -> void:
	release_all()
	cat.teleport(at, yaw)
	World.cam.yaw = yaw
	await ticks(wait_ticks)


## count pictures, one every few ticks, in one sheet.
func sheet_of(file: String, count := 12, every := 2, columns := 4, width := 480) -> void:
	var list: Array[Image] = []
	var judge := Judge.new(self)
	for i in count:
		await ticks(every if i > 0 else 1)
		if World.args.has("leg"): judge._trace_leg(int(World.arg("leg")))
		list.append(await picture(width))
	paste(file, list, columns)


# --- sheets ---

func _film_stand() -> void:
	await place()
	side_view = [Vector3(-2.0, 0.42, -1.6), 12.0]
	await sheet_of("stand", 4, 45, 4)
	side_view = SIDE
	await sheet_of("stand_side", 2, 30, 2, 800)


func _go(keys: Array, seconds: float) -> void:
	for k in keys: hold(k[0], k[1])
	await ticks(int(seconds * 60.0))


func _film_walk() -> void:
	await place(Vector3(0, 0, 1.0))
	await _go([["forward", 0.55]], 1.2)
	await sheet_of("walk", 12, 3)


func _film_trot() -> void:
	await place(Vector3(0, 0, 2.3))
	await _go([["forward", 1.0]], 1.2)
	await sheet_of("trot", 12, 2)


func _film_run() -> void:
	await place(Vector3(0, 0, 5.0))
	await _go([["forward", 1.0], ["run", 1.0]], 1.0)
	side_view = [Vector3(-2.6, 0.30, -0.25), 14.5]
	await sheet_of("run", 16, 1)
	side_view = SIDE


func _film_sneak() -> void:
	await place(Vector3(0, 0, 0.8))
	await _go([["forward", 1.0], ["sneak", 1.0]], 1.5)
	await sheet_of("sneak", 12, 4)


func _film_stop() -> void:
	await place(Vector3(0, 0, 5.0))
	await _go([["forward", 1.0], ["run", 1.0]], 1.0)
	release_all()
	await sheet_of("stop", 12, 4)


func _film_turn() -> void:
	await place(Vector3(0, 0, 0))
	side_view = [Vector3(-0.9, 1.5, 1.7), 24.0]
	hold("back")
	await sheet_of("turn", 12, 2)
	release("back")


func _film_sit() -> void:
	await place()
	side_view = [Vector3(-2.2, 0.35, -1.0), 12.5]
	await press("rest", 0.05)
	await sheet_of("sit", 8, 5)
	await ticks(30)
	side_view = [Vector3(-1.1, 0.34, -2.2), 11.5]
	await sheet_of("sit_front", 1, 1, 1, 960)
	side_view = [Vector3(2.4, 0.40, 0.8), 11.5]
	await sheet_of("sit_back", 1, 1, 1, 960)


func _rest(times: int, seconds: float) -> void:
	for i in times:
		await press("rest", 0.05)
		await ticks(6)
	await ticks(int(seconds * 60.0))


func _views(file: String) -> void:
	var list: Array[Image] = []
	for v: Array in [[Vector3(-2.2, 0.55, -1.3), 11.0, LOW_AT], [Vector3(-0.6, 0.6, -2.4), 11.0, LOW_AT], [Vector3(2.2, 0.6, 1.2), 11.0, LOW_AT], [Vector3(-0.2, 2.5, 0.3), 13.5, LOW_AT]]:
		side_view = v
		await ticks(3)
		list.append(await picture(720))
	paste(file, list, 2)
	side_view = SIDE


func _film_loaf() -> void:
	await place()
	await _rest(2, 1.5)
	await _views("loaf")


func _film_lie() -> void:
	await place()
	await _rest(3, 1.6)
	await _views("lie")
	await ticks(60 * 14)
	await _views("side")


func _film_curl() -> void:
	await place()
	hold("rest")
	await ticks(60)
	release("rest")
	await ticks(90)
	await _views("curl")


func _film_jump() -> void:
	var block := _box(Vector3(1.0, 0.75, 0.8), Vector3(0, 0.375, -0.95), &"fabric")
	await place(Vector3(0, 0, 0.12))
	side_view = [Vector3(-2.9, 0.40, -0.35), 17.0, Vector3(0, 0.21, 0.0)]
	_aim_at(Vector3(0, 0.75, -0.75))
	await ticks(20)
	press("jump", 0.1)
	await ticks(3)
	await sheet_of("jump", 16, 3)
	side_view = SIDE
	block.free()


func _film_leap() -> void:
	await place(Vector3(0, 0, 4.2))
	await _go([["forward", 1.0], ["run", 1.0]], 0.8)
	press("jump", 0.12)
	side_view = [Vector3(-2.8, 0.30, -0.2), 15.0, Vector3(0, 0.17, 0.03)]
	await ticks(2)
	await sheet_of("leap", 16, 2)
	side_view = SIDE


func _film_down() -> void:
	var block := _box(Vector3(1.0, 0.75, 0.8), Vector3(0, 0.375, 0.65), &"fabric")
	await place(Vector3(0, 0.751, 0.45))
	side_view = [Vector3(-2.9, 0.40, -0.35), 17.0, Vector3(0, 0.15, -0.05)]
	hold("forward", 0.7)
	await ticks(16)
	await sheet_of("down", 16, 3)
	side_view = SIDE
	block.free()


func _film_fall() -> void:
	await place()
	var hands := Node3D.new()
	World.stage.add_child(hands)
	hands.global_position = Vector3(0, 1.9, 0)
	cat.carry(hands, Transform3D(Basis(Vector3.RIGHT, 0.2) * Basis(Vector3.BACK, 2.9), Vector3.ZERO))
	await ticks(20)
	side_view = [Vector3(-2.4, 0.4, -1.6), 15.0]
	cat.release()
	await sheet_of("fall", 12, 3)
	hands.queue_free()
	side_view = SIDE


## One pose close up, to look for folds of the skin. --pose=stalk
func _film_close() -> void:
	await place()
	var list: Array[Image] = []
	var goal := CatMotionPoses.still(StringName(World.arg("pose", "stalk")))
	m.set_process(false)
	m.poses.now = goal.duplicate()
	for i in 4:
		m.paws.state[i] = CatMotionPaws.HELD
		m.paws.foot[i] = Quaternion(Vector3.UP, goal[CatMotionPoses.LAY + i].y)
		m.paws.place[i] = goal[CatMotionPoses.PAW + i] + Vector3(0.0, CatMotionRig.SOLE, 0.0)
	m.shape = goal.duplicate()
	m.rig.trunk(m.shape, m.paws.place, PackedFloat32Array([0, 0, 0, 0]), 1.0)
	m._legs()
	m.rig.write(m.tail.ids)
	for v: Array in [[Vector3(-1.6, 0.25, -0.5), 14.0], [Vector3(-1.2, 0.35, -1.4), 14.0], [Vector3(1.3, 0.3, -1.2), 14.0], [Vector3(-1.2, 0.5, 1.3), 14.0]]:
		side_view = [v[0], v[1], Vector3(0, 0.12, 0.02)]
		await ticks(12)
		list.append(await picture(960))
	paste("close", list, 2)
	m.set_process(true)


func _film_land() -> void:
	await place()
	cat.teleport(Vector3(0, 0.9, 0.6), 0.0)
	cat.leap.fall(Vector3(0, 0, -1.2), 0.5)
	await ticks(14)
	await sheet_of("land", 16, 2)


func _aim_at(p: Vector3) -> void:
	var c: CatCamera = World.cam
	c.set_process(true)
	c.yaw = CatBot.yaw_to(cat.global_position, p)
	c.pitch = CatCamera.RESTING
	var bot := CatBot.new(self)
	bot.look_at(p)


func _film_swat() -> void:
	await place()
	side_view = [Vector3(-1.9, 0.30, -1.8), 12.0]
	m.paw_target = cat.global_position + Vector3(0.03, 0.12, -0.26)
	cat.gesture = &"swat"
	await sheet_of("swat", 12, 2)


## A tap of the paw while the cat lies like a loaf: it gets up and strikes.
func _film_rise() -> void:
	await place()
	cat.acts.rest = &"loaf"
	await ticks(80)
	cat.acts.free_paw()
	cat.gesture = &"swat"
	m.paw_target = cat.global_transform * Vector3(0.02, 0.10, -0.30)
	m.paw_side = 1
	await sheet_of("rise", 12, 2)
	cat.gesture = &""
	m.paw_target = null
	m.paw_side = 0


func _film_push() -> void:
	await place()
	side_view = [Vector3(-1.9, 0.30, -1.8), 12.0]
	var from := cat.global_position + Vector3(0.05, 0.10, -0.22)
	m.paw_target = from
	cat.gesture = &"push"
	var list: Array[Image] = []
	for i in 8:
		for k in 8:
			m.paw_target = from + Vector3(-0.02, 0.0, -0.06) * ((i * 8 + k) / 64.0)
			await ticks(1)
		list.append(await picture(480))
	paste("push", list, 4)


func _film_groom() -> void:
	await place()
	side_view = [Vector3(-1.4, 0.36, -1.9), 12.0]
	await press("groom", 0.05)
	await ticks(35)
	await sheet_of("groom", 16, 22)
	await ticks(60 * 12)
	await sheet_of("groom2", 8, 14)


class Thing extends Node3D:
	var spot := Transform3D.IDENTITY
	var pose: StringName = &""
	func tick(_c: Cat, _dt: float) -> bool: return true


func _do(verb: StringName, thing_at: Vector3, seconds: float, pose: StringName = &"") -> Thing:
	var th := Thing.new()
	World.stage.add_child(th)
	th.global_position = cat.global_position + thing_at
	th.spot = cat.global_transform
	th.pose = pose
	cat.do_verb(verb, th)
	await ticks(int(seconds * 60.0))
	return th


func _film_eat() -> void:
	await place()
	side_view = [Vector3(-1.9, 0.28, -1.5), 12.0]
	var th := await _do(&"eat", Vector3(0, 0.02, -0.23), 1.0)
	await sheet_of("eat", 8, 5)
	cat.acts.stop()
	th.queue_free()


func _film_drink() -> void:
	await place()
	side_view = [Vector3(-1.9, 0.28, -1.5), 12.0]
	var th := await _do(&"drink", Vector3(0, 0.03, -0.23), 1.0)
	await sheet_of("drink", 8, 3)
	cat.acts.stop()
	th.queue_free()


func _film_scratch() -> void:
	var block := _box(Vector3(1.0, 0.8, 0.8), Vector3(0, 0.4, -0.65), &"fabric")
	await place(Vector3(0, 0, 0))
	side_view = [Vector3(-2.3, 0.40, 1.0), 14.0, Vector3(0, 0.22, -0.05)]
	var th := await _do(&"scratch", Vector3(0, 0.3, -0.3), 0.8)
	await sheet_of("scratch", 8, 7)
	block.free()
	cat.acts.stop()
	th.queue_free()


func _film_stalk() -> void:
	await place()
	hold("stalk")
	await ticks(60)
	side_view = [Vector3(-2.0, 0.30, -1.7), 12.5]
	await sheet_of("stalk", 8, 5)
	side_view = [Vector3(-2.6, 0.3, -0.3), 15.0]
	release("stalk")
	await sheet_of("pounce", 12, 2)


func _film_stretch() -> void:
	await place()
	m.acts.owed = true
	await ticks(30)
	await sheet_of("stretch", 12, 14)


func _film_dig() -> void:
	await place()
	var th := await _do(&"dig", Vector3(0, 0, -0.2), 0.6)
	side_view = [Vector3(-2.0, 0.30, -1.5), 12.5]
	await sheet_of("dig", 8, 5)
	cat.acts.stop()
	th.queue_free()


## Kneading, rubbing along a post, carried by a human, a thing in the mouth, below a low roof.
func _film_more() -> void:
	var list: Array[Image] = []
	for row: Array in [[&"knead", Vector3(0, 0, -0.15), 4], [&"rub", Vector3(0.12, 0, -0.16), 4]]:
		await place()
		side_view = [Vector3(-1.9, 0.30, -1.6), 11.0]
		var th := await _do(&"groom", row[1], 0.7, row[0])
		for i in row[2]:
			await ticks(11)
			list.append(await picture(480))
		cat.acts.stop()
		th.queue_free()
	var hands := Node3D.new()
	World.stage.add_child(hands)
	hands.position = Vector3(0, 0.9, 0)
	await place()
	cat.carry(hands)
	side_view = [Vector3(-2.0, 0.25, -1.4), 14.0, Vector3(0, 0.1, 0)]
	for i in 4:
		hands.rotation.y = 0.3 * i
		await ticks(20)
		list.append(await picture(480))
	cat.release()
	hands.queue_free()
	await place(Vector3(0, 0, 1.2))
	var roof := _box(Vector3(1.0, 0.04, 3.0), Vector3(0, 0.215, -0.6), &"wood", false)
	side_view = SIDE
	await _go([["forward", 0.6]], 1.6)
	for i in 4:
		await ticks(6)
		list.append(await picture(480))
	release_all()
	roof.queue_free()
	side_view = SIDE
	paste("more", list, 4)


func _film_climb() -> void:
	var post := _box(Vector3(0.6, 2.2, 0.08), Vector3(0, 1.1, -0.5), &"fabric")
	post.add_to_group(&"climbable")
	await place()
	_aim_at(Vector3(0, 0.7, -0.46))
	await ticks(35)
	press("jump", 0.1)
	hold("forward")
	side_view = [Vector3(-2.2, 0.1, 1.3), 14.0, Vector3(0, 0.05, 0)]
	await ticks(35)
	await sheet_of("climb", 12, 4)
	release("forward")
	side_view = SIDE
	post.free()


func _film_edge() -> void:
	# up to an edge that is too high for a jump: the paws catch it
	var wall := _box(Vector3(1.0, 1.86, 0.6), Vector3(0, 0.93, -0.75), &"wood")
	await place(Vector3(0, 0, 0.15))
	_aim_at(Vector3(0, 1.85, -0.55))
	await ticks(35)
	press("jump", 0.1)
	side_view = [Vector3(-2.7, 0.35, 1.0), 16.0, Vector3(0, 0.12, -0.05)]
	await ticks(16)
	await sheet_of("edge", 16, 3)
	side_view = SIDE
	wall.free()


func _film_face() -> void:
	await place()
	var list: Array[Image] = []
	for v: Array in [["calm", {}], ["scared", {"mood_scared": 1.0}], ["annoyed", {"mood_annoyed": 1.0}], ["happy", {"mood_happy": 1.0}], ["playful", {"mood_playful": 1.0}]]:
		for k: String in v[1]: m.set(k, v[1][k])
		side_view = [Vector3(-0.30, 0.34, -1.35), 11.0, Vector3(0, 0.26, -0.18)]
		await ticks(70)
		list.append(await picture(640))
		side_view = [Vector3(-2.2, 0.36, -1.3), 20.0]
		await ticks(2)
		list.append(await picture(640))
		for k: String in v[1]: m.set(k, 0.4 if k == "mood_happy" else 0.0)
	paste("face", list, 4)


# --- numbers ---

func _measure() -> void:
	_follow = false
	var block := _box(Vector3(1.0, 0.45, 1.0), Vector3(0, 0.225, -2.0), &"fabric")
	for i in 5: _box(Vector3(0.9, 0.065 * (i + 1), 0.26), Vector3(3, 0.0325 * (i + 1), -1.0 - 0.26 * i), &"wood")
	var judge := Judge.new(self)
	# name, place, keys, seconds, largest turn of a knee or an elbow in 1/60 s (degrees). The first steps are the fastest ones of a walk.
	for row: Array in [["stand", Vector3(0, 0, 3), [], 3.0, 4.0], ["walk", Vector3(0, 0, 4), [["forward", 0.55]], 3.0, 26.0], ["trot", Vector3(0, 0, 6), [["forward", 1.0]], 2.5, 45.0],
			["run", Vector3(0, 0, 9), [["forward", 1.0], ["run", 1.0]], 1.8, 55.0], ["sneak", Vector3(0, 0, 3), [["forward", 1.0], ["sneak", 1.0]], 3.0, 26.0],
			["stairs", Vector3(3, 0, 0.2), [["forward", 0.6]], 2.4, 55.0]]:
		if World.args.has("trace") and World.arg("trace") != row[0]: continue
		await place(row[1], 0.0, 30)
		m.acts._shift_in = 99.0                  # no step by chance, that is the part "shifted"
		judge.begin(row[0])
		for k in row[2]: hold(k[0], k[1])
		for i in int(row[3] * 60.0): await judge.look()
		release_all()
		for i in 40: await judge.look()
		judge.tell(row[4])
	# a standing cat has just put a paw elsewhere, and now it walks off. By chance this happened in one of ten runs, so here is every paw in both directions.
	# --shift=0.045 tries another distance
	var far := float(World.arg("shift", str(CatMotionActs.SHIFT)))
	judge.begin("shifted")
	for i in 4:
		for way: float in [-1.0, 1.0]:
			await place(Vector3(0, 0, 4), 0.0, 30)
			judge.first.fill(Vector3.INF)
			judge.was.clear()
			judge.change.clear()
			m.acts._shift_in = 99.0
			m.paws.idle_shift = Vector3(0.010 * way, float(i), far * way)
			for k in 40: await judge.look()
			hold("forward", 0.55)
			for k in 55: await judge.look()
			release_all()
			for k in 20: await judge.look()
	judge.tell(26.0)
	# all directions, on the spot and in curves
	await place(Vector3(0, 0, 4))
	judge.begin("turns")
	for k: String in ["back", "left", "forward", "right", "back", "right", "forward", "left"]:
		hold(k, 1.0)
		for i in 26: await judge.look()
		release(k)
		for i in 14: await judge.look()
	judge.tell(52.0)
	# up on a block, off again, sit, loaf, wash, get up
	await place(Vector3(0, 0, -0.95))
	_aim_at(Vector3(0, 0.45, -1.8))
	await ticks(30)
	judge.begin("jump")
	press("jump", 0.1)
	for i in 70: await judge.look()
	World.cam.set_process(false)
	World.cam.yaw = PI
	hold("forward", 0.6)
	for i in 100: await judge.look()
	release_all()
	for i in 40: await judge.look()
	judge.tell(75.0)
	await place(Vector3(0, 0, 3))
	judge.begin("rest")
	for i in 3:
		press("rest", 0.05)
		for k in 70: await judge.look()
	press("groom", 0.05)
	for k in 240: await judge.look()
	hold("forward", 0.55)
	for k in 60: await judge.look()
	release_all()
	for k in 30: await judge.look()
	judge.tell(48.0)
	judge.finish()
	block.queue_free()
	await _floors()


## Bodies at rest lie on the floor: not in it, and not above it.
func _floors() -> void:
	var a := body.skin.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	for row: Array in [["stand", 0], ["sit", 1], ["loaf", 2], ["lie", 3], ["side", -2], ["curl", -1]]:
		await place()
		if row[0] == "curl":
			hold("rest")
			await ticks(80)
			release("rest")
		for i in absi(row[1]) if row[1] != -2 else 3:
			if row[0] == "curl": break
			await press("rest", 0.05)
			await ticks(6)
		await ticks(60 * 16 if row[0] == "side" else 100)
		var m4: Array[Transform3D] = []
		for b in body.skel.get_bone_count(): m4.append(body.skel.get_bone_global_pose(b) * CatBodyBones.unbind(b))
		var low := {}
		for i in range(0, v.size(), 5):
			var p := Vector3.ZERO
			var top := 0
			for k in 4:
				var w := weights[i * 4 + k]
				if w > 0.0: p += (m4[bones[i * 4 + k]] * v[i]) * w
				if w > weights[i * 4 + top]: top = k
			var n: String = CatBodyBones.ORDER[bones[i * 4 + top]]
			var part := "tail" if n.begins_with("tail") else "head" if n in ["head", "jaw", "ear_l", "ear_r"] else "trunk" if n in ["hips", "spine1", "spine2", "spine3", "chest", "neck1", "neck2"] else "legs"
			low[part] = minf(low.get(part, 9.0), p.y)
		var text := ""
		for part: String in low: text += "  %s %.0f" % [part, low[part] * 1000.0]
		var lowest: float = low.values().min()
		expect(m.title == StringName(row[0]) and lowest > -0.016 and lowest < 0.006, "%s: lowest points of the skin in mm:%s" % [m.title, text])


## Looks at the paws and the joints in every picture.
class Judge extends RefCounted:
	var t: Variant                                          # the test
	var cat: Cat
	var m: CatMotion
	var part := ""
	var first := [Vector3.INF, Vector3.INF, Vector3.INF, Vector3.INF]
	var slide := 0.0
	var slide_at := ""
	var deep := 0.0
	var deep_at := ""
	var high := 0.0
	var steps := 0
	var was := {}
	var change := {}
	var worst := 0.0
	var worst_name := ""
	var worst_at := ""
	var pops := 0
	var wrong := 0
	var cost := PackedFloat32Array()
	var all := PackedFloat32Array()
	var past: Array[PackedStringArray] = [[], [], [], []]
	var n := 0

	func _init(bench: CatBench) -> void:
		t = bench
		cat = World.cat
		m = cat.get_node("Motion")

	func begin(what: String) -> void:
		part = what
		slide = 0.0
		deep = 0.0
		high = 0.0
		steps = 0
		worst = 0.0
		pops = 0
		wrong = 0
		n = 0
		was.clear()
		change.clear()
		cost.clear()
		for i in 4: first[i] = Vector3.INF

	func look() -> void:
		for i in t.per:
			await t.get_tree().process_frame
			if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw          # without a window nothing is drawn, and the state of the picture before is as good
			_picture()

	func _picture() -> void:
		n += 1
		if World.arg("trace") == part and n % t.per == 0 and not World.args.has("leg"): _trace()
		if World.arg("trace") == part and World.args.has("leg"): _trace_leg(int(World.arg("leg")))
		cost.append(m.cost_usec / 1000.0)
		all.append(m.cost_usec / 1000.0)
		for i in 4:
			var p: Vector3 = m._x * m.rig.tip[i]                     # the toes: the heel may rise while they stand
			if m.paws.state[i] != CatMotionPaws.DOWN or m.paws.slides or cat.mode != Cat.Mode.GROUND:
				if first[i] != Vector3.INF: steps += 1
				first[i] = Vector3.INF
			elif first[i] == Vector3.INF: first[i] = p
			elif (p as Vector3).distance_to(first[i]) > slide:
				slide = (p as Vector3).distance_to(first[i])
				slide_at = "leg %d, %s %d" % [i, m.title, n]
			if cat.mode == Cat.Mode.GROUND:
				var sole: Vector3 = p - Vector3(0.0, CatMotionRig.SOLE + CatMotionRig.TIP.y, 0.0)
				var h := cat.ray(sole + Vector3.UP * 0.12, sole + Vector3.DOWN * 0.1)
				if not h.is_empty() and h.position.y < sole.y + 0.05:
					if h.position.y - sole.y > deep:
						deep = h.position.y - sole.y
						deep_at = "leg %d, %s %d" % [i, m.title, n]
					if m.paws.state[i] == CatMotionPaws.DOWN: high = maxf(high, sole.y - h.position.y)
			_joints(i)

	## One line for each picture: --trace=walk
	func _trace() -> void:
		var line := "%3d %s v%.2f turn%+.1f ph%.2f at %s " % [n, m.title, cat.speed, cat.turn, m.gait.phase, str((m._x.origin * 1000.0).round())]
		for i in 4: line += "| %s u%.2f z%+.3f y%.3f by%.0f o%.0f " % ["DSH"[m.paws.state[i]], m.paws.u[i], m.paws.place[i].z, m.paws.place[i].y, m.rig.miss_by[i] * 1000.0, m.rig.opening(i)]
		print(line)

	## Everything about one leg: --trace=stairs --leg=0
	func _trace_leg(i: int) -> void:
		var r := m.rig
		print("%3d %s %s u%.2f place %s root %s tip %s by %.0f open %.0f grip %.2f toe %.2f flex %.2f foot %s" % [n, m.title, "DSH"[m.paws.state[i]], m.paws.u[i], str((m.paws.place[i] * 1000.0).round()),
			str((r.root[i] * 1000.0).round()), str((m._x * r.tip[i] * 1000.0).round()), r.miss_by[i] * 1000.0, r.opening(i), m.paws.grip[i], m.paws.toe[i], m.paws.flex[i], str((r.sole[i].get_euler() * 57.3).round())])

	func _joints(i: int) -> void:
		var ids: PackedInt32Array = m.rig._leg[i]
		if World.args.has("pops"):
			past[i].append("            %d %s %s u%.2f place %s root %s by %.0f grip %.1f toe %.2f flex %.2f" % [n, m.title, "DSH"[m.paws.state[i]], m.paws.u[i], str((m.paws.place[i] * 1000.0).round()), str((m.rig.root[i] * 1000.0).round()), m.rig.miss_by[i] * 1000.0, m.paws.grip[i], m.paws.toe[i], m.paws.flex[i]])
			if past[i].size() > 4: past[i].remove_at(0)
		var skel := m.body.skel
		var a := skel.get_bone_global_pose(ids[0]).origin
		var b := skel.get_bone_global_pose(ids[1]).origin
		var c := skel.get_bone_global_pose(ids[2]).origin
		var over := m.rig.chest if i & 1 == 1 else m.rig.hips
		var side := (c - a).normalized().cross((b - a).normalized()).dot(over * Vector3.RIGHT)     # which side of the line the knee is on
		if side * (1.0 if i & 1 == 0 else -1.0) < -0.06: wrong += 1
		for k in [1, 2]:
			var key := i * 10 + int(k)
			var q := m.rig.turns[ids[k]]
			var old: Array = was.get_or_add(key, [])
			if not old.is_empty():
				var d := rad_to_deg((old[-1] as Quaternion).angle_to(q))
				var fast := rad_to_deg((old[0] as Quaternion).angle_to(q)) if old.size() == t.per else 0.0
				if k == 1 and fast > worst:
					worst = fast
					worst_name = ["hind left", "front left", "hind right", "front right"][i]
					worst_at = "%s picture %d" % [m.title, n]
				var l: Array = change.get_or_add(key, [0.0, 0.0])
				if l[1] > (14.0 if t.per == 1 else 7.0) and l[1] > 3.0 * maxf(l[0], d) + 4.0:
					pops += 1
					if World.args.has("pops"): print("        pop %.0f degrees after %.0f before %.0f, leg %d joint %d, %s picture %d\n%s" % [l[1], l[0], d, i, k, m.title, n, "\n".join(past[i])])
				l[0] = l[1]
				l[1] = d
			old.append(q)
			if old.size() > t.per: old.pop_front()

	func tell(limit: float) -> void:
		var mm := 1000.0
		t.expect(slide < OFF_FLOOR and deep < OFF_FLOOR and high < 0.006, "%s: standing paws move %.1f mm at most (%s), %.1f mm into the floor (%s), %.1f mm above it (%d steps)" % [part, slide * mm, slide_at, deep * mm, deep_at, high * mm, steps])
		t.expect(worst < limit and pops == 0 and wrong == 0, "%s: a knee turns %.0f degrees in 1/60 s at most (%s, %s, limit %.0f), %d jumps, %d wrong bends" % [part, worst, worst_name, worst_at, limit, pops, wrong])

	func finish() -> void:
		all.sort()
		var sum := 0.0
		for x in all: sum += x
		t.expect(sum / all.size() < 1.0, "the motion costs %.2f ms per picture, 95 of 100 below %.2f, longest %.2f" % [sum / all.size(), all[int(all.size() * 0.95)], all[-1]])


# --- the place ---

## Studio light and a floor with lines.
func _stage() -> void:
	(load("res://tests/t_cat_studio.gd") as GDScript).call("studio", World.stage)
	_box(Vector3(60, 0.2, 60), Vector3(0, -0.1, 0), &"wood", false)
	var lines := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	lines.mesh = plane
	lines.position.y = 0.0006
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = "shader_type spatial;
render_mode blend_mix, unshaded, shadows_disabled;
varying vec3 w;
void vertex() { w = VERTEX; }
float line(vec2 p, float every, float wide) {
	vec2 g = abs(fract(p / every - 0.5) - 0.5) * every;
	vec2 f = fwidth(p);
	vec2 l = smoothstep(vec2(wide) + f, vec2(wide), g);
	return max(l.x, l.y);
}
void fragment() {
	ALBEDO = vec3(0.02);
	ALPHA = max(line(w.xz, 0.1, 0.0006) * 0.22, line(w.xz, 0.5, 0.0014) * 0.5);
}"
	lines.material_override = mat
	World.stage.add_child(lines)


func _box(size: Vector3, at: Vector3, surf: StringName, seen := true) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = World.L_WORLD
	b.collision_mask = 0
	b.set_meta("surf", surf)
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	b.add_child(c)
	if seen:
		var mi := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = size
		mi.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.45, 0.42, 0.38)
		mat.roughness = 0.9
		mi.material_override = mat
		b.add_child(mi)
	b.position = at
	World.stage.add_child(b)
	return b


## Tail and washing paw follow equally fast at every picture rate. The motion is worked out by hand here, for 0.15 s.
func _rates() -> void:
	var floors := []
	var licks := []
	var w := World.cat.global_transform as Transform3D
	for fps: int in [30, 60, 144]:
		m.tail._floor = PackedFloat32Array([0.4, 0.4, 0.4])
		m.acts._wash = 1.0
		m.acts._stage = 0
		m.acts.side = 1.0
		m.paws.state[3] = CatMotionPaws.HELD
		m.acts._lick_at = m.rig.head_at + m.rig.head * Vector3(0.004, -0.016, -0.090) + Vector3(0, 0.04, 0)
		for i in roundi(0.15 * fps):
			m.tail.tick(1.0 / fps, cat, m.rig, w, w.affine_inverse(), m.poses.now)
			m.acts.callv("after_trunk", [m.poses.now.duplicate(), 1.0 / fps].slice(0, m.acts.get_method_argument_count("after_trunk")))
		var far := 0.0
		for f in m.tail._floor: far += absf(f) / 3.0
		floors.append(snappedf(far, 0.001))
		licks.append(snappedf(m.acts._lick_at.distance_to(m.rig.head_at + m.rig.head * Vector3(0.004, -0.016, -0.090)) * 1000.0, 0.1))
	m.acts._wash = 0.0
	m.paws.state[3] = 0
	expect(floors.max() - floors.min() < 0.07, "the tail finds a new floor equally fast at 30, 60 and 144 pictures per second: %s m left" % [floors])
	expect(licks.max() - licks.min() < 3.0, "the washing paw follows the head equally fast: %s mm left" % [licks])
