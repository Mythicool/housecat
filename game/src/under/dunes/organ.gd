extends Node3D
## The copper organ at the north wall: seven pipes of an old heating, four brass taps, a horn as wide as a cat. Each tap turns by a quarter for each swat (after the fourth it springs shut), gives its pipes a higher tone
## and lets a warm column of air rise from its own nozzle somewhere in the wool. voice.gd makes the tones, plume.gd the air, pipework.gd the copper.

const Pipework := preload("res://src/under/dunes/pipework.gd")
const Voice := preload("res://src/under/dunes/voice.gd")
const Plume := preload("res://src/under/dunes/plume.gd")
const SHADERS: Array[String] = ["steam", "steam_lint", "steam_glow", "steam_puff"]
const PATH := "res://shaders/under/%s.gdshader"
const Close := preload("res://src/under/close.gd")
const NEAR_TAP := 0.46                         ## metres from the paw to the tap
const FLUFF := 10.0                            ## seconds as a ball
const PUFF := 2.6                              ## seconds that a cloud lives
const PIPES_OF := [[0, 1], [2, 3], [4, 5], [6]]

signal turned(i: int, quarters: int)
signal chord()

var open := PackedInt32Array([0, 0, 0, 0])
var work: Pipework
var voice := Voice.new()
var plume: Plume
var swell := 0.0
var warm_near := 0.0                           ## 0..1: how much of the warmth the cat feels
var _levers: Array[Node3D] = []
var _angle := PackedFloat32Array([0, 0, 0, 0])
var _speed := PackedFloat32Array([0, 0, 0, 0])
var _glow := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
var _mat_glow: ShaderMaterial
var _mat_puff: ShaderMaterial
var _puff: MeshInstance3D
var _age := 1.0
var _paid := ""                                ## the last chord, the same one is not paid twice
var _swells := 0.0
var _ball := 0.0
var _lamp: OmniLight3D
var _shown := {}


func build(under: Node3D, land: RefCounted) -> void:
	name = "Organ"
	var mats := await _materials(under)
	work = Pipework.new(land)
	await work.build(self, under, mats[2])
	_levers = work.levers
	plume = Plume.new()
	add_child(plume)
	await plume.build(under, work.nozzles, [mats[0], mats[1]] as Array[ShaderMaterial])
	_mat_glow = mats[2]
	_mat_puff = mats[3]
	_make_puff()
	await under.call(&"aside", voice.work)
	add_to_group(&"under_blow")
	set_meta(&"blow_box", AABB(Vector3(28.4, 1.4, -24.8), Vector3(13.6, 3.6, 2.4)))
	var air: Node = under.get(&"air")
	if air: _lamp = air.call(&"fill", &"dunes_organ", Vector3(34.0, 2.9, -22.7), Color(1.0, 0.56, 0.24), 1.4, 9.5)


func _materials(under: Node3D) -> Array[ShaderMaterial]:
	Close.need_cracks()
	var r: Array[ShaderMaterial] = []
	for f in SHADERS: ResourceLoader.load_threaded_request(PATH % f)
	var read: Array[Shader] = []
	for f in SHADERS:
		while ResourceLoader.load_threaded_get_status(PATH % f) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: await get_tree().process_frame
		read.append(ResourceLoader.load_threaded_get(PATH % f))
	await under.call(&"aside", func() -> void: for s in read: s.get_rid())
	for s in read:
		var m := ShaderMaterial.new()
		m.shader = s
		Close.give_maps(m)
		r.append(m)
	return r


func _make_puff() -> void:
	var b := Plume._Sheet.new()
	for i in 3:
		for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]: b.point(work.horn, Color(i / 8.0, 0, 0), q)
		b.square()
	_puff = MeshInstance3D.new()
	_puff.name = "Puff"
	_puff.mesh = b.mesh()
	_puff.material_override = _mat_puff
	_puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_puff.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_puff.custom_aabb = AABB(work.horn - Vector3.ONE * 5.0, Vector3.ONE * 10.0)
	_puff.sorting_offset = 2.0
	_puff.visible = false
	add_child(_puff)


# --- taps ---

## A paw has struck something. The tap that is near enough turns.
func swatted(cat: Cat) -> void:
	var paw := cat.global_transform * Vector3(0.0, 0.17, -0.30)
	var best := -1
	var least := NEAR_TAP
	for i in work.taps.size():
		var d := paw.distance_to(work.taps[i])
		if d < least:
			least = d
			best = i
	if best >= 0: turn(best)


func turn(i: int) -> void:
	open[i] = (open[i] + 1) % 5
	voice.turned(i)
	var at := work.taps[i]
	Sfx.impact(&"metal", &"metal", 1.4 + 0.4 * open[i], at, 0.4)
	World.noise(at, 0.22, &"tap", World.cat)
	if open[i] == 0: _blow(plume.spots[i] + Vector3.UP * 0.1, Vector3.UP, 0.0)
	turned.emit(i, open[i])
	if Voice.is_chord(open):
		_swells = 5.0
		var words := str(open)
		if words != _paid:
			_paid = words
			Bus.trick.emit(&"pipe_chord", "Well tempered", 35, at)
		chord.emit()


## For under_blow: a sneeze into the pipes. They answer with their deepest tone and a ring of steam.
func blown(_from: Vector3, _way: Vector3, power: float) -> void:
	voice.groan()
	_swells = maxf(_swells, 1.5 * power)
	_blow(work.horn, Vector3(0, 0, 1), 0.0)
	World.noise(work.horn, 0.5, &"organ", World.cat)


## A meow. Into the horn, with all four taps open, everything that has lain in the pipes for forty years comes back out.
func heard(kind: StringName, at: Vector3) -> void:
	var cat := World.cat as Cat
	if kind == &"hiss" or at.distance_to(work.horn) > 1.9 or cat.ahead().dot((work.horn - at).normalized()) < 0.25: return
	voice.groan()
	for i in 4: if open[i] == 0: return
	_blow(work.horn, Vector3(0, 0, 1), 1.0)
	_ball = FLUFF
	cat.look(&"organ", {"puff": 1.0, "pupil": 1.0})
	_shown = {"puff": 1.0}
	Sfx.play(&"whoosh_flip", work.horn, 5.0, 0.45)
	var away := cat.global_position - work.horn
	cat.launch(Vector3(away.x, 0.0, away.z).normalized() * 2.6 + Vector3.UP * 2.4, &"organ")
	Bus.trick.emit(&"lint_geyser", "Wrong end", 30, work.horn)


func _blow(from: Vector3, way: Vector3, cloud: float) -> void:
	_age = 0.0
	_puff.custom_aabb = AABB(from - Vector3.ONE * 5.0, Vector3.ONE * 10.0)
	_puff.visible = true
	_mat_puff.set_shader_parameter("from", from)
	_mat_puff.set_shader_parameter("way", way)
	_mat_puff.set_shader_parameter("cloud", cloud)
	_mat_puff.set_shader_parameter("age", 0.0)
	Sfx.play(&"whoosh_flip", from, 0.0, 0.7)


# --- every tick ---

func wake() -> void: voice.start(work.mouths)


func sleep(cat: Cat) -> void:
	voice.stop()
	plume.let_go(cat)
	open.fill(0)
	_paid = ""
	_swells = 0.0
	swell = 0.0
	_ball = 0.0
	_puff.visible = false
	_feel(cat, {})
	CatSounds.content = -1.0
	warm_near = 0.0


func tick(cat: Cat, calm: float, dt: float) -> void:
	_swells = maxf(_swells - dt, 0.0)
	swell = move_toward(swell, 1.0 if _swells > 0.0 else 0.0, dt * 1.5)
	voice.tick(open, swell, calm, dt)
	plume.tick(cat, open, swell, calm, dt)
	for i in 4:
		# a lever on a stiff thread: it goes a little too far and comes back
		_speed[i] += ((open[i] * PI * 0.25 - _angle[i]) * 190.0 - _speed[i] * 15.0) * dt
		_angle[i] += _speed[i] * dt
		_levers[i].rotation.z = PI * 0.5 - _angle[i]
	if _puff.visible:
		_age += dt / PUFF
		_mat_puff.set_shader_parameter("age", minf(_age, 1.0))
		_puff.visible = _age < 1.0
	_shine(dt)
	_warm(cat, dt)


func _shine(dt: float) -> void:
	var all := 0.0
	for i in 4:
		all += open[i] * 0.25
		for p: int in PIPES_OF[i]:
			var on := 0.05 if open[i] == 0 else (0.35 + 0.16 * open[i] if p % 2 == 0 or open[i] > 1 else 0.10)
			_glow[p] = lerpf(_glow[p], on + swell * 0.7, 1.0 - exp(-dt * 3.0))
		_glow[7 + i] = lerpf(_glow[7 + i], 0.06 + 0.24 * open[i] + swell * 0.4, 1.0 - exp(-dt * 3.0))
	_mat_glow.set_shader_parameter("glow", _glow)
	if _lamp: _lamp.light_energy = lerpf(_lamp.light_energy, 1.4 + 0.35 * all + swell * 1.0, 1.0 - exp(-dt * 2.0))


## Near the copper the fur rises a little, and the cat purrs by itself.
func _warm(cat: Cat, dt: float) -> void:
	var far := maxf(absf(cat.global_position.x - 34.2) - 5.6, 0.0) + absf(cat.global_position.z + 24.1)
	var want := smoothstep(2.6, 1.1, far) if cat.global_position.y < 6.0 else 0.0
	if cat.is_warm(): want = 1.0
	if plume.carries >= 0: want = 0.8
	var before := warm_near
	warm_near = move_toward(warm_near, want, dt * 0.6)
	_ball = maxf(_ball - dt, 0.0)
	if _ball > 0.0: return
	if warm_near > 0.02: _feel(cat, {"puff": 0.22 * warm_near})
	elif not _shown.is_empty(): _feel(cat, {})
	if warm_near > 0.3 and absf(cat.speed) < 1.0: CatSounds.content = 0.75 * warm_near
	elif before > 0.0: CatSounds.content = -1.0


func _feel(cat: Cat, how: Dictionary) -> void:
	if how == _shown: return
	_shown = how
	cat.look(&"organ", how)


func is_ball() -> bool: return _ball > 0.0
