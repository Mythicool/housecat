class_name GoldenTap
extends Node3D
## The kitchen tap runs golden, for five seconds, for one cat. Origin: the mouth of the spout. It goes away by itself.

const LONG := 5.0
var _t := 0.0
var _light := OmniLight3D.new()
var _stream := MeshInstance3D.new()
var _mat := ShaderMaterial.new()
var _dust: GPUParticles3D

const CODE := "shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, shadows_disabled;
uniform float on = 1.0;
varying vec3 at;
void vertex() { at = VERTEX; VERTEX.xz *= 1.0 + 0.16 * sin(VERTEX.y * 90.0 + TIME * 22.0); }
void fragment() {
	float edge = pow(clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 0.7);
	float run = 0.65 + 0.35 * sin(at.y * 130.0 + TIME * 34.0 + 3.0 * sin(at.y * 37.0));
	ALBEDO = mix(vec3(1.0, 0.42, 0.04), vec3(1.0, 0.86, 0.45), run * edge) * (0.55 + 0.9 * edge);
	ALPHA = on * (0.55 + 0.45 * edge);
}"


func _ready() -> void:
	name = "GoldenTap"
	var c := CylinderMesh.new()
	c.top_radius = 0.0092
	c.bottom_radius = 0.0075
	c.height = 0.205
	c.radial_segments = 14
	c.rings = 24
	var s := Shader.new()
	s.code = CODE
	_mat.shader = s
	_stream.mesh = c
	_stream.material_override = _mat
	_stream.position.y = -0.1035
	_stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_stream)
	_light.light_color = Color(1.0, 0.72, 0.28)
	_light.omni_range = 2.2
	_light.light_energy = 0.0
	_light.shadow_enabled = false
	_light.position = Vector3(0.0, -0.05, 0.16)
	add_child(_light)
	_dust = GPUParticles3D.new()
	_dust.amount = 70
	_dust.lifetime = 1.5
	_dust.visibility_aabb = AABB(Vector3(-0.8, -0.8, -0.8), Vector3(1.6, 1.6, 1.6))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.05
	m.direction = Vector3.UP
	m.spread = 70.0
	m.initial_velocity_min = 0.10
	m.initial_velocity_max = 0.50
	m.gravity = Vector3(0.0, -0.35, 0.0)
	m.scale_min = 0.4
	m.scale_max = 1.2
	_dust.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.0075, 0.0075)
	var w := StandardMaterial3D.new()
	w.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	w.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	w.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	w.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	w.albedo_color = Color(1.0, 0.74, 0.30, 0.9)
	q.material = w
	_dust.draw_pass_1 = q
	_dust.position.y = -0.16
	add_child(_dust)
	Sfx.play(&"bell_found", global_position, -4.0)


func _process(dt: float) -> void:
	_t += dt
	var on := smoothstep(0.0, 0.35, _t) * smoothstep(LONG, LONG - 0.9, _t)
	_mat.set_shader_parameter("on", on)
	_light.light_energy = 0.85 * on * (0.92 + 0.08 * sin(_t * 17.0))
	_dust.emitting = _t < LONG - 1.4
	if _t > LONG + 0.8: queue_free()
