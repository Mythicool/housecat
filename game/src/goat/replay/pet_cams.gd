class_name PetCams
extends Node
## Robin has bought three small cameras to find out what the cat does all day (keeper "replay" of the saved life). They are things: the cat can sit before one, turn it to the wall, push it down (it films its own fall)
## or carry it away. They sleep until something moves that is worth it, then the one that sees it best takes four pictures in a second. When it was a great moment (Bus.moment from 0.6 on, a slip of Robin,
## a run of 300 or more, a crime), the last ten pictures are kept as a film. At most six films a day, a better one takes the place of the weakest.
##   PetCams.me.films          the films of this day, the best last        PetCams.me.cams     the cameras, see PetCam
##   PetCams.me.kept           signal: a film is complete                 PetCams.me.record(2.0)     somebody knows that something is about to happen
##   PetCams.me.keep_film(0.8, pos, "The man in the chimney")     a film of what happens now

signal kept(film: Film)

const MOST := 6
const GREAT := 0.6
const FAR := 7.5                 ## metres that a camera sees well
const PLACES := [                ## room, place, point that it looks at, name, degrees that it looks down
	[&"living", Vector3(0.200, 1.55, -0.050), Vector3(-2.6, 0.2, 1.5), "pet camera", 24.0],
	[&"kitchen", Vector3(-2.275, 1.80, -2.985), Vector3(-5.0, 0.3, -2.7), "pet camera", 26.0],
	[&"entry", Vector3(0.665, 0.79, 3.12), Vector3(1.5, 0.35, 0.2), "pet camera", 9.0],
]


class PetCam extends RefCounted:
	var nr := 1
	var prop: Prop
	var lamp: MeshInstance3D
	var glow := 0.0
	var wild := 0.0              ## seconds that it goes on filming because it is pushed, falls or is carried
	var nose := 0.0              ## seconds that a face is before it
	var turned := false          ## a film of the wall was made
	var _was := Vector3.ZERO

	func alive() -> bool: return is_instance_valid(prop) and not prop.is_broken and prop.is_inside_tree()
	func lens() -> Transform3D: return prop.global_transform * PetCamShape.head(prop.options) * Transform3D(Basis.IDENTITY, PetCamShape.LENS)
	func room() -> StringName: return Props.room_of(lens().origin)

	## 0: it does not see this place. Else the better the nearer and the more in the middle.
	func sees(at: Vector3) -> float:
		var l := lens()
		var p := l.affine_inverse() * at
		if p.z > -0.04: return 0.0
		var half := tan(deg_to_rad(PetEye.FOV * 0.5))
		var x := absf(p.x / p.z) / (half * 16.0 / 9.0)
		var y := absf(p.y / p.z) / half
		var far := p.length()
		if x > 0.93 or y > 0.96 or far > FAR: return 0.0
		if far > 0.3 and not World.ray(l.origin, at, World.L_WORLD | World.L_FURNITURE, [prop.get_rid()]).is_empty(): return 0.0
		return 1.0 / (0.8 + far) * (1.2 - 0.5 * x * x)

	## Where this place is in the picture, 0 .. 1.
	func spot(at: Vector3) -> Vector2:
		var p := lens().affine_inverse() * at
		if p.z > -0.02: return Vector2(0.5, 0.5)
		var half := tan(deg_to_rad(PetEye.FOV * 0.5))
		return Vector2(0.5 - p.x / p.z / (half * 16.0 / 9.0) * 0.55, 0.5 + p.y / p.z / half * 0.55).clamp(Vector2(0.1, 0.1), Vector2(0.9, 0.9))


## A test can replace a keeper mid-run (t_fix07). The run owns a fresh folder
## until its main node exits. Neither --life nor a reused process id selects it.
class TestMedia extends RefCounted:
	var path: String:
		get: return _temp.get_current_dir() + "/" if _temp else ""
	var _temp: DirAccess
	var _name: RegEx
	var _files := {}

	static func for_run(run: Node, kind: String) -> TestMedia:
		var key := "test_media_" + kind
		var media := TestMedia.new()
		if not World.is_test or kind not in ["album", "replay"]: return media
		if run.has_meta(key): return run.get_meta(key) as TestMedia
		media._temp = DirAccess.create_temp("housecat_" + key, true)
		if media._temp:
			media._name = RegEx.create_from_string(r"\Ashot_[0-9]+\.jpg\z" if kind == "album" else r"\Afilm_[0-9]+\.jpg\z")
			run.tree_exiting.connect(media.close, CONNECT_ONE_SHOT)
			run.set_meta(key, media)
		return media

	func owns(file: String) -> bool:
		return _files.has(file) and _safe() and not _temp.is_link(file)

	func claim(file: String) -> bool:
		if not _safe() or file != path + file.get_file() or not _name.search(file.get_file()): return false
		if _temp.is_link(file) or (not _files.has(file) and FileAccess.file_exists(file)): return false
		_files[file] = true
		return true

	func _safe() -> bool:
		if not _temp: return false
		var folder := _temp.get_current_dir()
		var parent := DirAccess.open(folder.get_base_dir())
		return parent != null and not parent.is_link(folder)

	func discard(file: String) -> void:
		if owns(file) and (not FileAccess.file_exists(file) or _temp.remove(file) == OK): _files.erase(file)

	func clear() -> void:
		for file: String in _files.keys(): discard(file)

	func close() -> void:
		clear()
		# Never recurse. If somebody else left anything here, leave it and the folder.
		if _safe(): DirAccess.remove_absolute(_temp.get_current_dir())
		_temp = null


static var me: PetCams

var cams: Array[PetCam] = []
var films: Array[Film] = []
var rolling := false
var shown_day := 0               ## the evening of this day has had its films
var told := {}                   ## for the tests: what has led to a film
var eye := PetEye.new()

var _alert := 0.0                ## seconds that it goes on recording
var _due := 0.0
var _ring: Array[Dictionary] = []          ## {place, cam, spot}, the newest last
var _cam: PetCam
var _misses := 0
var _hero: Node3D                ## who has to be in the picture. null = the cat
var _hero_left := 0.0
var _film: Film                  ## it is being made
var _left := 0                   ## pictures that it still needs
var _maybe: Film                 ## only kept when the run of tricks becomes a great one
var _maybe_jpeg := PackedByteArray()
var _generation := 0             ## a new morning or a load cancels unfinished films, even if IDs are reused
var _last: Film                  ## the newest one, a crime may still belong to it
var _judged := {}
var _words := ""                 ## the last trick
var _words_at := -100.0
var _next_id := 1
var _tick := 0.0
var _selfie := -100.0
var _beeped := -100.0
var _dir := ""
var _test: TestMedia


static func steps() -> Array:
	return [{"at": 412, "name": "Screwing down three pet cameras", "run": func() -> void:
			if World.house == null or World.props == null: return
			for i in PLACES.size():
				var r: Array = PLACES[i]
				Props.make(&"pet_cam", home(i), {"title": r[3], "nr": i + 1, "tilt": r[4]}).add_to_group(&"pet_cam")},
		{"at": 762, "name": "Watching the cat", "run": func() -> void:
			if World.cat == null or World.light == null or World.get_tree().get_nodes_in_group(&"pet_cam").is_empty(): return
			var c := PetCams.new()
			World.stage.add_child(c)
			await c.warm_up()}]


static func home(i: int) -> Transform3D:
	var from: Vector3 = PLACES[i][1]
	var to: Vector3 = PLACES[i][2]
	return Transform3D(Basis(Vector3.UP, atan2(from.x - to.x, from.z - to.z)), from)


func _init() -> void:
	name = "PetCams"
	me = self
	process_priority = 60                      # after the bodies have moved, before the rooms are shown and hidden


func _ready() -> void:
	for p: Prop in get_tree().get_nodes_in_group(&"pet_cam"):
		var c := PetCam.new()
		c.nr = int(p.options.get("nr", 1))
		c.prop = p
		c.lamp = PetCamShape.lamp(p, p.options)
		cams.append(c)
	cams.sort_custom(func(a: PetCam, b: PetCam) -> bool: return a.nr < b.nr)
	add_child(eye)
	if World.is_test:
		_test = TestMedia.for_run(World.main, "replay")
		_dir = _test.path
	else:
		_dir = "user://replay/"
		DirAccess.make_dir_recursive_absolute(_dir)
	Bus.moment.connect(_on_moment)
	Bus.trick.connect(_on_trick)
	Bus.run_banked.connect(_on_run)
	Bus.human_slipped.connect(_on_slip)
	Bus.mischief.connect(func(_k: StringName, _w: Node, _n: int, pos: Vector3) -> void: if _seen_by_any(pos): record(1.6))
	Bus.cat_launched.connect(func(_by: StringName, _v: Vector3) -> void: record(2.0))
	Bus.prop_fell.connect(func(p: Node, _s: float, by_cat: bool) -> void: if by_cat and p is Prop and (p as Prop).worth > 3: record(1.2))
	var paw := World.cat.get_node_or_null(^"Paw") as CatPaw
	if paw: paw.swatted.connect(func(_what: Node, at: Vector3) -> void: if _seen_by_any(at): record(1.6))          # before the mug falls, or the film begins with the pieces
	Bus.morning.connect(_on_morning)
	if World.sim:
		var s := World.sim as Sim
		s.keepers["replay"] = self
		s.mischief.judged.connect(func(e: Dictionary) -> void: _judged = e)
		s.mischief.scored.connect(_on_crime)


func _exit_tree() -> void:
	if me == self: me = null
	_rooms([])


## Draws one picture from every camera behind the loading screen, so that the first one in the game costs nothing.
func warm_up() -> void:
	for c in cams:
		_rooms([c.room()])
		eye.take(c.lens(), "CAM 1 0:00")
		await get_tree().process_frame
		await get_tree().process_frame
	_rooms([])


# --- when it records ---

## Goes on recording for so many seconds, if a camera sees the cat.
func record(seconds: float) -> void:
	_alert = maxf(_alert, seconds)


func _seen_by_any(at: Vector3) -> bool:
	for c in cams: if c.alive() and (c.sees(at + Vector3.UP * 0.14) > 0.0 or c.sees(at) > 0.0): return true          # most places are the feet of somebody, and the pile of the rug hides those
	return false


func _process(dt: float) -> void:
	if World.state != &"playing": return
	_tick -= dt
	if _tick <= 0.0:
		_tick = 0.1
		_watch(0.1)
	_hero_left -= dt
	if _alert <= 0.0 and _film == null:
		if rolling: _stop()
		return
	_alert -= dt
	_due -= dt
	if _due > 0.0: return
	_due = Film.EACH if _due < -0.2 else _due + Film.EACH
	_shoot()


## Ten times a second: is there something to see, is a camera being moved, is a face before it?
func _watch(dt: float) -> void:
	var cat := World.cat as Cat
	if cat.mode in [Cat.Mode.FLOP, Cat.Mode.RIDE, Cat.Mode.FLOAT] or cat.zooming or cat.velocity.length_squared() > 12.0: record(0.6)
	for c in cams:
		if not c.alive(): continue
		var on := rolling and _cam == c
		c.glow = move_toward(c.glow, (1.0 if fmod(Props.now(), 0.5) < 0.32 else 0.25) if on else 0.0, 0.6)
		PetCamShape.light_up(c.lamp, c.glow)
		var p := c.prop
		var v := (p.global_position - c._was) / dt
		c._was = p.global_position
		if c.wild > 0.0: c.wild -= dt
		var held := p.carried and p.claimed_by == &"mouth"
		if (p.by_cat() or held) and v.length_squared() > 0.09 and v.length_squared() < 400.0:
			c.wild = 1.2
			record(1.2)
			if v.y < -1.3 and not c.has_meta("falls"):
				c.set_meta("falls", true)
				_begin(0.68, &"fall", "Camera %d, its last flight" % c.nr, 7)
		elif c.wild <= 0.0:
			c.remove_meta("falls")
			if not p.carried and (p.sleeping or v.length_squared() < 0.0004): _look_at_wall(c)
		_face(c, cat, dt)


## A face fills the picture.
func _face(c: PetCam, cat: Cat, dt: float) -> void:
	var m: Vector3 = Gadgets.bone("head").origin if Gadgets.me else cat.global_position + Vector3.UP * 0.2 - cat.global_basis.z * 0.15
	var p := c.lens().affine_inverse() * m
	var there := p.z < -0.03 and p.length() < 0.34 and Vector2(p.x, p.y).length() < -p.z * 0.9 + 0.03 and not cat.locked
	c.nose = c.nose + dt if there else 0.0
	if there: record(0.8)
	if c.nose > 1.3 and Props.now() - _selfie > 45.0:
		_selfie = Props.now()
		_begin(0.64, &"nose", "A nose", 3)
		Bus.trick.emit(&"selfie", "Selfie", 25, c.lens().origin)
		Bus.cute.emit(&"selfie", m, 0.5)


## It was turned round: once it takes a short film of what it sees now, and that is nothing.
func _look_at_wall(c: PetCam) -> void:
	var l := c.lens()
	var h := World.ray(l.origin, l.origin - l.basis.z * 0.7, World.L_WORLD | World.L_FURNITURE, [c.prop.get_rid()])
	var blind := not h.is_empty() and c.prop.global_transform.origin.distance_to(home(c.nr - 1).origin) < 0.5
	if not blind: c.turned = false
	elif not c.turned and _film == null and c.prop.who == &"cat":
		c.turned = true
		c.wild = 3.0
		_begin(0.35, &"wall", "The wall", 9)


func _choose() -> PetCam:
	var best: PetCam
	var most := 0.0
	var cat := World.cat as Cat
	var hero := _hero if _hero_left > 0.0 and is_instance_valid(_hero) else null
	for c in cams:
		if not c.alive(): continue
		var v := 1.0 + c.wild if c.wild > 0.0 else maxf(c.sees(cat.global_position + Vector3.UP * 0.14), 1.3 * c.sees(hero.global_position + Vector3.UP * 0.6) if hero else 0.0)
		if c == _cam: v *= 1.6                         # it does not jump from one to the other
		if v > most:
			most = v
			best = c
	return best


func _shoot() -> void:
	var c := _choose()
	if c == null:
		_misses += 1
		if _film and _cam and _cam.alive(): c = _cam   # the film goes on, although there is nothing to see any more
		else:
			if _misses > 3:
				if _film and _ring.size() > 3: _finish.call_deferred(_film, _ring.duplicate(), _generation)          # it ends with what is there
				_film = null
				_stop()
			return
	else: _misses = 0
	if not rolling:
		rolling = true
		_ring.clear()
		if Props.now() - _beeped > 8.0: Sfx.play(&"cam_beep", c.lens().origin)
		_beeped = Props.now()
	if c != _cam: _rooms(World.house.view.reached(c.lens().origin).keys())
	_cam = c
	var hero := _hero if _hero_left > 0.0 and is_instance_valid(_hero) else World.cat
	_ring.append({"place": eye.take(c.lens(), "CAM %d %s" % [c.nr, _clock()]), "cam": c, "spot": c.spot(hero.global_position + Vector3.UP * (0.15 if hero == World.cat else 0.5))})
	if _ring.size() > PetEye.RING: _ring.pop_front()
	if _film == null: return
	_left -= 1
	if _left > 0: return
	var f := _film
	_film = null
	_finish.call_deferred(f, _ring.slice(-Film.COUNT), _generation)


func _stop() -> void:
	rolling = false
	_cam = null
	_misses = 0
	_ring.clear()
	_rooms([])


func _rooms(list: Array) -> void:
	if not is_instance_valid(World.house) or not is_instance_valid(World.house.view): return
	var v: VisibleRooms = World.house.view
	v.also.assign(list.filter(func(r: StringName) -> bool: return r != &"outside"))
	if not list.is_empty() and v._last != Vector3.INF: v.look(v._last)


static func _clock() -> String:
	var h: float = World.clock.hour if World.clock else 12.0
	return "%02d:%02d" % [int(h), int(fmod(h, 1.0) * 60.0)]


# --- films ---

## A film of what happens now. after: pictures that are still taken.
func _begin(weight: float, kind: StringName, words: String, after: int) -> void:
	if World.state != &"playing": return
	told[kind] = int(told.get(kind, 0)) + 1
	if _film:
		if weight <= _film.weight: return              # what is being filmed is better
		_film.weight = weight
		_film.kind = kind
		_film.words = words
		_film.born = Props.now()
	else:
		_film = Film.new()
		_film.id = _next_id
		_next_id += 1
		_film.weight = weight
		_film.kind = kind
		_film.words = words
		_film.day = World.clock.day if World.clock else 1
		_film.hour = World.clock.hour if World.clock else 12.0
		_film.born = Props.now()
	_left = maxi(after, Film.COUNT - _ring.size())
	_film.best = clampi(Film.COUNT - 1 - _left + (2 if after > 5 else 1), 0, Film.COUNT - 1)


## For others: something great happens now at this place. Nothing happens when no camera sees it.
func keep_film(weight: float, at: Vector3, words: String, kind: StringName = &"moment", hero: Node3D = null) -> bool:
	if not _seen_by_any(at): return false
	if hero:
		_hero = hero
		_hero_left = 4.0
	_begin(weight, kind, words, 6)
	return true


func _finish(f: Film, ring: Array, generation: int = _generation) -> void:
	await World.drawn()
	if generation != _generation or not is_inside_tree() or ring.is_empty(): return
	while ring.size() < Film.COUNT: ring.append(ring.back())
	var count := {}
	for r: Dictionary in ring:
		f.spots.append(r.spot)
		count[r.cam.nr] = int(count.get(r.cam.nr, 0)) + 1
	f.nr = count.keys().reduce(func(a: int, b: int) -> int: return a if count[a] >= count[b] else b)
	_last = f
	var done := func(i: Image) -> void:
		if generation != _generation or not is_inside_tree(): return
		f.tex = ImageTexture.create_from_image(i)
		if f.weight >= GREAT or f.kind == &"wall":
			_keep(f, PetEye.jpeg(i))
		else:
			_maybe = f
			_maybe_jpeg = PetEye.jpeg(i)
	if not eye.read(ring.map(func(r: Dictionary) -> int: return r.place), "", done): push_warning("PetCams: the card does not give the film back")


func file_of(f: Film) -> String: return "%sfilm_%d.jpg" % [_dir, f.id]


func _keep(f: Film, jpeg: PackedByteArray) -> void:
	if films.has(f): return
	films.append(f)
	films.sort_custom(func(a: Film, b: Film) -> bool: return a.weight < b.weight)
	if films.size() > MOST and films.front() == f:
		films.pop_front()
		return
	var writable := not _dir.is_empty() and not jpeg.is_empty() and (not _test or _test.claim(file_of(f)))
	var file := FileAccess.open(file_of(f), FileAccess.WRITE) if writable else null
	var saved := file != null and file.store_buffer(jpeg)
	if file: file.close()
	if not saved:
		if file: _throw_away(f)
		films.erase(f)
		push_warning("PetCams: could not save " + file_of(f))
		return
	while films.size() > MOST: _throw_away(films.pop_front())
	kept.emit(f)


func _throw_away(f: Film) -> void:
	if _test: _test.discard(file_of(f))
	elif not _dir.is_empty(): DirAccess.remove_absolute(file_of(f))


func _on_moment(weight: float, pos: Vector3) -> void:
	record(1.5)
	if weight < GREAT or not (_seen_by_any(pos) or _cam and _misses == 0): return
	_begin(weight, &"moment", _words if Props.now() - _words_at < 3.0 else "", 5)


func _on_trick(id: StringName, words: String, points: int, pos: Vector3) -> void:
	if id == &"selfie" or id == &"evidence": return
	record(2.0)
	_words = words
	_words_at = Props.now()
	if points < 40 or _film or _maybe and Props.now() - _maybe.born < 6.0 or not _seen_by_any(pos): return
	_begin(0.3 + minf(points, 100.0) * 0.0025, &"run", words, 5)


## The run was a great one: the film that was made meanwhile is worth something now.
func _on_run(points: int, list: Array, _room: StringName) -> void:
	if points < 300: return
	var f: Film = _film if _film else _maybe if _maybe and Props.now() - _maybe.born < 25.0 else films.back() if not films.is_empty() and Props.now() - (films.back() as Film).born < 25.0 else null
	if f == null: return
	f.weight = maxf(f.weight, 0.6 + minf(points, 4000.0) / 5000.0)
	f.words = " + ".join(list.slice(-3))
	if f == _maybe:
		var jpeg := _maybe_jpeg
		_maybe = null
		_maybe_jpeg = PackedByteArray()
		_keep(f, jpeg)


func _on_slip(cause: StringName, _dropped: Array, pos: Vector3) -> void:
	_hero = World.human
	_hero_left = 4.0
	if _seen_by_any(pos + Vector3.UP * 0.6): _begin(0.85, &"slip", "Robin and the %s" % str(cause).replace("_", " ") if cause != &"" else "Robin, on the floor", 8)


## Mischief has put a sticker on it: judged comes first with the facts, then this one with the words.
func _on_crime(words: String, points: int, _kind: StringName, tags: Array) -> void:
	if _judged.is_empty(): return
	var at: Vector3 = _judged.pos
	_judged = {}
	if not _seen_by_any(at): return
	var c := {"words": words, "points": points, "seen": tags.has("seen") or tags.has("eyes")}
	var f := _film if _film else _last if _last and Props.now() - _last.born < 4.0 else null
	if f:
		f.crimes.append(c)
		return
	if points < 15: return
	_begin(clampf(0.45 + points / 200.0 + (0.0 if c.seen else 0.12), 0.5, 0.9), &"crime", words, 6)
	if _film: _film.crimes.append(c)


## The films as one looks at them: in the order in which they happened, and the greatest one last.
func reel() -> Array[Film]:
	var l: Array[Film] = films.filter(func(f: Film) -> bool: return f.tex != null)
	if l.is_empty(): return l
	var top: Film = l.back()
	l.erase(top)
	l.sort_custom(func(a: Film, b: Film) -> bool: return a.id < b.id)
	l.append(top)
	return l


# --- days and the saved life ---

func _reset_capture() -> void:
	_generation += 1
	_film = null
	_maybe = null
	_maybe_jpeg = PackedByteArray()
	_last = null
	_alert = 0.0
	_stop()


func _on_morning(_day: int) -> void:
	_reset_capture()
	for f in films: _throw_away(f)
	films.clear()
	for c in cams:                                  # Robin puts them back where they belong, as soon as nobody looks
		if c.alive() and not c.prop.carried and not c.prop.global_transform.is_equal_approx(home(c.nr - 1)): _put_back(c)


func _put_back(c: PetCam) -> void:
	var mind := World.human.get("mind") as HumanMind if World.human else null
	for i in 240:
		if not c.alive() or not is_inside_tree(): return
		var h := home(c.nr - 1)
		if mind == null or mind.unseen(c.prop.global_position) and mind.unseen(h.origin):
			if c.prop.carried: return
			c.prop.global_transform = h
			c.prop.linear_velocity = Vector3.ZERO
			c.prop.angular_velocity = Vector3.ZERO
			c.prop.reset_physics_interpolation()
			c.prop.who = &""
			c.turned = false
			Props.follow_room(c.prop)
			return
		await get_tree().create_timer(1.0, false).timeout


func pack() -> Dictionary:
	return {"films": films.map(func(f: Film) -> Dictionary: return f.pack()), "next": _next_id, "shown": shown_day, "cams": cams.map(func(c: PetCam) -> Array: return Gadgets.place(c.prop) if c.alive() else [])}


func unpack(d: Dictionary) -> void:
	_reset_capture()
	if Television.now: Television.now.stop_films()
	films.clear()
	_next_id = maxi(int(d.get("next", 1)), 1)
	shown_day = int(d.get("shown", 0))
	var list: Variant = d.get("films")
	for x: Variant in (list if list is Array else []):
		if not x is Dictionary: continue
		var f := Film.from(x)
		if _dir.is_empty() or (_test and not _test.owns(file_of(f))): continue
		var i := Image.load_from_file(file_of(f)) if FileAccess.file_exists(file_of(f)) else null
		if i == null or i.get_size() != Film.SIZE * Film.GRID: continue          # the picture is gone, so the film is gone
		f.tex = ImageTexture.create_from_image(i)
		films.append(f)
	if d.is_empty():
		if _test: _test.clear()
		elif not _dir.is_empty():
			for f in DirAccess.get_files_at(_dir):
				if f.begins_with("film_"): DirAccess.remove_absolute(_dir + f)
	var at: Array = d.cams if d.get("cams") is Array else []
	for k in cams.size():
		var c := cams[k]
		if not c.alive() or c.prop.carried: continue
		var where: Variant = at[k] if k < at.size() else null
		c.prop.global_transform = Gadgets.to_place(where) if where is Array and where.size() == 7 else home(c.nr - 1)
		c.prop.linear_velocity = Vector3.ZERO
		c.prop.angular_velocity = Vector3.ZERO
		c.prop.sleeping = true
		c.turned = false
		Props.follow_room(c.prop)
