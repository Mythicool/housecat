class_name CatBodyExtras
extends RefCounted
## Collar, claws, teeth and tongue in one mesh, and the bell. The shader is shaders/cat/extras.gdshader.
## COLOR: rgb colour, a roughness.  TANGENT: the way a part slides.  CUSTOM0: x how far it slides (metres), y kind, z place along the
## part 0..1, w metal.  UV: millimetres along and across.  Lengths in this file are millimetres in the rest pose.

const COLLAR := 0.0
const TOOTH := 1.0
const TONGUE := 2.0
const CLAW := 3.0
const BELL := 4.0

const COLLAR_AT := Vector3(0.0, 231.0, -148.0)               ## middle of the neck where the collar sits
const COLLAR_AXIS := Vector3(0.0, 0.6602, -0.7511)
const COLLAR_WIDE := 4.6                                      ## half of the width
const LIFT := 3.2                                             ## fur that stays under the collar
const ROPE := 9.0                                             ## from the ring of the collar to the middle of the bell
const BRASS := Color(0.78, 0.55, 0.24, 0.24)
const RED := Color(0.150, 0.012, 0.014, 0.72)
const IVORY := Color(0.65, 0.59, 0.49, 0.36)
const HORN := Color(0.52, 0.44, 0.41, 0.35)
const PINK := Color(0.60, 0.25, 0.25, 0.42)

var v := PackedVector3Array()
var n := PackedVector3Array()
var t := PackedFloat32Array()
var color := PackedColorArray()
var custom := PackedFloat32Array()
var uv := PackedVector2Array()
var bones := PackedInt32Array()
var weights := PackedFloat32Array()
var ids := PackedInt32Array()


## {mesh: arrays, pivot: place of the ring on the collar, out: its direction, bones, weights: what moves it}
static func make(m: SdfMesher) -> Dictionary:
	var x := CatBodyExtras.new()
	var ring := x._collar(m)
	x._claws()
	x._teeth()
	x._tongue()
	ring.mesh = x.arrays()
	return ring


static func bell() -> ArrayMesh:
	var x := CatBodyExtras.new()
	var path: Array[Vector3] = []
	var wide: Array[Vector2] = []
	const R := 5.7
	for i in 25:
		var a := PI * i / 24.0
		var r := R * sin(a) + (0.28 if i == 12 else 0.14 if absi(i - 12) == 1 else 0.0)      # the seam where the halves meet
		path.append(Vector3(0.0, R * cos(a), 0.0))
		wide.append(Vector2(maxf(r, 0.02), maxf(r, 0.02)))
	x._tube(path, wide, Vector3.RIGHT, 28, BRASS, BELL, 1.0, 0, Vector3.ZERO, 0.0)
	x._loop(Vector3(0.0, R + 1.3, 0.0), Vector3.UP, Vector3.BACK, 1.9, 0.5, 0)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, x.arrays(false), [], {}, SdfMesher.flags())
	return mesh


func arrays(skinned := true) -> Array:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TANGENT] = t
	a[Mesh.ARRAY_COLOR] = color
	a[Mesh.ARRAY_CUSTOM0] = custom
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = ids
	if skinned:
		a[Mesh.ARRAY_BONES] = bones
		a[Mesh.ARRAY_WEIGHTS] = weights
	return a


# --- parts ---

## A flat band around the neck. It follows the skin, but bridges the hollows as a stiff band does.
func _collar(m: SdfMesher) -> Dictionary:
	const SEGS := 84
	const EDGE: Array[Vector2] = [Vector2(-1.0, 0.0), Vector2(-1.0, 1.0), Vector2(-0.86, 1.75), Vector2(-0.5, 2.0), Vector2(0.5, 2.0), Vector2(0.86, 1.75), Vector2(1.0, 1.0), Vector2(1.0, 0.0)]
	const FACE: Array[Vector2] = [Vector2(-1.0, 0.0), Vector2(-0.95, 0.3), Vector2(-0.5, 0.87), Vector2(0.0, 1.0), Vector2(0.0, 1.0), Vector2(0.5, 0.87), Vector2(0.95, 0.3), Vector2(1.0, 0.0)]
	var at := COLLAR_AT * 0.001
	var across := COLLAR_AXIS.cross(Vector3.RIGHT)
	var ring := PackedVector3Array()
	for i in SEGS: ring.append(at + (Vector3.RIGHT * cos(TAU * i / SEGS) + across * sin(TAU * i / SEGS)) * 0.034)
	for turn in 3:
		ring = m.settle(ring)
		for i in SEGS: ring[i] -= COLLAR_AXIS * COLLAR_AXIS.dot(ring[i] - at)
	var far := PackedFloat32Array()
	for i in SEGS:
		var sum := 0.0
		for k in range(-7, 8): sum += ring[posmod(i + k, SEGS)].distance_to(at)
		far.append(maxf(ring[i].distance_to(at), sum / 15.0))
	var who := m.paint(ring)
	var low := 0
	for i in SEGS:
		if ring[i].y < ring[low].y: low = i
	var first := v.size()
	var length := 0.0
	for i in SEGS + 1:
		var k := i % SEGS
		var out := (ring[k] - at).normalized()
		var base := at + out * (far[k] + LIFT * 0.001)
		if i > 0: length += base.distance_to(at + (ring[i - 1] - at).normalized() * (far[i - 1] + LIFT * 0.001)) * 1000.0
		for e in EDGE.size():
			_point(base + (COLLAR_AXIS * EDGE[e].x * COLLAR_WIDE + out * EDGE[e].y) * 0.001, (COLLAR_AXIS * FACE[e].x + out * FACE[e].y).normalized(),
				RED, Vector3.ZERO, Vector4(0.0, COLLAR, 0.0, 0.0), Vector2(length, EDGE[e].x))
			for b in 4:
				bones.append(who[Mesh.ARRAY_BONES][k * 4 + b])
				weights.append(who[Mesh.ARRAY_WEIGHTS][k * 4 + b])
	_grid(first, SEGS + 1, EDGE.size())
	var down := (ring[low] - at).normalized()
	var pivot := at + down * (far[low] + (LIFT + 2.6) * 0.001)
	var from := v.size()
	_loop(pivot * 1000.0, down, Vector3.RIGHT, 2.2, 0.55, 0)
	var b4 := PackedInt32Array()
	var w4 := PackedFloat32Array()
	for b in 4:
		b4.append(who[Mesh.ARRAY_BONES][low * 4 + b])
		w4.append(who[Mesh.ARRAY_WEIGHTS][low * 4 + b])
	for i in range(from, v.size()):
		for b in 4:
			bones[i * 4 + b] = b4[b]
			weights[i * 4 + b] = w4[b]
	return {"pivot": pivot + down * 0.0016, "out": down, "bones": b4, "weights": w4}


## Hooks that lie inside the toes until they are pushed out. The numbers fit to paw() in shape.gdshaderinc.
func _claws() -> void:
	for side: float in [-1.0, 1.0]:
		for hind in [false, true]:
			var bone := ("foot" if hind else "toes") + ("_l" if side < 0.0 else "_r")
			var at := CatBodyBones.joint(bone) * Vector3(1000.0, 0.0, 1000.0)
			for i in 4:
				var x := i - 1.5
				var far := 1.0 if absf(x) < 1.0 else 0.0
				var root := at + Vector3(side * x * 7.65, 9.7 + 0.6 * far, -15.8 - 5.85 * far + 0.66 * x)
				_claw(root, Vector3(side * x * 0.08, -0.10, -1.0).normalized(), 7.6 if not hind else 6.4, CatBodyBones.ORDER.find(bone))
			if not hind:
				var hand := "hand_l" if side < 0.0 else "hand_r"
				var j := CatBodyBones.joint(hand) * 1000.0
				_claw(j + Vector3(-9.6 * side, -12.0, -7.5), Vector3(-0.25 * side, -0.55, -0.8).normalized(), 5.6, CatBodyBones.ORDER.find(hand))


func _claw(root: Vector3, way: Vector3, length: float, bone: int) -> void:
	var path: Array[Vector3] = []
	var wide: Array[Vector2] = []
	for i in 7:
		var s := i / 6.0
		path.append(root + way * length * s + Vector3.DOWN * 4.2 * s * s * length / 7.6)
		wide.append(Vector2(0.72 * pow(1.0 - s, 0.8) + 0.03, 1.55 * pow(1.0 - s, 0.75) + 0.04) * (length / 7.6))
	# The wide end stays within the knuckle as the tip draws in.
	_tube(path, wide, way.cross(Vector3.UP).normalized(), 8, HORN, CLAW, 0.0, bone, way + Vector3.UP * 0.08, length + 1.1)


## Places from the middle between the eyes. Fangs, small front teeth and a few cheek teeth.
func _teeth() -> void:
	var mid := CatBodyBones.joint("eye_r") * Vector3(0.0, 1000.0, 1000.0)
	var up := CatBodyBones.ORDER.find("head")
	var low := CatBodyBones.ORDER.find("jaw")
	for side: float in [-1.0, 1.0]:
		var dx := side * 1.07
		_tooth(mid + Vector3(6.25 * dx, -16.4, -17.5), Vector3(0.22 * side, -7.84, -0.48), 1.37, up)
		_tooth(mid + Vector3(4.72 * dx, -22.55, -18.0), Vector3(0.42 * side, 6.14, -0.54), 1.11, low)
		for i in 3:
			var step := float(i)
			_tooth(mid + Vector3((0.74 + 1.47 * i) * dx, -17.23 - 0.13 * step, -19.45 + 0.19 * step * step), Vector3(0.11 * side, -2.28 - 0.18 * i, -0.16), 0.64 + 0.06 * i, up, true)
			_tooth(mid + Vector3((0.6 + 1.17 * i) * dx, -21.45, -19.54 + 0.1 * step * step), Vector3(0.07 * side, 1.78 + 0.12 * i, -0.08), 0.52 + 0.04 * i, low, true)
		for i in 3:
			# The cheek teeth get progressively less light behind the canines.
			var shade := maxf(0.042, 0.36 - 0.23 * i)
			_tooth(mid + Vector3((6.1 + 0.52 * i) * side, -15.6, -12.6 + 4.2 * i), Vector3(0.1 * side, -2.8 - 0.71 * i, 0.2), 1.05 + 0.32 * i, up, false, shade)
			_tooth(mid + Vector3((5.6 + 0.57 * i) * side, -22.0, -12.4 + 4.2 * i), Vector3(0.2 * side, 2.5 + 0.53 * i, 0.2), 0.98 + 0.3 * i, low, false, shade)


func _tooth(root: Vector3, way: Vector3, r: float, bone: int, front := false, shade := 1.0) -> void:
	var path: Array[Vector3] = []
	var wide: Array[Vector2] = []
	var enamel := IVORY
	if shade < 1.0:
		enamel *= Color(shade, 0.86 * shade, 0.74 * shade, 1.0)
	for i in 9:
		var s := i / 8.0
		if front:
			# The little incisors have blunt edges and narrow towards the lip.
			path.append(root + way * s)
			var tip := sqrt(maxf(0.0, 1.0 - pow(maxf(s - 0.48, 0.0) / 0.52, 2.0)))
			wide.append(Vector2(0.80 + 0.14 * s, 0.95 - 0.45 * s) * (r * tip + 0.022))
		else:
			path.append(root + way * s + Vector3.BACK * (1.50 * s * s - 0.65 * s) * way.length() / 7.0)
			wide.append(Vector2(0.94, 1.07) * (r * pow(1.0 - s, 0.70) + 0.04))
	_tube(path, wide, Vector3.RIGHT, 8 if front else 10, enamel, TOOTH, 0.0, bone, Vector3.ZERO, 0.0)


func _tongue() -> void:
	var mid := CatBodyBones.joint("eye_r") * Vector3(0.0, 1000.0, 1000.0)
	var path: Array[Vector3] = []
	var wide: Array[Vector2] = []
	for i in 41:
		var s := i / 40.0
		path.append(mid + Vector3(0.0, -20.6 + 1.7 * sin(PI * minf(s * 1.15, 1.0)) - 0.6 * s, lerpf(1.0, -17.6, s)))
		# The last few rings make a round tip even when the tongue stretches out.
		var cap := sqrt(maxf(1.0 - pow(maxf(s - 0.782, 0.0) / 0.218, 2.0), 0.0))
		var radius := lerpf(6.35, 5.25, smoothstep(0.28, 0.74, s))
		wide.append(Vector2(radius * cap + 0.025, 1.94 * (1.0 - 0.29 * s) * cap + 0.02))
	_tube(path, wide, Vector3.RIGHT, 32, PINK, TONGUE, 0.0, CatBodyBones.ORDER.find("jaw"), Vector3.FORWARD, 17.0)


# --- building blocks ---

## An ellipse that runs along a path. wide: half axes, x along "side", y across. The ends stay open or run into a point.
func _tube(path: Array[Vector3], wide: Array[Vector2], side: Vector3, segs: int, c: Color, kind: float, metal: float, bone: int, slide: Vector3, slide_far: float) -> void:
	var first := v.size()
	var last := path.size() - 1
	for i in path.size():
		var along := (path[mini(i + 1, last)] - path[maxi(i - 1, 0)]).normalized()
		var y := along.cross(side).normalized()
		var x := y.cross(along).normalized()
		var step := path[mini(i + 1, last)].distance_to(path[maxi(i - 1, 0)])
		var slope := (wide[mini(i + 1, last)] - wide[maxi(i - 1, 0)]) / maxf(step, 0.001)
		for k in segs + 1:
			var a := TAU * k / segs
			var r := wide[i]
			var out := (x * cos(a) / maxf(r.x, 0.05) + y * sin(a) / maxf(r.y, 0.05)).normalized()
			var lean := absf(cos(a)) * slope.x + absf(sin(a)) * slope.y
			_point((path[i] + x * cos(a) * r.x + y * sin(a) * r.y) * 0.001, (out - along * lean).normalized(), c, slide, Vector4(slide_far * 0.001, kind, i / float(last), metal), Vector2(k / float(segs), i / float(last)))
			_one_bone(bone)
	_grid(first, path.size(), segs + 1)


## A brass ring. up: the middle line of the opening lies across it.
func _loop(at: Vector3, up: Vector3, side: Vector3, r: float, thick: float, bone: int) -> void:
	const AROUND := 20
	const SEGS := 7
	var first := v.size()
	for i in AROUND + 1:
		var a := TAU * i / AROUND
		var out := up * cos(a) + side * sin(a)
		var flat := up.cross(side).normalized()
		for k in SEGS + 1:
			var b := TAU * k / SEGS
			var d := out * cos(b) + flat * sin(b)
			_point((at + out * r + d * thick) * 0.001, d, BRASS, Vector3.ZERO, Vector4(0.0, COLLAR, 0.0, 1.0), Vector2.ZERO)
			_one_bone(bone)
	_grid(first, AROUND + 1, SEGS + 1)


func _point(p: Vector3, normal: Vector3, c: Color, slide: Vector3, data: Vector4, at: Vector2) -> void:
	v.append(p)
	n.append(normal)
	t.append_array([slide.x, slide.y, slide.z, 1.0])
	color.append(c)
	custom.append_array([data.x, data.y, data.z, data.w])
	uv.append(at)


func _one_bone(b: int) -> void:
	bones.append_array([b, 0, 0, 0])
	weights.append_array([1.0, 0.0, 0.0, 0.0])


## Triangles between rows of points. The front side is found from the normals of the first good square.
func _grid(first: int, rows: int, wide: int) -> void:
	var votes := 0.0
	for r in rows - 1:
		for k in wide - 1:
			var p := first + r * wide + k
			votes += (v[p + wide] - v[p]).cross(v[p + 1] - v[p]).dot(n[p])
	for r in rows - 1:
		for k in wide - 1:
			var p := first + r * wide + k
			if votes < 0.0: ids.append_array([p, p + wide, p + 1, p + 1, p + wide, p + wide + 1])
			else: ids.append_array([p, p + 1, p + wide, p + 1, p + wide + 1, p + wide])
