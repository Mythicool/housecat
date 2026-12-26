extends RefCounted
## Balls of flock that hang in the fur of a dusty cat, most of them where they really hang: on the brows, the cheeks, the back, the elbows, and one on the tail that nobody has told it about.

## [bone, middle in the rest pose, how far they are spread, how many, the biggest radius]
const PLACES := [
	["head", Vector3(0.0, 0.332, -0.222), Vector3(0.030, 0.006, 0.016), 5, 0.0085], ["head", Vector3(0.036, 0.276, -0.226), Vector3(0.005, 0.010, 0.012), 3, 0.0070], ["head", Vector3(-0.036, 0.280, -0.226), Vector3(0.005, 0.010, 0.012), 2, 0.0080],
	["chest", Vector3(0.0, 0.258, -0.060), Vector3(0.034, 0.006, 0.040), 8, 0.0105], ["spine2", Vector3(0.0, 0.262, 0.040), Vector3(0.036, 0.006, 0.050), 8, 0.0110], ["hips", Vector3(0.0, 0.250, 0.125), Vector3(0.038, 0.008, 0.034), 6, 0.0105],
	["forearm_l", Vector3(-0.040, 0.085, -0.073), Vector3(0.010, 0.026, 0.012), 3, 0.0075], ["forearm_r", Vector3(0.040, 0.085, -0.073), Vector3(0.010, 0.026, 0.012), 3, 0.0075],
	["hock_l", Vector3(-0.040, 0.060, 0.135), Vector3(0.010, 0.022, 0.012), 3, 0.0080], ["hock_r", Vector3(0.040, 0.060, 0.135), Vector3(0.010, 0.022, 0.012), 3, 0.0080], ["tail6", Vector3(0.0, 0.178, 0.336), Vector3(0.006, 0.006, 0.010), 1, 0.0170]]
const LAYERS := 5

var _on: Array[Node3D] = []
var _of: CatBody
var _mat: ShaderMaterial
var _shown := -1.0


func show(b: CatBody, coat: float) -> void:
	var much := smoothstep(0.30, 1.0, coat)
	if is_equal_approx(much, _shown) and _of == b: return
	if _of != b:
		if much <= 0.0: return
		_make(b)
	_shown = much
	for n in _on: if is_instance_valid(n): n.visible = much > 0.01
	_mat.set_shader_parameter("grown", much)


func _make(b: CatBody) -> void:
	_of = b
	_on.clear()
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/under/dust_lint.gdshader")
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for l: Array in PLACES:
		var hold := BoneAttachment3D.new()
		hold.name = "Lint"
		b.skel.add_child(hold)
		hold.bone_name = l[0]
		var i := MeshInstance3D.new()
		i.mesh = _balls(rng, l[1] - CatBodyBones.joint(l[0]), l[2], l[3], l[4])
		i.material_override = _mat
		i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		i.layers = b.skin.layers
		hold.add_child(i)
		_on.append(hold)


static func _balls(rng: RandomNumberGenerator, middle: Vector3, wide: Vector3, count: int, most: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 14
	ball.rings = 7
	var a := ball.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var base := 0
	for k in count:
		var at := middle + Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * wide
		var r := most * rng.randf_range(0.55, 1.0)
		var form := Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU).scaled_local(Vector3(1.3, 0.75, 1.0))
		var some := rng.randf()
		var tone := rng.randf()
		for l in LAYERS:
			var out := l / float(LAYERS - 1)
			for i in v.size():
				st.set_color(Color(out, some, tone))
				st.set_normal(form * n[i])
				st.add_vertex(at + form * v[i] * r * lerpf(0.45, 1.0, out))
			for i: int in a[Mesh.ARRAY_INDEX]: st.add_index(base + i)
			base += v.size()
	return st.commit()
