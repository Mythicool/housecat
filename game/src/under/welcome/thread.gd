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

var count := 0
var cost_usec := 0

var _p := PackedVector3Array()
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
	var id := PackedInt32Array()
	var rows := (MOST - 1) * RINGS + 1
	for r in rows:
		for s in SIDES + 1:
			v.append(Vector3(r / float(RINGS), 0.0, 0.0))
			uv.append(Vector2(r / float(RINGS), s / float(SIDES)))
			if r == 0 or s == 0: continue
			var i := v.size() - 1
			id.append_array([i - SIDES - 2, i - 1, i, i - SIDES - 2, i, i - SIDES - 1])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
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
	_frames(0)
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

static func ground(x: float) -> float: return 2.4 + 0.012 + THICK * 0.6 if x < EDGE else 0.5 + 0.012 + THICK * 0.6


func _physics_process(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	var most := 0.0
	var drop := Vector3(0.0, -FALL * dt * dt, 0.0)
	for i in range(_from, _to + 1):
		var q := _p[i]
		var v := (q - _was[i]) * 0.985
		var low := ground(q.x)
		_was[i] = q
		if q.y <= low + 0.004:
			v.x *= 0.55          # it lies, and wool does not slide
			v.z *= 0.55
		q += v + drop
		if q.y < low: q.y = low if low - q.y < 0.5 else q.y          # beside the cushion it hangs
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
				var lies := 0.12 if _p[i - 1].y <= ground(_p[i - 1].x) + 0.004 and _p[i].y < _p[i - 1].y - 0.02 else 0.5
				_p[i - 1] += d * lies
				_p[i] -= d * (1.0 - lies)
	_frames(_from)
	_show(_from, _to + 1)
	_still = _still + 1 if most < CALM * CALM else 0
	if _still > 20 and not (_held and _p[count - 1].distance_squared_to(_end) > 0.0004):
		_to = -1
		set_physics_process(false)
	elif _to - _from > 60 and not _held: _from = _to - 60
	cost_usec = Time.get_ticks_usec() - t0


## Which way is up on the thread, handed on from point to point, so that its twist never jumps.
func _frames(from: int) -> void:
	var up := _side[from - 1] if from > 0 else Vector3.UP
	for i in range(from, count):
		var t := _p[mini(i + 1, count - 1)] - _p[maxi(i - 1, 0)]
		var n := up - t * (up.dot(t) / maxf(t.length_squared(), 1e-6))
		up = n.normalized() if n.length_squared() > 1e-6 else Vector3.RIGHT
		_side[i] = up


func _show(from: int, to: int) -> void:
	if _image == null: return
	for i in range(from, count if to >= count else to):
		_image.set_pixel(i, 0, Color(_p[i].x, _p[i].y, _p[i].z, 1.0))
		_image.set_pixel(i, 1, Color(_side[i].x, _side[i].y, _side[i].z, 1.0))
	_dirty = true
	set_process(true)


func _process(_dt: float) -> void:
	if _dirty:
		_tex.update(_image)
		(material_override as ShaderMaterial).set_shader_parameter("count", float(count))
	_dirty = false
	set_process(false)
