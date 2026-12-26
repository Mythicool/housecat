class_name Snowman
extends Node3D
## Gerald. Robin has made him, he stands before the glass and looks into the living room, and he wears Robin's scarf.
## His nose is a carrot: whoever jumps at his face comes down with it in the mouth. Who jumps through him leaves a hole in the shape of a cat, and a moment later his head falls off. A paw, a thunder meow or
## the snow of the roof get it off as well. It rolls, and in the warm house it melts. A snowball with a cat in it is the end of him. On the next morning somebody has made him again.
##   Porch.now.snowman   smash(way), lose_head(way), steal(cat), back(), has_nose(), has_head()

const AT := Vector3(-4.95, -0.10, 6.34)          ## on the boards
const BASE := Vector4(0.0, 0.215, 0.0, 0.270)    ## middle and radius
const BELLY := Vector4(0.0, 0.565, 0.0, 0.200)
const NECK := 0.735              ## height of his shoulders above the boards
const FAST := 2.1                ## metres per second: who comes slower only leans on him
const FACE := Vector3(0.0, 0.0, -1.0)
const HOLES := 3
const MELTS := 26.0              ## seconds that the head lasts in the house
const GRIEF := {
	&"nose": [["GERALD? Where is your NOSE?", &"surprised"], ["Somebody has got your NOSE, GERALD.", &"sigh"]],
	&"hole": [["Why is there a CAT in GERALD? A cat SHAPED... SMOKEY!", &"surprised"], ["That HOLE has EARS.", &"scold"]],
	&"head": [["GERALD! Your HEAD!", &"surprised"], ["WHO does that to a SNOWMAN?", &"scold"]],
	&"gone": [["GERALD? ... GERALD?!", &"surprised"], ["He was so YOUNG.", &"sigh"]]}
const NOSE_BACK := [["Is that... GERALD'S NOSE?", &"surprised"], ["You brought me a NOSE. Thank you?", &"laugh"]]

var nose: Prop
var head: Prop
var hat: Prop
var stands := true
var holes: Array[Transform3D] = []               ## from his space into that of the hole
var losses := 0                  ## heads, for the tests
var _solid: StaticBody3D
var _shapes: Array[CollisionShape3D] = []
var _mat := ShaderMaterial.new()
var _body: Node3D
var _arms: Node3D
var _ends: Node3D                ## of the scarf
var _face: MeshInstance3D
var _lean := Vector2.ZERO        ## the head wobbles before it falls
var _lean_v := Vector2.ZERO
var _loose := 0.0                ## 0 firm .. 1 off
var _drop := -1.0                ## seconds until the head falls after a cat went through
var _drop_way := Vector3.ZERO
var _warm := 0.0
var _near := false
var _was := Vector3.INF
var _hurt := {}                  ## what Robin has not seen yet
var _look := 0.0
var _news := 0.0


class Body extends StaticBody3D:
	var man: Snowman
	func shove(at: Vector3, impulse: Vector3) -> void: man.poke(at, impulse)


## The key "use" before him: up, and the teeth close.
class Nose extends Interact:
	var man: Snowman
	func can(cat: Cat) -> bool:
		if not man.has_nose() or cat.mode != Cat.Mode.GROUND or cat.holding != null or not Porch.is_out(cat.global_position): return false
		var to := man.nose_at() - cat.global_position
		to.y = 0.0
		if to.length() < 0.30 or to.length() > 0.95: return false
		prompt = "Got his nose"
		rank = 1.3
		spot = cat.global_transform
		return true
	func tick(cat: Cat, dt: float) -> bool:
		time += dt
		if time < 0.05: return true
		man.leap_at_nose.call_deferred(cat)
		return false


static func own(p: Vector3) -> Vector3: return p - AT


func _ready() -> void:
	name = "Snowman"
	position = AT
	_mat.shader = load("res://shaders/goat/snow_man.gdshader")
	_mat.set_shader_parameter("balls", [BASE, BELLY])
	_make_body()
	var b := Body.new()
	b.man = self
	_solid = b
	_solid.name = "Gerald"
	_solid.collision_mask = 0
	_solid.set_meta("surf", &"snow")
	for q: Vector4 in [BASE, BELLY, Vector4(0.0, NECK + 0.095, 0.0, 0.130)]:
		var c := CollisionShape3D.new()
		var s := SphereShape3D.new()
		s.radius = q.w - 0.012
		c.shape = s
		c.position = Vector3(q.x, q.y, q.z)
		_solid.add_child(c)
		_shapes.append(c)
	add_child(_solid)
	var n := Nose.new()
	n.man = self
	n.verb = &"steal_nose"
	n.pose = &"stand"
	n.put_on(self, Vector3(0.0, 0.42, -0.30), 0.46)
	back()
	var mouth: Variant = World.cat.get_node_or_null("Mouth") if World.cat else null
	if mouth: mouth.dropped.connect(_dropped)
	HumanMind.add_scene(&"gerald", _grief)


# =====================================================================  how he looks

func _make_body() -> void:
	var k := Kit.new()
	k.sheet(64, 46, func(u: float, v: float) -> Vector3:
		var a := TAU * u
		var y := lerpf(NECK + 0.026, -0.06, v)
		var r := 0.0
		for q: Vector4 in [BASE, BELLY]:
			var h := q.w * q.w - (y - q.y) * (y - q.y)
			if h > 0.0: r = _join(r, sqrt(h), 0.050) if r > 0.0 else sqrt(h)
		var d := Vector3(cos(a), 0.0, -sin(a))
		var p := d * r + Vector3.UP * y
		return p + d * (0.016 * PorchMake.bumps(p * 6.0) + 0.007 * PorchMake.bumps(p * 17.0)), Kit.HERE, _mat, Vector2(1.6, 0.8))
	_body = k.build(self, "Body")
	var s := Kit.new()
	var coal := Mats.plain(Color(0.035, 0.034, 0.036), 0.36)
	for i in 3:
		var y := 0.66 - i * 0.092
		var z := -sqrt(BELLY.w * BELLY.w - (y - BELLY.y) * (y - BELLY.y))
		var p := Vector3(0.004 * sin(i * 2.0), y, z)
		p.z -= 0.016 * PorchMake.bumps(p * 6.0) + 0.007 * PorchMake.bumps(p * 17.0)
		_stone(s, coal, p, Vector3(0.0125, 0.0115, 0.008), 2.7 * i, 10)
	var ends := Kit.new()
	_scarf(s, ends)
	s.build(self, "Buttons")
	_ends = ends.build(self, "ScarfEnds")
	# The two sticks were picked up separately. The forks sit on actual
	# rings of the bent stem so none can pull away in silhouette.
	var t := Kit.new()
	# A dusting on a pencil-thin stick. A solid stripe of snow hides the
	# lower ends of the forks against the drift behind Gerald.
	var bark := Garden.mat(&"bark", Color(0.72, 0.61, 0.50), 0.06, 0.17)
	for side: float in [-1.0, 1.0]:
		var root := Vector3(side * 0.165, 0.60, -0.015)
		var tip := root + Vector3(side * 0.30, 0.17 if side > 0.0 else 0.11, -0.05)
		var bend := root.lerp(tip, 0.32) + Vector3(0.0, -0.024, 0.012 * side)
		var a := root.lerp(tip, 0.58 + 0.035 * side) + Vector3(0.0, -0.015, -0.007)
		var b := root.lerp(tip, 0.74) + Vector3(0.0, -0.012 * side, -0.002)
		var c := root.lerp(tip, 0.90 - 0.018 * side) + Vector3(0.0, -0.004, 0.005)
		t.tint = Color("f3dfcc") if side > 0.0 else Color.WHITE
		t.tube([root - Vector3(side * 0.05, 0.02, 0.0), root, bend, bend.lerp(a, 0.84), a,
				a.lerp(b, 0.23), b, b.lerp(c, 0.72), c, tip],
			[0.009, 0.008, 0.0067, 0.0062, 0.0077, 0.0054, 0.0060, 0.0040, 0.0047, 0.0027],
			Kit.HERE, bark, false, 1, 7)
		_sprig(t, bark, a, Vector3(side * 0.055, 0.084 - 0.009 * side, 0.01), 0.0040)
		_sprig(t, bark, b, Vector3(side * 0.085, -0.018 + 0.010 * side, -0.03), 0.0036)
		_sprig(t, bark, c, Vector3(side * 0.030, 0.070, 0.02 * side), 0.0030)
	_arms = t.build(self, "Arms")


static func _sprig(t: Kit, bark: Material, start: Vector3, reach: Vector3, width: float) -> void:
	var elbow := start + reach * 0.47 + Vector3(-reach.x * 0.09, 0.007, 0.004)
	var end := start + reach
	var joint := elbow.lerp(end, 0.51)
	t.tint = Color("f1d7bd")
	t.tube([start, start.lerp(elbow, 0.26), elbow, joint, end - reach * 0.08, end],
		[width * 1.3, width, width * 0.73, width * 0.79, 0.0016, 0.0], Kit.HERE, bark, false, 0, 6)
	# A pointed winter bud grows at an angle from the last knuckle.
	var bud := reach.normalized() * 0.007 + Vector3(0, 0.004, -0.005)
	t.tint = Color("efa584")
	t.tube([joint, joint + bud * 0.40, joint + bud * 0.65, joint + bud],
		[0.0019, 0.0028, 0.0022, 0.0], Kit.HERE, bark, false, 0, 5)


static func _join(a: float, b: float, k: float) -> float:
	var h := clampf(0.5 + 0.5 * (a - b) / k, 0.0, 1.0)
	return lerpf(b, a, h) + k * h * (1.0 - h)


## Robin has looked for it since the first of December.
func _scarf(k: Kit, ends: Kit) -> void:
	var wool := Mats.of("knit")
	var red := Color(0.68, 0.092, 0.079)
	k.tint = red
	# The lower roll flares over the shoulders, the upper one dips below the smile.
	k.sheet(36, 16, func(u: float, v: float) -> Vector3:
		var a := TAU * u
		var q := TAU * v
		var fold := 0.007 * cos(4.0 * q + 0.65 * sin(a * 3.0))
		var r := 0.122 - 0.019 * cos(q) + (0.037 - fold) * sin(q)
		var y := NECK + 0.032 * cos(q) + 0.006 * cos(2.0 * a + 0.4)
		return Vector3(r * cos(a), y, -r * sin(a)), Kit.HERE, wool, Vector2(0.80, 0.22))
	# One turn pulled across the knot. Both tails start inside it.
	var knot := Kit.put(0.061, NECK - 0.009, -0.150, -22, 0, -11)
	k.sheet(16, 12, func(u: float, v: float) -> Vector3:
		var q := TAU * u
		var x := cos(PI * v)
		var r := sin(PI * v) * (0.035 - 0.004 * cos(3.0 * PI * x + 0.56 * sin(q)))
		return Vector3(-x * 0.056, r * cos(q), -r * sin(q)), knot, wool, Vector2(0.19, 0.13))
	for short: bool in [false, true]:
		var length := 0.222 if short else 0.326
		ends.tint = red
		var first := 0 if not ends._bufs.has(wool) else (ends._bufs[wool] as Kit.Buf).v.size()
		ends.sheet(7, 22, func(u: float, v: float) -> Vector3:
			# Keep more rows by the hem for the two bands of cream yarn.
			return _drape(u, length * v * (1.78 - 0.78 * v), short),
			Kit.HERE, wool, Vector2(0.066, length), 0.007)
		var buf: Kit.Buf = ends._bufs[wool]
		for i in range(first, buf.v.size()):
			var hem := buf.v[i].y - (NECK - length)
			if (hem > 0.018 and hem < 0.038) or (hem > 0.004 and hem < 0.012):
				buf.c[i] = Color("f4dfba")
		for i in 8:
			var p := _drape((i + 0.5) / 8.0, length, short) + Vector3(0, 0.003, 0.003)
			var d := Vector3(0.006 - i * 0.0017, -0.032 - 0.005 * cos(2.4 * i), -0.016 if not short else 0.002)
			ends.tube([p, p + d * 0.35, p + d * 0.73 + Vector3.RIGHT * 0.002, p + d],
				[0.003, 0.0023, 0.0027, 0.0005], Kit.HERE, wool, false, 0, 5)


## Follow the belly around its circumference. Turn the long end out again
## above the bottom snowball, leaving room for the underside and tassels.
static func _drape(u: float, drop: float, short: bool) -> Vector3:
	var reach := minf(1.0, drop / 0.18)
	var r := 0.162 + 0.058 * sin(reach * PI * 0.5) + 0.016 * smoothstep(0.26, 0.35, drop)
	if short: r += 0.012
	var middle := 0.19 - 0.49 * drop if short else 0.49 + 0.082 * sin(12.0 * drop)
	var width := lerpf(0.045, 0.066, smoothstep(0.0, 0.065, drop))
	var a := middle + (0.5 - u) * width / r
	r += 0.003 * sin(3.0 * PI * u + 11.0 * drop) + 0.002 * sin(PI * u)
	return Vector3(r * sin(a), NECK - drop, -r * cos(a))


## Follow the same patted snow surface as SnowShapes.head, setting each
## stone slightly into it. Keep the carrot and the expressions in place.
static func _on_head(x: float, y: float) -> Vector3:
	var d := Vector3(x / (0.135 * 1.02), y / (0.135 * 0.95), 0.0)
	d.z = -sqrt(1.0 - d.length_squared())
	var lift := 0.045 * PorchMake.bumps(d * 1.7) + 0.030 * PorchMake.bumps(d * 5.0 + Vector3(3, 1, 0))
	return d * (0.135 * (1.0 + lift) - 0.001) * Vector3(1.02, 0.95, 1.0)


## Uneven wet coal. The chipped planes catch small highlights from the lantern.
static func _stone(k: Kit, mat: Material, at: Vector3, size: Vector3, phase: float, sides: int) -> void:
	k.sheet(sides, 6 if sides == 12 else 4, func(u: float, v: float) -> Vector3:
		var a := TAU * u
		var d := Vector3(sin(PI * v) * cos(a), cos(PI * v), -sin(PI * v) * sin(a))
		var chip := 1.0 + 0.20 * PorchMake.bumps(d * 1.28 + Vector3(phase, 2.7, 0.0))
		d *= chip
		d.z = maxf(d.z, -0.89 + d.x * 0.17 + d.y * 0.22)
		return d * size, Transform3D(Basis(Vector3.BACK, sin(phase) * 0.74), at), mat)


## Two stones that look at you, and a mouth of small ones. sad: somebody has taken his nose.
func _make_face(sad: bool) -> void:
	if is_instance_valid(_face): _face.queue_free()
	_face = null
	if not is_instance_valid(head): return
	var k := Kit.new()
	var coal := Mats.plain(Color(0.030, 0.029, 0.031), 0.30)
	for x: float in [-0.047, 0.047]:
		_stone(k, coal, _on_head(x, 0.034 + x * 0.026), Vector3(0.0150, 0.0165, 0.0105), 28.0 * x, 12)
	for i in 6:
		var u := (i - 2.5) / 2.5
		var y := -0.052 - 0.013 * (1.0 - u * u) if not sad else -0.066 + 0.015 * (1.0 - u * u)
		var stone := Vector3(0.0072 + 0.001 * cos(3.0 * i), 0.0066 + 0.0012 * sin(2.0 * i), 0.0055)
		var p := _on_head(u * 0.050, y + 0.0015 * cos(4.1 * i))
		_stone(k, coal, p, stone, 2.1 * i, 9)
	if sad: k.sphere(Vector3(0.0125, 0.0125, 0.004), _on_head(0.0, -0.006) + Vector3(0, 0, -0.0005), Mats.plain(Color(0.24, 0.28, 0.33), 0.9), 12)
	_face = k.build(head, "Face", Transform3D(Basis.IDENTITY, Vector3(0.0, 0.135, 0.0)))


# =====================================================================  whole again

func has_head() -> bool: return stands and is_instance_valid(head) and head.claimed_by == &"snowman"
func has_nose() -> bool: return has_head() and is_instance_valid(nose) and nose.claimed_by == &"snowman"
func nose_at() -> Vector3: return nose.center() if has_nose() else global_position + Vector3(0.0, NECK + 0.11, -0.22)


func _head_at() -> Transform3D: return global_transform * Transform3D(Basis.from_euler(Vector3(_lean.y, 0.06, _lean.x)), Vector3(_lean.x * -0.10, NECK - 0.030, _lean.y * 0.10))
func _nose_at() -> Transform3D: return _head_at() * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(0.0, 0.129, -0.183)) * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.0165, 0.0))
func _hat_at() -> Transform3D: return _head_at() * Transform3D(Basis.from_euler(Vector3(0.10, 0.5, -0.12)), Vector3(0.004, 0.196, 0.012))


func _take(p: Prop, at: Transform3D) -> void:
	p.claim(&"snowman")
	p.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	p.freeze = true
	p.collision_layer = 0
	p.collision_mask = 0
	p.global_transform = at
	p.reset_physics_interpolation()


## A new morning: somebody loves him.
func back() -> void:
	_drop = -1.0
	_loose = 0.0
	_lean = Vector2.ZERO
	_lean_v = Vector2.ZERO
	_warm = 0.0
	set_physics_process(false)
	_hurt.clear()
	holes.clear()
	_show_holes()
	stands = true
	visible = true
	_arms.visible = true
	_ends.visible = true
	for p: Variant in [head, hat, nose]:                  # what is left of the old one somewhere. A nose in a mouth stays there
		if is_instance_valid(p) and (p as Prop).claimed_by != &"mouth": (p as Prop).queue_free()
	if World.props:
		head = Props.make(&"snow_head", _head_at())
		hat = Props.make(&"hat", _hat_at(), {"color": Color(0.10, 0.19, 0.30)})
		nose = Props.make(&"carrot", _nose_at())
		_take(head, _head_at())
		_take(hat, _hat_at())
		_take(nose, _nose_at())
	_make_face(false)
	_solids()


func _solids() -> void:
	_solid.collision_layer = World.L_WORLD if stands else 0
	_shapes[2].set_deferred(&"disabled", not has_head())


func _show_holes() -> void:
	var list := []
	for i in HOLES: list.append(Projection(holes[i] if i < holes.size() else Transform3D.IDENTITY))
	_mat.set_shader_parameter("hole", list)
	_mat.set_shader_parameter("hole_count", holes.size())


# =====================================================================  the tick, while somebody is near

func tick(cat: Cat, dt: float) -> void:
	_news -= dt
	if _drop >= 0.0:
		_drop -= dt
		_lean_v += (Vector2(_drop_way.x, _drop_way.z) * 9.0 * (1.0 - _drop) - _lean * 20.0) * dt          # it thinks about it
		if _drop < 0.0: lose_head(_drop_way * 0.9)
	if has_head(): _wobble(dt)
	if not stands: return
	var p := cat.global_position + Vector3.UP * 0.12
	var v := cat.velocity
	var to := AT - p
	to.y = 0.0
	var flat := Vector3(v.x, 0.0, v.z)
	var free := cat.mode in [Cat.Mode.LEAP, Cat.Mode.FALL, Cat.Mode.FLOP] or cat.mode == Cat.Mode.GROUND and flat.length() > 3.4
	var comes := free and flat.length() > FAST and flat.dot(to) > 0.0 and to.length() < 0.34 + flat.length() * 0.10 and p.y - AT.y > 0.14 and p.y - AT.y < 0.72
	if comes:                                             # does it hit him in the middle?
		var beside := absf(flat.normalized().cross(to).y)
		comes = beside < 0.17
	if comes != _near:
		_near = comes
		_solid.collision_layer = 0 if comes or to.length() < 0.40 and _solid.collision_layer == 0 else World.L_WORLD
	if _solid.collision_layer == 0 and not comes and to.length() > 0.42: _solid.collision_layer = World.L_WORLD
	if _was != Vector3.INF and _solid.collision_layer == 0 and flat.length() > FAST * 0.6:
		var before := AT - _was
		before.y = 0.0
		if before.dot(flat) > 0.0 and to.dot(flat) <= 0.0 and to.length() < 0.30: _through(cat, flat)
	_was = p
	if has_nose() and cat.mode in [Cat.Mode.LEAP, Cat.Mode.FALL] and cat.holding == null and _mouth_of(cat).distance_to(nose_at()) < 0.17: steal(cat)


func _mouth_of(cat: Cat) -> Vector3:
	var m := Toys.motion()
	return m.mouth().origin if m else cat.global_transform * Vector3(0, 0.20, -0.27)


## A hole with ears.
func _through(cat: Cat, flat: Vector3) -> void:
	var z := flat.normalized()
	var x := Vector3.UP.cross(z).normalized()
	var h := clampf(cat.global_position.y + 0.12 - AT.y, 0.415, 0.455)          # where his body is thick enough for a whole cat
	var at := Transform3D(Basis(x, Vector3.UP, z), Vector3(0.0, h, 0.0))
	if holes.size() < HOLES:
		holes.append(at.affine_inverse())
		_show_holes()
	if absf(z.z) > 0.5: _ends.visible = false             # a cat that comes from the front takes them along, or they would hang before the hole
	_hurt[&"hole"] = true
	var p := AT + Vector3.UP * h
	SnowCat.puff(p + z * 0.22, 90, 2.0, z * 2.2 + Vector3.UP * 0.7)
	SnowCat.puff(p - z * 0.20, 26, 1.0, -z * 0.8 + Vector3.UP * 0.5)
	Sfx.play(&"snow_burst", p, 1.0, 1.1)
	World.noise(p, 0.45, &"thud", self)
	Porch.now.cat_in.coat = maxf(Porch.now.cat_in.coat, 0.85)
	if cat.camera: cat.camera.kick(0.25)
	Bus.cat_did.emit(&"through_gerald", self)
	Toys.trick(&"cat_hole", ["Cat shaped hole", "Two cats wide", "More hole than Gerald"][mini(holes.size() - 1, 2)], [60, 40, 40][mini(holes.size() - 1, 2)], p)
	Bus.moment.emit(0.8, p)
	if holes.size() >= HOLES:
		get_tree().create_timer(0.9, false, true).timeout.connect(func() -> void: if holes.size() >= HOLES: smash(z))
	elif has_head():
		_drop = 1.15
		_drop_way = z
		_lean_v += Vector2(randf_range(-0.6, 0.6), 1.2)


## The head on its neck: a spring that gives way at last.
func _wobble(dt: float) -> void:
	_lean_v += (-_lean * lerpf(90.0, 16.0, _loose) - _lean_v * 4.0) * dt
	_lean += _lean_v * dt
	if _lean.length() < 0.0005 and _lean_v.length() < 0.002: return
	head.global_transform = _head_at()
	if is_instance_valid(hat) and hat.claimed_by == &"snowman": hat.global_transform = _hat_at()
	if has_nose(): nose.global_transform = _nose_at()
	if _lean.length() > 0.55: lose_head(Vector3(-_lean.x, 0.0, _lean.y) * 1.5)


## A paw. At the belly some snow comes off, at the head it wobbles, and with the third one it goes.
func poke(at: Vector3, impulse: Vector3) -> void:
	SnowCat.puff(at, 9, 0.6, Vector3(impulse.x, 0.4, impulse.z))
	Sfx.play(&"step_snow", at, 3.0, 1.2)
	if not has_head(): return
	var hard := impulse.length() * (2.4 if at.y > AT.y + NECK - 0.05 else 0.9)
	_loose = minf(_loose + hard * 0.55, 1.0)
	_lean_v += Vector2(-impulse.x, impulse.z).normalized() * (0.8 + hard * 2.2)
	if _loose >= 1.0: lose_head(Vector3(impulse.x, 0.0, impulse.z).normalized() * 1.1)


## It comes off and rolls. The hat goes its own way.
func lose_head(way: Vector3, by_cat := true) -> void:
	_drop = -1.0
	if not has_head(): return
	set_physics_process(true)
	losses += 1
	_hurt[&"head"] = true
	var p := head.center()
	way.y = 0.0
	for q: Prop in [head, hat, nose]:
		if not is_instance_valid(q) or q.claimed_by != &"snowman": continue
		if q == nose: continue                            # it stays in the face
		q.unclaim(&"snowman")
		q.freeze = false
		if by_cat: q.touch(&"cat")
		q.linear_velocity = way + Vector3.UP * (1.2 if q == head else 2.4)
		q.angular_velocity = Vector3.UP.cross(way) * (4.0 if q == head else 1.5) + Vector3(randf_range(-1, 1), randf_range(-2, 2), randf_range(-1, 1))
	_solids()
	SnowCat.puff(p, 24, 1.0)
	Sfx.play(&"land_snow", p, 3.0, 1.2)
	World.noise(p, 0.35, &"thud", self)
	if by_cat: Toys.trick(&"gerald_head", "He has lost his head", 40, p)


## Between the teeth.
func steal(cat: Cat) -> bool:
	if not has_nose() or cat.holding != null: return false
	var mouth: Variant = cat.get_node_or_null("Mouth")
	if mouth == null: return false
	var p := nose.center()
	nose.unclaim(&"snowman")
	var was := _solid.collision_layer
	_solid.collision_layer = 0
	mouth._grab(nose)
	_solid.collision_layer = was
	if cat.holding != nose:
		_take(nose, _nose_at())
		return false
	_hurt[&"nose"] = true
	_make_face(true)
	_lean_v += Vector2(0.0, 1.6)
	SnowCat.puff(p, 10, 0.7)
	Sfx.play(&"crunch", p, 4.0, 0.8)
	Toys.trick(&"got_nose", "Got your nose", 45, p)
	return true


## The jump that ends with the teeth at the carrot.
func leap_at_nose(cat: Cat) -> void:
	if not has_nose() or cat.mode != Cat.Mode.GROUND: return
	var to := nose_at() - cat.global_position
	var flat := Vector3(to.x, 0.0, to.z)
	cat.yaw = atan2(-flat.x, -flat.z)
	cat.basis = Basis(Vector3.UP, cat.yaw)
	var up := sqrt(2.0 * CatArc.G * maxf(to.y - 0.17, 0.12))
	cat.leap.fall(flat.normalized() * clampf((flat.length() - 0.24) / (up / CatArc.G), 0.0, 2.0), up)
	cat.leap.kind = &"pop"
	Sfx.play(&"jump", cat.global_position)


## The loose head melts even while the porch sleeps. Only make tracks and drops nearby.
func _physics_process(dt: float) -> void:
	if World.state != &"playing": return
	if not is_instance_valid(head) or head.is_queued_for_deletion() or head.claimed_by == &"snowman":
		set_physics_process(false)
		return
	var p := head.global_position
	if Porch.now._awake and Engine.get_physics_frames() % 2 == 0 and not head.sleeping and Porch.now.field.has(p) and p.z > Porch.Z0:
		Porch.now.field.press(head.center(), 0.085, head.center().y - 0.125, 0.8)
	if Porch.is_out(p):
		_warm = 0.0
		return
	_warm += dt
	if Porch.now._awake and randf() < dt * 3.0: Grains.toss(&"drops", head.center(), Vector3.DOWN * 0.2, 1, 0.2)
	if _warm < MELTS: return
	set_physics_process(false)
	Spills.pour(&"water", p + Vector3.UP * 0.05, 0.35, Vector3.ZERO, true)
	if is_instance_valid(nose) and nose.claimed_by == &"snowman":
		nose.unclaim(&"snowman")
		nose.freeze = false
	head.queue_free()
	Bus.thought.emit("He was more of a winter person.", 3.0)


func _process(_dt: float) -> void:                        # a nose in a face that rolls
	if is_instance_valid(nose) and nose.claimed_by == &"snowman" and is_instance_valid(head) and head.claimed_by != &"snowman":
		nose.global_transform = head.global_transform * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(0.0, 0.129 - 0.0165, -0.183))


# =====================================================================  the end of him

## A ball with a cat in it comes: does it meet him?
func meets(ball: SnowBall, flat: Vector3) -> bool:
	if not stands or flat.length() < 1.2: return false
	var to := AT - ball.global_position
	to.y = 0.0
	if to.length() > ball.r + 0.36 or to.dot(flat) < 0.0: return false
	smash(flat.normalized())
	Toys.trick(&"gerald_gone", "Goodbye, Gerald", 60, AT + Vector3.UP * 0.5)
	return true


func smash(way: Vector3) -> void:
	if not stands: return
	lose_head(way * 2.2)
	stands = false
	visible = false
	_hurt.clear()
	_hurt[&"gone"] = true
	_solids()
	var p := AT + Vector3.UP * 0.35
	SnowCat.puff(p, 170, 2.2, way * 1.2 + Vector3.UP * 1.0)
	SnowCat.puff(p, 90, 3.0, way * 2.4 + Vector3.UP * 0.5)
	Sfx.play(&"snow_burst", p, 5.0, 0.9)
	World.noise(p, 0.6, &"thud", self)
	Porch.now.field.mound(AT, 0.42, 0.26)


## The snow of the roof falls on him. That is nobody's fault: Robin does not scold a cat for it.
func roof_falls() -> void:
	if stands: lose_head(Vector3(0.5, 0.0, 1.2), false)


# =====================================================================  Robin

## The carrot at Robin's feet.
func _dropped(what: Prop, at: Vector3) -> void:
	var h := World.human as Human
	if what != nose or h == null or h.mind == null or h.motion.face.asleep or h.global_position.distance_to(at) > 1.7: return
	h.look(what)
	var l: Array = NOSE_BACK[randi() % NOSE_BACK.size()]
	h.say(l[0], l[1])
	Toys.trick(&"nose_gift", "A nose for Robin", 40, at)


## Does Robin see through the glass what has happened? Asked some times a second by Porch, also when the cat is not there.
func watch() -> void:
	if _hurt.is_empty() or _news > 0.0 or Porch.now.robin.on: return          # first the path, then the grief: the roof hits both of them
	var h := World.human as Human
	if h == null or h.mind == null or h.motion.face.asleep or h.fall.holds() or h.global_position.z < 0.2 or h.global_position.x > 0.2: return
	var to := AT - h.global_position
	to.y = 0.0
	if to.length() > 6.0 or (-h.global_basis.z).dot(to.normalized()) < 0.45: return
	_news = 20.0
	h.mind.want(&"gerald", HumanMind.REACT, {"what": self}, 6.0)


func _grief(s: MindScene) -> void:
	s.most = 14.0
	var worst: StringName = &"nose"
	for k: StringName in [&"hole", &"head", &"gone"]: if _hurt.has(k): worst = k
	_hurt.clear()
	s.human.stop()
	s.look(global_position + Vector3.UP * 0.7)
	s.mood(&"oh")
	await s.wait(0.6)
	if s.over: return
	var l: Array = GRIEF[worst][randi() % (GRIEF[worst] as Array).size()]
	Toys.trick(&"gerald", "Robin misses Gerald", 30, s.human.global_position + Vector3.UP)
	await s.wait(s.human.say(l[0], l[1]) + 0.2)
	s.look(World.cat)
	await s.wait(1.0)
	s.tell(&"sigh")
