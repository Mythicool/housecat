class_name Television
extends Node3D
## The television. A paw on the remote control switches it. It shows birds at a feeder. A paw on the glass scares them away, they come back.
##   Television.now   switch(on, by)   is_on    Bus.mischief: tv_on 4, tv_paw 2. Bus.cat_did(&"watch_tv") when the cat sits before it for a while.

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
		PawUse.add(_screen, Vector3(x, -0.20, 0.0), 0.14, func() -> String: return "Catch the birds" if is_on else "", scare)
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
		Sfx.stop(_hum, 0.1)
		_hum = -1


## The birds fly up.
func scare(at: Vector3) -> void:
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
