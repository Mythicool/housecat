class_name TableCloth
extends MeshInstance3D
## The cloth on the kitchen table. Its corners hang down between the chairs, low enough for teeth (CatBite).
## Torn away faster than MAGIC everything stands there as before ("Magician"). Slower and the whole breakfast comes along, one thing after the other.
## Then it hangs in the mouth like a cape. Whoever lets go of it in a jump beside Robin hangs it over their head: they walk blind for some seconds.
## Later, when nobody looks, it lies on the table again.
##   TableCloth.now   state: LIES HELD HEAD FLOOR   lay()  back on the table   to_head()
## The cloth is a net of N x N points with threads between them (positions, no bodies). It only moves while something happens to it, else it costs nothing.

enum { LIES, HELD, HEAD, FLOOR }

const N := 15
const HALF := 0.62               ## metres from the middle to the hem
const TABLE_R := 0.462
const TOP := 0.7462              ## a little above the wood: things stand on the wood, and hide the difference
const MAGIC := 3.3               ## metres per second: a run, also one that has only just begun
const FINE := 57                 ## points on a side while it lies: else the round edge of the wood looks through
const SLACK := 0.36              ## the corner comes along this far before the cloth begins to slide on the table
const BLIND := 3.4               ## seconds under the cloth
const AGAIN := 30.0              ## seconds until it can be back on the table
const STEP := HALF * 2.0 / (N - 1)

static var now: TableCloth

var state := LIES
var table := Vector3.ZERO
var pulled := 0.0                ## metres that it has slid on the table
var came := {}                   ## things that slide with it
var cost_usec := 0
var _moving := ArrayMesh.new()
var _p := PackedVector3Array()
var _old := PackedVector3Array()
var _uv := PackedVector2Array()
var _id := PackedInt32Array()
var _mat := ShaderMaterial.new()
var _corner := 0
var _pin := Vector3.INF
var _magic := false
var _decided := false
var _t := 0.0
var _calm := 0.0
var _hold_age := 0.0
var _speed := 0.0
var _fastest := 0.0              ## of the last moments
var _said := false
var _human_hit := Vector3.ZERO


static func steps() -> Array:
	return [
		{"at": 590, "name": "Laying the table", "run": func() -> void:
			if World.house == null: return
			var c := TableCloth.new()
			c.name = "TableCloth"
			c.table = KitchenPlaces.TABLE
			World.stage.add_child(c)},
		{"at": 727, "name": "Teaching a trick with a cloth", "run": func() -> void:
			if now == null: return
			CatBite.finders.append(find)
			if World.human and World.human.get(&"mind") != null or World.scenes is Dictionary: HumanMind.add_scene(&"lights_out", lights_out)
			Bus.spells_end.connect(func(_w: StringName) -> void: if is_instance_valid(now): now.off_head())
			Bus.morning.connect(func(_d: int) -> void: if is_instance_valid(now): now.lay())},
	]


## For the teeth: the corners and the hem that hang down.
static func find(bite: CatBite, nose: Vector3, reach: float) -> Array:
	var c := now
	if c == null or not is_instance_valid(c) or c.state == HELD or c.state == HEAD: return []
	if absf(nose.x - c.table.x) > 1.6 and c.state == LIES: return []
	var best := -1
	var least := reach + 0.06 + 0.035 * clampf(bite.cat.velocity.length(), 0.0, 6.0)          # who runs past gets some help
	for i: int in ([0, N - 1, N * (N - 1), N * N - 1] if c.state == LIES else range(0, N * N, 3)):
		var d := c._p[i].distance_to(nose)
		if d < least:
			least = d
			best = i
	if best < 0: return []
	var g := Hem.new()
	g.body = c
	g.point = best
	return [[g, minf(maxf(least - 0.12, 0.0), reach - 0.02)]]


class Hem extends CatGrips.Grip:
	var point := 0
	func begin(b: CatBite) -> void:
		super(b)
		(body as TableCloth)._take(point)
	func end(why: StringName) -> void: if is_instance_valid(body): (body as TableCloth)._let_go(why, bite.cat)
	func at() -> Vector3: return bite.mouth_at() if bite else (body as TableCloth)._p[point]
	func at_now() -> Vector3:
		var m := bite.cat.get_node_or_null(^"Motion") as CatMotion
		return m.mouth().origin if m else at()
	func tick(_dt: float) -> void: (body as TableCloth)._pin = at_now()
	func give(_n: Vector3) -> float: return 20.0
	func is_heavy() -> bool: return false
	func is_soft() -> bool: return true
	func slows() -> float: return 0.86 if (body as TableCloth)._decided and not (body as TableCloth)._magic and (body as TableCloth).pulled < TABLE_R * 2.0 else 1.0
	func surf() -> StringName: return &"fabric"


func _init() -> void:
	now = self
	_mat.shader = load("res://shaders/props/tablecloth.gdshader")
	_mat.set_shader_parameter("half_wide", HALF)
	material_override = _mat
	custom_aabb = AABB(Vector3(-1.4, -1.0, -1.4), Vector3(2.8, 2.4, 2.8))
	for j in N:
		for i in N:
			_uv.append(Vector2(i * STEP - HALF, j * STEP - HALF))
			if i < N - 1 and j < N - 1:
				var a := j * N + i
				_id.append_array([a, a + 1, a + N, a + 1, a + N + 1, a + N])
	_p.resize(N * N)
	_old.resize(N * N)


func _ready() -> void: lay()


func _exit_tree() -> void: if now == self: now = null


## How it lies on the table: flat on top, down over the edge in folds.
func lay() -> void:
	if state == HELD: return
	state = LIES
	pulled = 0.0
	came.clear()
	_decided = false
	_magic = false
	remove_from_group(&"mess")
	for i in N * N:
		_p[i] = _lying(_uv[i])
		_old[i] = _p[i]
	global_position = Vector3(table.x, 0.4, table.z)
	reset_physics_interpolation()
	if _still == null:
		var p := PackedVector3Array()
		var uv := PackedVector2Array()
		for j in FINE:
			for i in FINE:
				uv.append(Vector2(i / (FINE - 1.0) * 2.0 - 1.0, j / (FINE - 1.0) * 2.0 - 1.0) * HALF)
				p.append(_lying(uv[-1]))
		_still = ArrayMesh.new()
		_build(_still, p, uv, FINE)
	mesh = _still
	set_process(false)
	set_physics_process(false)


static var _still: ArrayMesh


## Where a point of the cloth is on a laid table.
func _lying(q: Vector2) -> Vector3:
	var r := q.length()
	if r <= TABLE_R: return Vector3(table.x + q.x, TOP, table.z + q.y)
	var a := q.angle()
	var down := r - TABLE_R
	var wave := 0.030 * sin(a * 8.0 + 0.6) * smoothstep(0.0, 0.25, down) + 0.012 * sin(a * 13.0) * smoothstep(0.05, 0.3, down)
	var out := TABLE_R + 0.010 * smoothstep(0.0, 0.012, down) + 0.10 * down + wave
	return Vector3(table.x + cos(a) * out, TOP - maxf(down - 0.004, 0.0) * 0.99, table.z + sin(a) * out)


func _take(point: int) -> void:
	mesh = _moving
	var lay_there := state == LIES
	state = HELD
	_corner = point
	_pin = _p[point]
	_calm = 0.0
	_hold_age = 0.0
	_said = false
	if lay_there:
		pulled = 0.0
		_fastest = 0.0
		_decided = false
		_magic = false
		came.clear()
	remove_from_group(&"mess")
	set_process(true)
	set_physics_process(true)


func _let_go(why: StringName, cat: Cat) -> void:
	if state != HELD: return
	state = FLOOR
	_t = 0.0
	_calm = 0.0
	var human: Variant = World.human
	if why == &"key" and human != null and human.get(&"motion") != null and human.motion.posture == &"stand" and not human.motion.face.asleep and _has_left():
		var off: Vector3 = cat.global_position - human.global_position
		if cat.mode != Cat.Mode.GROUND and Vector2(off.x, off.z).length() < 1.1 and off.y < 2.0: to_head()


## Is all of it off the table?
func _has_left() -> bool:
	for i in range(0, N * N, 5):
		if _on_top(_p[i]): return false
	return true


func _on_top(p: Vector3) -> bool: return Vector2(p.x - table.x, p.z - table.z).length() < TABLE_R and p.y > TOP - 0.06


# =====================================================================  on the table: magician or not

func _physics_process(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	_t += dt
	match state:
		HELD: _slide(dt)
		HEAD: _on_head(dt)
		FLOOR:
			if _t > 6.0 and is_in_group(&"mess") and Engine.get_physics_frames() % 30 != 0:          # it lies still: twice a second is enough to see if it can go back
				cost_usec = 0
				return
			_calm = _calm + dt if _most_move() < 0.0016 else 0.0
			if _calm > 0.5 or _t > 6.0:
				if not is_in_group(&"mess"): add_to_group(&"mess")
				set_process(false)
				if _t > AGAIN and not Toys.is_seen(table + Vector3.UP * 0.8, 0.6) and not Toys.is_seen(global_position): lay()
				return
	if state != LIES: _step(dt)
	cost_usec = Time.get_ticks_usec() - t0


func _most_move() -> float:
	var m := 0.0
	for i in range(0, N * N, 4): m = maxf(m, _p[i].distance_to(_old[i]))
	return m


func _slide(dt: float) -> void:
	_hold_age += dt
	var cat := World.cat as Cat
	_speed = Vector2(cat.velocity.x, cat.velocity.z).length()
	_fastest = maxf(_fastest - 6.0 * dt, _speed)
	if pulled > 1.4: return
	var rest := Vector3(table.x, 0.0, table.z) + Vector3(_uv[_corner].x, 0.0, _uv[_corner].y).normalized() * (TABLE_R + 0.05)
	var off := Vector3(_pin.x - rest.x, 0.0, _pin.z - rest.z)
	var far := maxf(off.length() - SLACK, 0.0)
	if far <= 0.0: return
	if not _decided:
		_decided = true
		_magic = maxf(_speed, _fastest) > MAGIC          # the jerk itself slows the cat down
		_things()
		if _magic:
			_trick()
			var jerk := off.normalized() * minf(_speed, 6.0) * dt          # the whole cloth goes at once
			for i in N * N: _old[i] = _p[i] - jerk
		else: Sfx.play(&"curtain", table + Vector3.UP * TOP, -4.0)
	pulled = maxf(pulled, far)
	if _magic: return
	# friction takes the things along, those over the edge go their own way
	var way := off.normalized() * minf(_speed, 2.6)
	for p: Variant in came.keys():
		if not is_instance_valid(p) or (p as Prop).is_broken or (p as Prop).carried:
			came.erase(p)
			continue
		var q := p as Prop
		if Vector2(q.global_position.x - table.x, q.global_position.z - table.z).length() > TABLE_R or q.global_position.y < TOP - 0.06:
			came.erase(p)
			_lost += 1
			if _lost == 3: Bus.mischief.emit(&"tablecloth", self, 25, table + Vector3.UP * TOP)
			continue
		q.touch(&"cat")
		var dv := way - Vector3(q.linear_velocity.x, 0.0, q.linear_velocity.z)
		q.apply_impulse(dv.limit_length(20.0 * dt) * q.mass, Vector3.UP * -0.02)
var _lost := 0


## All that stands on the cloth.
func _things() -> void:
	came.clear()
	_lost = 0
	for p in Props.near(table + Vector3.UP * (TOP + 0.08), 0.75):
		if p.carried or p.is_broken or p.global_position.y < TOP - 0.05 or Vector2(p.global_position.x - table.x, p.global_position.z - table.z).length() > TABLE_R + 0.02: continue
		came[p] = true


## Gone, and nobody at the table has noticed. A glass rings, that is all.
func _trick() -> void:
	var n := 0
	for p: Prop in came:
		n += 1
		if p.mass > 0.05:
			p.touch(&"cat", true)
			p.apply_torque_impulse(Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * p.mass * minf(0.010, 0.05 * p.look.box.size.x))
	Sfx.play(&"whoosh_flip", table + Vector3.UP * TOP)
	Sfx.play(&"curtain", table + Vector3.UP * TOP)
	Sfx.impact(&"ceramic", &"wood", 0.8, table + Vector3.UP * TOP, 0.1)
	if n >= 3:
		Bus.trick.emit(&"tablecloth", "Magician", 80, table + Vector3.UP * TOP)
		Bus.moment.emit(0.9, table + Vector3.UP * TOP)
	World.noise(table + Vector3.UP * TOP, 0.2, &"cloth", self)


# =====================================================================  the net

func _step(dt: float) -> void:
	var p := _p                                      # local ones are quicker
	var old := _old
	_p = PackedVector3Array()
	_old = PackedVector3Array()
	var fall := Vector3.DOWN * 9.8 * dt * dt
	var keep := 0.985 if state == HELD else 0.96
	for i in N * N:
		var v := (p[i] - old[i]).limit_length(0.25) * keep
		old[i] = p[i]
		p[i] += v + fall
	if state == HEAD:
		_like_a_ghost(p)
		_p = p
		_old = old
		return
	var pin := _pin if state == HELD else Vector3.INF
	var from := _corner
	var slack := 1.02
	for k in 2:
		_draw_together(p)
		if pin != Vector3.INF: p[from] = pin
	if pin != Vector3.INF:                           # no point is farther from the teeth than the threads are long
		var ci := from % N
		var cj := from / N
		for i in N * N:
			var most := STEP * Vector2(i % N - ci, i / N - cj).length() * slack
			var d := p[i] - pin
			var l := d.length_squared()
			if l > most * most: p[i] = pin + d * (most / sqrt(l))
	_keep_out(p, old)
	_p = p
	_old = old


## Over a head: round it, down to the elbows, in folds. Every point is drawn to its place there and swings a little behind.
func _like_a_ghost(p: PackedVector3Array) -> void:
	var h: Variant = World.human
	var top: Vector3 = h.motion.head_at() + Vector3.UP * 0.215
	var body := Basis(Vector3.UP, h.yaw)
	var chest: Vector3 = h.motion.chest_at()
	for i in N * N:
		var q := _uv[i]
		var r := q.length()
		var a := q.angle()
		var c := cos(a)
		var s := sin(a)
		var down := maxf(r - 0.13, 0.0)
		var low := smoothstep(0.10, 0.34, down)
		var out := minf(r, 0.13) * 1.15 + 0.030 * smoothstep(0.0, 0.08, down) + low * (0.085 + 0.055 * absf(c)) + 0.024 * sin(a * 7.0) * smoothstep(0.05, 0.35, down)
		var y := top.y - 0.5 * minf(r, 0.13) * minf(r, 0.13) / 0.13 - down * 0.97
		var mid := top.lerp(chest, low)
		var goal := Vector3(mid.x, y, mid.z) + body * Vector3(c * out, 0.0, s * out * 0.92 - 0.02)
		p[i] = p[i].lerp(goal, lerpf(0.55, 0.20, smoothstep(0.0, 0.4, down)) * smoothstep(0.0, 0.25, _t))


## Threads do not get longer, and the cloth does not crumple into nothing.
func _draw_together(p: PackedVector3Array) -> void:
	for j in N:
		for i in N:
			var a := j * N + i
			var pa := p[a]
			if i < N - 1:
				var d := p[a + 1] - pa
				var l := d.length_squared()
				if l > STEP * STEP:
					l = sqrt(l)
					d *= 0.5 * (l - STEP) / l
					pa += d
					p[a + 1] -= d
			if j < N - 1:
				var d := p[a + N] - pa
				var l := d.length_squared()
				if l > STEP * STEP:
					l = sqrt(l)
					d *= 0.5 * (l - STEP) / l
					pa += d
					p[a + N] -= d
			if i < N - 2 and (i + j) & 1 == 0:
				var d := p[a + 2] - pa
				var l := d.length_squared()
				if l < STEP * STEP * 2.0 and l > 0.00001:
					l = sqrt(l)
					d *= 0.2 * (l - STEP * 1.41) / l
					pa += d
					p[a + 2] -= d
			p[a] = pa


var _floor_y := 0.0

func _keep_out(p: PackedVector3Array, old: PackedVector3Array) -> void:
	var cat := World.cat as Cat
	var back := Vector3.INF
	var rump := Vector3.INF
	if cat and state == HELD:
		back = cat.global_transform * Vector3(0.0, 0.15, -0.02)
		rump = cat.global_transform * Vector3(0.0, 0.15, 0.13)
	var at_table := Vector2(global_position.x - table.x, global_position.z - table.z).length() < 1.6
	var drags := state == HELD and not _magic
	var mid := Vector2(table.x, table.z)
	var low := _floor_y + 0.006
	for i in N * N:
		var q := p[i]
		if at_table and q.y < TOP and q.y > TOP - 0.14:
			var d := Vector2(q.x, q.z) - mid
			var r := d.length()
			if old[i].y > TOP - 0.05 and r < TABLE_R:
				q.y = TOP + 0.006
				if drags: old[i] = old[i].lerp(q, 0.35)
			elif q.y < TOP - 0.03 and q.y > TOP - 0.07 and r < TABLE_R + 0.02:         # beside the board
				d *= (TABLE_R + 0.02) / maxf(r, 0.001)
				q.x = mid.x + d.x
				q.z = mid.y + d.y
		if q.y < low:
			q.y = low
			old[i] = Vector3(lerpf(old[i].x, q.x, 0.5), low, lerpf(old[i].z, q.z, 0.5))
		if back != Vector3.INF and i != _corner:
			q = _out_of(_out_of(q, back, 0.092), rump, 0.090)
		p[i] = q


static func _out_of(p: Vector3, c: Vector3, r: float) -> Vector3:
	var d := p - c
	var l := d.length_squared()
	return p if l >= r * r or l < 0.000001 else c + d * (r / sqrt(l))


func _process(_dt: float) -> void:
	var mid := _p[N * N / 2]
	global_position = mid
	reset_physics_interpolation()
	var h := World.ray(mid + Vector3.UP * 0.3, mid + Vector3.DOWN * 3.0, World.L_WORLD)
	_floor_y = 0.0 if h.is_empty() else float(h.position.y)
	_build(_moving, _p, _uv, N)


func _build(m: ArrayMesh, p: PackedVector3Array, uv: PackedVector2Array, n_: int) -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	v.resize(n_ * n_)
	n.resize(n_ * n_)
	var o := global_position
	for j in n_:
		for i in n_:
			var a := j * n_ + i
			v[a] = p[a] - o
			var x := p[a + 1 if i < n_ - 1 else a] - p[a - 1 if i > 0 else a]
			var z := p[a + n_ if j < n_ - 1 else a] - p[a - n_ if j > 0 else a]
			n[a] = z.cross(x).normalized()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = _threads(n_)
	m.clear_surfaces()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)


func _threads(n: int) -> PackedInt32Array:
	if n == N: return _id
	var id := PackedInt32Array()
	for j in n - 1:
		for i in n - 1:
			var a := j * n + i
			id.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	return id


## Robin folds it up.
func clean(_share := 0.34) -> bool:
	if state != FLOOR: return true
	lay()
	return true


# =====================================================================  over Robin's head

func to_head() -> void:
	var h: Variant = World.human
	state = HEAD
	_t = 0.0
	var top: Vector3 = h.motion.head_at() + Vector3.UP * 0.25
	for i in N * N:                                      # it opens above the head and comes down
		_p[i] = _p[i].lerp(top + Vector3(_uv[i].x * 0.9, 0.05 - _uv[i].length() * 0.25, _uv[i].y * 0.9), 0.85)
		_old[i] = _p[i]
	Sfx.play(&"curtain", top)
	Bus.trick.emit(&"lights_out", "Lights out", 60, top)
	Bus.moment.emit(0.8, top)
	Bus.human_reacted.emit(&"lights_out", self)
	if h.mind: h.mind.want(&"lights_out", HumanMind.PRATFALL, self, 3.0)


func _on_head(_dt: float) -> void:
	var h: Variant = World.human
	if h == null or _t > BLIND + 2.5 or h.motion.posture != &"stand" or h.fall.holds() and _t > 0.6: off_head()


func off_head() -> void:
	if state != HEAD: return
	state = FLOOR
	_t = 0.0
	_calm = 0.0
	var h: Variant = World.human
	if h == null: return
	var ahead: Vector3 = -h.global_basis.z
	for i in N * N: _old[i] = _p[i] - ahead * 0.030 - Vector3.UP * 0.010


## Robin under the cloth: hands ahead, small steps to nowhere.
static func lights_out(s: MindScene) -> void:
	s.most = 9.0
	var h := s.human
	var c := now
	h.stop()
	s.sound(&"gasp")
	s.play(&"blind")
	h.say("Where did the lights go?", &"surprised")
	await s.wait(0.5)
	var end := s.mind.time + BLIND
	while not s.over and s.mind.time < end and c and is_instance_valid(c) and c.state == HEAD:
		var to := h.global_position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 0.9
		if h.map and not h.map.can_stand(to):
			await s.wait(0.1)
			continue
		h._style(&"blind")
		h.walk([h.global_position, to], &"blind")
		s.play(&"blind")
		await s.wait(0.9)
	if is_instance_valid(c): c.off_head()
	if s.over: return
	h.stop()
	h.stop_play()
	h._style(&"walk")
	await s.wait(0.5)
	s.look(s.mind.human.global_position + Vector3.DOWN * 0.2 - h.global_basis.z)
	await s.wait(0.7)
	await s.say(&"sigh")
