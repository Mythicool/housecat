extends RefCounted
## Balls of flock that hang in the fur of a dusty cat, most of them where they really hang: on the brows, the cheeks, the back, the elbows, and one on the tail that nobody has told it about.
## They have 24,300 points. prepare() works them out on another core while the place is built, hang() puts them into the fur behind shut eyes, show() only grows them.

## [bone, a place on the skin in the rest pose, the way out of the fur, how many, the biggest radius]
const PLACES := [
	["head", Vector3(-0.004, 0.312, -0.206), Vector3.UP, 3, 0.0085], ["head", Vector3(0.037, 0.272, -0.229), Vector3(0.88, -0.19, -0.42), 2, 0.0070], ["head", Vector3(-0.040, 0.274, -0.223), Vector3(-0.97, 0.0, -0.21), 2, 0.0075],
	["chest", Vector3(0.015, 0.254, -0.086), Vector3(0.07, 0.98, 0.15), 3, 0.0105], ["chest", Vector3(-0.031, 0.239, -0.058), Vector3(-0.55, 0.77, 0.31), 3, 0.0090], ["spine2", Vector3(0.004, 0.236, -0.002), Vector3.UP, 3, 0.0100],
	["spine2", Vector3(0.032, 0.222, 0.032), Vector3(0.71, 0.70, 0.0), 3, 0.0110], ["spine2", Vector3(-0.016, 0.235, 0.065), Vector3(-0.36, 0.93, -0.10), 2, 0.0120], ["hips", Vector3(0.004, 0.243, 0.110), Vector3.UP, 3, 0.0110],
	["hips", Vector3(0.051, 0.219, 0.121), Vector3(0.89, 0.42, -0.15), 3, 0.0095], ["forearm_r", Vector3(0.052, 0.093, -0.077), Vector3(0.93, -0.18, -0.32), 2, 0.0080], ["forearm_l", Vector3(-0.048, 0.076, -0.077), Vector3(-0.88, -0.34, -0.33), 2, 0.0080],
	["hock_r", Vector3(0.046, 0.070, 0.141), Vector3(0.98, -0.14, -0.13), 2, 0.0080], ["hock_l", Vector3(-0.044, 0.064, 0.138), Vector3(-0.83, -0.25, -0.49), 2, 0.0080], ["tail6", Vector3(0.001, 0.185, 0.331), Vector3.UP, 1, 0.0165]]
const FUR := 0.007               ## metres above the skin
const SPREAD := 0.014
const LAYERS := 5

var _on: Array[Node3D] = []
var _of: CatBody
var _mat: ShaderMaterial
var _shown := -1.0
var _meshes: Array[ArrayMesh] = []             ## one for each of PLACES


## Any thread.
func prepare() -> void:
	if not _meshes.is_empty(): return
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var ball := _ball()
	var made: Array[ArrayMesh] = []
	for l: Array in PLACES: made.append(_balls(ball, rng, (l[1] as Vector3) + (l[2] as Vector3) * FUR - CatBodyBones.joint(l[0]), l[2], l[3], l[4]))
	_meshes = made


func hang(b: CatBody) -> void:
	if _of != b: _make(b)
	_grow(0.0)


func show(b: CatBody, coat: float) -> void:
	var much := smoothstep(0.30, 1.0, coat)
	if is_equal_approx(much, _shown) and _of == b: return
	if _of != b:
		if much <= 0.0: return
		_make(b)
	_grow(much)


func _grow(much: float) -> void:
	_shown = much
	for n in _on: if is_instance_valid(n): n.visible = much > 0.01
	_mat.set_shader_parameter("grown", much)


func _make(b: CatBody) -> void:
	prepare()
	_of = b
	_on.clear()
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/under/dust_lint.gdshader")
	for k in PLACES.size():
		var hold := BoneAttachment3D.new()
		hold.name = "Lint"
		b.skel.add_child(hold)
		hold.bone_name = PLACES[k][0]
		var i := MeshInstance3D.new()
		i.mesh = _meshes[k]
		i.material_override = _mat
		i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		i.layers = b.skin.layers
		hold.add_child(i)
		_on.append(hold)


## The points and triangles of a round ball. The engine has one too, but it would have to be read back from the card.
static func _ball() -> Array:
	const ROUND := 14
	const RINGS := 8
	var v := PackedVector3Array()
	var tri := PackedInt32Array()
	for j in RINGS + 1:
		for i in ROUND + 1:
			var wide := sin(PI * j / RINGS)
			v.append(Vector3(sin(TAU * i / ROUND) * wide, cos(PI * j / RINGS), cos(TAU * i / ROUND) * wide))
			if i == 0 or j == 0: continue
			var here := j * (ROUND + 1) + i
			var above := here - ROUND - 1
			tri.append_array([above - 1, above, here - 1, above, here, here - 1])
	return [v, tri]


static func _balls(ball: Array, rng: RandomNumberGenerator, middle: Vector3, out_of: Vector3, count: int, most: float) -> ArrayMesh:
	var v: PackedVector3Array = ball[0]
	var tri: PackedInt32Array = ball[1]
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for k in count:
		var aside := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * SPREAD * (0.0 if k == 0 else 1.0)
		var at := middle + aside - out_of * aside.dot(out_of)
		var r := most * rng.randf_range(0.55, 1.0)
		var form := Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU).scaled_local(Vector3(1.3, 0.75, 1.0))
		var some := rng.randf()
		var tone := rng.randf()
		for l in LAYERS:
			var out := l / float(LAYERS - 1)
			var base := points.size()
			points.append_array(Transform3D(form * (r * lerpf(0.45, 1.0, out)), at) * v)
			normals.append_array(Transform3D(form, Vector3.ZERO) * v)          # of a round ball the way out is the point itself
			var tint := PackedColorArray()
			tint.resize(v.size())
			tint.fill(Color(out, some, tone))
			colors.append_array(tint)
			for i in tri: indices.append(base + i)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = points
	a[Mesh.ARRAY_NORMAL] = normals
	a[Mesh.ARRAY_COLOR] = colors
	a[Mesh.ARRAY_INDEX] = indices
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m
