class_name FurGhost
extends MultiMeshInstance3D
## A tuft of gray fur in the shape of the cat that stood here a moment ago. It hangs in the air, notices it, and sinks.

const HAIRS := 2200
## parts of a cat: middle, half size
const PARTS := [[Vector3(0, 0.165, 0.02), Vector3(0.058, 0.062, 0.155), 0.55], [Vector3(0, 0.235, -0.165), Vector3(0.044, 0.042, 0.050), 0.20], [Vector3(0, 0.235, 0.225), Vector3(0.012, 0.075, 0.030), 0.09],
	[Vector3(0, 0.06, -0.09), Vector3(0.048, 0.055, 0.018), 0.08], [Vector3(0, 0.06, 0.12), Vector3(0.048, 0.055, 0.022), 0.08]]

var _t := 0.0
var _long := 1.0
var _mat := StandardMaterial3D.new()


func _init() -> void:
	name = "FurGhost"
	top_level = true
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	gi_mode = GI_MODE_DISABLED
	var hair := PrismMesh.new()
	hair.size = Vector3(0.0026, 0.030, 0.0012)
	_mat.vertex_color_use_as_albedo = true
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.albedo_color = Color(0.45, 0.45, 0.45)
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_HASH
	hair.material = _mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = hair
	mm.instance_count = HAIRS
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var i := 0
	for p: Array in PARTS:
		for k in ceili(HAIRS * float(p[2])):
			if i >= HAIRS: break
			var n := Vector3(r.randfn(), r.randfn(), r.randfn()).normalized()
			var way := (n + Vector3(r.randfn(), r.randfn() + 0.2, r.randfn() + 0.7) * 0.45).normalized()
			var side := way.cross(Vector3.RIGHT if absf(way.x) < 0.8 else Vector3.UP).normalized()
			var b := Basis(side, way, side.cross(way)) * Basis(Vector3.UP, r.randf() * TAU)
			mm.set_instance_transform(i, Transform3D(b.scaled_local(Vector3.ONE * r.randf_range(0.6, 1.25)), (p[0] as Vector3) + n * (p[1] as Vector3) * r.randf_range(0.55, 1.1)))
			var g := r.randf_range(0.10, 0.30)
			mm.set_instance_color(i, Color(g, g, g * 1.03))
			i += 1
	while i < HAIRS:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO))
		i += 1
	multimesh = mm
	visible = false
	set_process(false)


func show_at(x: Transform3D, seconds: float) -> void:
	global_transform = x.orthonormalized()
	_long = seconds
	_t = 0.0
	visible = true
	set_process(true)
	_process(0.0)


func gone() -> void:
	visible = false
	set_process(false)


func _process(dt: float) -> void:
	_t += dt
	var u := clampf(_t / _long, 0.0, 1.0)
	if u >= 1.0:
		gone()
		return
	var late := smoothstep(0.35, 1.0, u)
	scale = Vector3.ONE * (1.0 + 0.10 * minf(_t * 9.0, 1.0) + 0.25 * late) * Vector3(1, 1.0 - 0.35 * late, 1)
	position.y -= dt * 0.16 * late
	_mat.albedo_color.a = 1.0 - late
