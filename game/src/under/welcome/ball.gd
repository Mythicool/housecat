extends Node3D
## The ball of yarn as big as a car, right beside the place where the cat lands. It lies in a hollow of the cushion, rocks when something lands near it, and waits for one push.
## Then it rolls, slowly and heavily, over the edge and on to the foot of the tower, and its thread stays behind and shows the way.
## It is an ordinary loose thing of the game (Giant.loose), so paws, noses, sneezes and storms know it. This node only guides it: a push may come from any side, the ball bends towards the tower.
##   rock(way)       it sways in its hollow          home_again()   as at the beginning, with its first piece of thread
##   state           NEST ROLLS FALLS WAY FREE       middle()       of the ball now

signal began()                       ## it has left its hollow
signal came_down(at: Vector3)        ## on the floor

enum { NEST, ROLLS, FALLS, WAY, FREE }

const Giant := preload("res://src/under/giant.gd")
const Cloud := preload("res://src/under/sneeze/cloud.gd")
const YarnThread := preload("res://src/under/welcome/thread.gd")
const Velvet := preload("res://src/under/welcome/velvet.gd")
const Winding := preload("res://src/under/welcome/winding.gd")

const KIND := &"yarn_ball"
const TIMES := 13.0
const R := 0.502
const RED := Color(0.47, 0.12, 0.125)
const LIES := Vector3(24.74, 2.385, 1.46)       ## its under side in the hollow
const SINKS := 0.035                 ## so deep it stands in the velvet
const KG := 3.2                      ## of true wool it would be ten: a cat has to feel that it is heavy, and one tap has to be enough
const HOLLOW := 0.13                 ## metres: so far out of its place it is on its way
const SWAYS := 14.0                  ## how strongly the hollow pulls it back, per second²
const TAP := 0.62                    ## metres per second that one tap of a paw gives
const EDGE := 25.5                   ## x where the cushion ends
const GATE := Vector3(26.3, 0.0, 2.35)          ## it leaves the cushion towards this
const ROAD: Array[Vector3] = [Vector3(28.6, 0.0, 3.3), Vector3(31.8, 0.0, 5.5), Vector3(35.6, 0.0, 6.75)]          ## and ends at the banner on which one climbs up to the plinth
const FAST := Vector2(1.05, 1.75)    ## metres per second on the cushion and on the floor
const PULL := 1.7                    ## how soon it is as fast, and turned that way, per second
const LIFTED := 5.0                  ## higher than this somebody has taken it: the thread lets go
const FENCE := 1 << 17               ## physics layer that only the ball feels: it never gets to the bridge and the bellows
const START: Array[Vector3] = [Vector3(23.62, 0, 0.60), Vector3(23.80, 0, 0.44), Vector3(24.03, 0, 0.55), Vector3(24.02, 0, 0.80), Vector3(23.72, 0, 0.98),
	Vector3(23.62, 0, 1.28), Vector3(23.92, 0, 1.52), Vector3(24.30, 0, 1.36), LIES]

var body: RigidBody3D
var thread: YarnThread
var state := NEST
var pushes := 0

var _velvet: Velvet
var _wool: MeshInstance3D
var _since := 0.0
var _next := 0                       ## the place of ROAD that it rolls to
var _mark := Vector3.ZERO            ## where the last stroke in the velvet ended
var _slow := 0.0
var _calm := 0                       ## ticks without a movement. In the tick of a push its speed still reads as zero, so one is not enough
var _loose := false                  ## the thread is used up, or the ball was lifted
static var _rolled: ArrayMesh


func _init() -> void:
	name = "Wool"
	set_physics_process(false)


func build(under: Node3D, velvet: Velvet) -> void:
	_velvet = velvet
	var o := {"color": RED, "dust": 0.25, "worn": 0.0, "grime": 0.25}
	await Giant.prepare(under, KIND, TIMES, o)
	var whole := Giant.look(KIND, TIMES, o).mesh
	if _rolled == null:
		await under.call(&"aside", func() -> void: _rolled = _without_end(whole))
	o["kg"] = KG
	body = Giant.loose(null, KIND, TIMES, Transform3D(Basis(Vector3.UP, 2.2), LIES), o)
	body.name = "RunawayWool"
	body.collision_mask |= FENCE
	body.angular_damp = 0.35
	for c in body.get_children():
		if c is MeshInstance3D:
			_wool = c
			_wool.mesh = _rolled
	await under.call(&"breath")
	thread = YarnThread.new()
	add_child(thread)
	await thread.build(under, RED)
	velvet.drape(thread.material_override as ShaderMaterial)
	_fence()
	var cat := World.cat as Cat
	var paw := cat.get_node_or_null(^"Paw")
	if paw: Signal(paw, &"swatted").connect(_swatted)
	home_again()


## The household prop includes a fixed tail. Draw just its winding at
## paw height, reusing the prepared wool and cotton, with a moving tail.
static func _without_end(m: ArrayMesh) -> ArrayMesh:
	var k := Kit.new()
	k.shift = false
	var wool := m.surface_get_material(0)
	var cotton := m.surface_get_material(1)
	Winding.draw(k, RED, wool, cotton)
	var grow := Transform3D(Basis.from_scale(Vector3.ONE * TIMES), Vector3.ZERO)
	for buf: Kit.Buf in k._bufs.values(): buf.v = grow * buf.v
	var flyaways: Kit.Buf = k._bufs[cotton]
	flyaways.uv = Transform2D(0.0, Vector2.ONE * TIMES, 0.0, Vector2.ZERO) * flyaways.uv
	return k.mesh()


## Air for everybody but the ball: the cushion north of it, and the first metre of the bridge.
func _fence() -> void:
	var b := StaticBody3D.new()
	b.name = "Fence"
	b.collision_layer = FENCE
	b.collision_mask = 0
	var c := CollisionShape3D.new()
	var form := BoxShape3D.new()
	form.size = Vector3(9.0, 3.0, 1.0)
	c.shape = form
	b.add_child(c)
	b.position = Vector3(22.6, 3.4, 0.35)
	add_child(b)


func middle() -> Vector3: return body.global_transform * Vector3(0.0, R, 0.0)


func home_again() -> void:
	body.global_transform = Transform3D(Basis(Vector3.UP, 2.2), LIES)
	body.linear_velocity = Vector3.ZERO
	body.angular_velocity = Vector3.ZERO
	body.reset_physics_interpolation()
	(body as Prop).start_again()
	body.sleeping = true
	state = NEST
	pushes = 0
	_since = 0.0
	_next = 0
	_slow = 0.0
	_loose = false
	_mark = LIES
	thread.lay(_first_piece())
	_brush(LIES + Vector3.UP * R, Vector3.ZERO)
	set_physics_process(true)


## Its end lies before the paws of whoever lands, goes round once, and runs to the ball.
func _first_piece() -> PackedVector3Array:
	var c := Curve3D.new()
	c.bake_interval = 0.02
	for i in START.size():
		var way := (START[mini(i + 1, START.size() - 1)] - START[maxi(i - 1, 0)]) / 6.0
		way.y = 0.0
		c.add_point(Vector3(START[i].x, YarnThread.ground(START[i]), START[i].z), -way, way)
	var r := PackedVector3Array()
	var n := int(c.get_baked_length() / YarnThread.STEP)
	for i in n + 1: r.append(c.sample_baked(i * YarnThread.STEP, true))
	return r


# --- what happens to it ---

func rock(way: Vector3) -> void:
	if state != NEST: return
	body.sleeping = false
	body.apply_central_impulse(Vector3(way.x, 0.0, way.z) * KG)


## One tap is enough. The paw of the game gives a thing of this weight only a tenth of it.
func _swatted(what: Variant, at: Vector3) -> void:
	if what != body or not is_instance_valid(body) or not is_inside_tree(): return
	pushes += 1
	var way := middle() - (World.cat as Cat).global_position
	way.y = 0.0
	var v := body.linear_velocity
	v.y = 0.0
	body.sleeping = false
	body.apply_central_impulse((way.normalized() * TAP - v * 0.5) * KG)
	Sfx.play(&"thud_fabric", at, -12.0, 0.8)
	Grains.toss(&"fluff", at, way.normalized() * 0.5 + Vector3.UP * 0.4, 5, 0.6, Color(0.80, 0.35, 0.33))


func _physics_process(dt: float) -> void:
	if body == null or not is_instance_valid(body): return
	if body.sleeping:
		_calm = 0
		return
	_since += dt
	var at := middle()
	var v := body.linear_velocity
	match state:
		NEST: _in_the_hollow(at, v)
		ROLLS:
			_drive(GATE, FAST.x, minf(_since / 0.8, 1.0))
			if at.x > EDGE + 0.10 or at.y < 2.0 + R: _change(FALLS)
		FALLS:
			if at.x < EDGE + R + 0.25: body.apply_central_force(Vector3(1.4, 0.0, 0.0) * KG)          # it does not scrape down the suitcase
			if at.y < 0.5 + R + 0.09: _lands(at)
		WAY: _on_the_floor(at, v)
	if state != NEST:
		_spare_the_cat(at, v)
		_unwind(at, v)
	_brush(at, v)


func _change(to: int) -> void:
	state = to
	_since = 0.0


func _in_the_hollow(at: Vector3, v: Vector3) -> void:
	var off := at - LIES
	off.y = 0.0
	v.y = 0.0
	if off.length() > HOLLOW or v.length() > 0.45:
		_change(ROLLS)
		thread.hold(_exit(at, v))
		Sfx.play(&"cloth", at, -6.0, 0.6)
		began.emit()
		return
	body.apply_central_force((-off * SWAYS - v * 1.1) * KG)
	_calm = _calm + 1 if off.length() < 0.004 and v.length() < 0.012 else 0
	if _calm > 20: body.sleeping = true


func _drive(to: Vector3, fast: float, share: float) -> void:
	var way := to - middle()
	way.y = 0.0
	var v := body.linear_velocity
	v.y = 0.0
	body.apply_central_force((way.normalized() * fast - v).limit_length(1.6) * KG * PULL * share)


func _lands(at: Vector3) -> void:
	_change(WAY)
	var down := Vector3(at.x, 0.56, at.z)
	Cloud.puff(self, down, 0.9)
	Grains.burst(&"fluff", down + Vector3.UP * 0.1, 18, 1.4, Color(0.62, 0.58, 0.53))
	Sfx.play(&"land_snow", down, 2.0, 0.6)
	var cat := World.cat as Cat
	if cat.camera: cat.camera.kick(0.35 * clampf(1.0 - at.distance_to(cat.global_position) / 9.0, 0.0, 1.0))
	Bus.trick.emit(&"under_wool", "Lost the thread", 25, at)
	came_down.emit(down)


func _on_the_floor(at: Vector3, v: Vector3) -> void:
	var to := ROAD[_next]
	var left := Vector2(to.x - at.x, to.z - at.z).length()
	if left < 0.7 and _next < ROAD.size() - 1:
		_next += 1
		return
	var ends := _next == ROAD.size() - 1
	if ends and left < 0.45:
		_change(FREE)
		return
	# held up by a cat it waits, and a push sends it on
	_slow = _slow + 1.0 / 60.0 if v.length() < 0.12 else 0.0
	if _slow > 1.5 and not (body as Prop).by_cat(): return
	_drive(to, FAST.y * (smoothstep(0.0, 2.2, left) * 0.85 + 0.15 if ends else 1.0), 1.0)


## Wool does nobody any harm: with a cat below it the ball rolls off to the side, and it never leans on one.
func _spare_the_cat(at: Vector3, v: Vector3) -> void:
	var cat := World.cat as Cat
	var off := at - (cat.global_position + Vector3.UP * 0.14)
	var flat := Vector3(off.x, 0.0, off.z)
	if off.length() > R + 0.30: return
	if off.y > R * 0.55:
		body.apply_central_impulse((flat.normalized() if flat.length() > 0.05 else Vector3(0.6, 0.0, 0.8)) * KG * 0.10)
	elif v.dot(-flat) > 0.0 and cat.wish.length() < 0.1:
		body.apply_central_force(-v * KG * 6.0)


# --- the thread ---

## Where the thread leaves the ball: behind it, on what it rolls on, or in the air opposite to its way.
func _exit(at: Vector3, v: Vector3) -> Vector3:
	var flat := Vector3(v.x, 0.0, v.z)
	var back := -flat.normalized() if flat.length() > 0.05 else Vector3(-1.0, 0.0, 0.0)
	var low := YarnThread.ground(at)
	if at.y - R < low + 0.12: return Vector3(at.x + back.x * 0.14, low, at.z + back.z * 0.14)
	return at + (back * 0.75 + Vector3.UP * 0.55).normalized() * R * 0.98


func _unwind(at: Vector3, v: Vector3) -> void:
	if _loose: return
	if at.y > LIFTED or not thread.pay_out(_exit(at, v)):
		_loose = true
		thread.let_go()


## The pile lies down below it, all along its way.
func _brush(at: Vector3, v: Vector3) -> void:
	# The collision plane is flat. Settle the winding into the hollow
	# in world down, even while the body turns, and release it at the lip.
	var seat := (1.0 - smoothstep(EDGE - 0.32, EDGE, at.x)) * smoothstep(2.5, 2.8, at.y)
	seat *= 1.0 - smoothstep(2.92, 3.08, at.y)
	if at.x < YarnThread.WEST or absf(at.z) >= YarnThread.SIDE: seat = 0.0
	if seat > 0.0: _velvet.press(7, Vector3(at.x, at.y - R - SINKS * 0.4, at.z), 0.15)
	else: _velvet.lift(7)
	if seat > 0.0 or not _wool.position.is_zero_approx():
		_wool.position = body.global_basis.transposed() * (Vector3.DOWN * SINKS * seat)
	if state != ROLLS or at.distance_to(_mark) < 0.05: return
	_mark = at
	_velvet.stroke(at, v, 0.34, 0.75)
