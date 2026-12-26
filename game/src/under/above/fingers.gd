extends Node3D
## Two giant fingers that come out of the sleeve of the old coat, where the cat has come in too. Here they only move: they walk on their tips, tap, take, stroke and flinch. feel.gd says what they do.
##   show_up()   pull_back(fast)   out: 0 .. 1       step(i, place, high, seconds)   steps(i)   ground(x, z)
##   to(i, place) without a step: the tip slides there          tip(i)   middle()   solid(on)

signal sneezed_at()

const Finger := preload("res://src/under/above/finger.gd")
const SLEEVE := Vector3(20.45, 4.55, 0.0)
const OUT := Vector3(0.617, -0.51, 0.60)       ## the way out of the sleeve
const APART := 0.29
const LAND := Rect2(21.3, -1.55, 2.75, 3.5)    ## x, z where the tips can go. The bellows stay free
const TOP := 2.4

var out := 0.0
var fingers: Array[Finger] = []

var _want := 0.0
var _speed := 0.8
var _at: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]          ## the tips, when the hand is all the way out
var _from: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _to: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _t: Array[float] = [9.0, 9.0]
var _long: Array[float] = [0.3, 0.3]
var _high: Array[float] = [0.0, 0.0]
var _hand := SLEEVE
var _shake := 0.0
var _palm: MeshInstance3D
var _palm_mat: ShaderMaterial
var _rids: Array[RID] = []


func build(under: Node3D) -> void:
	name = "Fingers"
	var path := "res://shaders/under/finger.gdshader"
	ResourceLoader.load_threaded_request(path)
	while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: await under.get_tree().process_frame
	var shader: Shader = ResourceLoader.load_threaded_get(path)
	await under.call(&"aside", func() -> void: shader.get_rid())
	await Finger.draw(under)
	for i in 2:
		var f := Finger.new()
		f.build(shader, i)
		add_child(f)
		fingers.append(f)
		_rids.append(f.get_rid())
	_palm_mat = ShaderMaterial.new()
	_palm_mat.shader = shader
	_palm_mat.set_shader_parameter("palm", 1.0)
	_palm_mat.set_shader_parameter("marks", Vector4(3.25, 90.0, 90.0, 90.0))
	_palm = MeshInstance3D.new()
	_palm.name = "Palm"
	_palm.mesh = _palm_mesh()
	_palm.material_override = _palm_mat
	_palm.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_palm.custom_aabb = AABB(Vector3(14, 0, -8), Vector3(16, 12, 16))
	add_child(_palm)
	add_to_group(&"under_blow")
	away()


## Not there at all.
func away() -> void:
	out = 0.0
	_want = 0.0
	_shake = 0.0
	visible = false
	solid(false)
	for i in 2:
		_at[i] = Vector3(22.3, TOP + Finger.TIP, _side_of(i) * APART)
		_to[i] = _at[i]
		_t[i] = 9.0


func show_up() -> void:
	visible = true
	_want = 1.0
	_speed = 0.75
	solid(true)


func pull_back(fast := false) -> void:
	_want = 0.0
	_speed = 3.4 if fast else 0.8


## The sneeze asks all of the group "under_blow" that can be seen, see parts/sneeze.gd.
func blown(_from: Vector3, _way: Vector3, _power: float) -> void: sneezed_at.emit()


func shake(much: float) -> void: _shake = much


func solid(on: bool) -> void: for f in fingers: f.solid(on)


static func _side_of(i: int) -> float: return -1.0 if i == 0 else 1.0


# --- where they are ---

func tip(i: int) -> Vector3: return fingers[i].tip


func middle() -> Vector3: return (_at[0] + _at[1]) * 0.5


func steps(i: int) -> bool: return _t[i] < _long[i]


static func reaches(p: Vector3) -> bool: return LAND.has_point(Vector2(p.x, p.z)) and p.y > TOP - 0.5 and p.y < TOP + 1.2


## What lies below there, the fingers themselves do not count.
func ground(x: float, z: float) -> float:
	var h := World.ray(Vector3(x, 5.2, z), Vector3(x, TOP - 0.6, z), World.SOLID, _rids)
	return (h.position as Vector3).y if not h.is_empty() else TOP


## The place for a tip that stands there.
func stand(x: float, z: float) -> Vector3:
	var p := Vector2(x, z).clamp(LAND.position, LAND.end)
	return Vector3(p.x, ground(p.x, p.y) + Finger.TIP * 0.97, p.y)


func step(i: int, place: Vector3, high: float, seconds: float) -> void:
	_from[i] = _at[i]
	_to[i] = place
	_t[i] = 0.0
	_long[i] = seconds
	_high[i] = high


func to(i: int, place: Vector3) -> void:
	_t[i] = 9.0
	_at[i] = place
	_to[i] = place


# --- the tick ---

func tick(dt: float) -> void:
	if not visible: return
	out = move_toward(out, _want, dt * _speed)
	if out <= 0.0 and _want <= 0.0:
		away()
		return
	for i in 2:
		if not steps(i): continue
		_t[i] += dt
		var u := clampf(_t[i] / _long[i], 0.0, 1.0)
		var s := u * u * (3.0 - 2.0 * u)
		_at[i] = _from[i].lerp(_to[i], s) + Vector3.UP * _high[i] * 4.0 * u * (1.0 - u)
		if u >= 1.0 and _high[i] > 0.05: _knock(i)
	_shake = maxf(_shake - dt * 1.4, 0.0)
	var mid := middle()
	var ahead := Vector3(mid.x - SLEEVE.x, 0.0, mid.z - SLEEVE.z)
	ahead = ahead.normalized() if ahead.length() > 0.3 else Vector3.RIGHT
	var hand := mid - ahead * 1.45 + Vector3.UP * (1.05 + 0.5 * clampf(_at[0].distance_to(_at[1]) - 0.7, 0.0, 1.0))
	var off := hand - SLEEVE
	hand = SLEEVE + off.limit_length(1.75)
	if (hand - SLEEVE).dot(OUT) < 0.25: hand += OUT * (0.25 - (hand - SLEEVE).dot(OUT))
	_hand = _hand.lerp(hand, 1.0 - exp(-dt * 9.0))
	_draw(ahead, dt)
	set_meta(&"blow_box", AABB(mid - Vector3(0.5, 0.3, 0.5), Vector3(1.0, 0.9, 1.0)))


func _draw(ahead: Vector3, _dt: float) -> void:
	var in_ := 1.0 - smoothstep(0.0, 1.0, out)
	var back := -OUT * 4.6 * in_
	var jitter := Vector3(sin(Time.get_ticks_msec() * 0.071), sin(Time.get_ticks_msec() * 0.083), 0) * 0.10 * _shake
	var root := SLEEVE - OUT * 1.6 + back
	var hand := _hand + back + jitter
	var side := ahead.cross(Vector3.UP).normalized()
	for i in 2:
		var s := _side_of(i) * (-1.0 if side.z < 0.0 else 1.0)
		var in_line := hand + side * s * APART * 0.9
		var straight := in_line + (ahead + Vector3.DOWN * 0.12).lerp(OUT, in_).normalized() * (Finger.REACH - 0.1)          # so they lie while they come out
		fingers[i].bend(in_line, (_at[i] + jitter).lerp(straight, smoothstep(0.0, 0.7, in_)), root + side * s * APART * 0.6, Vector3.UP)
	var way := (hand - root).normalized()
	var x := way.cross(Vector3.UP).normalized()
	var bone := Transform3D(Basis(x, x.cross(way), -way), hand) * Transform3D(Basis.IDENTITY, Vector3(0, 0, 3.25))
	var one := Projection(bone)
	_palm_mat.set_shader_parameter("bones", [one, one, one, one])


func _knock(i: int) -> void:
	var at := _at[i]
	Sfx.play(&"thud_fabric", at, 6.0, 0.62)
	Sfx.play(&"paw", at, 5.0, 0.5)
	var cat := World.cat as Cat
	var far := cat.global_position.distance_to(at)
	if cat.camera and far < 6.0: cat.camera.kick(0.10 * (1.0 - far / 6.0))


# --- the piece of the hand behind the knuckles ---

static func _palm_mesh() -> ArrayMesh:
	const ROWS := 44
	const AROUND := 48
	const LONG := 3.62
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var id := PackedInt32Array()
	for r in ROWS + 1:
		var s := LONG * (1.0 - pow(1.0 - r / float(ROWS), 1.6))
		var e := clampf((s - (LONG - 0.42)) / 0.42, 0.0, 1.0)
		var close := pow(maxf(1.0 - e * e, 0.0), 0.5)
		var w := lerpf(0.47, 0.60, smoothstep(0.6, 2.6, s)) * close
		var h := lerpf(0.40, 0.33, smoothstep(0.6, 2.6, s)) * close
		for i in AROUND + 1:
			var a := TAU * i / AROUND
			var x := -sin(a)
			var y := -cos(a)
			var sinew := 0.030 * maxf(y, 0.0) * smoothstep(1.2, 2.6, s) * cos(x * 7.5) * close          # behind each finger
			p.append(Vector3(signf(x) * pow(absf(x), 0.82) * w, y * h + sinew, -s))
			c.append(Color(1, 0, 0, 0))
			if r < ROWS and i < AROUND:
				var o := r * (AROUND + 1) + i
				id.append_array([o, o + AROUND + 1, o + 1, o + 1, o + AROUND + 1, o + AROUND + 2])
	n.resize(p.size())
	for t in range(0, id.size(), 3):
		var f := (p[id[t + 2]] - p[id[t]]).cross(p[id[t + 1]] - p[id[t]])
		for q in 3: n[id[t + q]] += f
	for r in ROWS + 1:
		var o := r * (AROUND + 1)
		var both := n[o] + n[o + AROUND]
		n[o] = both
		n[o + AROUND] = both
	for i in n.size(): n[i] = n[i].normalized() if n[i].length() > 1e-9 else Vector3.FORWARD
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = p
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = id
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
