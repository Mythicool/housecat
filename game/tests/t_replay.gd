extends CatBench
## H7. --auto=t_replay --ui --mind --only=cameras,moments,nose,tv,evening,off,diary,album,save,seams,cost,again,back      again and back work with BLIND=1. off and evening in one run: evening first
## No screenshots. Only the package's normal, isolated user:// test stores are written.
## Teleports, metadata and scene props below are fixtures; use/paw/mouth/menu actions go through input.
## Bench._run/done prints the standard RESULT line, including failures caught by ErrorLog.

const PARTS := ["cameras", "moments", "nose", "tv", "evening", "off", "diary", "album", "save", "seams", "cost", "again", "back"]
const FLOOR := Vector3(-2.6, 0.025, 1.5)

class ErrorLog extends Logger:
	var messages: Array[String] = []
	var mutex := Mutex.new()
	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _notify: bool, type: int, _traces: Array[ScriptBacktrace]) -> void:
		if type == Logger.ERROR_TYPE_WARNING: return
		mutex.lock()
		messages.append("%s:%d %s %s" % [file, line, code, rationale])
		mutex.unlock()
	func take() -> Array[String]:
		mutex.lock()
		var out := messages.duplicate()
		messages.clear()
		mutex.unlock()
		return out

var cat: Cat
var bot: CatBot
var cams: PetCams
var tv: Television
var night: FilmNight
var album: Album
var log_ := ErrorLog.new()
var deadline := 0
var tricks: Array = []
var overs: Array = []
var film_overs: Array = []
var reel_overs: Array = []
var stages: Dictionary = {}
var fixtures: Array[Node] = []
var remote_places: Dictionary = {}


func go() -> void:
	cat = World.cat as Cat
	cams = PetCams.me
	tv = Television.now
	night = FilmNight.me
	album = Album.me
	if not expect(cat != null and cams != null and tv != null and night != null and album != null and World.sim != null, "H7 boot: cat, three-camera service, TV, evening, album and Sim exist"):
		return
	bot = CatBot.new(self)
	OS.add_logger(log_)
	Bus.trick.connect(func(id: StringName, _words: String, points: int, _at: Vector3) -> void: tricks.append([id, points]))
	night.over.connect(func(how: StringName) -> void: overs.append(how))
	tv.film_over.connect(func(f: Film) -> void: film_overs.append(f.id))
	tv.reel_over.connect(func(whole: bool) -> void: reel_overs.append(whole))
	World.set_state(&"playing")
	(World.sim as Sim).begin_life()
	for part: String in World.arg("only", ",".join(PARTS)).split(",", false):
		if not expect(part in PARTS, "selected H7 part '%s' exists" % part): continue
		deadline = ms() + 120000
		await reset_part()
		print(" ", part)
		await call("_" + part)
		await clean()
		var errors := log_.take()
		expect(errors.is_empty(), "%s: %d engine/script/shader errors: %s" % [part, errors.size(), "; ".join(errors)])
		expect(ms() <= deadline, "%s: completed inside its budget" % part)
	OS.remove_logger(log_)


func _process(_dt: float) -> void:
	if tv and tv.film:
		var key := str(tv.film.id)
		if not stages.has(key): stages[key] = []
		if stages[key].is_empty() or stages[key].back() != tv.stage: stages[key].append(tv.stage)


## Time of the game, so that a slow computer has just as many ticks for everything.
func ms() -> int: return Engine.get_physics_frames() * 1000 / 60


func until(test: Callable, seconds := 3.0) -> bool:
	var end := mini(deadline, ms() + int(seconds * 1000.0))
	while ms() < end:
		if test.call(): return true
		await get_tree().process_frame
	return test.call()


## A duration is used only for a specified stability/negative assertion, sampling every frame.
## Fails on the first violation; a timeout/budget exhaustion cannot pass it.
func stable(test: Callable, seconds: float) -> bool:
	var end := ms() + int(seconds * 1000.0)
	while ms() < end and ms() < deadline:
		if not test.call(): return false
		await get_tree().process_frame
	return ms() >= end and test.call()


func key(action: String) -> void:
	var frame := Engine.get_process_frames()
	hold(action)
	await until(func() -> bool: return Engine.get_process_frames() > frame + 1, 0.5)
	release(action)
	# The menu must observe the released direction before another tap can step again.
	frame = Engine.get_process_frames()
	await until(func() -> bool: return Engine.get_process_frames() > frame + 1, 0.5)


func quiet(on: bool) -> void:
	var human := World.human as Human
	if human == null or human.mind == null: return
	if on: human.mind._cancel() # fixture cleanup, never starts a scene under test
	human.mind.set_physics_process(not on)
	human.mind.patience = 0.85
	human.mind.love = 0.55


func clean() -> void:
	bot.let_go_all()
	for a: String in _down.keys(): release(a)
	if World.ui is Ui: World.ui.go_on()
	get_tree().paused = false
	World.set_state(&"playing")
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	World.clock.speed = 1.0
	World.clock.running = false
	quiet(true)
	tv.stop_films()
	tv.switch(false, &"human")
	cat.teleport(FLOOR)
	cat.locked = false
	if World.human is Human:
		(World.human as Human).stop_play()
		(World.human as Human).mood(&"rest")
	for node in fixtures:
		if is_instance_valid(node): node.queue_free()
	fixtures.clear()
	for p: Prop in remote_places:
		if is_instance_valid(p):
			p.global_transform = remote_places[p]
			p.linear_velocity = Vector3.ZERO
			p.angular_velocity = Vector3.ZERO
	remote_places.clear()
	quiet(false)


func reset_part() -> void:
	await clean()
	quiet(true)
	World.clock.set_time(12.0, 3)
	cams.unpack({})
	album.unpack({})
	cams.shown_day = 0
	cams._selfie = -100.0
	cams._hero = null
	cams._hero_left = 0.0
	cams._words = ""
	cams._words_at = -100.0
	cams._judged.clear()
	cams.told.clear()
	for i in cams.cams.size():
		var c := cams.cams[i]
		if not expect(c.alive(), "reset: camera %d is intact" % (i + 1)): continue
		c.prop.global_transform = PetCams.home(i)
		c.prop.linear_velocity = Vector3.ZERO
		c.prop.angular_velocity = Vector3.ZERO
		c.prop.sleeping = true
		c.prop.who = &""
		c._was = c.prop.global_position
		c.wild = 0.0
		c.nose = 0.0
		c.turned = false
		c.remove_meta("falls")
		Props.follow_room(c.prop)
	night.seen_tonight.clear()
	night.given_up = 0
	night._tries = 0
	night._day = World.clock.day
	night._next = 0.0
	night._in_front = false
	night._bites = 0
	tricks.clear()
	overs.clear()
	film_overs.clear()
	reel_overs.clear()
	stages.clear()
	var errors := log_.take()
	expect(errors.is_empty(), "reset produced %d errors: %s" % [errors.size(), "; ".join(errors)])


func stand(at: Vector3, to := Vector3.ZERO) -> bool:
	bot.let_go_all()
	var yaw := CatBot.yaw_to(at, to)
	cat.teleport(at, yaw)
	World.cam.yaw = yaw
	return await until(func() -> bool: return bot.is_calm(), 1.0)


func files_in(path: String, prefix: String) -> PackedStringArray:
	var out := PackedStringArray()
	for file in DirAccess.get_files_at(path):
		if file.begins_with(prefix) and file.ends_with(".jpg"): out.append(file)
	return out


func trick_count(id: StringName) -> int:
	return tricks.filter(func(t: Array) -> bool: return t[0] == id).size()


func film_with(kind: StringName) -> Film:
	for f in cams.films:
		if f.kind == kind: return f
	return null


func capture(weight := 0.8) -> Film:
	await stand(FLOOR, cams.cams[0].lens().origin)
	var id := cams._next_id
	Bus.moment.emit(weight, cat.global_position + Vector3.UP * 0.14)
	await until(func() -> bool: return cams.films.any(func(f: Film) -> bool: return f.id == id and f.tex != null), 5.0)
	for f in cams.films:
		if f.id == id: return f
	return null


## Playback fixtures reuse a REAL recorded texture; never paint a substitute image.
func reel_fixture(kinds: Array) -> Array[Film]:
	var source := await capture()
	var list: Array[Film] = []
	if not expect(source != null, "playback fixture: 0.8 moment produced a textured film"): return list
	cams.films.clear()
	for i in kinds.size():
		var f := Film.from(source.pack())
		f.id = 100 + i
		f.kind = kinds[i]
		f.weight = 0.7 + i * 0.05
		f.seen = false
		f.tex = source.tex
		f.crimes.clear()
		list.append(f)
		cams.films.append(f)
	return list


func box(at: Vector3, size_: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size_
	c.shape = s
	b.add_child(c)
	b.collision_layer = World.L_WORLD
	b.position = at
	World.stage.add_child(b)
	fixtures.append(b)
	return b


func _cameras() -> void:
	expect(cams.cams.size() == 3, "camera count: measured %d, expected 3" % cams.cams.size())
	var drift := [0.0]
	await until(func() -> bool: return cams.cams.all(func(c: PetCams.PetCam) -> bool: return c.prop.sleeping), 4.0)
	var settled := await stable(func() -> bool:
		for i in cams.cams.size():
			var c := cams.cams[i]
			drift[0] = maxf(drift[0], c.prop.global_position.distance_to(PetCams.home(i).origin))
			if drift[0] > 0.02 or c.prop.linear_velocity.length() > 0.02: return false
		return true, 3.0)
	expect(settled, "three home cameras stand still for 3 s, maximum drift %.4f m <= 0.02 m, awake: %s" % [drift[0], cams.cams.filter(func(c: PetCams.PetCam) -> bool: return not c.prop.sleeping).map(func(c: PetCams.PetCam) -> int: return c.nr)])
	for i in cams.cams.size():
		var c := cams.cams[i]
		var at: Vector3 = PetCams.PLACES[i][2]
		await stand(Vector3(at.x, 0.025, at.z), c.lens().origin)
		var seen := c.sees(cat.global_position + Vector3.UP * 0.14)
		expect(seen > 0.0, "camera %d sees cat at room centre %s: %.4f" % [c.nr, cat.global_position, seen])
		# Insert an opaque wall along the SAME camera-to-cat ray: only occlusion changes.
		var target := cat.global_position + Vector3.UP * 0.14
		var wall := box(c.lens().origin.lerp(target, 0.5), Vector3(0.22, 0.22, 0.22))
		expect(await until(func() -> bool: return c.sees(target) == 0.0, 1.0), "camera %d sees() returns 0 behind opaque wall" % c.nr)
		wall.collision_layer = 0
		wall.queue_free()


func _moments() -> void:
	var f := await capture()
	if expect(f != null, "0.8 moment in camera 1 view keeps a film"):
		expect(cams.films.size() == 1, "0.8 moment kept exactly %d film, expected 1" % cams.films.size())
		expect(f.spots.size() == 10 and f.tex.get_size() == Vector2(1920, 432), "film has %d picture spots and texture %s; expected 10 and 1920x432" % [f.spots.size(), f.tex.get_size()])
		expect(f.nr == 1, "film camera number measured %d, expected 1" % f.nr)
		var image := f.tex.get_image().get_region(Film.cell(0))
		var first := image.get_pixel(image.get_width() / 2, image.get_height() / 2)
		var spread := 0.0
		# Exclude timestamp and border; all samples are from the actual scene.
		for y in range(30, image.get_height() - 20, 11):
			for x in range(30, image.get_width() - 20, 13): spread = maxf(spread, (Vector3(image.get_pixel(x, y).r, image.get_pixel(x, y).g, image.get_pixel(x, y).b) - Vector3(first.r, first.g, first.b)).length())
		expect(spread > 0.03, "first picture interior colour spread %.4f > 0.03 (not flat)" % spread)
	await until(func() -> bool: return not cams.rolling and cams._film == null, 4.0)
	var count := cams.films.size()
	Bus.moment.emit(0.4, cat.global_position)
	expect(await stable(func() -> bool: return cams.films.size() == count and cams._film == null, 2.0), "0.4 moment: kept count stays %d and no pending film for 2 s" % count)
	await until(func() -> bool: return not cams.rolling, 3.0)
	await stand(Vector3(100, 0.025, 100))
	Bus.moment.emit(0.8, cat.global_position)
	expect(await stable(func() -> bool: return cams.films.size() == count and cams._film == null, 2.0), "0.8 moment outside every view: no added or pending film for 2 s")
	await stand(FLOOR)
	await until(func() -> bool: return not cams.rolling and cams._alert <= 0.0, 3.0)
	var taken := cams.eye.taken
	expect(await stable(func() -> bool: return cams.eye.taken == taken, 3.0), "idle for 3 s: eye.taken remains %d" % taken)
	# Seven complete captures, with strictly increasing weight, expose both manifest and disk eviction.
	cams.unpack({})
	var weakest: Film
	for i in 7:
		var next := await capture(0.61 + i * 0.05)
		expect(next != null, "eviction capture %d/7 completed" % (i + 1))
		if i == 0: weakest = next
	expect(cams.films.size() == 6 and files_in(cams._dir, "film_").size() == 6, "seventh capture leaves %d films and %d film_*.jpg, expected 6 each" % [cams.films.size(), files_in(cams._dir, "film_").size()])
	expect(weakest != null and not cams.films.has(weakest) and not FileAccess.file_exists(cams.file_of(weakest)), "weakest first film and its JPEG were evicted")
	cams.unpack({})
	Bus.trick.emit(&"h7_last", "Last trick", 60, cat.global_position)
	var pending := await until(func() -> bool: return cams._maybe != null and cams._maybe.tex != null, 5.0)
	expect(pending, "60-point last trick completes a provisional textured film")
	var last := cams._maybe
	Bus.run_banked.emit(300, ["Last trick"], &"living")
	expect(last != null and cams.films.has(last) and last.words == "Last trick", "banked 300-point run keeps that same last-trick film")
	cams.unpack({})
	Bus.human_slipped.emit(&"soap", [], cat.global_position)
	expect(await until(func() -> bool: return film_with(&"slip") != null, 5.0), "human_slipped in view produces kept kind slip")


func _nose() -> void:
	var c := cams.cams[0]
	var lens := c.lens()
	var target := lens * Vector3(0, 0, -0.15)
	# Place a small support under the paws, then align the real animated head to the lens.
	if not expect(await until(func() -> bool: return Gadgets.skel() != null, 1.0), "nose fixture has the real cat head skeleton"): return
	var local_head := cat.global_transform.affine_inverse() * Gadgets.bone("head").origin
	var yaw := CatBot.yaw_to(target, lens.origin)
	var feet := target - Basis(Vector3.UP, yaw) * local_head
	box(feet - Vector3.UP * 0.04, Vector3(0.65, 0.08, 0.65))
	cat.teleport(feet, yaw)
	var aligned := await until(func() -> bool: return Gadgets.bone("head").origin.distance_to(target) < 0.04, 1.0)
	var close := false
	if aligned: close = await stable(func() -> bool: return Gadgets.bone("head").origin.distance_to(target) < 0.04, 1.5)
	expect(close, "head stays within 4 cm of point 15 cm before lens for full 1.5 s; nose dwell %.2f s" % c.nose)
	expect(await until(func() -> bool: return trick_count(&"selfie") == 1 and film_with(&"nose") != null, 4.0), "1.5 s face visit yields one selfie trick and a kept nose film")
	await stand(FLOOR)
	for n in fixtures: n.queue_free()
	fixtures.clear()
	cams.unpack({})
	c.prop.shove(c.prop.global_position + Vector3.UP * 0.05, Vector3(-0.4, 0.0, 0.3), &"cat")
	expect(await until(func() -> bool: return film_with(&"fall") != null, 6.0), "cat-attributed shove off shelf yields kept kind fall (who=%s)" % c.prop.who)
	cams.unpack({})
	c.prop.global_transform = PetCams.home(0)
	# Orient the fixture towards the real wall; attribution and sleeping match a settled cat turn.
	c.prop.global_basis = Basis(Vector3.UP, PetCams.home(0).basis.get_euler().y + PI)
	c.prop.who = &"cat"
	c.prop.who_time = Props.now()
	c.prop.sleeping = true
	c._was = c.prop.global_position
	c.wild = 0.0
	expect(await until(func() -> bool: return film_with(&"wall") != null, 5.0), "cat-turned sleeping camera at home yields kind wall against the real wall")


func _tv() -> void:
	var list := await reel_fixture([&"moment", &"slip"])
	if list.is_empty(): return
	for was_on in [false, true]:
		tv.switch(was_on, &"human")
		film_overs.clear()
		reel_overs.clear()
		stages.clear()
		tv.show_films(list, &"cat")
		expect(await until(func() -> bool: return not reel_overs.is_empty(), 13.0), "TV reel completes from initial on=%s" % was_on)
		for f in list:
			expect(stages.get(str(f.id), []) == [&"hiss", &"runs", &"still"], "film %d stages measured %s, expected hiss/runs/still" % [f.id, stages.get(str(f.id), [])])
			expect(film_overs.count(f.id) == 1, "film %d film_over count %d, expected 1" % [f.id, film_overs.count(f.id)])
		expect(reel_overs == [true] and tv.film == null and tv.is_on == was_on, "reel_over=%s, film cleared, restored on=%s (measured %s)" % [reel_overs, was_on, tv.is_on])
	tv.show_films([list[0]], &"cat")
	tv.hold = true
	expect(await until(func() -> bool: return tv.stage == &"still", 4.0), "held film reaches still")
	expect(await stable(func() -> bool: return tv.film == list[0] and tv.stage == &"still", Television.STILL + 0.25), "hold preserves same still beyond %.2f s normal still length" % Television.STILL)
	tv.hold = false
	expect(await until(func() -> bool: return tv.film == null, 1.0), "hold=false releases expired still and finishes film")
	reel_overs.clear()
	tv.show_films(list, &"cat")
	expect(await until(func() -> bool: return tv.stage == &"runs", 1.0), "switch-off fixture reaches running film")
	tv.switch(false)
	expect(reel_overs == [false] and tv.reel.is_empty() and tv.film == null, "switch(false) during reel emits [false] and clears reel and film")
	await at_viewing()
	cams.films.clear()
	await key("use")
	expect(await stable(func() -> bool: return tv.film == null, 0.8), "use at television without films never starts Viewing")
	if cat.acts.is_busy():
		await key("use")
		await until(func() -> bool: return not cat.acts.is_busy(), 1.0)
	cams.films.assign(list)
	await at_viewing()
	await key("use")
	expect(await until(func() -> bool: return tv.film != null and tv.viewer == &"cat" and cat.acts.is_busy(), 3.0), "use with films starts cat Viewing through Interact")
	cat.launch(Vector3(0, 2.0, 0), &"test") # requested external interruption, not a Viewing shortcut
	expect(await until(func() -> bool: return tv.film == null and not cat.acts.is_busy(), 1.0), "launch during Viewing ends interaction and stops reel")


func at_viewing() -> void:
	var at := tv._screen.global_transform * Vector3(0, -0.75, 1.20)
	at.y = 0.025
	await stand(at, tv.global_position)
	var use := cat.get_node_or_null("Use") as CatUse
	await until(func() -> bool: return use != null and use.best is Television.Viewing, 1.0)


func mind_ready() -> bool:
	return expect(World.human != null and World.human.get("mind") != null and World.args.has("mind"), "evening test has live Robin mind (--mind)")


func start_evening() -> bool:
	await stand(FLOOR)
	World.clock.set_time(19.8, 3)
	World.clock.running = false # keep this same evening even on slow hardware
	var r := World.human as Human
	r.stop()
	var place := r.stand_place(&"sofa")          # the way there is not what is tested
	r.teleport(Vector3(place[0].x, 0.0, place[0].z), r.yaw)
	quiet(false)
	return await until(func() -> bool: return r.mind.scene != null and r.mind.scene.id == &"film_night" and tv.film != null, 40.0)


func _evening() -> void:
	if not mind_ready(): return
	var list := await reel_fixture([&"moment", &"slip", &"crime"])
	if list.size() != 3: return
	list[2].crimes.append({"words": "Unseen crime", "points": 40, "seen": false})
	expect(await start_evening(), "19.8: Robin's natural sofa schedule starts film_night")
	expect(World.human.motion.posture == &"sit", "film_night Robin posture measured %s, expected sit at sofa" % World.human.motion.posture)
	expect(await until(func() -> bool: return overs.has(&"watched"), 60.0), "three-film evening emits over(watched)")
	for reaction: StringName in [&"laugh", &"own_fall", &"evidence"]:
		expect(night.seen_tonight.has(reaction), "seen_tonight includes %s: %s" % [reaction, night.seen_tonight])
	var evidence := tricks.filter(func(t: Array) -> bool: return t[0] == &"evidence")
	expect(evidence == [[&"evidence", 20]], "40 unseen crime points award evidence exactly once at 20: %s" % [evidence])
	expect(list.all(func(f: Film) -> bool: return f.seen) and list[2].secret().is_empty(), "all three films marked seen and crime marked witnessed")
	expect(cams.shown_day == World.clock.day and overs == [&"watched"], "shown_day=%d equals today=%d; one watched completion" % [cams.shown_day, World.clock.day])
	var tries := night._tries
	expect(await stable(func() -> bool: return night._tries == tries and trick_count(&"evidence") == 1 and overs.size() == 1, 3.0), "same evening for 3 s: no new scene, completion or duplicate evidence")


## Move an existing remote into a known reachable floor fixture, then actually paw it.
func paw_off() -> bool:
	if tv._remotes.is_empty(): return false
	var remote := tv._remotes[0]
	if not remote_places.has(remote): remote_places[remote] = remote.global_transform
	remote.global_transform = Transform3D(Basis.IDENTITY, Vector3(-2.1, 0.025, 1.2))
	remote.linear_velocity = Vector3.ZERO
	remote.angular_velocity = Vector3.ZERO
	await stand(remote.global_position + Vector3(0, 0.025, 0.30), remote.global_position)
	await until(func() -> bool:
		var delta := remote.global_position - World.cam.global_position
		var pitch := clampf(-atan2(delta.y, Vector2(delta.x, delta.z).length()) - CatCamera.OVER, CatCamera.HIGHEST, CatCamera.LOWEST)
		bot.nudge_view(CatBot.yaw_to(World.cam.global_position, remote.global_position), pitch, 0.5)
		return absf(World.cam.pitch - pitch) < 0.03, 0.7)
	if not tv.is_on: return false # touching it during setup is not proof of the paw key
	for i in 3:                      # a tap is a swat, a long press only pushes slowly
		await press("paw", 0.06)
		if await until(func() -> bool: return not tv.is_on, 1.4): return true
	return false


func _off() -> void:
	if not mind_ready(): return
	var list := await reel_fixture([&"moment", &"slip", &"crime"])
	if list.size() != 3: return
	expect(await start_evening(), "off: natural film_night begins at 19.8")
	expect(await until(func() -> bool: return tv.film == list[0], 5.0), "off: first film is running before cat touches remote")
	expect(await paw_off(), "cat paw key on real remote switches first film off")
	expect(await until(func() -> bool: return night.seen_tonight.has(&"again") and tv.film != null, 7.0), "first interruption records again and restarts unseen film")
	expect(await paw_off(), "second cat paw switches resumed film off")
	expect(await until(func() -> bool: return overs.has(&"given_up"), 7.0), "second switch-off emits over(given_up)")
	expect(night.given_up == 2 and night.seen_tonight.has(&"given_up") and trick_count(&"no_evidence") == 1, "two interruptions: given_up=%d, reactions=%s, no_evidence count=%d" % [night.given_up, night.seen_tonight, trick_count(&"no_evidence")])
	# A fresh evening fixture tests cancellation AFTER one film has really been watched.
	quiet(true)
	tv.stop_films()
	cams.shown_day = 0
	night._tries = 0
	night.given_up = 0
	for f in list: f.seen = false
	overs.clear()
	expect(await start_evening(), "mischief interruption: new natural film_night starts")
	expect(await until(func() -> bool: return list[0].seen and tv.film == list[1], 12.0), "one seen film precedes interruption in second film")
	var unseen := list.filter(func(f: Film) -> bool: return not f.seen)
	# Genuine public event; let MindSenses decide the reaction rather than calling _cancel/run.
	var visible_at := tv._screen.global_transform * Vector3(0, 0, 0.25)
	expect(World.human.sees_point(visible_at), "interruption fixture: Robin can see mischief in front of the television")
	Bus.mischief.emit(&"tv_on", tv, 40, visible_at)
	var interrupted := await until(func() -> bool: return World.human.mind.scene == null or World.human.mind.scene.id != &"film_night", 3.0)
	expect(interrupted, "40-point nearby mischief interrupts film_night via senses")
	expect(await until(func() -> bool: return tv.viewer != &"human" and tv.film == null, 1.0), "interrupted scene leaves no human-viewed film running")
	film_overs.clear()
	stages.clear()
	expect(await until(func() -> bool: return tv.film != null and tv.viewer == &"human", 60.0), "after mischief Robin resumes films later")
	expect(tv.film in unseen and not stages.has(str(list[0].id)), "resumed reel starts with an unseen film; seen first film is absent")
	expect(tv.reel.all(func(f: Film) -> bool: return f in unseen or not f in list), "every queued resumed film belonged to the unseen set, or is a new one of this evening")


func descendants(root: Node, kind: StringName) -> Array[Control]:
	var out: Array[Control] = []
	for child in root.get_children():
		if (kind == &"ink" and child is Ink) or (kind == &"texture" and child is TextureRect) or (kind == &"sticker" and child is Sticker): out.append(child as Control)
		out.append_array(descendants(child, kind))
	return out


func snapshots(page: Page) -> Array[Control]:
	var out: Array[Control] = []
	for texture in descendants(page, &"texture"):
		if texture.get_parent() is Paper: out.append(texture.get_parent() as Control)
	return out


func row_named(page: Page, words: String) -> int:
	for i in page.rows.size():
		if page.rows[i].label.text == words: return i
	return -1


func choose_row(words: String) -> bool:
	var page: Page = World.ui.menu.page
	if page == null: return false
	var row := row_named(page, words)
	if row < 0: return false
	for i in page.rows.size() + 1:
		if page.chosen == row: break
		await key("ui_down")
	if page.chosen != row: return false
	await key("ui_accept")
	return true


## Transform every corner, including rotation, into diary-sheet coordinates.
func quad_on_sheet(control: Control, local: Rect2, sheet_: Control) -> PackedVector2Array:
	var transform_ := sheet_.get_global_transform().affine_inverse() * control.get_global_transform()
	var points := [local.position, Vector2(local.end.x, local.position.y), local.end, Vector2(local.position.x, local.end.y)]
	var out := PackedVector2Array()
	for point: Vector2 in points: out.append(transform_ * point)
	return out


func bounds_of(points: PackedVector2Array) -> Rect2:
	var rect := Rect2(points[0], Vector2.ZERO)
	for point in points: rect = rect.expand(point)
	return rect


func _diary() -> void:
	var f := await capture()
	if not expect(f != null, "diary fixture has a real film"): return
	var day: int = World.clock.day
	var shot := album.of_the_day(day)
	var again := album.of_the_day(day)
	expect(not shot.is_empty() and shot == again and album.shots.size() == 1, "of_the_day(%d) twice: same dictionary/file, exactly %d album entry" % [day, album.shots.size()])
	expect(album.of_the_day(day + 1).is_empty(), "of_the_day without matching films returns {}")
	if not expect(World.ui is Ui, "diary layout test has --ui"): return
	var ui := World.ui as Ui
	var was_wide := ui.wide
	for width: float in [was_wide, 1440.0]:
		ui.wide = width # layout fixture: current aspect and 4:3, without changing the user's window
		await diary_layout(day, width)
	ui.wide = was_wide


func diary_layout(day: int, width: float) -> void:
	var line := "The cat left a long and very clear account of the afternoon. Robin found the evidence on the television and read every word twice."
	World.ui.show_diary({"day": day, "lines": [line, "There was a noise in the kitchen. Nobody admitted anything.", "Tomorrow I will behave."], "title": "Small menace", "points": 80, "rank": 4})
	var appeared := await until(func() -> bool:
		var p: Page = World.ui.menu.page
		return p != null and not snapshots(p).is_empty() and snapshots(p)[0].modulate.a > 0.99, 9.0)
	if not expect(appeared, "diary width %.0f: show_diary displays daily snapshot after ink animation" % width):
		await key("ui_cancel")
		return
	var p: Page = World.ui.menu.page
	var photos := snapshots(p)
	expect(photos.size() == 1, "diary contains %d snapshot, expected 1" % photos.size())
	var photo := photos[0] as Control
	await until(func() -> bool: return photo.scale.distance_to(Vector2.ONE) < 0.001, 1.0)
	var photo_quad := quad_on_sheet(photo, Rect2(Vector2.ZERO, photo.size), p.sheet)
	var bounds := bounds_of(photo_quad)
	var pixels_per_unit := p.sheet.get_global_transform().basis_xform(Vector2.RIGHT).length()
	var measured := 0
	for child in p.sheet.get_children():
		if not child is Ink: continue
		var ink := child as Ink
		if ink.text.is_empty() or ink.written == null: continue
		for nr in ink.written.lines:
			var long: float = ink.written.ends[nr] if nr < ink.written.ends.size() else ink.size.x
			var line_quad := quad_on_sheet(ink, Rect2(Vector2(0, nr * ink.letters * float(ink.options.get("gap", 1.0))), Vector2(long, ink.letters)), p.sheet)
			var cover := 0.0
			for polygon in Geometry2D.intersect_polygons(photo_quad, line_quad): cover = maxf(cover, bounds_of(polygon).size.x)
			cover *= pixels_per_unit
			measured += 1
			expect(cover <= 10.0, "diary width %.0f Ink '%s' line %d snapshot covers %.1f screen px (<=10); src/goat/replay/album.gd:115" % [width, ink.text.left(24), nr + 1, cover])
	expect(measured >= 5, "diary measured %d actual title/body Ink lines including wrapping, expected >=5" % measured)
	var stickers := descendants(p, &"sticker")
	expect(not stickers.is_empty(), "diary sticker exists for overlap measurement")
	for sticker in stickers:
		var quad := quad_on_sheet(sticker, Rect2(Vector2.ZERO, sticker.size), p.sheet)
		expect(Geometry2D.intersect_polygons(photo_quad, quad).is_empty(), "snapshot %s leaves sticker %s free" % [bounds, bounds_of(quad)])
	for row in p.rows:
		var quad := quad_on_sheet(row, Rect2(Vector2.ZERO, row.size), p.sheet)
		expect(Geometry2D.intersect_polygons(photo_quad, quad).is_empty(), "snapshot leaves diary button '%s' free" % row.label.text)
	await key("ui_cancel")


func _album() -> void:
	if not expect(World.ui is Ui, "album navigation has --ui"): return
	await key("notes")
	var p: Page = World.ui.menu.page
	expect(p != null and row_named(p, "Pictures") == -1, "empty album: notes has no Pictures tab")
	await key("ui_cancel")
	var f := await capture()
	if not expect(f != null, "album fixture has a real film texture"): return
	var image := f.tex.get_image().get_region(Film.cell(f.best))
	var added := 0
	for i in 70:
		if not album.add(image, "Picture %d" % i, i + 1).is_empty(): added += 1
	expect(added == 70 and album.shots.size() == 60 and files_in(album._dir, "shot_").size() == 60, "70 add() calls succeeded %d times; %d entries, %d files, expected 60 each" % [added, album.shots.size(), files_in(album._dir, "shot_").size()])
	expect(not album.shots.is_empty() and int(album.shots.front().day) == 11 and int(album.shots.back().day) == 70, "album retained days 11..70 after oldest-ten eviction")
	await key("notes")
	p = World.ui.menu.page
	expect(p != null and row_named(p, "Pictures") >= 0, "nonempty album: notes has Pictures tab")
	expect(await choose_row("Pictures"), "keys select and open Pictures tab")
	p = World.ui.menu.page
	if not expect(p != null, "Pictures opens album leaf"): return
	expect(snapshots(p).size() == 12 and row_named(p, "Newer ones") == -1, "leaf 0 displays %d snapshots, no Newer button" % snapshots(p).size())
	for leaf in range(1, 5):
		var before: Page = World.ui.menu.page
		expect(await choose_row("Older ones"), "keys open older leaf %d" % leaf)
		p = World.ui.menu.page
		expect(p != null and p != before and snapshots(p).size() == 12, "leaf %d is a different page with 12 pictures (60 entries / 12)" % leaf)
	expect(row_named(p, "Older ones") == -1, "last leaf has no Older ones button")
	expect(await choose_row("Newer ones"), "keys return from last leaf to a newer leaf")
	expect(row_named(World.ui.menu.page, "Older ones") >= 0, "newer leaf again offers Older ones")
	expect(await choose_row("Back"), "keys press album Back")
	p = World.ui.menu.page
	expect(p != null and row_named(p, "Back to work") >= 0 and row_named(p, "Pictures") >= 0, "album Back restores notes with Back to work and Pictures")
	await key("ui_cancel")
	# Also cover a partial last leaf: 60 alone has no remainder and could hide a paging bug.
	album.shots.pop_back()
	await key("notes")
	await choose_row("Pictures")
	for i in 4: await choose_row("Older ones")
	p = World.ui.menu.page
	expect(p != null and snapshots(p).size() == 11 and row_named(p, "Older ones") == -1, "59-entry fixture: last leaf displays exactly 11 remaining pictures")
	await key("ui_cancel")
	await key("ui_cancel")


func _save() -> void:
	var f := await capture(0.8)
	var second := await capture(0.9)
	if not expect(f != null and second != null, "save fixture has two recorded JPEG-backed films"): return
	f.crimes.append({"words": "Unseen saved crime", "points": 40, "seen": false})
	album.of_the_day(World.clock.day)
	var places: Array[Transform3D] = []
	for i in cams.cams.size():
		var p := cams.cams[i].prop
		p.global_position += Vector3(0.04 * (i + 1), 0.0, 0.03 * (i + 1))
		p.global_basis = p.global_basis.rotated(Vector3.UP, 0.08 * (i + 1))
		places.append(p.global_transform)
	var sim := World.sim as Sim
	var saved: Dictionary = JSON.parse_string(JSON.stringify(sim._pack()))
	# Preserve files: unpack({}) intentionally deletes them and belongs at the end.
	cams.films.clear()
	album.shots.clear()
	for i in cams.cams.size(): cams.cams[i].prop.global_transform = PetCams.home(i)
	sim._unpack(saved)
	expect(cams.films.size() == 2 and cams.films.all(func(x: Film) -> bool: return x.tex != null and x.tex.get_size() == Vector2(1920, 432)), "Sim JSON round trip restores two films with 1920x432 textures")
	var restored: Film
	for x in cams.films:
		if x.id == f.id: restored = x
	expect(restored != null and restored.crimes == f.crimes and not restored.secret().is_empty(), "Sim JSON round trip preserves unseen 40-point crime and words")
	expect(album.shots.size() == 1 and album.texture_of(album.shots[0]) != null, "Sim JSON round trip restores album entry with loadable texture")
	for i in places.size():
		var p := cams.cams[i].prop
		var drift := p.global_position.distance_to(places[i].origin)
		expect(drift < 0.001 and p.global_basis.is_equal_approx(places[i].basis), "Sim JSON camera %d position drift %.6f m <0.001 and basis restored" % [i + 1, drift])
	DirAccess.remove_absolute(cams.file_of(second))
	sim._unpack(saved)
	expect(cams.films.size() == 1 and cams.films[0].id == f.id and album.shots.size() == 1, "missing second JPEG drops only its film; first film and album remain")
	var damaged := saved.duplicate(true)
	damaged.more.replay.films = [null, "bad", {"id": -999, "spots": [null, [], [1]], "crimes": [false, {}]}]
	damaged.more.album.shots = [null, "bad", {}, {"file": "absent.jpg"}]
	var before := Engine.get_process_frames()
	sim.call_deferred("_unpack", damaged)
	expect(await until(func() -> bool: return Engine.get_process_frames() > before + 1, 1.0) and cams.films.is_empty() and album.shots.is_empty(), "damaged record dictionaries rejected; process frames continue and manifests empty")
	# Wrong container types are a separate corruption case, not merely absent keys.
	damaged.more.replay = {"films": false, "cams": {"bad": true}}
	damaged.more.album = {"shots": false}
	before = Engine.get_process_frames()
	sim.call_deferred("_unpack", damaged)
	expect(await until(func() -> bool: return Engine.get_process_frames() > before + 1, 1.0), "wrong-type saved containers do not stop process frames; Logger must report zero errors")
	sim._unpack(saved)
	sim._unpack({})
	expect(cams.films.is_empty() and album.shots.is_empty() and files_in(cams._dir, "film_").is_empty() and files_in(album._dir, "shot_").is_empty(), "Sim._unpack({}) empties films, album and both stores")


func _seams() -> void:
	for how: StringName in [&"paused", &"title", &"sleep", &"broken", &"mouth"]:
		cams.unpack({})
		await stand(FLOOR)
		var c := cams.cams[0]
		Bus.moment.emit(0.8, cat.global_position)
		expect(await until(func() -> bool: return cams.rolling and cams._film != null, 1.0), "%s seam begins during active recording" % how)
		var taken := cams.eye.taken
		match how:
			&"paused":
				World.set_state(&"paused")
				expect(await stable(func() -> bool: return cams.eye.taken == taken, 0.35), "paused recording: eye.taken stays %d" % taken)
				World.set_state(&"playing")
			&"title", &"sleep": Bus.spells_end.emit(how)
			&"broken": c.prop.is_broken = true # reversible broken-camera fixture, no object destroyed
			&"mouth":
				# Put camera within the real bite reach, then hold the mouth key.
				c.prop.global_transform = Transform3D(Basis.IDENTITY, cat.global_position + Vector3.UP * 0.01 - cat.global_basis.z * 0.24)
				await press("mouth", 0.05)
				expect(await until(func() -> bool: return cat.holding == c.prop and c.prop.claimed_by == &"mouth", 2.0), "recording camera is picked up by mouth key")
		expect(await until(func() -> bool: return not cams.rolling and cams._film == null, 5.0), "%s seam: rolling=false and no pending film within 5 s; src/goat/replay/pet_cams.gd:168" % how)
		release("mouth")
		cat.teleport(FLOOR)
		c.prop.is_broken = false
		c.prop.global_transform = PetCams.home(0)
		c.prop.linear_velocity = Vector3.ZERO
		c.prop.angular_velocity = Vector3.ZERO
		c.prop.sleeping = true
		c.prop.who = &""
		c._was = c.prop.global_position
		c.wild = 0.0
		World.set_state(&"playing")
		var errors := log_.take()
		expect(errors.is_empty(), "%s recording seam raised %d errors: %s" % [how, errors.size(), "; ".join(errors)])


func _cost() -> void:
	await stand(FLOOR)
	await until(func() -> bool: return not cams.rolling and cams._film == null, 3.0)
	var total := 0
	var largest := 0
	var taken := cams.eye.taken
	for i in 600:
		var t0 := Time.get_ticks_usec()
		cams._process(1.0 / 60.0)
		var elapsed := Time.get_ticks_usec() - t0
		total += elapsed
		largest = maxi(largest, elapsed)
	var mean := total / 600.0
	expect(mean < 100.0 and cams.eye.taken == taken, "600 idle PetCams._process calls: average %.3f ms <0.100, worst %.3f ms, %d new pictures" % [mean / 1000.0, largest / 1000.0, cams.eye.taken - taken])
	var worst_frame := [0]
	var previous := [Time.get_ticks_usec()]
	Bus.moment.emit(0.8, cat.global_position)
	var id := cams._next_id - 1
	var complete := await until(func() -> bool:
		var now := Time.get_ticks_usec()
		worst_frame[0] = maxi(worst_frame[0], now - previous[0])
		previous[0] = now
		return cams.films.any(func(f: Film) -> bool: return f.id == id and f.tex != null) and not cams.rolling, 7.0)
	print("  speed H7 recording: longest whole frame %.3f ms; last eye.take CPU %.3f ms" % [worst_frame[0] / 1000.0, cams.eye.last_usec / 1000.0])
	expect(complete, "cost: real recording completed, so longest-frame sample includes capture/readback")
	if World.args.has("quiet"): expect(worst_frame[0] > 0 and worst_frame[0] < 50000, "longest recording frame %.3f ms <50 ms (H7 brief)" % (worst_frame[0] / 1000.0))


# --- once more ---

## Three tricks and a flight. big: worth more than 300 together.
func great_run(big := true) -> void:
	await stand(Vector3(-3.6, 0.03, 0.3), Vector3(0.0, 0.0, 0.3))
	OnceMore.me._forget()
	if Tricks.me: Tricks.me.run.clear()
	Bus.trick.emit(&"flip", "Flip", 60, cat.global_position)
	var from := ms()
	await until(func() -> bool: return ms() > from + 500, 2.0)
	cat.launch(Vector3(1.6, 5.6, 0.2), &"sofa", Vector2(9.0, 0.0))
	await until(func() -> bool: return ms() > from + 1050, 2.0)
	if big: Bus.trick.emit(&"corkscrew", "Corkscrew", 280, cat.global_position)
	await until(func() -> bool: return ms() > from + 1700, 2.0)
	Bus.trick.emit(&"splat", "Splat", 110 if big else 10, cat.global_position)


func whole_house() -> Dictionary:
	var d := {"cat": cat.global_transform, "cat speed": cat.velocity, "points": (World.sim as Sim).mischief.today, "body": (cat.get_meta("body") as Node3D).transform}
	var skels := {"cat": (cat.get_meta("body") as CatBody).skel}
	if World.human:
		d["Robin"] = World.human.global_transform
		d["Robin body"] = (World.human as Human).body.transform
		skels["Robin"] = (World.human as Human).body.skel
	for who: String in skels:
		for i in skels[who].get_bone_count(): d["%s bone %d" % [who, i]] = skels[who].get_bone_pose(i)
	for p in Props.all:
		var n := "%s %d " % [p.kind, p.get_instance_id()]
		d[n + "place"] = p.global_transform
		d[n + "speed"] = p.linear_velocity
		d[n + "turn"] = p.angular_velocity
		d[n + "sleeps"] = float(p.sleeping)
	for a in Controls.MAP: if a != "notes": d["key " + a] = float(Input.is_action_pressed(a))
	return d


func apart(a: Variant, b: Variant) -> float:
	if a is Transform3D: return maxf(maxf(a.origin.distance_to(b.origin), a.basis.x.distance_to(b.basis.x)), maxf(a.basis.y.distance_to(b.basis.y), a.basis.z.distance_to(b.basis.z)))
	if a is Vector3: return a.distance_to(b)
	return absf(float(a) - float(b))


func tidy() -> bool:
	return World.state == &"playing" and not get_tree().paused and World.cam.current and not (cat.get_meta("body") as Node3D).top_level and OnceMore.me.get_children().all(func(n: Node) -> bool: return n.is_queued_for_deletion())


func _again() -> void:
	var o := OnceMore.me
	await great_run(false)
	await until(func() -> bool: return not Tricks.me.run.is_on(), 12.0)
	expect(not o.offered, "a run below 300 offers nothing")
	await great_run()
	if not expect(await until(func() -> bool: return o.offered, 14.0), "a run above 300 offers it once more, %d pictures" % o.clip.size()): return
	expect(o._tab != null and o._tab.is_inside_tree(), "the tab stands at the edge")
	expect(await until(func() -> bool: return not o.offered, 7.0), "the tab goes away after some seconds")
	await key("notes")
	expect(await until(func() -> bool: return World.ui.menu.is_open(), 2.0) and not o.on, "without the tab the key of the notes opens the notes")
	World.ui.go_on()
	for by_key: bool in [false, true]:
		await great_run()
		if not expect(await until(func() -> bool: return o.offered, 14.0), "offered again"): return
		await key("notes")
		expect(o.on and not World.ui.menu.is_open() and World.state == &"paused" and get_tree().paused and not World.cam.current, "the key of the notes shows the clip and not the notes, and the game stands still")
		var skel: Skeleton3D = (cat.get_meta("body") as CatBody).skel
		var from := skel.global_position
		var stood := cat.global_transform
		expect(await until(func() -> bool: return skel.global_position.distance_to(from) > 0.3, 9.0), "what is seen of the cat flies again")
		expect(cat.global_transform == stood, "the cat itself does not move")
		if by_key: await key("jump")
		expect(await until(func() -> bool: return not o.on, 1.0 if by_key else 20.0), "it is over %s" % ("at once with a key" if by_key else "by itself"))
		expect(await until(tidy, 1.0), "everything is as always afterwards")
		expect(cat.mode == Cat.Mode.GROUND or not by_key, "the key that ends it does nothing else, mode %d" % cat.mode)


func _back() -> void:
	var o := OnceMore.me
	for i in 3:
		var m := Props.make(&"mug", Transform3D(Basis.IDENTITY, Vector3(-2.7 + i * 0.2, 0.6, 0.25)))
		fixtures.append(m)
	await great_run()
	if not expect(await until(func() -> bool: return o.offered, 14.0), "offered"): return
	var ball := Props.make(&"apple", Transform3D(Basis.IDENTITY, cat.global_position + Vector3(0.5, 1.2, 0.0)))          # something is falling at this moment
	fixtures.append(ball)
	await until(func() -> bool: return ball.linear_velocity.y < -0.5, 1.0)
	var before := {}
	var after := {}
	Bus.state_changed.connect(func(_s: StringName) -> void: before.merge(whole_house()), CONNECT_ONE_SHOT)
	o.closed.connect(func() -> void: after.merge(whole_house()), CONNECT_ONE_SHOT)
	await key("notes")
	expect(await until(func() -> bool: return not after.is_empty(), 25.0), "it was shown to its end")
	expect(before.size() > 100 and before.keys() == after.keys(), "%d numbers of the house are compared" % before.size())
	var worst := 0.0
	var where := ""
	for k: String in before:
		if not after.has(k): continue
		var far := apart(before[k], after[k])
		if far > worst:
			worst = far
			where = k
	expect(worst < 0.0001, "everything is where it was, the worst is off by %.6f %s" % [worst, where])
	expect(is_instance_valid(ball) and before["apple %d speed" % ball.get_instance_id()].length() > 0.4, "the apple was falling meanwhile")
