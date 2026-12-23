class_name HumanFace
extends RefCounted
## Builds the eyeballs.

const BALL := 12.0               ## millimetres, the same numbers as in shaders/human/face.gdshaderinc and eye.gdshader
const CORNEA := 7.8
const CORNEA_AT := 5.35


## Both eyes in one mesh, each bound to its own bone. They look along -z.
static func eyes() -> Array:
	const RINGS := 30
	const SEGS := 40
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var at := PackedFloat32Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var ids := PackedInt32Array()
	for side: float in [-1.0, 1.0]:
		var mid := HumanBones.joint("eye_l" if side < 0.0 else "eye_r")
		var bone := HumanBones.id("eye_l" if side < 0.0 else "eye_r")
		var first := v.size()
		for r in RINGS + 1:
			var a := PI * 0.60 * pow(r / float(RINGS), 1.2)
			var clear := CORNEA_AT * cos(a) + sqrt(maxf(CORNEA * CORNEA - pow(CORNEA_AT * sin(a), 2.0), 0.0))
			var k := smoothstep(-0.12, 0.12, clear - BALL)
			var far := lerpf(BALL, clear, k)
			for s in SEGS:
				var b := TAU * s / SEGS
				var d := Vector3(sin(a) * cos(b), sin(a) * sin(b), -cos(a))
				v.append(mid + d * far * 0.001)
				n.append(d.lerp((d * far + Vector3(0, 0, CORNEA_AT)).normalized(), k).normalized())
				at.append_array([d.x * far, d.y * far, d.z * far, side])
				bones.append_array([bone, 0, 0, 0])
				weights.append_array([1.0, 0.0, 0.0, 0.0])
		for r in RINGS:
			for s in SEGS:
				var p := first + r * SEGS + s
				var q := first + r * SEGS + (s + 1) % SEGS
				ids.append_array([p, p + SEGS, q, q, p + SEGS, q + SEGS])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_CUSTOM0] = at
	a[Mesh.ARRAY_BONES] = bones
	a[Mesh.ARRAY_WEIGHTS] = weights
	a[Mesh.ARRAY_INDEX] = ids
	return a
