class_name PaperTrail
extends Node3D
## Toilet paper that a running cat pulls behind it (CatGrips.Tissue): from the roll down to the floor, along the way that the cat has gone, and up to its mouth. In the group "mess", clean(share) takes it away.
##   var t := PaperTrail.begin(from, at)     from: where it leaves the roll. at: the mouth
##   t.follow(mouth) -> float                every tick. Returns the metres that have come off the roll since the last call
##   t.drop()                                the mouth is open: the end falls down
## Laid pieces are built once. Only the last piece, at most CHUNK points, is built anew while the cat runs.

const STEP := 0.07               ## metres between two points
const WIDE := 0.10
const RISE := 0.55               ## so far behind the mouth the paper touches the floor
const CHUNK := 40

static var all: Array[PaperTrail] = []

var long := 0.0
var gone := 0.0
var _p: Array[Vector3] = []      ## on the floor
var _done := 0                   ## points that lie in finished pieces
var _from := Vector3.ZERO
var _mouth := Vector3.ZERO
var _held := true
var _live := MeshInstance3D.new()
var _mat: Material
var _fall := 0.0
var _rng := RandomNumberGenerator.new()


static func begin(from: Vector3, at: Vector3) -> PaperTrail:
	while all.size() > 3: all[0].queue_free(); all.pop_front()
	var t := PaperTrail.new()
	t.name = "PaperTrail"
	World.stage.add_child(t)
	t._from = from
	t._mouth = at
	t.global_position = Vector3(from.x, 0.0, from.z)
	t._p.append(t._floor(from))
	all.append(t)
	return t


func _init() -> void:
	_mat = Mats.of("paper", Color(0.97, 0.965, 0.95))
	_live.material_override = _mat
	_live.mesh = ArrayMesh.new()
	_live.custom_aabb = AABB(Vector3(-15, -1, -15), Vector3(30, 9, 30))
	add_child(_live)


func _exit_tree() -> void: all.erase(self)


func _floor(p: Vector3) -> Vector3:
	var h := World.ray(p + Vector3.UP * 0.05, p + Vector3.DOWN * 3.0)
	var y: float = p.y - 0.2 if h.is_empty() else h.position.y
	return Vector3(p.x, y + 0.005 + _rng.randf() * 0.004, p.z)


func follow(mouth: Vector3) -> float:
	var before := long
	_mouth = mouth
	var last := _p[-1]
	var way := Vector2(mouth.x - last.x, mouth.z - last.z)
	while way.length() > STEP:
		var step := way.normalized() * STEP
		var q := _floor(Vector3(last.x + step.x, mouth.y, last.z + step.y))
		q.x += _rng.randf_range(-0.006, 0.006)
		q.z += _rng.randf_range(-0.006, 0.006)
		_p.append(q)
		long += last.distance_to(q)
		last = q
		way = Vector2(mouth.x - last.x, mouth.z - last.z)
	while _p.size() - _done > CHUNK + int(RISE / STEP) + 3: _lay(CHUNK)
	return long - before


func drop() -> void:
	_held = false
	_fall = 0.0
	if long > 0.4: add_to_group(&"mess")
	if long < 0.12: queue_free()


func _process(dt: float) -> void:
	if not _held:
		_fall += dt / 0.35
		if _fall > 1.0:
			_build(_live.mesh as ArrayMesh, _points(_done, _p.size(), 0.0))
			set_process(false)
			return
	_build(_live.mesh as ArrayMesh, _points(_done, _p.size(), 1.0 - minf(_fall, 1.0) if not _held else 1.0))


## Places of the paper from point a to b, with the piece down from the roll and the piece up to the mouth. up: 1 the mouth holds it .. 0 it lies.
func _points(a: int, b: int, up: float) -> PackedVector3Array:
	var l := PackedVector3Array()
	if a == 0:
		var foot := _p[0]
		for i in 7:
			var k := i / 7.0
			l.append(_from.lerp(foot, k) + Vector3(0.0, 0.0, 0.0) - Vector3.UP * 0.0)
	var n := int(RISE / STEP)
	for i in range(a, b):
		var p := _p[i]
		p.y += 0.004 * (1.0 + sin(i * 1.7)) + 0.006 * maxf(sin(i * 0.61), 0.0)          # it does not lie quite flat
		var k := clampf(1.0 - (b - 1 - i) / float(n), 0.0, 1.0) * up
		if k > 0.0: p.y = lerpf(p.y, _mouth.y, k * k)
		l.append(p)
	if up > 0.0: l.append(_mouth)
	return l


func _lay(count: int) -> void:
	var m := MeshInstance3D.new()
	m.mesh = ArrayMesh.new()
	m.material_override = _mat
	_build(m.mesh as ArrayMesh, _points(_done, _done + count + 1, 0.0))
	add_child(m)
	_done += count


func _build(m: ArrayMesh, l: PackedVector3Array) -> void:
	m.clear_surfaces()
	if l.size() < 2: return
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var id := PackedInt32Array()
	var back := global_position
	var across := Vector3.ZERO
	var s := 0.0
	for side: float in [1.0, -1.0]:
		var base := v.size()
		s = 0.0
		across = Vector3.ZERO
		for i in l.size():
			var d := l[mini(i + 1, l.size() - 1)] - l[maxi(i - 1, 0)]
			var flat := Vector3(d.x, 0.0, d.z)
			var a := Vector3(-d.z, 0.0, d.x).normalized() if flat.length() > 0.01 else (across if across != Vector3.ZERO else Vector3.RIGHT)
			across = a if across == Vector3.ZERO else across.lerp(a if a.dot(across) > 0.0 else -a, 0.5).normalized()
			var up := across.cross(d).normalized()
			if up.y < 0.0 and flat.length() > 0.01: up = -up
			if i > 0: s += l[i].distance_to(l[i - 1])
			for e: float in [-0.5, 0.5]:
				v.append(l[i] - back + across * e * WIDE + up * 0.0006 * side)
				n.append(up * side)
				uv.append(Vector2(e * WIDE, s))
			if i > 0:
				var k := base + i * 2
				if side > 0.0: id.append_array([k - 2, k - 1, k, k - 1, k + 1, k])
				else: id.append_array([k - 2, k, k - 1, k - 1, k, k + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = id
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)


## Robin rolls it up, a third at a time.
func clean(share := 0.34) -> bool:
	gone += share
	for c in get_children():
		if c != _live and gone > 0.3:
			c.queue_free()
			break
	if gone < 1.0: return false
	remove_from_group(&"mess")
	queue_free()
	return true
