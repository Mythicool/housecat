extends RefCounted
## Eight machines share their sheet metal, contact shadows, headlamps and laser spots.

const Steel := preload("res://src/depot/steel.gd")
const Motor := preload("res://src/depot/movers/motor.gd")
var shell: MultiMesh
var dots: MultiMesh
var shadow: MultiMesh
var wheels: MultiMesh
var _case: ArrayMesh
var _wheel: ArrayMesh


func make(depot: Node3D, parent: Node3D, fleet: Array) -> void:
	var enamel := Steel.paint(Color.WHITE, 0.66)
	var metal := Steel.bare(0.5)
	var rubber := Steel.rubber()
	var red := Steel.screen(Color("ff2314"), 8.0)
	var amber := Steel.screen(Color("ffae43"), 3.2)
	await depot.aside(func() -> void:
		_case = _chassis(enamel, metal, rubber, red, amber)
		_wheel = _tyre(enamel, metal, rubber))
	shell = _batch(parent, "Automata", _case, fleet.size(), true)
	wheels = _batch(parent, "Tyres", _wheel, fleet.size() * 4)
	shadow = _batch(parent, "RunningLights", _plane(Vector2(1.42, 1.75), false), fleet.size())
	dots = _batch(parent, "Spots", _plane(Vector2(0.35, 0.35), true), fleet.size())
	for m: Motor in fleet:
		var tag := Steel.sign(m, "%02d" % (m.number + 1), Kit.put(0.192, 0.181, -0.431, 180, 0, m.number % 3 - 1), Vector2(0.136, 0.081), Color("231d19"), Color("f6d878"))
		tag.name = "FleetNumber"
	await depot.breath()


func show(m: Motor) -> void:
	var t := m.transform
	shell.set_instance_transform(m.number, t)
	shadow.set_instance_transform(m.number, t.translated(Vector3.UP * 0.003))
	dots.set_instance_transform(m.number, m.dot.transform)
	for j in 4:
		var s := -1.0 if j < 2 else 1.0
		var axle := Vector3(0.305 * s, 0.076, 0.25 if j % 2 else -0.25)
		var rot := Basis(Vector3.RIGHT, -m.odometer / 0.076) * Basis(Vector3.BACK, -PI * 0.5 * s)
		wheels.set_instance_transform(4 * m.number + j, t * Transform3D(rot, axle))


static func _batch(parent: Node3D, label: String, mesh: Mesh, count: int, cast := false) -> MultiMesh:
	var look := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	look.name = label
	look.multimesh = mm
	look.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	if not cast: look.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(look)
	return mm


static func _plane(size: Vector2, laser: bool) -> Mesh:
	var mesh := PlaneMesh.new()
	var surface := ShaderMaterial.new()
	surface.shader = preload("res://shaders/depot/mover_glow.gdshader")
	surface.set_shader_parameter("laser", laser)
	mesh.size = size
	mesh.material = surface
	return mesh


static func _chassis(enamel: Material, metal: Material, rubber: Material, red: Material, amber: Material) -> ArrayMesh:
	var k := Kit.new()
	k.slab(Vector3(0.525, 0.112, 0.76), 0.089, Vector3(0, 0.105, 0), rubber, 0.008)
	k.slab(Vector3(0.694, 0.062, 0.893), 0.10, Vector3(0, 0.132, 0), rubber, 0.007)
	k.tint = Steel.ORANGE
	k.slab(Vector3(0.678, 0.105, 0.858), 0.085, Vector3(0, 0.199, 0), enamel, 0.009)
	k.tint = Color("a8440a")
	k.slab(Vector3(0.667, 0.006, 0.856), 0.086, Vector3(0, 0.169, 0), enamel, 0.002)
	k.tint = Color.WHITE
	# A rubber lifting plate with worn steel runners, a seam and its countersunk screws.
	k.slab(Vector3(0.555, 0.016, 0.60), 0.046, Vector3(0, 0.258, 0), rubber)
	k.slab(Vector3(0.535, 0.012, 0.58), 0.042, Vector3(0, 0.268, 0), metal)
	for j in range(-3, 4):
		k.slab(Vector3(0.055, 0.008, 0.518), 0.012, Vector3(j * 0.073, 0.276, 0), rubber, 0.0015)
	for s: float in [-1, 1]:
		for z: float in [-0.34, 0.34]:
			k.cylinder(0.009, 0.003, Vector3(s * 0.244, 0.251, z), metal)
			k.box(Vector3(0.012, 0.001, 0.002), Kit.put(s * 0.244, 0.254, z, s * 35), rubber, 0.0)
		# Cooling fins, side reflectors and the two warm lamps under the nose.
		for j in 7:
			k.box(Vector3(0.004, 0.038, 0.012), Kit.put(0.339 * s, 0.202, -0.09 + 0.028 * j, 0, 18), rubber, 0.001)
		k.box(Vector3(0.005, 0.024, 0.11), Vector3(s * 0.339, 0.204, 0.24), amber, 0.002)
		k.box(Vector3(0.095, 0.019, 0.024), Vector3(s * 0.21, 0.094, -0.375), amber)
		k.box(Vector3(0.075, 0.024, 0.006), Vector3(s * 0.21, 0.2, 0.429), red)
		k.box(Vector3(0.075, 0.030, 0.007), Vector3(s * 0.21, 0.2, 0.425), rubber)
	# The scanner has a recessed lens and two little alignment marks.
	k.box(Vector3(0.168, 0.076, 0.017), Vector3(0, 0.202, -0.428), rubber, 0.005)
	k.cylinder(0.032, 0.012, Kit.put(0, 0.202, -0.434, 0, -90), metal)
	k.cylinder(0.026, 0.008, Kit.put(0, 0.202, -0.441, 0, -90), rubber)
	k.sphere(Vector3(0.013, 0.013, 0.009), Vector3(0, 0.202, -0.448), red, 12)
	for j in 3:
		k.box(Vector3(0.012, 0.012, 0.005), Vector3(-0.223 + j * 0.022, 0.206, -0.429), amber)
	# Arrow at the nose, visible when the player is sitting on the plate.
	k.tint = Color("fce1a3")
	for s: float in [-1, 1]:
		k.box(Vector3(0.086, 0.001, 0.02), Kit.put(s * 0.031, 0.252, -0.365, -s * 32), enamel, 0.0)
	return k.mesh()


static func _tyre(enamel: Material, metal: Material, rubber: Material) -> ArrayMesh:
	var k := Kit.new()
	k.cylinder(0.076, 0.068, Vector3(0, -0.034, 0), rubber, 0.006)
	k.cylinder(0.046, 0.004, Vector3(0, 0.034, 0), metal)
	k.cylinder(0.022, 0.006, Vector3(0, 0.038, 0), rubber)
	k.tint = Steel.ORANGE
	k.box(Vector3(0.008, 0.001, 0.020), Vector3(0, 0.038, 0.032), enamel, 0.0)
	return k.mesh()
