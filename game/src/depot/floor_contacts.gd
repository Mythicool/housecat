extends MultiMeshInstance3D
## One draw per machine or group of boxes. Sizes are the actual contact
## areas in metres. All transforms live at the hall floor, in world space.

func setup(count: int) -> void:
	name = "FloorContacts"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/depot/floor_contacts.gdshader")
	plane.material = mat
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = plane
	multimesh.instance_count = count


func put(i: int, at: Vector3, size: Vector2, feather: float, circular := false) -> void:
	var extent := size + Vector2.ONE * (feather * 2.0)
	var basis := Basis.from_scale(Vector3(extent.x, 1.0, extent.y))
	var p := Vector3(at.x, 0.001, at.z)
	multimesh.set_instance_transform(i, Transform3D(basis, p))
	multimesh.set_instance_custom_data(i, Color(size.x * 0.5, size.y * 0.5, feather, float(circular)))


func lift(i: int) -> void:
	# A tipped stack can later be rebuilt elsewhere. Leave no print behind.
	multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(0, -1, 0)))
