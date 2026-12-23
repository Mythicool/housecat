class_name CatBodyFace
extends RefCounted
## Builds the parts of the face that are not skin or fur: eyes, nose, teeth, tongue, whiskers.

const MARKS := preload("res://shaders/cat/marks.gdshaderinc")
const EYE_SHAPE := preload("res://shaders/cat/eye_shape.gdshaderinc")
const NOSE_MESH := preload("res://shaders/cat/nose_mesh.gdshaderinc")
const EYE_BIG := 1.12            ## the same number as in shaders/cat/eye_shape.gdshaderinc
const BALL := 10.3               ## same numbers as in shaders/cat/eye.gdshader, millimetres
const CORNEA := 8.9
const CORNEA_AT := 2.65


## The eyeball with the bulge of the cornea. It looks along -z.
static func eyeball() -> ArrayMesh:
	const RINGS := 40
	const SEGS := 56
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var ids := PackedInt32Array()
	for r in RINGS + 1:
		var a := PI * 0.62 * pow(r / float(RINGS), 1.15)
		var clear := CORNEA_AT * cos(a) + sqrt(CORNEA * CORNEA - pow(CORNEA_AT * sin(a), 2.0))
		var k := clampf(0.5 + 0.5 * (clear - BALL) / 0.35, 0.0, 1.0)
		var far := lerpf(BALL, clear, k) + 0.35 * k * (1.0 - k) * 0.5
		for s in SEGS:
			var b := TAU * s / SEGS
			var d := Vector3(sin(a) * cos(b), sin(a) * sin(b), -cos(a))
			v.append(d * far * 0.001)
			n.append(d.lerp((d * far + Vector3(0, 0, CORNEA_AT)).normalized(), k).normalized())
	for r in RINGS:
		for s in SEGS:
			var p := r * SEGS + s
			var q := r * SEGS + (s + 1) % SEGS
			ids.append_array([p, p + SEGS, q, q, p + SEGS, q + SEGS])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_INDEX] = ids
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


static func nose_text() -> String: return CatBodyBones.glsl() + EYE_SHAPE.code + MARKS.code + NOSE_MESH.code


static func nose_arrays() -> Array:
	var m := SdfMesher.new(nose_text(), CatBodyBones.ORDER.size())
	var at := CatBodyBones.joint("eye_r") * Vector3(0, 1, 1)
	var a := m.mesh({"bounds": AABB(at + Vector3(-0.0085, -0.0185, -0.0325), Vector3(0.017, 0.0175, 0.0150)), "cell": 0.00032, "step": 0.00008, "triangles": 9000, "error": 0.00003})
	m.free_all()
	return a
