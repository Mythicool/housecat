extends RefCounted
## Title-only oak table. Origin at the corner of the top nearest the cat.

static func build(parent: Node3D) -> MeshInstance3D:
	var k := Kit.new()
	var wood := Mats.of("oak", Color(0.94, 0.78, 0.63))
	var dark := Mats.of("oak", Color(0.63, 0.45, 0.32))
	k.slab(Vector3(0.84, 0.026, 0.46), 0.016, Vector3(0.42, -0.013, 0.23), wood, 0.003)
	k.box(Vector3(0.79, 0.012, 0.415), Vector3(0.42, -0.032, 0.23), dark, 0.002)
	for x: float in [0.038, 0.802]:
		for z: float in [0.037, 0.423]:
			k.box(Vector3(0.035, 0.076, 0.035), Vector3(x, -0.066, z), wood, 0.003)
	k.box(Vector3(0.79, 0.009, 0.41), Vector3(0.42, -0.088, 0.23), dark, 0.002)
	var red := Mats.of("linen", Color(0.54, 0.16, 0.095))
	var gold := Mats.of("brass", Color(0.93, 0.77, 0.45))
	var paper := Mats.of("paper", Color(0.94, 0.81, 0.66))
	var book := Kit.put(0.315, 0.0, 0.296, 6)
	_book(k, book, red, gold, paper)
	_book(k, Kit.put(0.199, -0.083, 0.111, -7), red, gold, paper)
	var bowl := book * Kit.put(0.006, 0.028, 0)
	k.lathe([[0, 0], [0.039, 0], [0.056, 0.01], [0.073, 0.028], [0.076, 0.043],
			[0.073, 0.044], [0.068, 0.029], [0.050, 0.013], [0.031, 0.006], [0, 0.006]], bowl, dark, 0.002, 48)
	k.build(parent, "Oak")

	# A narrow pool of occlusion around the moving foot, clipped at the front bevel.
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/ui/title_contact.gdshader")
	var plane := PlaneMesh.new()
	plane.size = Vector2(0.15, 0.15)
	plane.material = mat
	var shadow := MeshInstance3D.new()
	shadow.mesh = plane
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(shadow)
	return shadow


static func _book(k: Kit, at: Transform3D, red: Material, gold: Material, paper: Material) -> void:
	for y: float in [0.001, 0.027]:
		k.box(Vector3(0.214, 0.002, 0.146), at * Kit.put(0, y, 0), red, 0.0007)
	k.box(Vector3(0.208, 0.024, 0.139), at * Kit.put(0, 0.014, 0.001), paper, 0.001)
	k.box(Vector3(0.214, 0.028, 0.006), at * Kit.put(0, 0.014, -0.071), red, 0.002)
	for x: float in [-0.093, -0.087, 0.087, 0.093]:
		k.box(Vector3(0.0016, 0.024, 0.0005), at * Kit.put(x, 0.014, -0.074), gold, 0.0)
	for x: float in [-0.059, 0.0, 0.059]:
		for j in 4:
			k.box(Vector3(0.001, 0.018, 0.0005), at * Kit.put(x, 0.014, -0.074, 0, 0, j * 45.0), gold, 0.0)
