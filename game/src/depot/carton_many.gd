extends MultiMeshInstance3D
## Hundreds of cartons of one size in one draw, see Carton.many. No bodies.

const Shape := preload("res://src/depot/carton_shape.gd")
const ALL := AABB(Vector3(-58.5, -0.5, -22.0), Vector3(38.1, 14.5, 48.0))          ## the whole hall: a box that follows hundreds of moving things would cost more than it saves


func setup(size: Vector3, count: int) -> void:
	var s := Shape.Sheets.new()
	s.round_by = 0.005
	var p := {"tape": true, "hole": false, "label": &"none", "wet": 0.0, "worn": 0.0}
	s.dent = Shape.Dents.new(size, 3, 0.25)
	var h := size * 0.5
	for f: Array in [[Vector3.RIGHT, Vector3.UP, 0], [Vector3.LEFT, Vector3.UP, 0], [Vector3.FORWARD, Vector3.UP, 1], [Vector3.BACK, Vector3.UP, 1], [Vector3.RIGHT, Vector3.FORWARD, 2], [Vector3.RIGHT, Vector3.BACK, 3]]:
		var right: Vector3 = f[0]
		var up: Vector3 = f[1]
		var out := right.cross(up)
		var wide := Vector2(absf(right.dot(size)), absf(up.dot(size)))
		s.face(Vector3(0, h.y, 0) + out * absf(out.dot(h)), right * wide.x, up * wide.y, Shape.code(wide, f[2], p))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = s.v
	a[Mesh.ARRAY_NORMAL] = s.n
	a[Mesh.ARRAY_TANGENT] = s.t.to_byte_array().to_float32_array()
	a[Mesh.ARRAY_TEX_UV] = s.uv
	a[Mesh.ARRAY_INDEX] = PackedInt32Array(Array(s.tri.to_byte_array().to_float32_array()))
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var look := Shape.board("carton_many").duplicate() as ShaderMaterial
	look.set_shader_parameter("whole", size)
	m.surface_set_material(0, look)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = m
	multimesh.instance_count = count
	multimesh.custom_aabb = ALL
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	for i in count: hide_one(i)

## Moving it later: move_one, which costs less.
func set_one(i: int, at: Transform3D, o := {}) -> void:
	var p := Shape.full(o)
	multimesh.set_instance_transform(i, at)
	multimesh.set_instance_color(i, p.tint)
	multimesh.set_instance_custom_data(i, Color(p.seed, p.worn, p.wet, int(p.tape) + 2 * int(p.hole) + 4 * Shape.LABELS.find(p.label)))


func move_one(i: int, at: Transform3D) -> void: multimesh.set_instance_transform(i, at)


func hide_one(i: int) -> void: multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -2, 0) + ALL.get_center()))
