class_name SnowCat
extends Node
## What deep snow does with a cat, and a cat with deep snow. It sinks in to the belly and leaves a trench. With the key "run" it goes in bows, like all cats in snow. Every few steps it stops being a predator
## and shakes a paw. Snow sticks to the fur, indoors it melts: wet prints, and one good shake that everybody in the room gets something of. Whoever pounces into it goes in head first.
##   Porch.now.cat_in   coat (0 .. 1 how much snow is on the cat), deep (metres of snow before it), dive (seconds head down), dry(), shake()

const SLOW := 0.46               ## of the usual pace in untouched snow
const HOP := 0.075               ## snow deeper than this is crossed in bows
const EACH := 9                  ## steps until a paw is shaken
const SHAKE := 0.62
const DIVES := 1.15              ## seconds with the head in it
const MELTS := 24.0              ## seconds in the warm until the coat is only wet

var coat := 0.0
var wet := 0.0
var deep := 0.0
var dive := 0.0
var hops := 0                    ## for the tests
var paws_shaken := 0
var dives := 0
var shaken := 0
var _cat: Cat
var _last := Vector3.INF
var _steps := 0
var _paw := -1.0
var _paw_side := 1
var _shake := -1.0
var _in := false                 ## in the snow in the tick before
var _wait := 0.0                 ## until the next hop
var _head := Node3D.new()        ## the ride of a cat that is head down
var _lumps: MeshInstance3D
var _grown := -1.0
var _inside := 0.0               ## seconds indoors with snow on the fur
var _drip := 0.0
var _kick := 0.0


func _ready() -> void:
	name = "SnowCat"
	process_priority = -4                                # after the motion, before the body
	_head.name = "HeadFirst"
	Porch.now.add_child(_head)
	_connect.call_deferred()


func _connect() -> void:
	_cat = World.cat as Cat
	if _cat == null: return
	_cat.stepped.connect(_stepped)
	_cat.landed.connect(_landed)
	_make_lumps()


func busy() -> bool: return coat > 0.02 or wet > 0.05 or dive > 0.0 or _shake >= 0.0


func dry() -> void:
	coat = 0.0
	wet = 0.0
	_shake = -1.0
	_paw = -1.0
	if dive > 0.0: _pop_out()
	if _cat:
		_cat.pace_by(&"snow", 1.0)
		var b := _body()
		if b:
			b.wet = 0.0
			b.powder = 0.0


func _body() -> CatBody:
	var m := Toys.motion()
	return m.body if m else null


# =====================================================================  the tick

func tick(cat: Cat, dt: float) -> void:
	if _cat == null:
		_connect()
		if _cat == null: return
	var p := cat.global_position
	var field := Porch.now.field
	var here := Porch.beyond(p.x, p.z) < 0.02 and p.z > Porch.Z0 - 0.02 and p.y < field.top_at(p) + 0.03 and field.has(p)
	_wait -= dt
	if dive > 0.0:
		_dive_tick(cat, dt)
		return
	if here and cat.mode in [Cat.Mode.GROUND, Cat.Mode.FLOP, Cat.Mode.LEAP, Cat.Mode.FALL]: _wade(cat, p, dt)
	elif _in:
		_in = false
		deep = 0.0
		cat.pace_by(&"snow", 1.0)
	_melt(cat, dt)
	_shake_tick(cat, dt)


func _wade(cat: Cat, p: Vector3, dt: float) -> void:
	var field := Porch.now.field
	var ahead := cat.ahead()
	var way := ahead if cat.wish.length() < 0.2 else cat.wish.normalized()
	deep = maxf(field.deep_at(p + way * 0.20), field.deep_at(p + way * 0.30))
	_in = true
	var limp := cat.mode == Cat.Mode.FLOP
	if _last == Vector3.INF or p.distance_to(_last) > 0.016:
		_last = p
		var down := Porch.floor_at(p.x, p.z)
		if limp:
			var x := cat.stunt.limp.global_transform
			for s: float in [-0.13, 0.0, 0.13]:
				var q := x * Vector3(0, 0, s)
				if q.y - 0.05 < field.top_at(q): field.press(q, 0.070, maxf(q.y - 0.055, Porch.floor_at(q.x, q.z)))
		else:
			var low := maxf(p.y, down) + (0.022 if cat.mode == Cat.Mode.GROUND else 0.05)
			field.press(p + ahead * 0.125, 0.058, low)
			field.press(p - ahead * 0.105, 0.060, low)
		var fast := cat.velocity.length()
		coat = minf(coat + (0.0016 if not limp else 0.006) * clampf(deep / 0.12, 0.1, 1.4), 1.0)
		if fast > 1.6 and randf() < 0.30: puff(p + ahead * 0.10 + Vector3.UP * 0.05, 5, fast * 0.35, cat.velocity * 0.4)
	if limp: return
	cat.pace_by(&"snow", lerpf(1.0, SLOW, smoothstep(0.02, 0.15, deep)))
	# in bows: the only way to be fast in it
	if cat.mode == Cat.Mode.GROUND and cat.running and _wait <= 0.0 and deep > HOP and cat.wish.length() > 0.5 and cat.listening() and cat.may_jump() and not cat.is_busy() and not cat.wants_jump():
		_wait = 0.10
		hops += 1
		cat.yaw = rotate_toward(cat.yaw, atan2(-cat.wish.x, -cat.wish.z), 1.2)
		cat.basis = Basis(Vector3.UP, cat.yaw)
		puff(p - ahead * 0.10 + Vector3.UP * 0.04, 12, 1.1, -ahead * 0.8 + Vector3.UP * 0.7)
		cat.leap.fall(cat.wish.normalized() * 2.15, 2.75)
		cat.leap.kind = &"pop"
		Sfx.play(&"step_snow", p, 5.0, 0.8)


## A handful of snow in the air.
static func puff(at: Vector3, count: int, fast: float, way := Vector3.UP * 0.6) -> void:
	Grains.toss(&"snow", at, way + Vector3.UP * 0.5, count, fast)


# =====================================================================  paws

func _stepped(beat: int, _strength: float) -> void:
	if not _in or _cat.mode != Cat.Mode.GROUND or _paw >= 0.0: return
	_steps += 1
	if _steps < EACH or deep < 0.05 or beat % 2 == 1 or _cat.running or _cat.is_busy(): return
	_steps = 0
	_paw = 0.0
	_paw_side = 1 if randf() < 0.5 else -1
	paws_shaken += 1
	Bus.cat_did.emit(&"shake_paw", null)
	if paws_shaken == 2: Bus.thought.emit("It is in between the toes.", 2.5)


## A front paw comes out of the snow, shakes, and nobody enjoys it. Written after the motion, before the body is drawn.
func _process(dt: float) -> void:
	if _cat == null: return
	var m := Toys.motion()
	if m and _paw >= 0.0:
		_paw += dt
		var fast := sin(_paw * TAU * 9.0)
		m._bat_side = _paw_side
		m._bat_to = _cat.get_global_transform_interpolated() * Vector3((0.045 + 0.050 * fast) * _paw_side, 0.225 + 0.02 * sin(_paw * 28.0), -0.235)
		m._bat_t = minf(_paw, 0.09) if _paw < SHAKE - 0.16 else 0.14 + (_paw - SHAKE + 0.16)
		m.mood_annoyed = maxf(m.mood_annoyed, 0.7)
		if randf() < dt * 26.0: puff(m.paw_at(_paw_side), 2, 0.5, Vector3.UP * 0.3)
		if _paw > SHAKE or _cat.mode != Cat.Mode.GROUND:
			_paw = -1.0
			m.mood_annoyed = 0.0
	if _shake >= 0.0 and m: _shake_bones(m)
	_show_lumps()


# =====================================================================  head first

func _landed(fall_speed: float, height: float) -> void:
	if not _in and not Porch.now.field.has(_cat.global_position): return
	var p := _cat.global_position
	var field := Porch.now.field
	if Porch.beyond(p.x, p.z) > 0.0 or p.y > field.top_at(p) + 0.03: return
	var ahead := _cat.ahead()
	var much := maxf(field.deep_at(p + ahead * 0.24), field.deep_at(p + ahead * 0.34))          # below the paws it is pressed down already
	var fast := clampf(fall_speed * 0.4, 0.3, 2.0)
	field.press(p, 0.11 + 0.012 * minf(fall_speed, 6.0), Porch.floor_at(p.x, p.z) + 0.015, 1.6)
	if much > 0.04:
		puff(p + Vector3.UP * 0.05, int(clampf(10.0 * fast, 8, 46)), fast)
		coat = minf(coat + 0.05 * fast, 1.0)
	if _cat.mode != Cat.Mode.GROUND: return
	var flat := _cat.leap.landing_speed().length() if _cat.leap.has_method(&"landing_speed") else 0.0
	if much > 0.10 and (_cat.leap.kind == &"pounce" or height > 0.42 and flat > 1.5) and not _cat.running: _go_in(p)


## Only the tail and two hind legs are left of the hunter.
func _go_in(p: Vector3) -> void:
	dives += 1
	dive = DIVES
	_kick = 0.0
	var ahead := _cat.ahead()
	var x := Basis(Vector3.UP, _cat.yaw) * Basis(Vector3.RIGHT, -0.95)          # nose down
	# the hips stay where they are, the head goes under
	var hips := p + Vector3.UP * 0.155 - ahead * 0.02
	_head.global_transform = Transform3D(x, hips - x * Vector3(0.0, 0.17, 0.11))
	if not _cat.ride(_head, Transform3D.IDENTITY, &"stand"):
		dive = 0.0
		return
	Porch.now.field.press(p + ahead * 0.17, 0.095, Porch.floor_at(p.x, p.z) + 0.05, 2.0)
	puff(p + ahead * 0.15 + Vector3.UP * 0.08, 40, 1.5)
	Sfx.play(&"land_snow", p, 4.0)
	Bus.cat_did.emit(&"snow_dive", null)
	Bus.trick.emit(&"snow_dive", "Head first", 20, p)
	coat = minf(coat + 0.30, 1.0)


func _dive_tick(cat: Cat, dt: float) -> void:
	dive -= dt
	if cat.mode != Cat.Mode.RIDE or cat.stunt.on != _head:
		dive = 0.0
		return
	_kick += dt
	var wag := sin(_kick * 21.0) * 0.10 * smoothstep(0.12, 0.4, _kick)
	cat.stunt.at = Transform3D(Basis(Vector3.FORWARD, wag), Vector3.ZERO)
	if randf() < dt * 14.0: puff(cat.global_position + cat.ahead() * 0.2 + Vector3.UP * 0.10, 3, 0.7)
	if dive <= 0.0: _pop_out()


func _pop_out() -> void:
	dive = 0.0
	if _cat == null or _cat.mode != Cat.Mode.RIDE or _cat.stunt.on != _head: return
	var p := _cat.global_position + _cat.ahead() * 0.05
	p.y = Porch.floor_at(p.x, p.z) + 0.02
	_cat.global_position = p
	_cat.get_off(-_cat.ahead() * 0.7 + Vector3.UP * 2.1, &"snow")
	puff(p + Vector3.UP * 0.12, 36, 1.4)
	Sfx.play(&"sneeze", p + Vector3.UP * 0.2)


# =====================================================================  the coat

## Indoors it melts. One shake, and the room has it.
func _melt(cat: Cat, dt: float) -> void:
	var out := Porch.is_out(cat.global_position)
	if out:
		_inside = 0.0
		wet = maxf(wet - dt * 0.01, 0.0)
	elif coat > 0.0 or wet > 0.0:
		_inside += dt
		var warm := 3.0 if cat.is_warm() else 1.0
		var gone := minf(dt / MELTS * warm, coat)
		coat -= gone
		wet = clampf(wet + gone * 1.1 - dt / 70.0 * warm, 0.0, 1.0)
		_drip -= dt
		if coat > 0.15 and _drip <= 0.0 and cat.mode == Cat.Mode.GROUND:
			_drip = randf_range(0.5, 1.2) / maxf(coat, 0.2)
			var prints := cat.get_node_or_null(^"Prints")
			if prints == null and World.props: prints = World.props.get_node_or_null(^"Prints")
			if prints and prints.has_method(&"soak"): prints.call(&"soak", &"water")
			Grains.toss(&"drops", cat.global_position + Vector3(randf_range(-0.05, 0.05), 0.10, randf_range(-0.1, 0.1)), Vector3.DOWN * 0.2, 1, 0.1)
		if _inside > 1.6 and coat + wet > 0.30 and _shake < 0.0 and cat.mode == Cat.Mode.GROUND and absf(cat.speed) < 0.12 and not cat.is_busy(): shake()
	var b := _body()
	if b:
		b.wet = maxf(wet * 0.75, 0.0) if wet > 0.02 or b.wet > 0.0 and b.wet <= 0.75 else b.wet
		b.powder = smoothstep(0.02, 0.80, coat)


## From the head to the tail, as only wet animals can.
func shake() -> void:
	if _shake >= 0.0 or _cat == null: return
	_shake = 0.0
	shaken += 1
	Sfx.play(&"shake", _cat.global_position, 5.0)
	Bus.cat_did.emit(&"shake", null)


func _shake_tick(cat: Cat, dt: float) -> void:
	if _shake < 0.0: return
	var before := _shake
	_shake += dt
	if cat.mode != Cat.Mode.GROUND:
		_shake = -1.0
		return
	if fposmod(_shake, 0.09) < dt and coat + wet > 0.05:
		var at := cat.global_position + Vector3.UP * 0.18 + cat.ahead() * lerpf(0.16, -0.16, clampf(_shake / 0.9, 0.0, 1.0))
		var side := cat.global_basis.x * (1.0 if int(_shake / 0.09) % 2 == 0 else -1.0)
		if coat > 0.05: Grains.toss(&"snow", at, side * 1.7 + Vector3.UP * 1.1, 7, 0.9)
		Grains.toss(&"drops", at, side * 2.0 + Vector3.UP * 1.0, 5, 1.0)
	if before < 0.75 and _shake >= 0.75:
		var out := Porch.is_out(cat.global_position)
		if not out and coat + wet > 0.35:
			Spills.pour(&"water", cat.global_position + Vector3.UP * 0.05, 0.035 + 0.05 * coat, Vector3.ZERO, true, cat)
			_on_robin(cat)
		coat *= 0.12
		wet *= 0.45
	if _shake > 1.05: _shake = -1.0


func _on_robin(cat: Cat) -> void:
	var h := World.human as Human
	if h == null or h.mind == null or h.global_position.distance_to(cat.global_position) > 1.5: return
	Bus.trick.emit(&"wet_shake", "For everyone", 30, cat.global_position)
	h.say(["ON ME. Thank you.", "SMOKEY! That is ICE water!", "Why ALWAYS next to ME?"][randi() % 3], &"surprised")


## The skin turns round the bones, the head first.
func _shake_bones(m: CatMotion) -> void:
	var s := m.rig.skel
	var u := _shake
	for part: Array in [["head", 0.0, 0.62], ["neck1", 0.04, 0.22], ["chest", 0.14, 0.26], ["spine2", 0.24, 0.22], ["hips", 0.34, 0.24], ["tail2", 0.46, 0.5], ["tail5", 0.52, 0.6]]:
		var t: float = u - part[1]
		var on := smoothstep(0.0, 0.10, t) * (1.0 - smoothstep(0.42, 0.58, t))
		if on <= 0.0: continue
		var b := s.find_bone(part[0])
		s.set_bone_pose_rotation(b, s.get_bone_pose_rotation(b) * Quaternion(Vector3.FORWARD, sin(u * TAU * 7.5 - float(part[1]) * 9.0) * float(part[2]) * on))


## Lumps of snow that hang in the fur, most of them where snow really sticks: on the belly, in the trousers, on the legs. The powder between them is in the coat (CatBody.powder).
## [bone, middle in the rest pose, how far they are spread, how many, the biggest radius]
const PLACES := [
	["spine2", Vector3(0.0, 0.112, 0.030), Vector3(0.040, 0.008, 0.050), 16, 0.0140], ["chest", Vector3(0.0, 0.118, -0.075), Vector3(0.036, 0.010, 0.030), 12, 0.0130],
	["forearm_l", Vector3(-0.036, 0.075, -0.073), Vector3(0.013, 0.026, 0.013), 8, 0.0095], ["forearm_r", Vector3(0.036, 0.075, -0.073), Vector3(0.013, 0.026, 0.013), 8, 0.0095], ["hock_l", Vector3(-0.036, 0.055, 0.135), Vector3(0.012, 0.022, 0.012), 8, 0.0095], ["hock_r", Vector3(0.036, 0.055, 0.135), Vector3(0.012, 0.022, 0.012), 8, 0.0095],
	["tail3", Vector3(0.0, 0.203, 0.236), Vector3(0.010, 0.010, 0.016), 5, 0.0080], ["tail6", Vector3(0.0, 0.178, 0.336), Vector3(0.009, 0.009, 0.016), 5, 0.0080]]

func _show_lumps() -> void:
	var much := smoothstep(0.03, 0.55, coat)
	if much <= 0.0 and not (_lumps and _lumps.visible) or absf(much - _grown) < 0.004: return
	if _lumps == null: _make_lumps()
	if _lumps == null: return
	_grown = much
	_lumps.visible = much > 0.0
	(_lumps.material_override as ShaderMaterial).set_shader_parameter("grown", much)          # each lump begins at another moment, see snow_ball.gdshader


## Browser: all lumps are one mesh that the bones bend (WebBones), so they cost one drawing call and not seventy. COLOR.r: when it begins to grow, CUSTOM0: its middle.
func _make_lumps() -> void:
	var b := _body()
	if b == null: return
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGB_FLOAT)
	const NU := 8
	const NV := 6
	var from := 0
	var number := 0
	for l: Array in PLACES:
		st.set_bones(PackedInt32Array([CatBodyBones.ORDER.find(l[0]), 0, 0, 0]))
		st.set_weights(PackedFloat32Array([1.0, 0.0, 0.0, 0.0]))
		for i in int(l[3]):
			var r: float = float(l[4]) * lerpf(0.40, 1.0, pow(rng.randf(), 1.6))
			var at: Vector3 = (l[1] as Vector3) + Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * (l[2] as Vector3)
			st.set_color(Color((number * 0.37 - floorf(number * 0.37)) * 0.45, 0, 0))          # not all at once
			st.set_custom(0, Color(at.x, at.y, at.z))
			st.set_smooth_group(number)
			number += 1
			for v in NV + 1: for u in NU + 1:
				var q := Vector3(sin(PI * v / NV) * cos(TAU * u / NU), cos(PI * v / NV), -sin(PI * v / NV) * sin(TAU * u / NU))
				st.add_vertex(at + q * r * (1.0 + 0.75 * PorchMake.bumps(q * 1.4 + Vector3(i * 3.1, float(l[3]), 0.0))) * Vector3(1.15, 0.80, 1.25))
			for v in NV: for u in NU:
				var k := from + v * (NU + 1) + u
				for j: int in [k, k + 1, k + NU + 1, k + 1, k + NU + 2, k + NU + 1]: st.add_index(j)
			from += (NU + 1) * (NV + 1)
	st.generate_normals()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/goat/snow_ball.gdshader")
	m.set_shader_parameter("fine", 1.0)
	_lumps = MeshInstance3D.new()
	_lumps.name = "SnowLumps"
	_lumps.mesh = st.commit()
	_lumps.material_override = m
	_lumps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lumps.visible = false
	b.skel.add_child(_lumps)
	WebBones.follow(_lumps, b.skel, CatBodyBones.binds())
