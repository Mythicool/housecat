class_name PaperRoll
extends Node3D
## The toilet paper. Every stroke of the paw turns the roll. Slow strokes give a piece, quick ones let it spin until 18 metres lie on the floor.
## Origin and axes are those of the holder: x along the spindle, z away from the wall, the spindle at z = 0.075.
##   PaperRoll.now   pull(metres per second)   left (metres on the roll)   replace()  a new roll   heap.clean(share)  takes paper away (group "mess")
## Bus.mischief: paper (3 for every two metres), paper_all 30.

const LONG := 18.0
const FULL := 0.056              ## radius of the full roll
const CORE := 0.021
const WIDE := 0.10
const STEP := 0.03               ## metres between two points of the way

static var now: PaperRoll

var left := LONG
var away := 0.0                  ## metres that a cat has carried off in its mouth, see PaperTrail. They do not lie below the roll
var _taken := 0.0
var heap: Heap
var speed := 0.0                 ## metres per second that run off

var _floor := 0.0
var _roll := Node3D.new()
var _paper: MeshInstance3D
var _way := PackedVector3Array()
var _mat := ShaderMaterial.new()
var _hum := -1
var _swing := 0.0
var _swing_speed := 0.0
var _said := 0.0
var _awake := true
var _strokes: Array[float] = []
var _time := 0.0
var _tab: StaticBody3D


static func place(holder: Node3D) -> PaperRoll:
	var p := PaperRoll.new()
	p.name = "PaperRoll"
	holder.add_child(p)
	return p


func _ready() -> void:
	now = self
	_floor = -global_position.y
	add_child(_roll)
	_roll.position = Vector3(0, 0, 0.075)
	var k := Kit.new()
	var side := Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5), Vector3(WIDE * 0.5, 0, 0))
	var paper := Mats.of("paper", Color(0.97, 0.965, 0.95))
	k.lathe([[CORE, 0.0], [1.0 * FULL, 0.0], [FULL, WIDE], [CORE, WIDE]], side, paper, 0.003, 44)
	_paper = k.build(_roll, "Paper")
	var c := Kit.new()
	c.lathe([[CORE, WIDE], [CORE, 0.0], [CORE - 0.0015, 0.0], [CORE - 0.0015, WIDE], [CORE, WIDE]], side, Mats.of("cardboard"), 0.0, 28)
	c.build(_roll, "Core")
	_mat.shader = load("res://shaders/props/set_paper.gdshader")
	heap = Heap.new()
	heap.roll = self
	heap.name = "Heap"
	add_child(heap)
	_make_way()
	heap.mesh = _strip()
	heap.material_override = _mat
	heap.custom_aabb = AABB(Vector3(-0.8, _floor - 0.05, -0.1), Vector3(1.6, -_floor + 0.2, 1.4))
	# the end that hangs down: a paw finds it
	_tab = Tab.new()
	(_tab as Tab).roll = self
	_tab.collision_layer = World.L_INTERACT
	_tab.collision_mask = 0
	_tab.set_meta("surf", &"paper")
	var s := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.13, 0.56, 0.05)
	s.shape = b
	_tab.add_child(s)
	_tab.position = Vector3(0, -0.33, 0.12)
	add_child(_tab)
	var spin := Spin.new()
	spin.roll = self
	spin.put_on(self, Vector3(0, _floor + 0.30, 0.20), 0.16)
	_tidy()


func _exit_tree() -> void:
	if now == self: now = null


func radius() -> float:
	return sqrt(lerpf(CORE * CORE, FULL * FULL, clampf(left / LONG, 0.0, 1.0)))


## Somebody has cleaned up and folded the end.
func _tidy() -> void:
	left = LONG - 0.02
	away = 0.0
	speed = 0.0
	_mat.set_shader_parameter("swept", 0.0)
	_awake = true


func replace() -> void:
	_tidy()
	heap.gone = 0.0
	heap.remove_from_group(&"mess")
	Sfx.play(&"paper", global_position)


# =====================================================================  the way of the paper on the floor

## Paper falls in folds, to and fro, and the folds turn slowly. A height map lets every fold lie on those below it.
func _make_way() -> void:
	var n := RandomNumberGenerator.new()
	n.seed = 31
	var map := {}
	var points := int(LONG / STEP) + 1
	var mid := Vector2(0.0, 0.17)
	var turn := 0.0
	var fold := 0.0
	var long := 0.09
	var p := mid
	var way := 1.0
	var height := 0.0022
	var fresh := []                      # what was laid just now does not lift itself
	for i in points:
		fold += STEP
		if fold > long:
			fold = 0.0
			long = n.randf_range(0.07, 0.17)
			way = -way
			turn += n.randf_range(-0.55, 0.75)
			var spread := minf(0.06 + i * STEP * 0.032, 0.42)
			var goal := Vector2(n.randf_range(-1.0, 1.0) * spread, 0.22 + n.randf_range(-0.30, 1.3) * spread)
			mid = mid.lerp(goal, 0.6)
		var d := Vector2(sin(turn), cos(turn)) * way
		p += d * STEP * 0.8 + (mid - p) * 0.10
		p.y = maxf(p.y, 0.07)
		var arch := sin(PI * fold / long) * 0.018
		var cell := Vector2i((p * 28.0).round())
		var low: float = map.get(cell, 0.0)
		for q: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: low = maxf(low, map.get(cell + q, 0.0) - 0.008)
		var y := low + 0.0022
		height = lerpf(height, minf(y, 0.075), 0.30)          # paper sinks slowly from one fold to the next, it does not hang down like a cloth
		y = height
		fresh.append([cell, y + 0.0014 + arch * 0.10])
		if fresh.size() > 7:
			var old: Array = fresh.pop_front()
			for q: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0)]: map[old[0] + q] = maxf(map.get(old[0] + q, 0.0), old[1])
		_way.append(Vector3(p.x, _floor + y + arch, p.y))


func _strip() -> ArrayMesh:
	var v := PackedVector3Array()
	var no := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	var id := PackedInt32Array()
	var put := func(p: Vector3, across: Vector3, up: Vector3, s: float, t: float, hang: float, more: bool) -> void:
		for e: float in [-1.0, 0.0, 1.0]:
			v.append(p + across * e * WIDE * 0.5 + up * (0.003 if e == 0.0 else 0.0))
			no.append((up + across * e * 0.15).normalized())
			uv.append(Vector2(e, s))
			uv2.append(Vector2(t, 0))
			col.append(Color(hang, 0, 0))
		if more:
			var a := v.size() - 3
			id.append_array([a, a + 3, a + 1, a + 1, a + 3, a + 4, a + 1, a + 4, a + 2, a + 2, a + 4, a + 5])
	var turn := Vector3.RIGHT
	for i in _way.size():
		var d := _way[mini(i + 1, _way.size() - 1)] - _way[maxi(i - 1, 0)]
		var across := Vector3.UP.cross(Vector3(d.x, 0, d.z)).normalized()
		if across.dot(turn) < 0.0: across = -across
		turn = turn.lerp(across, 0.22).normalized()          # paper does not turn on the spot
		var up := d.cross(turn).normalized()
		put.call(_way[i], turn, up if up.y > 0.0 else -up, i * STEP, 0.0, 0.0, i < _way.size() - 1)
	for i in 25: put.call(Vector3.ZERO, Vector3.RIGHT, Vector3.BACK, 0.0, i / 24.0, 1.0, i < 24)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = no
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_COLOR] = col
	a[Mesh.ARRAY_INDEX] = id
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


# =====================================================================  turning

## One stroke of a paw. more: metres per second that it adds.
func pull(more := 1.1) -> void:
	_awake = true
	_strokes.append(_time)
	while _strokes.size() > 0 and _time - _strokes[0] > 1.6: _strokes.pop_front()
	if left <= 0.0: return
	speed += more * (1.0 + 0.35 * (_strokes.size() - 1))
	_swing_speed += 2.2
	Sfx.play(&"paper", global_position)
	World.noise(global_position, 0.1, &"paper", self)


## A cat runs away with the end (CatGrips.Tissue). metres: since the last call.
func run_off(metres: float) -> void:
	_awake = true
	_taken += minf(metres, left)


func _process(dt: float) -> void:
	_time += dt
	if not _awake: return
	var before := left
	left = maxf(left - speed * dt - _taken, 0.0)
	away += _taken
	var runs := maxf(speed, minf(_taken / dt, 5.0))
	_taken = 0.0
	var drag := 1.5 if speed > 2.4 else 3.4       # once it really turns, it goes on by its own weight
	speed = maxf(speed - (drag * speed * 0.42 + 0.28) * dt, 0.0)
	if left <= 0.0 and before > 0.0: _empty()
	_roll.rotate_x((before - left) / maxf(radius(), 0.01))
	var thick := radius() / FULL
	_paper.scale = Vector3(1, thick, thick)
	_paper.visible = left > 0.01
	_swing_speed += (-_swing * 40.0 - _swing_speed * 3.0) * dt
	_swing += _swing_speed * dt
	var out := LONG - left - away
	var hang := -_floor - 0.02
	var lies := maxf(out - hang + 0.10, 0.0)       # a tidy roll shows a short end only
	var from := Vector3(0, 0, 0.075 + radius())
	var to := Vector3(0, -minf(out + 0.24, hang), 0.075 + radius() + 0.01)
	if lies > 0.0:
		var x := clampf(lies / STEP, 0.0, _way.size() - 1.001)
		to = _way[int(x)].lerp(_way[int(x) + 1], fmod(x, 1.0))
	if left <= 0.0:                                 # the last piece has come off the core
		from = to + Vector3(0, 0.004, 0.02)
	_mat.set_shader_parameter("roll_at", from)
	_mat.set_shader_parameter("end_at", to)
	_mat.set_shader_parameter("laid", lies)
	_mat.set_shader_parameter("swing", _swing)
	_mat.set_shader_parameter("fresh", clampf(speed, 0.0, 4.0))
	if lies > 0.2 and not heap.is_in_group(&"mess"): heap.add_to_group(&"mess")
	if runs > 0.25 and left > 0.0:
		if _hum < 0: _hum = Sfx.loop(&"unroll", self)
		Sfx.tune(_hum, linear_to_db(clampf(runs / 3.0, 0.1, 1.0)), clampf(0.75 + runs * 0.12, 0.7, 1.5))
	elif _hum >= 0:
		Sfx.stop(_hum, 0.15)
		_hum = -1
	_said += before - left
	if _said > 2.0:
		_said -= 2.0
		Bus.mischief.emit(&"paper", self, 3, global_position)
	if speed <= 0.0 and absf(_swing) + absf(_swing_speed) < 0.002: _awake = false


func _empty() -> void:
	speed = 0.0
	Sfx.play(&"tick_wood", global_position)
	World.noise(global_position, 0.2, &"paper", self)
	Bus.mischief.emit(&"paper_all", self, 30, global_position)


class Heap extends MeshInstance3D:
	var roll: PaperRoll
	var gone := 0.0

	func clean(share := 0.34) -> bool:
		gone += share
		(material_override as ShaderMaterial).set_shader_parameter("swept", gone * PaperRoll.LONG * 1.01)
		if gone < 1.0: return false
		remove_from_group(&"mess")
		return true


class Tab extends StaticBody3D:
	var roll: PaperRoll

	func shove(_at: Vector3, _impulse: Vector3) -> void:
		roll.pull(1.35)


## The key "use": the cat stands up at the wall and works with both paws.
class Spin extends Interact:
	var roll: PaperRoll
	var _next := 0.0

	func _init() -> void:
		super()
		verb = &"scratch"
		prompt = "Unroll it. All of it"
		rank = 1.25

	func can(cat: Cat) -> bool:
		if roll.left <= 0.0: return false
		var x := roll.global_transform
		var p := x * Vector3(0, roll._floor, 0.29)
		spot = Transform3D(Basis(Vector3.UP, atan2(x.basis.z.x, x.basis.z.z)), p)
		return cat.finder._room_at(p + Vector3.UP * 0.005)

	func begin(cat: Cat) -> void:
		super(cat)
		_next = 0.35

	func tick(_cat: Cat, dt: float) -> bool:
		time += dt
		_next -= dt
		if _next <= 0.0:
			_next = 0.46
			roll.pull(0.75)
		return time < 7.0 and roll.left > 0.0
