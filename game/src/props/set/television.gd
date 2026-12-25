class_name Television
extends Node3D
## The television. A paw on the remote control switches it. It shows birds at a feeder. A paw on the glass scares them away, they come back.
## It has a second channel: the films of the pet cameras (src/goat/replay). Each film runs once as it was taken, wide and jerky, then the best picture stands still and comes nearer in three hard steps.
##   Television.now.show_films(list)   film   stage   film_over (signal)   reel_over (signal)   stop_films()       a cat that presses `use` before it sees the films of the day
##   Television.now   switch(on, by)   is_on    Bus.mischief: tv_on 4, tv_paw 2. Bus.cat_did(&"watch_tv") when the cat sits before it for a while.

signal film_over(film: Film)
signal reel_over(whole: bool)    ## false: somebody has switched it off

const STILL := 1.9               ## seconds that the best picture stands
const ZOOMS := [1.0, 1.9, 3.3]
const HISS := 0.30               ## seconds of snow before every film

static var now: Television

var is_on := false
var watched := 0.0
var _screen: MeshInstance3D
var _mat := ShaderMaterial.new()
var _glow := 0.0
var _hum := -1
var _chirp := 1.0
var _pressed := -100.0
var _remotes: Array[Prop] = []

var film: Film                   ## the one that runs now
var stage: StringName = &""      ## hiss, runs, still
var reel: Array[Film] = []       ## what comes after it
var viewer: StringName = &""     ## who has asked for them: cat or human
var hold := false                ## the best picture stands on: somebody has something to say about it (20 s at most)
var still_for := 0.0             ## seconds that it has been standing
var _t := 0.0
var _step := -1
var _was_on := false


## The cat sits down on the carpet and looks at its own work.
class Viewing extends Interact:
	var tv: Television
	func can(cat: Cat) -> bool:
		prompt = "What the cameras saw"
		if tv.film or PetCams.me == null or PetCams.me.films.is_empty() or cat.mode != Cat.Mode.GROUND or cat.global_position.y > 0.3: return false
		var at := tv._screen.global_transform * Vector3(0.0, 0.0, 0.76)          # behind it stands the table
		spot = Transform3D(Basis(Vector3.UP, atan2(-(tv.global_position.x - at.x), -(tv.global_position.z - at.z))), Vector3(at.x, cat.global_position.y, at.z))
		return true
	func begin(_cat: Cat) -> void:
		time = 0.0
		tv.show_films(PetCams.me.reel(), &"cat")
		if World.cam and World.cam.current: tv._screen.add_child(Seat.new())
	func tick(_cat: Cat, dt: float) -> bool:
		time += dt
		return tv.film != null and tv.viewer == &"cat"
	func end(_cat: Cat) -> void:
		if tv.viewer == &"cat": tv.stop_films()


## The eye while the cat looks at its films: right behind it and before the table, so that the whole picture is seen, and the ears before it. It comes from the eye of the game and goes back there.
class Seat extends Camera3D:
	const AT := Vector3(0.0, -0.36, 1.32)
	const TO := Vector3(0.0, -0.25, 0.0)
	var share := 0.0
	func _ready() -> void:
		top_level = true
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		near = 0.03
		attributes = World.cam.attributes
		make_current()               # first: an eye that is not used goes away
		_process(0.0)
	func _process(dt: float) -> void:
		var stay := Television.now != null and Television.now.film != null and Television.now.viewer == &"cat"
		share = move_toward(share, 1.0 if stay else 0.0, dt / (0.7 if stay else 0.4))
		if not current or not is_instance_valid(World.cam) or share <= 0.0 and not stay:          # somebody else has taken the picture, or it is back
			if current and is_instance_valid(World.cam): World.cam.make_current()
			queue_free()
			return
		var s: Transform3D = (get_parent() as Node3D).global_transform
		var e := smoothstep(0.0, 1.0, share)
		global_transform = World.cam.global_transform.orthonormalized().interpolate_with(Transform3D(Basis.IDENTITY, s * AT).looking_at(s * TO), e)
		fov = lerpf(World.cam.fov, 56.0, e)


static func place(screen: MeshInstance3D) -> Television:
	var t := Television.new()
	t.name = "Television"
	t._screen = screen
	screen.add_child(t)
	return t


func _ready() -> void:
	now = self
	_mat.shader = load("res://shaders/props/set_tv.gdshader")
	_screen.material_override = _mat
	if World.light:
		World.light.add_lamp(&"tv", self, Color(0.72, 0.84, 1.0), 0.35, 4.0, Vector3(0, 0, 0.35))
		(World.light.lamps[&"tv"].light as Light3D).shadow_enabled = false
		(World.light.lamps[&"tv"].light as Light3D).light_specular = 0.0          # else the lamp is a white spot on its own screen
	for p in Props.all:
		if p.kind != &"remote": continue
		_remotes.append(p)
		PawPlaces.add(p, p.look.box.grow(0.035), func(_i: int, _at: Vector3) -> void: _button(p))
	for x: float in [-0.42, 0.0, 0.42]:
		PawUse.add(_screen, Vector3(x, -0.20, 0.0), 0.14, func() -> String: return "Catch the birds" if is_on and film == null else "", scare)
	var v := Viewing.new()
	v.tv = self
	v.verb = &"sit"
	v.rank = 1.5
	v.put_on(_screen, Vector3(0.0, -0.75, 1.05), 0.55)
	set_physics_process(false)


func _exit_tree() -> void:
	if now == self: now = null


## Called when the cat has got its paw (step 520 and later).
func listen(paw: CatPaw) -> void:
	paw.swatted.connect(func(what: Variant, at: Vector3) -> void:
		if what is Prop and (what as Prop).kind == &"remote": _button(what)
		elif is_on:
			var p := _screen.global_transform.affine_inverse() * at
			if absf(p.x) < 0.75 and absf(p.y) < 0.55 and absf(p.z) < 0.45: scare(at))


func _button(remote: Prop) -> void:
	if Props.now() - _pressed < 1.2: return        # a cat has four paws, one step is one press
	_pressed = Props.now()
	Sfx.play(&"switch", remote.global_position, -4.0)
	switch(not is_on)


func switch(on: bool, by: StringName = &"cat") -> void:
	if on == is_on: return
	is_on = on
	set_physics_process(true)
	if World.light: World.light.switch(&"tv", on)
	if on:
		_hum = Sfx.loop(&"tv", self)
		World.noise(global_position, 0.35, &"tv", self)
		if by == &"cat": Bus.mischief.emit(&"tv_on", self, 4, global_position)
	else:
		_end_reel(false)
		Sfx.stop(_hum, 0.1)
		_hum = -1


# --- the other channel ---

## Films one after the other. It switches itself on, and goes back to what it was before.
func show_films(list: Array, by: StringName = &"human") -> void:
	var good := list.filter(func(f: Film) -> bool: return f != null and f.tex != null)
	if good.is_empty(): return
	if film == null: _was_on = is_on
	reel.assign(good)
	viewer = by
	switch(true, &"human")
	set_physics_process(true)
	_next_film()


func stop_films() -> void:
	if film == null: return
	_end_reel(false)
	if not _was_on: switch(false, &"human")


func _end_reel(whole: bool) -> void:
	if film == null: return
	film = null
	stage = &""
	hold = false
	reel.clear()
	viewer = &""
	_mat.set_shader_parameter("films", 0.0)
	reel_over.emit(whole)


func _next_film() -> void:
	if reel.is_empty():
		_end_reel(true)
		if not _was_on: switch(false, &"human")
		return
	film = reel.pop_front()
	stage = &"hiss"
	still_for = 0.0
	_t = 0.0
	_step = -1
	_mat.set_shader_parameter("film", film.tex)
	_mat.set_shader_parameter("grid", Vector2(Film.GRID))
	_mat.set_shader_parameter("films", 1.0)
	_mat.set_shader_parameter("hiss", 1.0)
	_mat.set_shader_parameter("zoom", 1.0)
	Sfx.play(&"tv_hiss", global_position)


func _run_film(dt: float) -> void:
	_t += dt
	match stage:
		&"hiss":
			if _t < HISS: return
			stage = &"runs"
			_t = 0.0
			_mat.set_shader_parameter("hiss", 0.0)
			_run_film(0.0)
		&"runs":
			var i := int(_t / Film.EACH)
			if i < Film.COUNT:
				if i != _step: _mat.set_shader_parameter("picture", i)
				_step = i
				return
			stage = &"still"
			_t = 0.0
			_step = -1
			_mat.set_shader_parameter("picture", film.best)
			_mat.set_shader_parameter("middle", film.spot(film.best))
			_run_film(0.0)
		&"still":
			var i := mini(int(_t / STILL * ZOOMS.size()), ZOOMS.size() - 1)
			if i != _step:
				_step = i
				_mat.set_shader_parameter("zoom", ZOOMS[i])
				if i > 0: Sfx.play(&"cam_zoom", global_position)
			still_for = _t
			if _t < STILL or hold and _t < 20.0: return
			var f := film
			film_over.emit(f)
			if film == f: _next_film()


## The cat sits or stands between the sofa and the picture.
func hidden_by_cat() -> bool:
	var cat := World.cat as Cat
	if cat == null or not is_on: return false
	var p := _screen.global_transform.affine_inverse() * (cat.global_position + Vector3.UP * 0.12)
	return p.z > 0.0 and p.z < 0.75 and absf(p.x) < 0.55 and p.y > -0.62 and p.y < 0.5


## The birds fly up.
func scare(at: Vector3) -> void:
	if film:
		Sfx.impact(&"skin", &"glass", 1.0, at, 0.3)
		return
	_mat.set_shader_parameter("scared", World._time)
	_chirp = 5.0
	Sfx.impact(&"skin", &"glass", 1.4, at, 0.3)
	for i in 3: Sfx.play(&"bird_tit", global_position, 6.0)
	Bus.mischief.emit(&"tv_paw", self, 2, at)


func _physics_process(dt: float) -> void:
	_glow = move_toward(_glow, 1.0 if is_on else 0.0, dt * (3.0 if is_on else 9.0))
	_mat.set_shader_parameter("on", _glow)
	if not is_on:
		if _glow <= 0.0: set_physics_process(false)
		return
	if film:
		_run_film(dt)
		return
	_chirp -= dt
	if _chirp < 0.0:
		_chirp = randf_range(1.2, 3.6)
		Sfx.play(&"bird_sparrow" if randf() < 0.4 else &"bird_tit", global_position, 4.0)
	var cat := World.cat as Cat
	if cat == null: return
	var p := _screen.global_transform.affine_inverse() * cat.global_position
	if p.z > 0.2 and p.z < 2.6 and absf(p.x) < 1.2 and absf(cat.speed) < 0.1:
		if watched < 6.0 and watched + dt >= 6.0:
			Bus.cat_did.emit(&"watch_tv", self)
			Bus.cute.emit(&"watch_tv", cat.global_position, 0.4)
		watched += dt
	else: watched = 0.0
