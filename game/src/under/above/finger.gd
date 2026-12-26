extends AnimatableBody3D
## One giant finger: a skin with four bones, and a solid tip that a cat can push against, bat and rub itself on. fingers.gd tells it where the knuckle and the tip are, and it bends as fingers do.
##   bend(knuckle, tip, root, up)      in the world, every picture or tick
## The body itself is the last piece of the finger, so its origin is the middle of the fingertip.

signal hit(at: Vector3)

const JOINTS: Array[float] = [2.2, 3.4, 4.2, 4.85]          ## metres from the root: knuckle, middle joint, last joint, tip
const A := 1.20
const B := 0.80
const C := 0.44                  ## from the last joint to the middle of the fingertip
const TIP := 0.215               ## radius of the fingertip
const REACH := A + B + C - 0.03

static var _straight: ArrayMesh

var number := 0
var knuckle := Vector3.ZERO
var tip := Vector3.ZERO
var way := Vector3.DOWN          ## where the last piece points

var _asked := Vector3.ZERO       ## the last tip and root that were asked for
var _root := Vector3.ZERO
var _skin: MeshInstance3D
var _mat: ShaderMaterial


static func draw(under: Node3D) -> void:
	if _straight == null:
		var made: Array[ArrayMesh] = []
		await under.call(&"aside", func() -> void: made.append(_mesh()))
		_straight = made[0]


func build(shader: Shader, i: int) -> void:
	number = i
	name = "Finger%d" % i
	sync_to_physics = false
	collision_layer = World.L_FURNITURE
	collision_mask = 0
	set_meta(&"surf", &"skin")
	top_level = true
	var ball := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = TIP
	ball.shape = s
	add_child(ball)
	var bone := CollisionShape3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.225
	c.height = 0.95
	bone.shape = c
	bone.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.0, 0.40))
	add_child(bone)
	_mat = ShaderMaterial.new()
	_mat.shader = shader
	_mat.set_shader_parameter("number", float(i))
	_mat.set_shader_parameter("marks", Vector4(JOINTS[0], JOINTS[1], JOINTS[2], JOINTS[3]))
	_skin = MeshInstance3D.new()
	_skin.name = "Skin"
	_skin.mesh = _straight
	_skin.material_override = _mat
	_skin.top_level = true
	_skin.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_skin.custom_aabb = AABB(Vector3(14, 0, -8), Vector3(16, 12, 16))
	add_child(_skin)


func solid(on: bool) -> void: collision_layer = World.L_FURNITURE if on else 0


## A paw has hit it, see CatPaw.
func shove(at: Vector3, _impulse: Vector3, _by: StringName = &"cat") -> void: hit.emit(at)


## The three pieces curl together. How much, is found by halving: the more, the nearer is the tip to the knuckle.
func bend(from: Vector3, to: Vector3, root: Vector3, up: Vector3) -> void:
	if from.distance_squared_to(knuckle) + to.distance_squared_to(_asked) + root.distance_squared_to(_root) < 1e-7: return          # it stands still
	knuckle = from
	_asked = to
	_root = root
	var d := to - from
	var far := clampf(d.length(), 0.9, REACH)
	var lo := 0.0
	var hi := 1.75
	for i in 7:
		var mid := (lo + hi) * 0.5
		if _end(mid).length() > far: lo = mid
		else: hi = mid
	var curl := (lo + hi) * 0.5
	var ahead := d.normalized()
	var x := ahead.cross(up).normalized()          # the axis of all joints
	var y := x.cross(ahead)
	var end := _end(curl)
	var lift := atan2(-end.y, end.x)          # turned back, so that the tip lies on the line
	var a := lift
	var p := from
	var places: Array[Transform3D] = []
	for piece: float in [A, B, C]:
		var along := ahead * cos(a) + y * sin(a)
		places.append(Transform3D(Basis(x, along.cross(-x), -along), p))
		p += along * piece
		way = along
		a -= curl * (1.0 if piece == A else 0.72)
	tip = p
	var back := (from - root).normalized()
	var x0 := back.cross(y).normalized()
	var first := Transform3D(Basis(x0, back.cross(-x0), -back), from)
	var bones: Array[Transform3D] = [first * _back(JOINTS[0]), places[0] * _back(JOINTS[0]), places[1] * _back(JOINTS[1]), places[2] * _back(JOINTS[2])]
	var list: Array[Projection] = []
	for b in bones: list.append(Projection(b))
	_mat.set_shader_parameter("bones", list)
	global_transform = Transform3D(places[2].basis, tip)


static func _back(s: float) -> Transform3D: return Transform3D(Basis.IDENTITY, Vector3(0, 0, s))


static func _end(curl: float) -> Vector2:
	var p := Vector2(A, 0)
	p += Vector2(cos(-curl), sin(-curl)) * B
	return p + Vector2(cos(-curl * 1.72), sin(-curl * 1.72)) * C


# --- the skin ---

## Half of the width, of the height above and of the height below at s metres.
static func _size(s: float) -> Vector3:
	var w := 0.255
	var up := 0.235
	var down := 0.235
	for j: Array in [[JOINTS[0], 0.055, 0.075], [JOINTS[1], 0.030, 0.034], [JOINTS[2], 0.014, 0.012]]:
		var g := exp(-pow((s - float(j[0])) / 0.17, 2.0))
		w += float(j[1]) * g
		up += float(j[2]) * g
	for m: Array in [[(JOINTS[0] + JOINTS[1]) * 0.5, 0.045], [(JOINTS[1] + JOINTS[2]) * 0.5, 0.032], [JOINTS[3] - 0.32, 0.030]]: down += float(m[1]) * exp(-pow((s - float(m[0])) / 0.24, 2.0))          # the soft cushions
	var thin := smoothstep(JOINTS[0], JOINTS[3], s)
	w *= lerpf(1.06, 0.86, thin)
	up *= lerpf(1.06, 0.78, thin)
	down *= lerpf(1.06, 0.90, thin)
	var e := clampf((s - (JOINTS[3] - 0.27)) / 0.27, 0.0, 1.0)
	var close := sqrt(maxf(1.0 - e * e, 0.0))
	return Vector3(w * pow(close, 0.92), up * pow(close, 0.70), down * close)


static func _mesh() -> ArrayMesh:
	const AROUND := 56
	var rows := PackedFloat32Array()
	var s := 0.0
	while s < JOINTS[3] - 0.0005:
		rows.append(s)
		s += lerpf(0.055, 0.004, smoothstep(JOINTS[3] - 0.55, JOINTS[3], s))
	rows.append(JOINTS[3])
	var p := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var id := PackedInt32Array()
	for r in rows.size():
		var z := _size(rows[r])
		var bones := Color(0, 0, 0, 0)
		var k := 0.0
		for j in 3:
			var g := smoothstep(JOINTS[j] - 0.20, JOINTS[j] + 0.20, rows[r])
			k += g
		bones = Color(clampf(1.0 - k, 0, 1), clampf(1.0 - absf(k - 1.0), 0, 1), clampf(1.0 - absf(k - 2.0), 0, 1), clampf(k - 2.0, 0, 1))
		for i in AROUND + 1:
			var a := TAU * i / AROUND
			var x := -sin(a)
			var y := -cos(a)
			var q := Vector3(signf(x) * pow(absf(x), 0.92) * z.x, y * (z.y if y > 0.0 else z.z), -rows[r])
			# the nail is a plate that lies in the skin and stands out over the tip
			var nail := Vector2(q.x / 0.185, (rows[r] - (JOINTS[3] - 0.34)) / 0.300)
			var e := 2.2 if nail.y < 0.0 else 3.2
			var d := pow(pow(absf(nail.x), e) + pow(absf(nail.y), e), 1.0 / e)
			if y > 0.0 and d < 1.35:
				q.y += 0.006 * smoothstep(1.04, 0.94, d) - 0.006 * exp(-pow((d - 1.05) / 0.05, 2.0)) + 0.008 * exp(-pow((d - 1.17) / 0.07, 2.0)) * smoothstep(0.7, 0.2, nail.y)
				if nail.y > 0.0 and d < 1.0: q.y = lerpf(q.y, maxf(q.y, (_size(JOINTS[3] - 0.34).y - 0.010 * nail.y - 0.058 * nail.y * nail.y) * sqrt(maxf(1.0 - pow(q.x / 0.232, 2.0), 0.0))), smoothstep(0.0, 0.5, nail.y))          # it goes on straight where the skin already falls away
			p.append(q)
			uv.append(Vector2(rows[r], i / float(AROUND)))
			c.append(bones)
			if r < rows.size() - 1 and i < AROUND:
				var o := r * (AROUND + 1) + i
				id.append_array([o, o + AROUND + 1, o + 1, o + 1, o + AROUND + 1, o + AROUND + 2])
	var n := PackedVector3Array()
	n.resize(p.size())
	for t in range(0, id.size(), 3):
		var f := (p[id[t + 2]] - p[id[t]]).cross(p[id[t + 1]] - p[id[t]])
		for q in 3: n[id[t + q]] += f
	for r in rows.size():          # the seam below
		var o := r * (AROUND + 1)
		var both := n[o] + n[o + AROUND]
		n[o] = both
		n[o + AROUND] = both
	for i in n.size(): n[i] = n[i].normalized() if n[i].length() > 1e-9 else Vector3.FORWARD
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = p
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = id
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
