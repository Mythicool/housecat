extends "res://tests/under_bench.gd"
## Dust bunnies and the sleeper. The parts do not need each other:
##   --only=one,herd,follow,drive,dust,wash,beat,duvet,far,sleeper,pan
##   --only=look,film,nap,fat with a window (WIN=1): the pictures. cost: with QUIET=1 on the computer of the user

const Bunny := preload("res://src/under/bunnies/bunny.gd")
const Marmalade := preload("res://src/under/bunnies/marmalade.gd")
const HOME := Vector3(27.5, 0.5, -7.5)

var part: Node3D
var words := []


func go() -> void:
	var ids := [&"bunnies"]
	if wants(&"dust"): ids.append(&"sneeze")
	if wants(&"sleeper") or wants(&"pan") or wants(&"nap") or wants(&"fat") or wants(&"poses") or wants(&"cost"):
		ids.append_array([&"cliffs", &"sleeper", &"vinyl"])
	if wants(&"beat"): ids.append_array([&"spire", &"metronome"])
	await load_place(ids)
	Bus.trick.connect(func(id: StringName, _w: String, _p: int, _at: Vector3) -> void: words.append(id))
	for n: StringName in [&"one", &"herd", &"follow", &"drive", &"dust", &"wash", &"beat", &"duvet", &"far", &"sleeper", &"pan", &"look", &"film", &"nap", &"fat", &"poses", &"cost"]:
		if n in [&"look", &"film", &"nap", &"fat", &"poses", &"cost"] and World.arg("only") == "": continue
		if wants(n) and has_method("_" + n):
			if under.inside: await home()
			words.clear()
			await call("_" + n)


func _start(more: Array = []) -> void:
	await there([&"bunnies"] + more)
	part = under.part(&"bunnies")


func _cat() -> Cat: return World.cat as Cat


func ticks(n: int) -> void: for i in n: await get_tree().physics_frame


func _put(p: Vector3, yaw := 0.0) -> void:
	_cat().teleport(p, yaw)
	await ticks(6)
	_cat().camera.yaw = yaw


func _look() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
	await _start()
	await TexBaker.finish()
	await _put(HOME + Vector3(0.2, 0.05, 2.0), 0.0)
	part.herd.set_process(false)
	var l: Array = part.herd.list
	for i in l.size():
		l[i].global_position = HOME + Vector3((i % 5 - 2) * 0.17 + 0.05 * (i / 5), 0.02, (i / 5) * 0.2)
		l[i].yaw = PI + (i * 1.7 if i > 4 else (i - 2) * 0.25)
		l[i].whole = 1.0
	await wait(20)
	var a: Vector3 = l[2].middle()
	await sheet("under/bunny_look", [[a + Vector3(0.05, 0.05, 0.62), a + Vector3(0, 0.02, 0), 32.0], [a + Vector3(-0.45, 0.28, 0.65), a, 32.0]], 2, 800, 10)
	if World.arg("place") == "": return
	var s: Vector3 = part.slipper.global_position
	await sheet("under/bunny_place", [[s + Vector3(2.6, 0.9, -1.6), s, 50.0], [HOME + Vector3(3.5, 1.6, 2.5), HOME, 60.0], [HOME + Vector3(-1, 5.0, 0.1), HOME, 80.0], [Vector3(24.8, 2.9, -2.0), HOME, 60.0]], 2, 640, 12)


func _alone(b: Bunny, at: Vector3) -> void:
	for o: Bunny in part.herd.list: if o != b: o.global_position = Vector3(48.0, 0.52, -24.0)
	b.global_position = at


func _hold(action: String, seconds: float) -> void:
	hold(action)
	await secs(seconds)
	release(action)


func _count(what: Callable) -> int: return part.herd.list.filter(what).size()


## It breathes, hops, lands on a floor, and all of them have a place of their own.
func _one() -> void:
	await _start()
	await _put(Vector3(23.0, 2.42, 0.0))
	var l: Array = part.herd.list
	expect(l.size() == 14, "fourteen of them")
	var hops := {}
	var worst := 0.0
	for i in 240:
		await wait()
		for b: Bunny in l:
			if b.state == Bunny.HOP: hops[b] = true
			if b.state == Bunny.SIT: worst = maxf(worst, absf(b.global_position.y - 0.52))
	expect(hops.size() >= 7, "%d of them have hopped in 4 seconds, though nobody was near" % hops.size())
	expect(worst < 0.08, "all sit on the floor, %.3f m off at most" % worst)
	var close := INF
	for i in 14: for k in i: close = minf(close, l[i].global_position.distance_to(l[k].global_position))
	expect(close > 0.05, "nobody sits in somebody else: %.3f m" % close)
	World.noise(HOME + Vector3(3, 0, 0), 0.8, &"test", null)
	await wait(12)
	var turned := _count(func(b: Bunny) -> bool: return b.ear_turn != 0.0 and signf(b.ear_turn) == signf(angle_difference(b.yaw, -PI * 0.5)) or absf(angle_difference(b.yaw, -PI * 0.5)) < 0.3)
	expect(turned >= 9, "%d turn their tufts to a noise" % turned)


## Who runs at them sees them flee, who sits still sees them come.
func _herd() -> void:
	await _start()
	await _put(HOME + Vector3(0.0, 0.03, 4.5), 0.0)
	var far := 0.0
	hold("forward")
	hold("run")
	var rolled := {}
	for i in 130:
		await wait()
		for b: Bunny in part.herd.list: if b.state in [Bunny.ROLL, Bunny.DUST]: rolled[b] = true
	release("forward")
	release("run")
	var c := _cat().global_position
	var near := _count(func(b: Bunny) -> bool: return b.is_there() and b.global_position.distance_to(c) < 0.6)
	expect(near <= 3, "after a run through the middle only %d are near, %d rolled" % [near, rolled.size()])
	expect(_count(func(b: Bunny) -> bool: return b.global_position.y < 0.3 or b.global_position.y > 3.0) == 0, "nobody is lost")
	await secs(14.0)
	near = _count(func(b: Bunny) -> bool: return b.global_position.distance_to(_cat().global_position) < 2.4)
	expect(near >= 6, "the cat stands still, and %d have come to look" % near)


func _follow() -> void:
	await _start()
	await _put(HOME + Vector3(0.9, 0.03, 0.3), -PI * 0.5)
	await secs(3.0)
	hold("forward", 0.45)
	await secs(9.0)
	release("forward")
	var c := _cat().global_position
	var n := _count(func(b: Bunny) -> bool: return b.global_position.distance_to(c) < 3.6)
	expect(c.distance_to(HOME) > 3.0 and n >= 5, "the cat has walked %.1f m, %d came along" % [c.distance_to(HOME), n])


## Like sheep: from behind, slowly, into the slipper.
func _drive() -> void:
	await _start()
	var h: Node3D = part.herd
	var door: Vector3 = part.slipper.door()
	for b: Bunny in h.list:
		b.global_position = door + Vector3(0.7 + 0.16 * (b.num % 5), 0.02, 0.3 - 0.16 * (b.num / 5))
	await _put(door + Vector3(2.4, 0.03, 0.2), PI * 0.5)
	var t := 0.0
	while t < 60.0 and h.in_slipper() < 14:
		await wait()
		t += get_process_delta_time()
		# a shepherd: goes behind the one that is furthest from the door, and walks at it
		var worst: Bunny = null
		for b: Bunny in h.list: if not b.home and b.is_there() and (worst == null or b.global_position.distance_to(door) > worst.global_position.distance_to(door)): worst = b
		if worst == null: continue
		var cat := _cat()
		var push := (door - worst.global_position) * Vector3(1, 0, 1)
		var behind := worst.global_position - push.normalized() * 0.75
		var to := (behind if behind.distance_to(cat.global_position) > 0.45 and (worst.global_position - cat.global_position).normalized().dot(push.normalized()) < 0.8 else worst.global_position) - cat.global_position
		cat.camera.yaw = atan2(-to.x, -to.z)
		hold("forward", 0.42)
	release("forward")
	expect(h.in_slipper() == 14, "%d in the slipper after %.0f s" % [h.in_slipper(), t])
	await secs(0.6)
	expect(words.has(&"under_flock"), "a good shepherd")


func _dust() -> void:
	await _start([&"sneeze"])
	var h: Node3D = part.herd
	var b: Bunny = h.list[3]
	await _put(HOME + Vector3(0, 0.03, 0.9), 0.0)
	h.set_process(false)
	_alone(b, HOME)
	await wait(4)
	h.set_process(true)
	b.wait = 5.0
	var s: Node = under.part(&"sneeze")
	s.filler.full = 0.9
	s.sneeze()
	await secs(0.6)
	expect(b.state == Bunny.DUST and b.whole < 0.5, "a sneeze: pff")
	expect(not words.has(&"sneeze_start"), "and nobody gets points for a machine")
	var was := b.global_position
	await secs(11.5)
	expect(b.state != Bunny.DUST and b.whole > 0.9, "after ten seconds it is there again")
	expect(b.global_position.distance_to(was) > 0.3, "%.1f m further" % b.global_position.distance_to(was))
	var c: Bunny = h.list[5]
	c.global_position = HOME
	c.wait = 3.0
	await _put(HOME + Vector3(0, 0.9, 0.05), 0.0)
	await secs(1.2)
	expect(c.state == Bunny.DUST, "the cat has landed on one")
	var d: Bunny = h.list[6]
	await _put(HOME + Vector3(2, 0.03, 0.0), 0.0)
	h.set_process(false)
	d.global_position = _cat().global_transform * Vector3(0, 0.0, -0.27)
	await wait(2)
	h.set_process(true)
	d.wait = 4.0
	press("paw", 0.06)
	var flew := false
	for i in 60:
		await wait()
		flew = flew or d.state in [Bunny.FLY, Bunny.ROLL]
	expect(flew, "a paw bats one through the air")


func _wash() -> void:
	await _start()
	var b: Bunny = part.herd.list[2]
	await _put(HOME + Vector3(0, 0.03, 0.5), 0.0)
	b.global_position = _cat().global_transform * Vector3(0.03, 0.0, -0.36)
	b.wait = 3.0
	var r := b.radius()
	_cat().acts.rest = &"groom"
	await secs(4.5)
	expect(b.radius() > r * 1.15, "a washed one is rounder: %.0f to %.0f mm" % [r * 1000, b.radius() * 1000])
	expect(words.has(&"under_barber"), "and proud")


func _duvet() -> void:
	await _start()
	await _put(HOME + Vector3(0.0, 0.03, 0.9), 0.4)
	_cat().acts.rest = &"loaf"
	var t := 0.0
	var first := 0.0
	while t < 40.0 and part.on_cat() < 7:
		await wait()
		t += get_process_delta_time()
		if part.on_cat() > 0 and first == 0.0: first = t
	expect(first > 2.0 and first < 12.0, "the first one sits on the cat after %.1f s" % first)
	expect(part.on_cat() >= 6, "%d sit there after %.1f s" % [part.on_cat(), t])
	expect(words.has(&"under_duvet"), "under a blanket")
	var seats: Array = part.herd.blanket.seated.duplicate()
	press("jump")
	var flew := 0
	for i in 40:
		await wait()
		flew = maxi(flew, seats.filter(func(b: Variant) -> bool: return b != null and b.state == Bunny.FLY).size())
	expect(flew >= 5, "the cat jumps, %d fly" % flew)
	await secs(3.0)
	await _put(HOME + Vector3(0.0, 0.03, 0.9), 0.4)
	_cat().acts.rest = &"loaf"
	t = 0.0
	while t < 40.0 and part.on_cat() < 4:
		await wait()
		t += get_process_delta_time()
	var n: int = part.on_cat()
	hold("forward", 0.6)
	await secs(0.5)
	var still: int = part.on_cat()
	await secs(1.6)
	release("forward")
	expect(n >= 4 and still > 0 and part.on_cat() == 0, "who gets up slowly loses them one by one: %d, %d, %d" % [n, still, part.on_cat()])


## Far from home, and up on the overlook: they come out of the dust there.
func _far() -> void:
	await _start()
	await _put(Vector3(23.0, 2.42, 0.4), 1.0)
	_cat().acts.rest = &"loaf"
	var t := 0.0
	while t < 45.0 and part.on_cat() < 5:
		await wait()
		t += get_process_delta_time()
	expect(part.on_cat() >= 5, "%d on the cat on the overlook after %.1f s" % [part.on_cat(), t])


func _nap() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
	await _start()
	await TexBaker.finish()
	await _put(HOME + Vector3(-0.4, 0.03, 1.0), 2.7)
	_cat().acts.rest = &"loaf"
	var c := _cat().global_position
	var shots: Array[Image] = []
	var x := _cat().global_basis.x
	var a := _cat().ahead()
	look(c + a * 0.75 + x * 0.42 + Vector3.UP * 0.30, c + Vector3.UP * 0.15, 42.0)
	for i in 6:
		await secs(1.0 if i == 0 else 3.0)
		shots.append(await picture(640))
	look(c - a * 0.15 + x * 0.9 + Vector3.UP * 0.42, c + Vector3.UP * 0.15, 40.0)
	await wait(8)
	shots.append(await picture(640))
	look(c + a * 0.55 + x * 0.05 + Vector3.UP * 0.22, c + Vector3.UP * 0.19, 40.0)
	await wait(8)
	shots.append(await picture(640))
	press("jump")
	for i in 4:
		await secs(0.22)
		shots.append(await picture(640))
	paste("under/bunny_nap", shots, 3)


func _film() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
	await _start()
	await TexBaker.finish()
	await _put(HOME + Vector3(0.0, 0.03, 3.2), 0.0)
	var shots: Array[Image] = []
	look(HOME + Vector3(2.6, 0.55, 1.3), HOME + Vector3(0, 0.1, 0.2), 50.0)
	await secs(1.0)
	for i in 3:
		await secs(0.7)
		shots.append(await picture(640))
	hold("forward")
	hold("run")
	for i in 6:
		await secs(0.22)
		shots.append(await picture(640))
	release("forward")
	release("run")
	await secs(5.0)
	var c := _cat().global_position
	look(c + _cat().ahead() * -0.9 + Vector3(0, 0.45, 0), c + _cat().ahead() * 1.0, 60.0)
	for i in 3:
		await secs(2.0)
		shots.append(await picture(640))
	paste("under/bunny_film", shots, 3)


# --- the sleeper ---

func _sleeper() -> void:
	await there([&"cliffs", &"sleeper"])
	var s: Node3D = under.part(&"sleeper")
	var scale_: Node3D = under.part(&"cliffs").scale_
	expect(s.is_asleep() and s.c.at.distance_to(scale_.spot(1)) < 0.05, "he lies in the south pan")
	_cat().teleport(Vector3(39.0, 0.52, 3.2), -PI * 0.5)
	await secs(1.2)
	s._called(&"ask", _cat().global_position)
	var moved := 0.0
	for i in 20:
		await wait()
		moved = maxf(moved, s._ear)
	expect(moved > 0.0 and s.is_asleep(), "one ear hears the meow, he sleeps on")
	scale_.hit(0, 45.0)
	await secs(0.2)
	expect(s.state == s.FLIES, "the jar comes down, he flies")
	var top := 0.0
	var t := 0.0
	while t < 60.0 and not s.is_asleep():
		await wait()
		t += get_process_delta_time()
		top = maxf(top, s.c.at.y)
	expect(top > 5.0, "%.1f m high" % top)
	expect(s.is_asleep() and s.c.at.distance_to(scale_.spot(1)) < 0.1, "after %.0f s he lies there again" % t)


func _pan() -> void:
	await there([&"cliffs", &"vinyl", &"sleeper"])
	var s: Node3D = under.part(&"sleeper")
	await secs(0.5)
	s.thrown(Vector3(-2.0, 5.0, 0.5))
	await secs(0.3)
	_cat().teleport(under.part(&"cliffs").scale_.spot(1) + Vector3.UP * 0.05, 0.0)
	var t := 0.0
	while t < 90.0 and not s.is_asleep():
		await wait()
		t += get_process_delta_time()
	expect(s.state == s.RECORD, "his pan is taken: after %.0f s he sleeps on the record" % t)
	var a: Vector3 = s.c.at
	await secs(3.0)
	expect(s.c.at.distance_to(a) > 0.3, "and turns with it, %.2f m in 3 s" % s.c.at.distance_to(a))
	under.part(&"vinyl").spin(7.5)
	await secs(1.6)
	expect(s.flights == 2, "too fast even for him")
	await home()
	expect(not s.c.visible, "nobody is there when the cat is in the house")


func _fat() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
	await there([&"cliffs", &"sleeper"])
	await TexBaker.finish()
	var s: Node3D = under.part(&"sleeper")
	_cat().teleport(Vector3(41.2, 0.52, 2.2), -2.2)
	await secs(2.5)
	var p: Vector3 = s.c.at
	var shots: Array[Image] = []
	for w: Array in [[p + Vector3(-1.3, 0.75, 0.7), p + Vector3.UP * 0.05, 45.0], [p + Vector3(-0.50, 0.30, 0.10), p + Vector3.UP * 0.05, 45.0]]:
		look(w[0], w[1], w[2])
		await wait(8)
		shots.append(await picture(640))
	s._storm(true, null)
	await secs(2.2)
	look(p + s.c.body.global_basis * Vector3(0.12, 0.26, -0.62), p + Vector3.UP * 0.14, 38.0)
	await wait(4)
	shots.append(await picture(640))
	s._storm(false, null)
	s.thrown(Vector3(-2.5, 6.5, 0.3))
	for i in 9:
		await secs(0.42 if i < 4 else (0.5 if i < 6 else 1.8))
		p = s.c.at
		look(p + Vector3(-1.2, 0.35, 0.9), p + Vector3.UP * 0.1, 45.0)
		await wait(3)
		shots.append(await picture(640))
	paste("under/sleeper", shots, 3)


func _cost() -> void:
	await there([&"cliffs", &"bunnies", &"sleeper"])
	part = under.part(&"bunnies")
	var s: Node3D = under.part(&"sleeper")
	await TexBaker.finish()
	await _put(HOME + Vector3(0, 0.03, 1.6), 0.0)
	game_view()
	await secs(1.0)
	await perf("the herd before the cat", 3.0)
	await _micro("herd", func() -> int: return part.cost_usec)
	part.visible = false
	await perf("the same without the herd", 3.0)
	part.visible = true
	await _put(Vector3(40.6, 0.55, 3.2), -PI * 0.5)
	await perf("beside the sleeper", 3.0)
	await _micro("sleeper, near", func() -> int: return s.cost_usec)
	s.thrown(Vector3(-1.0, 7.0, 0.0))
	await _micro("sleeper, flies and walks", func() -> int: return s.cost_usec)


func _micro(what: String, of: Callable) -> void:
	var sum := 0
	var most := 0
	for i in 180:
		await wait()
		sum += of.call()
		most = maxi(most, of.call())
	print("  ok    %s: %d us in a picture, %d at most" % [what, sum / 180, most])


## Led to the great metronome they hop with it, all at once.
func _beat() -> void:
	await _start([&"spire", &"metronome"])
	var m: Node3D = under.part(&"metronome")
	await _put(Vector3(23.0, 2.42, 0.0))
	for b: Bunny in part.herd.list: b.global_position = Vector3(28.0 + 0.3 * (b.num % 4), 0.52, 0.2 + 0.3 * (b.num / 4))
	var hits: Array[int] = []
	for i in 4:
		await m.ticked
		await wait(5)
		hits.append(_count(func(b: Bunny) -> bool: return b.state == Bunny.HOP))
	expect(hits.max() >= 9, "so many hop with the beat: %s" % [hits])


## Does the fat hold in every pose that he takes? Each from twelve sides, so that no seam of the skin opens unseen. --pose=loaf,snooze for some of them, --much=0 for a slim one
func _poses() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
	await there([&"cliffs", &"sleeper"])
	await TexBaker.finish()
	var s: Node3D = under.part(&"sleeper")
	_cat().teleport(Vector3(40.9, 0.52, 2.2), -2.2)          # near, or he does not move at all
	Marmalade.fatten(s.c.body.skel, float(World.arg("much", "1")))
	s._storm(true, null)          # the one eye, close, and the edge of his bib on the brass
	await secs(2.2)
	look(s.c.at + s.c.body.global_basis * Vector3(0.10, 0.20, -0.62), s.c.at + Vector3.UP * 0.085, 38.0)
	await wait(4)
	await snap("under/sleeper_eye", 960)
	s._storm(false, null)
	await secs(1.2)
	for pose: String in World.arg("pose", "snooze,loaf,sit,groom,stand").split(","):
		s.c.act(StringName(pose))
		await secs(2.0)
		var shots: Array[Image] = []
		var p: Vector3 = s.c.at + Vector3.UP * (0.10 if pose in ["loaf", "snooze", "curl"] else 0.15)
		for i in 12:
			look(p + Vector3(0.0, 0.20, 0.62).rotated(Vector3.UP, s.c.yaw + PI + TAU * i / 12.0), p, 44.0)
			await wait(3)
			shots.append(await picture(480))
		paste("under/sleeper_%s%s" % [pose, World.arg("much", "")], shots, 4)
