extends Node3D
## The slow way to start the scale. A marble as big as two cats lies in a hair tie at the upper end of an old ruler, which leans out from the second shelf. Whoever gets it over the hair tie has eight seconds to be in the south pan:
## then it drops from the lower end onto the north one.
## In the groove it runs on a line, with its real weight and speed, so it never gets stuck and never leaves on the wrong side. In the air it is a body like any other.
##   shove(at, impulse)      a nose or a paw, as at a door          blown(from, way, power)   a sneeze starts it from afar
##   dropped                 signal: it has left the ruler

signal dropped()

const Giant := preload("res://src/under/giant.gd")
const Close := preload("res://src/under/close.gd")
const Work := preload("res://src/under/shell_work.gd")
const Letters := preload("res://src/under/spire/letters.gd")

const FROM := Vector3(44.74, 4.655, 1.62)      ## the upper side of the ruler: here it lies on the edge of the shelf ..
const TO := Vector3(42.62, 4.030, -2.30)       ## .. and here it ends above the north pan
const HUNG := Vector3(43.17, 7.20, -2.50)      ## the corner of the book that its string hangs from
const WIDE := 0.50
const THICK := 0.050
const GROOVE := Vector2(0.095, 0.028)          ## half its width, and how deep it is
const R := 0.27
const KG := 9.0
const LIES := 0.52                             ## metres from the upper end
const TIE := 0.10                              ## the hair tie holds it so far to each side
const HOLDS := 4.5                             ## metres per second² for each metre out of the middle of the tie: a push of 0.2 m/s gets over it
const PULL := 0.42                             ## metres per second² down the groove
const DRAG := 0.72                             ## so it never gets faster than 0.6 m/s by itself
const PUSHED := 0.9                            ## and never faster than this by a cat
const LIGHT := 1.5                             ## kilograms that a paw feels. With its true weight nobody would ever start it
const FALLS := 0.6                             ## of the usual weight, because it is big
const BACK_AFTER := 9.0                        ## seconds until it may lie there again, when nobody looks
const BACK_NOW := 26.0                         ## and when somebody does

var runs := false                              ## it is on its way down the ruler
var ball: AnimatableBody3D                     ## in the groove
var free: RigidBody3D                          ## the same marble in the air and on the floor, or null
var s := LIES                                  ## metres from the upper end
var v := 0.0
var _long := FROM.distance_to(TO)
var _way := (TO - FROM).normalized()
var _up := Vector3.UP
var _spin := 0.0
var _gone := 0.0
var _sound := 0
var _look: MeshInstance3D
var _mesh: SphereMesh
var _scale: Node3D
var _landed := -9                              ## the tick in which it came down on the pan
var _ring := 0.0


func build(under: Node3D, scale: Node3D) -> void:
	name = "Marble"
	add_to_group(&"under_blow")
	_scale = scale
	var side := Vector3.UP.cross(_way).normalized()
	_up = _way.cross(side)
	var m := {"wood": Giant.old("birch", Color(0.90, 0.71, 0.46), 1.8, {"dust": 0.55, "worn": 0.8, "grime": 0.8}), "ink": Giant.old("gloss", Color(0.10, 0.08, 0.07), 2.0, {"dust": 0.5, "worn": 0.5, "grime": 0.4})}
	await under.call(&"breath")
	m["brass"] = Giant.old("brass", Color(0.95, 0.90, 0.82), 2.0, {"dust": 0.45, "worn": 0.8, "grime": 0.7})
	m["string"] = Giant.old("sisal", Color(0.80, 0.70, 0.52), 0.8, {"dust": 0.4, "worn": 0.0, "grime": 0.5})
	m["tie"] = Giant.old("cotton", Color(0.62, 0.12, 0.15), 1.2, {"dust": 0.35, "worn": 0.0, "grime": 0.4})
	await under.call(&"breath")
	var at := Transform3D(Basis(side, _up, _way), (FROM + TO) * 0.5 - _up * THICK)
	Work.show(self, "Ruler", await Work.mesh(under, func(k: Kit) -> void:
		_ruler(k, m, at)
		_string(k, m, at)))
	Giant.block(self, Vector3(WIDE, THICK, _long), at * Kit.put(0, THICK * 0.5, 0), &"wood").set_meta(&"dust", 0.35)
	await under.call(&"breath")
	Close.need_cracks()
	var glass := ShaderMaterial.new()
	glass.shader = load("res://src/under/cliffs/marble.gdshader")
	glass.set_shader_parameter("radius", R)
	Close.give_maps(glass)
	_mesh = SphereMesh.new()
	_mesh.radius = R
	_mesh.height = R * 2.0
	_mesh.radial_segments = 48
	_mesh.rings = 24
	_mesh.material = glass
	ball = AnimatableBody3D.new()
	ball.name = "InTheGroove"
	ball.sync_to_physics = false
	ball.collision_layer = World.L_FURNITURE
	ball.collision_mask = 0
	ball.set_script(_Ball)
	ball.set(&"of", self)
	Kit.mark(ball, &"glass")
	ball.set_meta(&"dust", 0.0)
	_dress(ball)
	add_child(ball)
	scale.connect(&"landed", _on_landed)
	scale.connect(&"threw", _on_threw)
	_move(0.0)


## The body in the groove gives what touches it to the marble.
class _Ball extends AnimatableBody3D:
	var of: Node3D
	func shove(at: Vector3, impulse: Vector3) -> void: of.call(&"shove", at, impulse)


func _dress(b: CollisionObject3D) -> void:
	var c := CollisionShape3D.new()
	var form := SphereShape3D.new()
	form.radius = R
	c.shape = form
	b.add_child(c)
	var l := MeshInstance3D.new()
	l.mesh = _mesh
	l.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	b.add_child(l)


# --- the ruler ---

## Its groove was made for a pencil. The numbers are read by whoever walks down on it.
func _ruler(k: Kit, m: Dictionary, at: Transform3D) -> void:
	k.frame = at
	var w := WIDE * 0.5
	var o := [Vector2(-w, 0), Vector2(w, 0), Vector2(w, THICK)]
	for i in 9:
		var a := PI * i / 8.0
		o.append(Vector2(cos(a) * GROOVE.x, THICK - sin(a) * GROOVE.y))
	o.append(Vector2(-w, THICK))
	k.extrude(o, _long, Kit.HERE, m.wood, 0.006, true)
	k.box(Vector3(0.012, THICK * 0.36, _long), Vector3(w, THICK * 0.55, 0), m.brass, 0.002)
	var cm := _long / 30.0
	for i in 60:
		var long := 0.085 if i % 10 == 0 else (0.062 if i % 2 == 0 else 0.036)
		k.box(Vector3(long, 0.003, 0.006), Vector3(w - 0.014 - long * 0.5, THICK + 0.0005, -_long * 0.5 + (i * 0.5 + 0.25) * cm), m.ink, 0.0)
	for i in range(1, 30):
		var z := -_long * 0.5 + (i + 0.25) * cm
		Letters.write(k, str(i), 0.050, m.ink, func(p: Vector2) -> Vector3: return Vector3(w - 0.120 - p.x, THICK, z + p.y))
	# the hair tie, a little out of round
	var loop := []
	for i in 25:
		var a := TAU * i / 24.0
		loop.append(Vector3(cos(a) * (0.118 + 0.006 * sin(a * 2.0)), THICK + 0.006 - 0.018 * smoothstep(0.09, 0.0, absf(cos(a) * 0.118)), LIES - _long * 0.5 + sin(a) * 0.118))
	k.tube(loop, 0.015, Kit.HERE, m.tie, true, 0, 10)
	k.frame = Transform3D.IDENTITY


## The lower end hangs from the book above it.
func _string(k: Kit, m: Dictionary, at: Transform3D) -> void:
	var w := WIDE * 0.5 + 0.014
	var z := _long * 0.5 - 0.42
	var knot := at * Vector3(0.05, 0.52, z)
	var round_ := []
	for p: Vector3 in [Vector3(0.0, 0.52, z), Vector3(w * 0.96, THICK + 0.03, z), Vector3(w, THICK * 0.3, z), Vector3(w * 0.92, -0.014, z), Vector3(-w * 0.92, -0.014, z), Vector3(-w, THICK * 0.3, z), Vector3(-w * 0.96, THICK + 0.03, z), Vector3(0.0, 0.52, z)]: round_.append(at * p)
	k.tube(round_, 0.012, Kit.HERE, m.string, false, 0, 8)
	k.sphere(Vector3(0.030, 0.036, 0.030), knot, m.string, 12)
	k.tube([knot, knot + Vector3(0.03, 0.10, 0.015), knot + Vector3(0.09, 0.06, 0.03)], 0.010, Kit.HERE, m.string, true, 1, 8)
	k.tube([knot, knot.lerp(HUNG, 0.5) + Vector3(0.012, 0, 0.01), HUNG + Vector3(0, -0.01, 0)], 0.012, Kit.HERE, m.string, true, 1, 8)
	k.tube([HUNG + Vector3(0, -0.01, 0), HUNG + Vector3(-0.012, 0.09, 0), HUNG + Vector3(0.05, 0.20, -0.02), HUNG + Vector3(0.42, 0.195, -0.10)], 0.012, Kit.HERE, m.string, true, 1, 8)          # over the cover, and somewhere between the pages


# --- it rolls ---

func place_of(metres: float) -> Vector3: return FROM + _way * metres + _up * (R - 0.016)


func _move(by: float) -> void:
	_spin += by / R
	ball.transform = Transform3D(Basis(_up.cross(_way), _spin) * Basis.from_euler(Vector3(0.5, 0.3, 1.0)), place_of(s))


func shove(_at: Vector3, impulse: Vector3) -> void:
	if free: return
	v = clampf(v + impulse.dot(_way) / LIGHT, -PUSHED, maxf(PUSHED, v))


func blown(from: Vector3, way: Vector3, power: float) -> void:
	var to := ball.global_position - from
	if free or to.length() > 5.0 or way.normalized().dot(to.normalized()) < 0.4: return
	v = maxf(v, 0.8 * power) if way.dot(_way) > -0.5 else -0.4 * power


## A cat that stands before it in the groove holds it up.
func _is_held(cat: Cat) -> bool:
	if v < 0.0: return false
	var off := cat.global_position - (FROM + _way * s)
	var ahead := off.dot(_way)
	return ahead > 0.0 and ahead < R + 0.13 and absf(off.dot(_way.cross(_up))) < 0.24 and absf(off.dot(_up)) < 0.3


func _physics_process(dt: float) -> void:
	if ball == null: return
	_ring -= dt
	if free:
		_gone += dt
		if free.global_position.y < 0.2: free.global_position.y = 1.2
		if _gone > BACK_AFTER and (_gone > BACK_NOW or not _seen()): lie_down()
		return
	var out := s - LIES
	if absf(out) < TIE: v -= HOLDS * out * dt
	else: v += PULL * dt
	v -= v * DRAG * dt
	if v > 0.0 and _is_held(World.cat as Cat): v = 0.0
	if absf(v) < 0.004 and absf(out) < 0.004: v = 0.0
	runs = out > TIE
	if v == 0.0:
		_hush()
		return
	var was := s
	s = maxf(s + v * dt, R + 0.02)
	if s <= R + 0.02: v = absf(v) * 0.3
	_move(s - was)
	if runs and _sound == 0: _sound = Sfx.loop(&"roll_glass", ball, 4.0, 0.62)
	if _sound: Sfx.tune(_sound, lerpf(-6.0, 6.0, clampf(v / 0.7, 0.0, 1.0)), 0.52 + 0.22 * clampf(v, 0.0, 1.0))
	if s >= _long: _drop()


func _hush() -> void:
	if _sound: Sfx.stop(_sound, 0.3)
	_sound = 0


func _drop() -> void:
	_hush()
	free = RigidBody3D.new()
	free.name = "InTheAir"
	free.collision_layer = World.L_PROPS
	free.collision_mask = World.SOLID | World.L_PROPS
	free.mass = KG
	free.gravity_scale = FALLS
	free.linear_damp = 0.08
	free.angular_damp = 0.5
	free.contact_monitor = true
	free.max_contacts_reported = 3
	var skin := PhysicsMaterial.new()
	skin.bounce = 0.22
	skin.friction = 0.7
	free.physics_material_override = skin
	Kit.mark(free, &"glass")
	_dress(free)
	add_child(free)
	free.global_transform = ball.global_transform
	free.linear_velocity = _way * v
	free.angular_velocity = _up.cross(_way) * v / R
	free.reset_physics_interpolation()
	free.body_entered.connect(_hits)
	_show(false)
	_gone = 0.0
	runs = false
	dropped.emit()


func _hits(other: Node) -> void:
	if free == null or _ring > 0.0: return
	var fast := free.linear_velocity.length()
	if fast < 0.5: return
	_ring = 0.08
	Sfx.impact(&"glass", World.surface(other), fast * 1.4, free.global_position, 1.6)
	World.noise(free.global_position, clampf(fast * 0.09, 0.05, 0.6), &"marble", World.cat)


func _show(on: bool) -> void:
	ball.visible = on
	ball.collision_layer = World.L_FURNITURE if on else 0


## In its hair tie again.
func lie_down() -> void:
	_hush()
	if free: free.queue_free()
	free = null
	s = LIES
	v = 0.0
	runs = false
	_show(true)
	_move(0.0)
	ball.reset_physics_interpolation()


func _seen() -> bool:
	for at: Vector3 in [place_of(LIES), free.global_position]:
		if World.cat and World.cat.global_position.distance_to(at) < 3.0: return true
		if World.cam and World.cam.is_position_in_frustum(at) and World.cam.global_position.distance_to(at) < 30.0: return true
	return false


# --- on the pan ---

func _on_landed(_pan: int, _push: float, by: Node3D) -> void:
	if by != null and by == free: _landed = Engine.get_physics_frames()


## Whoever has set the marble going and then sits in the other pan has done it all alone.
func _on_threw(_pan: int, _speed: float, who: Array) -> void:
	if Engine.get_physics_frames() - _landed < 2 and who.any(func(b: Node3D) -> bool: return b is Cat or b is CatFlop): Bus.trick.emit(&"under_marble", "Self-service", 40, World.cat.global_position)
