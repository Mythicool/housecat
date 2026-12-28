extends MeshInstance3D
## The thread that the ball of yarn leaves behind: a line of points that fall, lie down and hold each other. Points that lie still cost nothing.
##   lay(list)           a new thread that lies like this
##   pay_out(to)         it gets longer until its end is there. False: there is no more of it
##   poke(at, reach, v)  a paw in it: points near it jump
## The graphics card draws the tube from one small picture of the points (shaders/under/velvet_thread.gdshader).

const MOST := 240                    ## points
const STEP := 0.080                  ## metres from one to the next
const THICK := 0.0185                ## radius of the wool, as on the ball
const FALL := 5.0
const PASSES := 3
const CALM := 0.0009                 ## metres in a tick: slower than that it lies still
const RINGS := 3                     ## rings of the mesh for each point
const SIDES := 9
const EDGE := 25.42                  ## x where the cushion ends for a thread
const WEST := 18.05
const SIDE := 3.5
const TOP := 2.4 + 0.012 + THICK * 0.6
const FLOOR := 0.5 + 0.012 + THICK * 0.6

var count := 0
var cost_usec := 0

var _p := PackedVector3Array()
var _drawn := PackedVector3Array()
var _was := PackedVector3Array()
var _side := PackedVector3Array()
var _from := 0                       ## the first point that still moves
var _to := -1                        ## and the last
var _still := 0
var _held := false                   ## its end is in the ball
var _end := Vector3.ZERO
var _image: Image
var _tex: ImageTexture
var _dirty := false

static var _tube: ArrayMesh


func _init() -> void:
	name = "Thread"
	_p.resize(MOST)
	_drawn.resize(MOST)
	_was.resize(MOST)
	_side.resize(MOST)
	set_physics_process(false)
	set_process(false)


func build(under: Node3D, dye: Color) -> void:
	await under.call(&"aside", func() -> void: if _tube == null: _tube = _draw())
	mesh = _tube
	custom_aabb = AABB(Vector3(18.0, 0.3, -6.0), Vector3(26.0, 3.6, 18.0))
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_image = Image.create(MOST, 2, false, Image.FORMAT_RGBAF)
	_tex = ImageTexture.create_from_image(_image)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/under/velvet_thread.gdshader")
	m.set_shader_parameter("points", _tex)
	m.set_shader_parameter("dye", dye)
	m.set_shader_parameter("thick", THICK)
	m.set_shader_parameter("step_", STEP)
	material_override = m


static func _draw() -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var fibre := PackedVector2Array()
	var id := PackedInt32Array()
	var rows := (MOST - 1) * RINGS + 1
	for r in rows:
		for s in SIDES + 1:
			v.append(Vector3(r / float(RINGS), 0.0, 0.0))
			uv.append(Vector2(r / float(RINGS), s / float(SIDES)))
			if r == 0 or s == 0: continue
			var i := v.size() - 1
			id.append_array([i - SIDES - 2, i - 1, i, i - SIDES - 2, i, i - SIDES - 1])
	fibre.resize(v.size())
	# Three plies part just before the cut end. A negative distance along
	# the thread extends the tip past point zero in the direction it faces.
	for ply in 3:
		for row in 17:
			var u := row / 16.0
			for s in 7:
				v.append(Vector3.ZERO)
				uv.append(Vector2(0.72 - u * (0.91 + 0.10 * ply), s / 6.0))
				fibre.append(Vector2(ply / 3.0, -1.0 - u))
				if row == 0 or s == 0: continue
				var i := v.size() - 1
				id.append_array([i - 8, i, i - 1, i - 8, i - 7, i])
	# Fine, irregular loops along the first coils, including some broken ends.
	var rng := RandomNumberGenerator.new()
	rng.seed = 671
	for hair in 176:
		var root := rng.randf_range(0.42, 31.5) if hair < 152 else rng.randf_range(-0.24, 0.36)
		var turn := rng.randf()
		var length := rng.randf_range(0.24, 0.73)
		var twist := rng.randf_range(-0.24, 0.24)
		var reach := rng.randf_range(0.19, 0.62)
		for row in 7:
			var u := row / 6.0
			var arc := sin(u * PI * (0.64 if hair % 5 == 0 else 1.0))
			var distance := root + length * u
			var extent := 0.84 + reach * arc
			if hair >= 152: extent *= 0.38 + 0.62 * smoothstep(-0.22, 0.43, distance)
			for s in 2:
				v.append(Vector3.ZERO)
				uv.append(Vector2(distance, turn + twist * u))
				fibre.append(Vector2((s * 2 - 1) * (1.0 - 0.7 * u), extent))
			if row == 0: continue
			var i := v.size() - 1
			id.append_array([i - 3, i - 1, i, i - 3, i, i - 2])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = fibre
	a[Mesh.ARRAY_INDEX] = id
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


# --- what one does with it ---

func lay(list: PackedVector3Array) -> void:
	count = mini(list.size(), MOST)
	for i in count:
		_p[i] = list[i]
		_was[i] = list[i]
	_held = false
	_from = 0
	_to = -1
	_show(0, count)


func last() -> Vector3: return _p[count - 1]


func at(i: int) -> Vector3: return _p[i]


func is_out() -> bool: return count >= MOST


func hold(end: Vector3) -> void:
	_held = true
	_end = end
	_wake(maxi(count - 30, 0), count - 1)


## The ball has rolled away with it.
func let_go() -> void: _held = false


## The last point is in the ball. It is measured from the one before it: the wool runs out of the ball, the ball does not drag what lies already.
func pay_out(to: Vector3) -> bool:
	_end = to
	# The last link can take up slack without adding a new point. Wake
	# that end even if only a distant coil was active when the ball moved.
	if _held and _p[count - 1].distance_squared_to(to) > CALM * CALM:
		_wake(maxi(count - 42, 0), count - 1)
	while not is_out():
		var before := _p[count - 2]
		var way := to - before
		if way.length() <= STEP: break
		_p[count - 1] = before + way.normalized() * STEP
		_was[count - 1] = _p[count - 1]
		_p[count] = to
		_was[count] = to
		count += 1
		_wake(maxi(count - 42, 0), count - 1)
	return not is_out()


func poke(at_: Vector3, reach: float, v: Vector3) -> int:
	var n := 0
	for i in count:
		var near := 1.0 - _p[i].distance_to(at_) / reach
		if near <= 0.0: continue
		_was[i] -= v * near / 60.0
		n += 1
		_wake(maxi(i - 9, 0), mini(i + 9, count - 1))
	return n


func _wake(from: int, to: int) -> void:
	if _to < 0:
		_from = from
		_to = to
	else:
		_from = mini(_from, from)
		_to = maxi(_to, to)
	_still = 0
	set_physics_process(true)


# --- each tick ---

static func ground(p: Vector3) -> float:
	return TOP if p.x > WEST and p.x < EDGE and absf(p.z) < SIDE else FLOOR


func _physics_process(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	var most := 0.0
	var drop := Vector3(0.0, -FALL * dt * dt, 0.0)
	for i in range(_from, _to + 1):
		var q := _p[i]
		var v := (q - _was[i]) * 0.985
		var low := ground(q)
		_was[i] = q
		if q.y <= low + 0.004:
			v.x *= 0.55          # it lies, and wool does not slide
			v.z *= 0.55
		q += v + drop
		# A hanging loop can swing back into the vertical face. Resolve
		# against the nearest face, cancelling only the inward velocity.
		# Lifting it onto the seat would launch it on the next tick.
		if q.y < TOP and ground(q) == TOP:
			var side := SIDE - absf(q.z)
			var along := minf(EDGE - q.x, q.x - WEST)
			if side < minf(along, TOP - q.y):
				q.z = SIDE if q.z > 0.0 else -SIDE
				_was[i].z = q.z
			elif along < TOP - q.y:
				q.x = EDGE if EDGE - q.x < q.x - WEST else WEST
				_was[i].x = q.x
			else:
				q.y = TOP
				_was[i].y = TOP
		if q.y < FLOOR:
			q.y = FLOOR
			_was[i].y = FLOOR
		_p[i] = q
		most = maxf(most, v.length_squared())
	for k in PASSES:
		if _held: _p[count - 1] = _end
		for i in range(maxi(_from, 1), _to + 1):
			var d := _p[i] - _p[i - 1]
			var long := d.length()
			if long <= STEP or long < 0.0001: continue
			d *= (long - STEP) / long
			var first := i - 1 < _from
			var end := _held and i == count - 1
			if first: _p[i] -= d
			elif end: _p[i - 1] += d
			else:
				# what lies holds on to the cloth, what hangs gives way
				var lies := 0.12 if _p[i - 1].y <= ground(_p[i - 1]) + 0.004 and _p[i].y < _p[i - 1].y - 0.02 else 0.5
				_p[i - 1] += d * lies
				_p[i] -= d * (1.0 - lies)
	_show(_from, _to + 1)
	_still = _still + 1 if most < CALM * CALM else 0
	if _still > 20:
		_to = -1
		set_physics_process(false)
	# Skip only a resting stretch. A second poke at the far end must
	# not strand the first loop in mid-air, even after the ball lets go.
	while _to - _from > 60:
		var p := _p[_from]
		if absf(p.y - ground(p)) > CALM or p.distance_squared_to(_was[_from]) > CALM * CALM: break
		_from += 1
	cost_usec = Time.get_ticks_usec() - t0


## The collision plane ends 80 mm before the boxing. At the lip, a few
## slack points can fold back over one another when the ball unwinds.
## Only fair the drawn line across this bend. Preserve the line a paw hits.
const BEND := 6


func _hem(i: int) -> Vector3:
	var p := _p[i]
	if p.x < 25.04 or p.x > 25.95 or p.y < 1.22 or p.y > 2.65 or absf(p.z) >= 3.52: return p
	var side := 1.0 - smoothstep(3.34, 3.52, absf(p.z))
	var mix_ := smoothstep(25.04, 25.25, p.x) * (1.0 - smoothstep(25.60, 25.95, p.x))
	mix_ *= smoothstep(1.74, 2.18, p.y) * (1.0 - smoothstep(2.43, 2.65, p.y))
	if mix_ > 0.0:
		var q := Vector3.ZERO
		for j in range(i - BEND, i + BEND + 1): q += _p[clampi(j, 0, count - 1)]
		p = p.lerp(q / (BEND * 2 + 1), mix_ * side)
	# Run the length around the square collision edge over a smooth
	# shoulder instead. Leave the velvet tangent to the upper 55 mm
	# cord, then drop straight past the second one.
	var reach := clampf(p.x - 25.08, 0.0, EDGE - 25.08)
	var u := clampf((reach + maxf(0.0, TOP - p.y)) / (EDGE - 25.08 + TOP - 2.013), 0.0, 1.0)
	var outer := 25.08 + 0.50 * u * (1.4 - 0.4 * u)
	# The line cuts inside a bend between adjacent points. Ease it
	# out by another 9 mm just where it rounds the upper piping.
	outer += 0.009 * smoothstep(0.74, 0.94, u) * smoothstep(1.79, 1.99, p.y)
	var high := 2.433 - 0.42 * u * u * (1.8 - 0.8 * u)
	var contact := side * smoothstep(25.04, 25.18, p.x) * (1.0 - smoothstep(2.43, 2.62, p.y))
	contact *= smoothstep(1.25, 1.57, p.y) * (1.0 - smoothstep(EDGE, 25.82, p.x))
	p.x += maxf(0.0, outer - p.x) * contact
	if p.y > 2.013: p.y = lerpf(p.y, high, contact)
	return p


## Which way is up on the thread, handed on from point to point, so that its twist never jumps.
func _frames(from: int) -> void:
	var up := _side[from - 1] if from > 0 else Vector3.UP
	for i in range(from, count):
		var t := _drawn[mini(i + 1, count - 1)] - _drawn[maxi(i - 1, 0)]
		var n := up - t * (up.dot(t) / maxf(t.length_squared(), 1e-6))
		up = n.normalized() if n.length_squared() > 1e-6 else Vector3.RIGHT
		_side[i] = up


func _show(from: int, to: int) -> void:
	if _image == null: return
	from = maxi(from - BEND, 0)
	for i in range(from, mini(to + BEND, count)):
		var p := _hem(i)
		_drawn[i] = p
		_image.set_pixel(i, 0, Color(p.x, p.y, p.z, 1.0))
	# A bend turns the frame at its upstream neighbour and every later
	# point even when those points did not move.
	from = maxi(from - 1, 0)
	_frames(from)
	for i in range(from, count):
		_image.set_pixel(i, 1, Color(_side[i].x, _side[i].y, _side[i].z, 1.0))
	_dirty = true
	set_process(true)


func _process(_dt: float) -> void:
	if _dirty:
		_tex.update(_image)
		(material_override as ShaderMaterial).set_shader_parameter("count", float(count))
	_dirty = false
	set_process(false)
