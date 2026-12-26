class_name SnowTracks
extends MultiMeshInstance3D
## The trail of Maple round the house. It stays for some minutes, so whoever looks out of a window sees that somebody was there. The oldest print is used again.

const MOST := 420

var count := 0
var _side := 1.0


func _init() -> void:
	name = "SnowTracks"
	var q := PlaneMesh.new()
	q.size = Vector2(0.047, 0.053)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = MOST
	mm.custom_aabb = AABB(Vector3(-14, -1.4, -14), Vector3(28, 3.4, 30))
	for i in MOST: mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.DOWN * 3.0))
	multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/props/print.gdshader")
	m.set_shader_parameter("life", 420.0)
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## One print a little beside the line. A cat puts its hind paw into the print of the front paw, so one is enough.
func step(at: Vector3, yaw: float) -> void:
	_side = -_side
	var x := Basis(Vector3.UP, yaw)
	var p := at + x.x * 0.021 * _side
	var g: Garden = World.house.garden
	p.y = g.snow_level(p.x, p.z)
	if absf(p.y - at.y) > 0.12: return               # on a fence or on a window box
	const E := 0.05
	var up := Vector3(g.snow_level(p.x - E, p.z) - g.snow_level(p.x + E, p.z), E * 2.0, g.snow_level(p.x, p.z - E) - g.snow_level(p.x, p.z + E)).normalized()
	var n := count % MOST
	count += 1
	multimesh.set_instance_transform(n, Transform3D(Basis(Quaternion(Vector3.UP, up)) * x, p + up * 0.003))
	multimesh.set_instance_custom_data(n, Color(0.14, 0.23, 0.34, World._time))
	multimesh.set_instance_color(n, Color(1, 1, 1, 0.5))
