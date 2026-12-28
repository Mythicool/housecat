extends "res://tests/t_under_spire.gd"
## The way of a player through the parts of wave one, with the keys of a player only: from the crack under the sofa over the bridge up the spire, over the key to the cliffs, down into the pan of the scale, and to the records.
##   --only=whole   all of it in one go
##   --only=steps   each step from the place before it, so that one start tells everything that is wrong
##   --only=crown   from the cushion of the arrival to the last step of the tower, over the pincushion to the crown, and a bite into the red tassel
##   --only=bounce  only the end of it: the pincushion, with a player who knows how, and with one who holds everything
##   --only=pins    WIN=1: the pincushion from near, and what the player sees while it throws
##   --only=marble  one tap sets it going, and there is time to run to the other pan before it lands
##   --only=film    WIN=1: the whole way as the player sees it, one picture for each step
##   --all          with the parts of all others in the hall too

const PARTS: Array = [&"spire", &"cliffs", &"vinyl"]
const FISH := 12          ## so many steps of the way up end on the tin where the key begins
## paw: the paw key is held until what stands there has fallen. drop: over the edge, until the paws are down again
const ON: Array[Array] = [
	["jump", Vector3(40.4, 7.2, -2.35)], ["walk", Vector3(43.8, 7.2, -1.13)], ["walk", Vector3(45.7, 7.2, -1.6)], ["walk", Vector3(46.0, 7.2, -2.82)], ["walk", Vector3(43.8, 7.37, -2.82)],
	["paw", Vector3(43.2, 7.37, -2.82)], ["drop", Vector3(42.5, 1.7, -3.0)], ["walk", Vector3(41.0, 0.5, -3.4)], ["walk", Vector3(41.1, 0.5, 0.0)], ["walk", Vector3(41.0, 0.5, 4.6)], ["walk", Vector3(38.0, 0.5, 7.6)],
	["walk", Vector3(33.6, 0.5, 9.0)], ["walk", Vector3(32.2, 0.6, 10.2)], ["jump", Vector3(30.6, 1.1, 12.2)]]

var _list: Array[Image] = []


func go() -> void:
	var asked := [&"steps", &"whole", &"marble", &"bounce", &"crown"].filter(func(id: StringName) -> bool: return wants(id))
	if asked.size() > 1: await load_place([] if World.args.has("all") else PARTS + [&"storm"])          # only the first call can choose, so it takes what all of them need
	for id: StringName in asked:
		if under and under.inside: await home()          # two of them begin at the sofa
		await call("_" + id)
	if World.arg("only").contains("film"): await _whole(true)
	if World.arg("only").contains("pins"): await _pins()


static func way() -> Array: return WAY.slice(0, FISH) + ON


func _step(how: String, to: Vector3) -> bool:
	match how:
		"walk": return await _walk(to, false)
		"jump": return await _jump(to, 0.35)
		"climb": return await _climb_up(to)
		"paw": return await _paw(to)
	return await _drop(to)


func _paw(to: Vector3) -> bool:
	var pieces: Node = under.part(&"cliffs").pieces
	var p: Object = null
	for q: Object in pieces.all: if q.above and q.home.origin.distance_to(to) < 0.8: p = q
	var cat := World.cat as Cat
	hold("forward")          # until the nose is there
	for i in 90:
		_aim(p.home.origin)
		await get_tree().physics_frame
		if cat.global_position.distance_to(p.home.origin) < 0.42: break
	release("forward")
	hold("paw")
	var t := 0
	while t < 720 and is_instance_valid(p.thing) and p.thing.global_position.y > p.home.origin.y - 0.4:
		await get_tree().physics_frame
		t += 1
	release("paw")
	print("  the %s falls after %.1f s with the paw" % [p.kind, t / 60.0])
	return t < 720


func _drop(to: Vector3) -> bool:
	var cat := World.cat as Cat
	var from := cat.global_position.y
	hold("forward")
	var t := 0
	while t < 420 and not (cat.mode == Cat.Mode.GROUND and cat.global_position.y < from - 1.0):
		_aim(Vector3(to.x, cat.global_position.y, to.z))
		if cat.global_position.y < from - 0.3: release("forward")
		await get_tree().physics_frame
		t += 1
	release("forward")
	await secs(0.2)
	print("  down %.1f m onto %s at %s" % [from - cat.global_position.y, cat.floor_body.name if cat.floor_body else "nothing", cat.global_position])
	return cat.floor_body == under.part(&"cliffs").scale_._pans[0]


static func _to(from: Vector3, at: Vector3) -> float: return atan2(from.x - at.x, from.z - at.z)


func _steps() -> void:
	await there([] if World.args.has("all") else PARTS)
	var cat := World.cat as Cat
	var list := way()
	var bad := 0
	for i in range(FISH - 1, list.size()):
		cat.teleport((list[i - 1][1] as Vector3) + Vector3(0.45 if list[i][0] == "drop" else 0.0, 0.03, 0), _to(list[i - 1][1], list[i][1]))          # where the jar was there is none now
		await secs(0.4)
		if await _step(list[i][0], list[i][1]): continue
		bad += 1
		print("  step %d, %s to %s ended at %s, mode %s, on %s" % [i, list[i][0], list[i][1], cat.global_position, cat.mode, cat.floor_body])
	expect(bad == 0, "%d of %d steps after the spire work alone" % [list.size() - FISH + 1 - bad, list.size() - FISH + 1])


# --- the crown ---

const PINS := Vector3(35.75, 15.02, 1.88)          ## the top of the pincushion
const TOP := Vector3(36.0, 18.2, 0.0)


## The cat sits on the pincushion and the jump key is held. patient: the stick is only pushed when the crown passes by. Returns the seconds until it stands on the crown, or -1.
func _bounce_up(patient: bool, most := 24.0) -> float:
	var cat := World.cat as Cat
	var high := 0.0
	var t := 0
	var bones := 0.0
	hold("jump")
	while t < most * 60.0:
		_aim(TOP)
		high = maxf(high, cat.global_position.y)
		bones = maxf(bones, cat.light_bones)
		if patient:
			if cat.mode == Cat.Mode.FALL and cat.global_position.y > 17.85: hold("forward")
			elif cat.global_position.y < 17.5: release("forward")
		else: hold("forward")
		if cat.mode == Cat.Mode.GROUND and cat.global_position.y > 17.7: break
		if cat.global_position.y < 13.0: break
		await get_tree().physics_frame
		t += 1
	release("forward")
	release("jump")
	print("  %s: %.1f s, highest %.2f m, bones %.2f, it ends at %s" % ["patient" if patient else "holds everything", t / 60.0, high, bones, cat.global_position])
	return t / 60.0 if cat.global_position.y > 17.7 else -1.0


func _bounce() -> void:
	await there([&"spire"])
	var cat := World.cat as Cat
	for patient: bool in [true, false]:
		for from: Vector3 in [PINS, PINS + Vector3(-0.2, 0, 0.1), PINS + Vector3(0.2, 0, -0.15)]:
			cat.teleport(from + Vector3.UP * 0.03, 0.0)
			await secs(0.5)
			var t := await _bounce_up(patient)
			if patient: expect(t > 2.0, "over the pincushion to the crown in %.1f s" % t)
			await secs(0.5)
	expect(is_equal_approx(cat.light_bones, Under.SOFT_AIR), "its bones are as before: %.2f" % cat.light_bones)
	cat.teleport(PINS + Vector3(0.0, 0.03, 0.0), 0.0)
	await secs(0.5)
	_aim(TOP)
	await press("jump", 0.12)
	var once := 0.0
	for i in 70:
		once = maxf(once, cat.global_position.y)
		await get_tree().physics_frame
	expect(once < 16.8, "one jump alone ends at %.1f m, the crown lies at 18.2" % once)
	expect(cat.rescues == 0, "nobody had to rescue the cat")


func _pins() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
	await there([&"spire"])
	await TexBaker.finish()
	var cat := World.cat as Cat
	cat.teleport(Vector3(35.0, 14.43, 0.9), _to(Vector3(35.0, 0, 0.9), PINS))
	await secs(1.0)
	for v: Array in [[Vector3(34.55, 14.75, 0.35), Vector3(35.6, 14.75, 1.6), 55.0], [Vector3(35.05, 15.0, 2.75), Vector3(35.75, 14.72, 1.88), 45.0], [Vector3(33.9, 14.9, 3.2), Vector3(35.9, 16.2, 0.9), 78.0]]:
		look(v[0], v[1], v[2])
		await wait(25)
		_list.append(await picture(480))
	game_view()
	cat.teleport(PINS + Vector3(0.0, 0.03, 0.0), 0.0)
	await secs(0.5)
	_aim(TOP)
	await wait(20)
	_list.append(await picture(480))
	hold("jump")
	var t := 0
	while t < 1200 and cat.stunt.row < 4:
		_aim(TOP)
		await get_tree().physics_frame
		t += 1
	for i in 8:
		for k in 9:
			_aim(TOP)
			if cat.global_position.y > 17.85: hold("forward")
			await get_tree().physics_frame
		_list.append(await picture(480))
	release("jump")
	release("forward")
	paste("under/pins", _list, 4)


func _crown() -> void:
	await load_place([] if World.args.has("all") else [&"spire", &"storm"])
	await under.build(true)
	var cat := World.cat as Cat
	under.visits = 0
	under.enter(&"sofa")
	while under.is_travelling or not under.inside: await get_tree().physics_frame
	var t0 := Engine.get_physics_frames()
	var end := await _go_up("walk")
	expect(end == WAY.size(), "from the sofa to the last step: %d of %d places in %.0f s" % [end, WAY.size(), (Engine.get_physics_frames() - t0) / 60.0])
	expect(await _jump(PINS, 0.35), "onto the pincushion: %s" % cat.global_position)
	var t := await _bounce_up(true)
	expect(t > 0.0, "and up to the crown in %.1f s" % t)
	print("  from the sofa to the crown with keys only: %.0f s" % ((Engine.get_physics_frames() - t0) / 60.0))
	var part: Node = under.part(&"storm")
	if part == null: return
	await secs(0.4)
	if cat.global_position.y < 18.1: await _jump(TOP, 0.35)
	await _walk(TOP, false)
	expect(cat.global_position.y > 18.1 and cat.is_on_floor(), "the cat stands on the velvet: %s" % cat.global_position)
	for i in 30:
		_aim(part.keys.end())
		await get_tree().physics_frame
	press("jump", 0.05)
	for i in 6: await get_tree().physics_frame
	hold("mouth")
	for i in 90:
		if part.keys.has_cat(): break
		await get_tree().physics_frame
	expect(part.keys.has_cat(), "and it bites the tassel of the keys, at %s" % cat.global_position)
	release("mouth")
	expect(cat.rescues == 0, "nobody had to rescue the cat")


# --- the marble ---

func _marble() -> void:
	await there([&"cliffs"])
	var cat := World.cat as Cat
	var part: Node = under.part(&"cliffs")
	var m: Node3D = part.marble
	var down: Vector3 = (m.TO - m.FROM).normalized()
	var tricks: Array = []
	Bus.trick.connect(func(id: StringName, words: String, _points: int, _at: Vector3) -> void: tricks.append("%s %s" % [id, words]))
	var hit := [-1, 0.0, 0]
	part.scale_.landed.connect(func(pan: int, much: float, by: Node3D) -> void: if by != null and by == m.loose: hit.assign([pan, much, Engine.get_physics_frames()]))
	cat.teleport(m.place_of(m.LIES) - down * 0.5 + Vector3.UP * 0.05, atan2(-down.x, -down.z))
	await secs(0.6)
	_aim(m.ball.global_position)
	expect(m.v == 0.0 and not m.runs and cat.is_on_floor(), "it lies still in its hair tie, the cat stands behind it: %s" % cat.global_position)
	await press("paw", 0.08)
	await secs(1.2)
	if not expect(m.runs, "one tap gets it over the tie, %.2f m/s" % m.v): return
	var t0 := Engine.get_physics_frames()
	await _walk(Vector3(45.1, 4.6, 2.5), true, 4.0)
	await _walk(Vector3(45.0, 4.6, 3.2), true, 4.0)
	hold("forward")          # at a run it would fly over the pan
	while cat.global_position.x > 43.2 and (Engine.get_physics_frames() - t0) < 600:
		_aim(Vector3(42.4, cat.global_position.y, 3.2))
		await get_tree().physics_frame
	release("forward")
	while cat.floor_body != part.scale_._pans[1] and (Engine.get_physics_frames() - t0) < 700: await get_tree().physics_frame
	var ready_after := (Engine.get_physics_frames() - t0) / 60.0
	expect(cat.floor_body == part.scale_._pans[1] and hit[0] < 0, "the cat is in the other pan after %.1f s, before the marble: %s" % [ready_after, cat.global_position])
	var best := 0.0
	while (Engine.get_physics_frames() - t0) < 1500 and (hit[0] < 0 or cat.mode != Cat.Mode.GROUND):
		await get_tree().physics_frame
		best = maxf(best, cat.velocity.y)
		if hit[0] >= 0 and hit[1] > 0.0 and best == 0.0 and cat.mode == Cat.Mode.GROUND: break
	print("  the marble has come down after %.1f s on pan %d with %.0f newton seconds" % [(hit[2] - t0) / 60.0, hit[0], hit[1]])
	expect(hit[0] == 0 and best > 6.0, "it lands in the north pan, and the cat flies with %.1f m/s" % best)
	expect(tricks.has("under_marble Self-service"), "all alone: %s" % [tricks])
	cat.teleport(Vector3(26.0, 0.5, 0.0), PI * 0.5)
	t0 = Engine.get_physics_frames()
	while m.loose != null and (Engine.get_physics_frames() - t0) < 2400: await get_tree().physics_frame
	expect(m.loose == null and m.ball.visible and m.s == m.LIES, "%.0f s later it lies in its tie again" % ((Engine.get_physics_frames() - t0) / 60.0))
	expect(cat.rescues == 0, "nobody had to rescue the cat")


func _whole(film := false) -> void:
	await load_place([] if World.args.has("all") else PARTS)
	await under.build(true)
	if film:
		DirAccess.make_dir_recursive_absolute(dir.path_join("under"))
		await TexBaker.finish()
		game_view()
	var cat := World.cat as Cat
	under.visits = 0
	under.enter(&"sofa")
	while under.is_travelling or not under.inside: await get_tree().physics_frame
	var t0 := Engine.get_physics_frames()
	var list := way()
	var bad := 0
	for i in list.size():
		var from := cat.global_position
		var t := Engine.get_physics_frames()
		var ok := await _step(list[i][0], list[i][1])
		if film: _list.append(await picture(384))
		if ok: continue
		bad += 1
		print("  step %d, %s from %s to %s ended at %s after %.1f s, mode %s, on %s" % [i, list[i][0], from, list[i][1], cat.global_position, (Engine.get_physics_frames() - t) / 60.0, cat.mode, cat.floor_body])
		cat.teleport((list[i][1] as Vector3) + Vector3(0, 0.03, 0), cat.yaw)          # so that one start tells about the rest too
		await secs(0.4)
	expect(bad == 0, "from the sofa to the records with keys only: %d of %d steps, %.0f s" % [list.size() - bad, list.size(), (Engine.get_physics_frames() - t0) / 60.0])
	var v: Node = under.part(&"vinyl")
	hold("forward")
	for i in 150:
		var out: Vector3 = cat.global_position - v.records[0].global_position
		_aim(cat.global_position + Vector3(out.z, 0.0, -out.x) * -signf(v.records[0].speed) - out * 0.5)
		await get_tree().physics_frame
	release("forward")
	expect(v.turns(0) > 6.0, "and the first record turns below its paws: %.0f turns a minute" % v.turns(0))
	expect(cat.rescues == 0, "nobody had to rescue the cat")
	if film: paste("under/way", _list, 6)
