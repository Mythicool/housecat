class_name RugSurf
extends Node3D
## A runner on a smooth floor. Who comes onto it too fast rides on it: the wool behind the paws is pulled along, the wool ahead bunches up into folds, and the cat stands on it like on a board.
## The jump key leaves it, the stick steers, a wall ends it with a bonk. What is left is a heap of folds, and that is a spring: who runs, slides or sleds into it flies 1.4 m high, and the runner snaps flat again. So it can be ridden at once once more.
## Nobody uses the heap: Robin puts it straight, or it lies straight when nobody looks, at the latest in the morning.
##
##   RugSurf.lay(root, at, kit, half, name)     at: middle on the floor. kit: the looks around that middle, the runner lies along z. half: half width, half length. Meshes with points every few centimetres, or they cannot fold
##   surf(cat, v)   smooth()   is_folded()   RugSurf.all
##
## How it is drawn: rows of bones across the runner, two for each row. Between two rows the wool keeps its length and only turns, up and down in waves (that is what cloth does when it is pushed together), so the heap
## has just the size that the way needs. Everything is worked out along `x`, metres from the end where the ride began: s is a place in the wool, x(s) where it lies now.

const FROM := 3.7                ## metres per second along the runner that are too fast
const FAR := 6.0                 ## metres of a ride, WET metres with water, milk or soap under it
const WET := 10.0
const HARD := 2.2                ## faster than this into a wall throws the cat
const RISE := 6.75               ## metres per second upwards out of the heap: 1.4 m
const LEAST := 0.22              ## a heap shorter than this throws nobody
const FOLD := 0.23               ## metres of wool in one fold
const STEEP := 1.80              ## how far the wool turns in a fold, radians. A wall presses it to TIGHT
const TIGHT := 2.12
const ROW := 0.028               ## metres between two rows of bones, about
const BOARD := 0.30              ## the wool under the cat stays flat for this much ahead of it
const LEAN := 1.7                ## metres per second sideways
const RAMP := 15.0               ## seconds that the heap stays at least
const WORDS := "Get off the carpet"

static var all: Array[RugSurf] = []
static var cost_usec := 0

var half := Vector2(0.37, 2.29)
var title := ""
var room: StringName = &"entry"
var solid_: StaticBody3D
var riding := false
var rides := 0                   ## for the tests
var gone := 0.0                  ## metres of the last ride
var speed := 0.0

var _mesh: MeshInstance3D
var _kit: Kit
var _bones := RID()
var _rows := 0
var _row := ROW                  ## exactly
var _phase := PackedFloat32Array()      ## of the folds, for every row
var _tall := PackedFloat32Array()       ## how much every row takes part
var _dir := 1.0                  ## towards +z (1) or -z of the runner
var _cat_s := 0.0                ## the cat stands on this place of the wool
var _d := 0.0                    ## how far that place has been pushed, metres
var _d_was := 0.0
var _from_s := 0.0               ## here the folds begin
var _steep := STEEP
var _u := 0.0                    ## sideways
var _u_was := 0.0
var _u_speed := 0.0
var _trail := PackedFloat32Array()      ## u, every 5 cm of the way of the cat
var _slow := 0.0                 ## metres per second², what the floor takes
var _wall := INF                 ## x of a wall that the front has met
var _heap := Vector2.ZERO        ## x where the heap begins and ends now
var _high := 0.0
var _flat := -1.0                ## seconds since it snapped back
var _flat_d := 0.0
var _flat_u := 0.0
var _since := 0.0                ## seconds since the ride has ended
var _shape: BoxShape3D
var _hump := CollisionShape3D.new()
var _board := Board.new()
var _hum := -1
var _hit := {}                   ## body -> time of the last bump
var _again := 0.0                ## who has just left it, however, is not taken along at once
var _entered := -9.0             ## when the cat was last seen off the runner
var _on := false
var _clock := 0.0
var _slips := 0.0
var _ask_at := RAMP              ## Robin is asked then, and again 35 s later: something else may have come in between
var _box := BoxShape3D.new()
var _sweep := PhysicsShapeQueryParameters3D.new()
var _front := 0.0                ## the last place in the wool that the folds have reached
var _touched := 0                ## rows beyond this one lie as they always have
var _roll := 0.0


## What the cat rides on.
class Board extends Node3D:
	var rug: RugSurf
	func steer(cat: Cat, _stick: Vector2, dt: float) -> void: rug._ride(cat, dt)
	func get_off(cat: Cat) -> Vector3: return rug._jumps(cat)
	func ride_words() -> String: return RugSurf.WORDS


static func steps() -> Array:
	return [{"at": 584, "name": "Waxing the floor", "run": func() -> void:
			for r in all: if is_instance_valid(r): r.move_in()},
		{"at": 727, "name": "Laying the runners", "run": func() -> void:
			HumanMind.add_scene(&"rug_straight", _scene)
			for r in all: if is_instance_valid(r): r.begin()}]


static func lay(parent: Node3D, at: Transform3D, kit: Kit, h: Vector2, named: String, gi: Color, thick := 0.014) -> RugSurf:
	var r := RugSurf.new()
	r.name = named
	r.title = named
	r.half = h
	r.transform = at
	r._kit = kit
	parent.add_child(r)
	r._mesh = kit.build(r, "Wool", Kit.HERE, true)
	r.solid_ = Kit.solid(r, Vector3(h.x * 2.0, thick, h.y * 2.0), Kit.put(0, thick * 0.5, 0), &"carpet", gi)
	r.solid_.set_meta("human", true)                      # HumanMap leaves it out: folds before a door locked Robin out of the bath, and a person steps over a carpet
	r._shape = (r.solid_.get_child(0) as CollisionShape3D).shape
	return r


func _init() -> void:
	all.append(self)
	_board.rug = self
	set_physics_process(false)
	set_process(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		all.erase(self)
		if _bones.is_valid(): RenderingServer.free_rid(_bones)


## It is no part of the room any more, because it can slide out of it, but it is shown and hidden with it.
func move_in() -> void:
	reparent(World.stage)
	room = Plan.room_at(global_position)
	if World.house and World.house.get("view"): World.house.view.attach(room, self)


## Bones for the wool, and what makes it slide.
func begin() -> void:
	add_child(_board)
	_board.top_level = true
	_make_bones()
	solid_.add_child(_hump)
	_hump.disabled = true
	_box.size = Vector3(half.x * 1.7, 0.20, 0.12)
	_sweep.shape = _box
	_sweep.exclude = [solid_.get_rid()]
	Bus.morning.connect(func(_day: int) -> void: lie_flat())
	Bus.state_changed.connect(func(s: StringName) -> void: if s == &"title": lie_flat())
	if World.cat:
		Toys.on_landing(_landed)
		Bus.cat_did.connect(func(verb: StringName, _w: Node) -> void: if verb == &"slide" or verb == &"flop": _slides_on.call_deferred())
	set_physics_process(true)


# =====================================================================  the wool

func _make_bones() -> void:
	var long := half.y * 2.0
	_rows = roundi(long / _row) + 1
	_row = long / (_rows - 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(title)
	var p := 0.0
	var tall := 1.0
	for i in _rows:
		_phase.append(p)
		_tall.append(tall)
		var was := int(p / TAU)
		p += TAU * _row / (FOLD * (1.0 + 0.22 * sin(i * 0.37)))
		if int(p / TAU) != was: tall = rng.randf_range(0.82, 1.06)
	_bones = RenderingServer.skeleton_create()
	RenderingServer.skeleton_allocate_data(_bones, _rows * 2)
	for i in _rows * 2: RenderingServer.skeleton_bone_set_transform(_bones, i, Transform3D.IDENTITY)
	# the same mesh once more, every point between four bones
	var m := ArrayMesh.new()
	for mat: Material in _kit._bufs:
		var b: Kit.Buf = _kit._bufs[mat]
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		for v in b.v:
			var k := clampf((v.z + half.y) / _row, 0.0, _rows - 1.001)
			var i := int(k)
			var f := k - i
			var side := clampf(v.x / (half.x * 2.0) + 0.5, 0.0, 1.0)
			bones.append_array([i * 2, i * 2 + 2, i * 2 + 1, i * 2 + 3])
			weights.append_array([(1.0 - f) * (1.0 - side), f * (1.0 - side), (1.0 - f) * side, f * side])
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = b.v
		a[Mesh.ARRAY_NORMAL] = b.n
		a[Mesh.ARRAY_TANGENT] = b.t.to_byte_array().to_float32_array()
		a[Mesh.ARRAY_TEX_UV] = b.uv
		a[Mesh.ARRAY_COLOR] = b.c
		a[Mesh.ARRAY_BONES] = bones
		a[Mesh.ARRAY_WEIGHTS] = weights
		a[Mesh.ARRAY_INDEX] = PackedInt32Array(Array(b.tri.to_byte_array().to_float32_array()))
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.surface_set_material(m.get_surface_count() - 1, mat)
	m.custom_aabb = AABB(Vector3(-3, -0.05, -half.y - 6.5), Vector3(6, 0.5, half.y * 2.0 + 13.0))
	_mesh.mesh = m
	_kit = null
	RenderingServer.instance_attach_skeleton(_mesh.get_instance(), _bones)


## Puts all rows where the wool lies now. d, u: how far and how far aside the cat has pushed it. Also finds out where the heap is. In every picture of a ride, so it only touches the rows that have moved.
func _fold(d: float, u: float) -> void:
	var n := _rows - 1
	var from := mini(int(_from_s / _row), n)
	var long := half.y * 2.0
	# behind the paws it follows the way of the cat, flat
	var shift := Transform3D(Basis.IDENTITY, Vector3(u, 0.0, d * _dir))
	var bends := _trail.size() > 1 and (absf(_trail[0] - u) > 0.004 or absf(_u_speed) > 0.05)
	for k in from + 1:
		if bends:
			var here := k * _row + d
			var side := _trail_at(here, u)
			var b := Basis(Vector3.UP, atan((_trail_at(here + 0.08, u) - side) / 0.08) * _dir)
			var z0 := (k * _row - half.y) * _dir
			shift = Transform3D(b, Vector3(side, 0.0, z0 + d * _dir) - b * Vector3(0.0, 0.0, z0))
		var r := (k if _dir > 0.0 else n - k) * 2
		RenderingServer.skeleton_bone_set_transform(_bones, r, shift)
		RenderingServer.skeleton_bone_set_transform(_bones, r + 1, shift)
	# before them the folds, until they have taken the whole way. From there on it lies as before
	var x := _from_s + d
	var h := 0.0
	var most := 0.0
	var end_x := x
	var wide := maxf(_front - _from_s, 0.1)
	var loose := smoothstep(long - 0.7, long - 0.05, _front)          # then the far end slides, too, and comes along aside
	var i := from + 1
	var done := d < 0.001
	while i <= n:
		var s := i * _row
		if not done:
			var turn := _steep * _tall[i] * smoothstep(0.0, 0.12, s - _from_s) * sin(_phase[i])
			var c := cos(turn)
			var sn := sin(turn)
			if x + c * _row <= s: done = true
			else:
				x += c * _row
				h = maxf(h + sn * _row, 0.0)
				end_x = x
				most = maxf(most, h)
				_front = s
				var side := u * (1.0 - smoothstep(0.0, 1.0, (s - _from_s) / wide) * (1.0 - loose))
				var skew := sin(i * 1.7) * 0.018 * smoothstep(0.0, 0.03, h)
				var z0 := (s - half.y) * _dir
				sn *= _dir
				var b := Basis(Vector3(1, 0, 0), Vector3(0, c, -sn), Vector3(0, sn, c))
				var z := (x - half.y) * _dir - c * z0
				var r := (i if _dir > 0.0 else n - i) * 2
				RenderingServer.skeleton_bone_set_transform(_bones, r, Transform3D(b, Vector3(side, h - sn * z0, z + skew * _dir)))
				RenderingServer.skeleton_bone_set_transform(_bones, r + 1, Transform3D(b, Vector3(side, h - sn * z0, z - skew * _dir)))
		if done:
			if i > _touched: break
			var r := (i if _dir > 0.0 else n - i) * 2
			RenderingServer.skeleton_bone_set_transform(_bones, r, Transform3D.IDENTITY)
			RenderingServer.skeleton_bone_set_transform(_bones, r + 1, Transform3D.IDENTITY)
		i += 1
	_touched = maxi(from, int(_front / _row) + 1)
	_heap = Vector2(_from_s + d, end_x)
	_high = most


func _trail_at(x: float, u: float) -> float:
	if _trail.is_empty(): return u
	var k := (x - _cat_s) / 0.05
	if k <= 0.0: return _trail[0]
	var i := int(k)
	if i + 1 >= _trail.size(): return u
	return lerpf(_trail[i], _trail[i + 1], k - i)


## From metres along the ride to the world.
func _place(x: float, u: float, y := 0.0) -> Vector3: return global_transform * Vector3(u, y, (x - half.y) * _dir)
func _ahead() -> Vector3: return (global_basis.z * _dir).normalized()


func is_folded() -> bool: return _d > 0.02


## Does this place lie on the wool now? Then x of it, else -1.
func _on_wool(p: Vector3, more := 0.0) -> float:
	var q := global_transform.affine_inverse() * p
	if absf(q.y) > 0.16: return -1.0
	var x := q.z * _dir + half.y
	var here := _u if x > _from_s + _d else _trail_at(x, _u)
	if absf(q.x - (here if is_folded() else 0.0)) > half.x + more: return -1.0
	return x if x >= _d - more and x <= maxf(half.y * 2.0, _heap.y) + more else -1.0


# =====================================================================  the ride

## The paws are too fast for it. v: metres per second. False: not this way, or not now.
func surf(cat: Cat, v: Vector3, least := FROM) -> bool:
	if riding or _flat >= 0.0 or _clock < _again or World.state != &"playing": return false
	var q := global_transform.affine_inverse() * cat.global_position
	var along := global_basis.z.normalized().dot(v)
	if absf(along) < least or absf(along) < Vector2(v.x, v.z).length() * 0.75 or absf(q.x) > half.x or absf(q.z) > half.y or absf(q.y) > 0.12: return false
	var way := signf(along)
	if is_folded():
		if way != _dir or q.z * _dir + half.y > _from_s + _d: return false          # that is the heap, not the runner
		_cat_s = clampf(q.z * _dir + half.y - _d, 0.05, _from_s)
	else:
		_dir = way
		_cat_s = clampf(q.z * way + half.y, 0.05, half.y * 2.0 - 0.35)
		_from_s = _cat_s + BOARD
		_d = 0.0
		_u = 0.0
		_steep = STEEP
		_heap = Vector2.ZERO
		_front = _from_s
		_touched = 0
	_d_was = _d
	_u_was = _u
	_wall = INF
	speed = clampf(absf(along) * 1.06, least, 7.5)
	_slow = speed * speed / (2.0 * (WET if _is_wet(cat) else FAR))
	_board.global_transform = _seat(q.x)
	_board.reset_physics_interpolation()
	var flat := cat.mode == Cat.Mode.FLOP or cat.ground_move.slides          # who comes on the belly stays on the belly
	if not cat.ride(_board, Transform3D.IDENTITY, &"slide" if flat else &"skid"): return false
	riding = true
	rides += 1
	gone = 0.0
	_ask_at = RAMP
	_u_speed = 0.0
	_trail = PackedFloat32Array([_u])
	_hit.clear()
	_hum = Toys.hum(&"rug_slide", &"slide_soft", _board, 2.0)
	World.noise(cat.global_position, 0.3, &"rug", self)
	set_process(true)
	return true


## Where the cat stands. off: how far beside the middle of the runner.
var _off := 0.0
func _seat(off: Variant = null) -> Transform3D:
	if off != null: _off = clampf(float(off) - _u, -half.x * 0.6, half.x * 0.6)
	var to := (_ahead() * maxf(speed, 0.5) + global_basis.x.normalized() * _u_speed).normalized()
	var b := Basis.looking_at(to, Vector3.UP)
	return Transform3D(b * Basis(Vector3.FORWARD, _roll), _place(_cat_s + _d, _u + _off, 0.012))


func _is_wet(cat: Cat) -> bool:
	if cat.slick > 0.3: return true
	for n: Node in get_tree().get_nodes_in_group(&"mess"):
		if not n is Puddle or (n as Puddle)._dry > 0.6 or n.is_queued_for_deletion(): continue
		var q := global_transform.affine_inverse() * (n as Puddle).global_position
		var ahead := q.z * _dir + half.y - _cat_s
		if absf(q.y) < 0.05 and absf(q.x) < half.x + 0.1 and ahead > -0.2 and ahead < 3.8: return true
	return false


## Every tick of the ride, asked by CatStunt.
func _ride(cat: Cat, dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	_d_was = _d
	_u_was = _u
	speed -= _slow * dt
	var side := cat.wish.dot(global_basis.x.normalized())
	_u_speed = lerpf(_u_speed, clampf(side, -1.0, 1.0) * LEAN * clampf(speed / 3.0, 0.3, 1.0), 1.0 - exp(-5.0 * dt))
	_roll = lerpf(_roll, -side * 0.22 * _dir * signf(_ahead().dot(-cat.global_basis.z) + 0.001), 1.0 - exp(-7.0 * dt))
	# aside: a wall there only stops that
	var to_side := _u_speed * dt
	if absf(to_side) > 0.0002 and _meets(_cat_s + _d + 0.05, _u, Vector3(to_side, 0, 0), cat).is_empty(): _u = clampf(_u + to_side, -1.6, 1.6)
	else: _u_speed = 0.0
	var step := speed * dt
	var hit := {}
	# the front: the folds, or the end of the runner that has begun to slide
	var front := maxf(_heap.y, _cat_s + _d + BOARD)
	if _wall == INF:
		hit = _meets(front - 0.06, _u, Vector3(0, 0, step * _dir), cat)
		if not hit.is_empty() and _strike(hit, cat):
			_wall = front
			Sfx.play(&"thud_fabric", _place(front, _u, 0.1), 4.0)
	# the cat itself
	hit = _meets(_cat_s + _d + 0.16, _u + _off, Vector3(0, 0, step * _dir), cat)
	var bonk := not hit.is_empty() and _strike(hit, cat)
	if not bonk:
		_d += step
		gone += step
		while _trail.size() * 0.05 < gone: _trail.append(_u)
	if _wall < INF and not bonk:                # the heap is pressed against it
		var share := (_wall - (_from_s + _d)) / maxf(_wool_in_heap(), 0.05)
		_steep = clampf(_steep_for(share), STEEP, TIGHT)
		speed -= 9.0 * dt
		bonk = _steep >= TIGHT - 0.01
	_push(cat)
	_slip_robin(cat)
	_sound()
	_board.global_transform = _seat()
	cost_usec += Time.get_ticks_usec() - t0
	if bonk: _stop(cat, true)
	elif speed < 0.75: _stop(cat, false)


## How steep the folds are when the wool in them takes only this share of its length: J0 upside down.
static func _steep_for(share: float) -> float:
	var c := clampf(share, 0.12, 0.99)
	return 2.405 - 1.93 * c + 0.45 * c * c - 0.55 * pow(c, 6.0)


func _wool_in_heap() -> float:
	return minf(half.y * 2.0 - _from_s, _d / (1.0 - 0.34) + 0.1)


## What a box of the size of the heap would hit on this way. {} = nothing.
func _meets(x: float, u: float, way: Vector3, cat: Cat) -> Dictionary:
	_sweep.transform = Transform3D(global_basis.orthonormalized(), _place(x, u, 0.16))
	_sweep.motion = global_basis * (way + way.normalized() * 0.02)
	_sweep.collision_mask = World.SOLID
	_sweep.exclude = [solid_.get_rid(), cat.get_rid()]
	var space := get_world_3d().direct_space_state
	var free := space.cast_motion(_sweep)
	if free[0] >= 1.0 and free[1] >= 1.0: return {}
	_sweep.transform.origin += _sweep.motion * free[1]
	var list := space.intersect_shape(_sweep, 3)
	return list[0] if not list.is_empty() else {"collider": null}


## The front or the cat runs into this. True: it does not give way.
func _strike(hit: Dictionary, _cat: Cat) -> bool:
	var b := hit.collider as Node3D
	if b == null: return false
	if _hit.get(b, -9.0) > _clock - 0.6: return false
	var at := _place(_cat_s + _d + BOARD, _u, 0.12)
	if b is Door and not (b as Door).locked:
		_hit[b] = _clock
		var d := b as Door
		d.open_to(100.0, 9.0)
		speed *= 0.8
		Sfx.play(&"door_bump", at + Vector3.UP * 0.6, 3.0)
		return false
	if b.has_method(&"shove") and not b is Door:
		b.call(&"shove", at, _ahead() * speed * 4.0)
		if b is RobotVac or b is ToyBody or b.get_parent() is ToyBody:
			_hit[b] = _clock
			speed *= 0.6
			return speed < HARD
	return true


## Shoes, bowls, slippers: whatever lies in the way flies aside.
func _push(cat: Cat) -> void:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := BoxShape3D.new()
	var from := _cat_s + _d - 0.1
	var to := maxf(_heap.y, from + 0.3) + 0.1
	s.size = Vector3(half.x * 1.8, 0.34, to - from)
	q.shape = s
	q.transform = Transform3D(global_basis.orthonormalized(), _place((from + to) * 0.5, _u, 0.17))
	q.collision_mask = World.L_PROPS
	for h: Dictionary in get_world_3d().direct_space_state.intersect_shape(q, 8):
		var p := h.collider as Prop
		if p == null or p.carried or _hit.get(p, -9.0) > _clock - 0.5: continue
		_hit[p] = _clock
		p.touch(&"cat")
		var aside := signf((global_transform.affine_inverse() * p.global_position).x - _u + 0.001)
		p.sleeping = false
		p.linear_velocity = _ahead() * speed * randf_range(0.8, 1.2) + global_basis.x.normalized() * aside * randf_range(1.0, 2.2) + Vector3.UP * randf_range(1.4, 2.6)
		p.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
		Sfx.impact(&"fabric", World.surface(p), speed, p.global_position, 0.3)
	if cat.camera and speed > 5.0: cat.camera.kick(0.004)


## Robin stands on the runner, or in its way. Then not any more.
func _slip_robin(cat: Cat) -> void:
	var r := World.human
	if r == null or not r.has_method(&"slip") or _slips > _clock: return
	var x := _on_wool(r.global_position, 0.12)
	if x < 0.0 and cat.global_position.distance_to(r.global_position) > 0.45: return
	if x > _heap.y + 0.25 and _heap.y < half.y * 2.0 - 0.1: return                    # there it lies still
	_slips = _clock + 0.15
	if r.call(&"slip", &"rug", _ahead() * speed):
		_slips = _clock + 1.5
		Bus.moment.emit(0.8, r.global_position + Vector3.UP * 0.6)


func _sound() -> void: Sfx.tune(_hum, clampf(linear_to_db(maxf(speed, 0.2) / 4.0) + 2.0, -20.0, 5.0), clampf(0.72 + speed * 0.07, 0.6, 1.3))


## The jump key: up, and as fast as the runner was.
func _jumps(cat: Cat) -> Vector3:
	var v := _ahead() * speed + global_basis.x.normalized() * _u_speed
	_part(cat)
	return v + Vector3.UP * 1.6


func _stop(cat: Cat, hard: bool) -> void:
	var v := _ahead() * maxf(speed, 0.0)
	var fast := speed
	_part(cat)
	if hard and fast > HARD:
		Sfx.play(&"bonk", cat.global_position, 3.0)
		Sfx.play(&"boing_soft", cat.global_position, -2.0)
		World.noise(cat.global_position, 0.6, &"bump", self)
		Bus.moment.emit(0.72, cat.global_position)
		cat.get_off(v * 0.55 + Vector3.UP * 4.6, &"rug")
	else: cat.get_off(v * 0.9 + Vector3.UP * 0.9, &"")


## The ride is over, whoever ended it.
func _part(cat: Cat) -> void:
	riding = false
	_since = 0.0
	_on = true
	_entered = _clock
	_again = _clock + 0.9
	Sfx.stop(_hum, 0.15)
	_hum = -1
	speed = 0.0
	if gone >= 0.8: Toys.trick(&"rug", "Carpet surfer, %d m" % roundi(gone), mini(roundi(gone) * 10, 100), cat.global_position)
	_solidify()


## What paws and things feel now: a flat piece, and a bump where the folds are.
func _solidify() -> void:
	var long := half.y * 2.0
	if not is_folded():
		_shape.size.z = long
		solid_.position = Vector3(0, _shape.size.y * 0.5, 0)
		solid_.rotation = Vector3.ZERO
		_hump.set_deferred(&"disabled", true)
		return
	var a := _d
	var b := maxf(_heap.y, long if _heap.y < long - 0.1 else 0.0)
	_shape.size.z = maxf(b - a, 0.1)
	solid_.position = Vector3(_u * 0.5, _shape.size.y * 0.5, ((a + b) * 0.5 - half.y) * _dir)
	var wide := _heap.y - _heap.x
	if wide < 0.1 or _high < 0.03:
		_hump.set_deferred(&"disabled", true)
		return
	var c := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array()
	var top := _high * 0.72
	for s: float in [-1.0, 1.0]:
		pts.append_array([Vector3(s * half.x * 0.96, 0.0, -wide * 0.5 - 0.05), Vector3(s * half.x * 0.96, 0.0, wide * 0.5 + 0.05),
			Vector3(s * half.x * 0.9, top, -maxf(wide * 0.5 - 0.09, 0.01)), Vector3(s * half.x * 0.9, top, maxf(wide * 0.5 - 0.09, 0.01))])
	c.points = pts
	_hump.shape = c
	_hump.position = Vector3(_u * 0.5, -_shape.size.y * 0.5, ((_heap.x + _heap.y) * 0.5 - half.y) * _dir - solid_.position.z)
	_hump.set_deferred(&"disabled", false)


# =====================================================================  the heap

## Flat again, with a snap. The heap was a spring.
func smooth() -> void:
	if not is_folded() or riding: return
	_flat = 0.0
	_flat_d = _d
	_flat_u = _u
	_hump.set_deferred(&"disabled", true)
	Sfx.play(&"cloth_whip", _place(_heap.x, _u, 0.1), -3.0)
	set_process(true)


## The same at once, when nobody looks.
func lie_flat() -> void:
	if riding: (World.cat as Cat).get_off()
	if riding: _part(World.cat)
	_flat = -1.0
	_d = 0.0
	_u = 0.0
	_heap = Vector2.ZERO
	_high = 0.0
	_front = 0.0
	_touched = 0
	if _bones.is_valid(): for i in _rows * 2: RenderingServer.skeleton_bone_set_transform(_bones, i, Transform3D.IDENTITY)
	_solidify()
	set_process(false)


## Whoever comes into the folds with some speed flies.
func _throw(v: Vector3, done: Callable) -> bool:
	if not is_folded() or riding or _flat >= 0.0 or _heap.y - _heap.x < LEAST or _high < 0.05: return false
	var flat := Vector3(v.x, 0, v.z)
	if absf(flat.dot(_ahead())) < 2.0: return false
	done.call(flat * 1.05 + Vector3.UP * RISE)
	Sfx.play(&"boing_soft", _place(_heap.x, _u, 0.1), 3.0, 1.15)
	smooth()
	return true


func _in_heap(p: Vector3) -> bool:
	var x := _on_wool(p, 0.08)
	return x >= 0.0 and x > _heap.x - 0.10 and x < _heap.y + 0.12


func _landed(on: Node, v: Vector3) -> void:
	if on != solid_ or riding: return
	var cat := World.cat as Cat
	if cat.mode != Cat.Mode.GROUND: return
	surf(cat, v, 3.2)


func _slides_on() -> void: _entered = -9.0


func _physics_process(dt: float) -> void:
	_clock += dt
	var cat := World.cat as Cat
	if riding:
		if cat == null or cat.mode != Cat.Mode.RIDE or cat.stunt.on != _board: _part(cat)
		return
	if cat == null: return
	if is_folded():
		_since += dt
		if (Engine.get_physics_frames() + get_index()) % 20 == 0: _look_after(cat)
		_sleds()
	if cat.mode != Cat.Mode.GROUND and cat.mode != Cat.Mode.FLOP or cat.global_position.distance_squared_to(global_position) > 60.0:
		_on = false
		return
	if cat.velocity.length_squared() < 4.0 and cat.mode == Cat.Mode.FLOP or cat.mode == Cat.Mode.GROUND and cat.ground_move.vel.length_squared() < 4.0:
		_on = _on_wool(cat.global_position) >= 0.0
		return
	var v: Vector3 = cat.ground_move.vel if cat.mode == Cat.Mode.GROUND else cat.velocity
	var x := _on_wool(cat.global_position)
	var was := _on
	_on = x >= 0.0
	if not _on:
		_entered = _clock
		return
	if is_folded() and _in_heap(cat.global_position):
		_throw(v, func(up: Vector3) -> void:
			cat.launch(up, &"rug", Vector2.ZERO)
			Toys.trick(&"rug", "Carpet ramp", 25, cat.global_position))
		return
	if cat.mode == Cat.Mode.FLOP:
		if cat.stunt.limp.on_floor: surf(cat, v, 2.2)
	elif cat.ground_move.slides: surf(cat, v, 3.0)
	elif cat.zooming or cat.skid > 0.45: surf(cat, v)               # paws that brake or gallop madly do not hold on it
	elif not was or _clock - _entered < 0.30: surf(cat, v)           # over the edge at a run, or a run that has only just begun


func _sleds() -> void:
	for s in Sled.all:
		if is_instance_valid(s) and s.awake and s.linear_velocity.length() > 1.6 and _in_heap(s.global_position):
			_throw(s.linear_velocity, func(up: Vector3) -> void:
				s.linear_velocity = up * 0.8
				if s.rider: Toys.trick(&"rug", "Carpet ramp", 25, s.global_position))


## Nobody uses the heap any more. Robin does it, or nobody sees how it happens.
func _look_after(cat: Cat) -> void:
	if World.human and _slips < _clock and _in_heap(World.human.global_position) and World.human.get("speed") > 0.3:
		_slips = _clock + 20.0
		if World.human.call(&"slip", &"rug", Vector3.ZERO): smooth()
		return
	if _since < RAMP: return
	if _since > _ask_at and World.human and World.human.get("mind"):
		_ask_at = _since + 35.0
		World.human.mind.want(&"rug_straight", HumanMind.CHORE, self, 25.0)
	elif _since > RAMP + 45.0 and cat.global_position.distance_to(_place((_heap.x + _heap.y) * 0.5, _u)) > 2.5 and not Toys.is_seen(_place((_heap.x + _heap.y) * 0.5, _u, 0.1), 0.5): lie_flat()


const SAYS := [["This was flat this morning.", &"sigh"], ["Who has been SURFING in here?", &"surprised"], ["I live in a skate park.", &"sigh"], ["There is a hill in my hall.", &"worried"], ["Flat. Stay. Flat.", &"calm"]]

static func _scene(s: MindScene) -> void:
	var rug := s.thing() as RugSurf
	if rug == null or not rug.is_folded(): return
	s.most = 25.0
	if not await s.near(rug._place((rug._heap.x + rug._heap.y) * 0.5, rug._u), 0.7) or s.over or not is_instance_valid(rug) or rug.riding: return
	var line: Array = SAYS[randi() % SAYS.size()]
	s.human.say(line[0], line[1])
	await s.order(s.human.crouch.bind(1.6, 0.7), 4.0)
	if is_instance_valid(rug) and not s.over: rug.smooth()
	s.tell(&"clean")


func _process(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	if riding:
		var f := Engine.get_physics_interpolation_fraction()
		_fold(lerpf(_d_was, _d, f), lerpf(_u_was, _u, f))
	elif _flat >= 0.0:
		_flat += dt
		var t := clampf(_flat / 0.42, 0.0, 1.0)
		if t >= 1.0:
			lie_flat()
			return
		_d = _flat_d * (1.0 - t * t)
		_u = _flat_u * (1.0 - t)
		_from_s = minf(_from_s, half.y * 2.0 - 0.1)
		_steep = lerpf(_steep, 0.9, dt * 3.0)
		_fold(_d, _u)
	else:
		if is_folded(): _fold(_d, _u)
		set_process(false)
	cost_usec += Time.get_ticks_usec() - t0
