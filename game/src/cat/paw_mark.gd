class_name PawMark
extends MeshInstance3D
## The soft paw print on the place where the next jump ends. Seen from above it lies on the surface.
## Seen from below it stands up at the edge, because a print on top of a high counter could not be seen from the floor.

const SIZE := 0.095
const LOOK := "shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, skip_vertex_transform, blend_mix$MORE;
uniform float shown = 0.0;
float pad(vec2 p, vec2 at, vec2 r) { p = (p - at) / r; return (length(p) - 1.0) * min(r.x, r.y); }
void vertex() {
	// a little closer to the eye along the line of sight: soft cushions with folds cannot cover it, and on screen it stays at its place
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX *= 1.0 - 0.02 / max(length(VERTEX), 0.05);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = pad(p, vec2(0.0, 0.30), vec2(0.40, 0.30));
	d = min(d, pad(p, vec2(-0.20, 0.42), vec2(0.22, 0.20)));
	d = min(d, pad(p, vec2(0.20, 0.42), vec2(0.22, 0.20)));
	d = min(d, pad(p, vec2(-0.56, -0.10), vec2(0.15, 0.20)));
	d = min(d, pad(p, vec2(0.56, -0.10), vec2(0.15, 0.20)));
	d = min(d, pad(p, vec2(-0.21, -0.42), vec2(0.16, 0.22)));
	d = min(d, pad(p, vec2(0.21, -0.42), vec2(0.16, 0.22)));
	float w = max(fwidth(d), 0.02);
	float print = smoothstep(w, -w, d);
	float rim = exp(-max(d, 0.0) * 9.0) * 0.30 * smoothstep(1.0, 0.7, length(p)) * (1.0 - print);       // a dark breath around it, so it shows on white too
	ALBEDO = mix(vec3(0.10, 0.07, 0.05), vec3(1.0, 0.93, 0.80), print);
	ALPHA = (print * 0.7 + rim) * shown;
}"

var cat: Cat
var _shown := 0.0
var _mat := ShaderMaterial.new()
var _through := ShaderMaterial.new()     ## the same, very faint and in front of everything, because the cat itself often stands before the mark


func _init(of: Cat) -> void:
	name = "PawMark"
	cat = of
	var m := PlaneMesh.new()
	m.size = Vector2.ONE * SIZE
	mesh = m
	var s := Shader.new()
	s.code = LOOK.replace("$MORE", "")
	_mat.shader = s
	var f := Shader.new()
	f.code = LOOK.replace("$MORE", ", depth_test_disabled")
	_through.shader = f
	_mat.next_pass = _through
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	visible = false
	process_priority = 11


func _process(dt: float) -> void:
	var s := cat.finder.spot
	var on := s != null and not s.is_floor() and cat.listening() and World.cam != null
	_shown = move_toward(_shown, 1.0 if on else 0.0, dt * (5.0 if on else 8.0))
	visible = _shown > 0.01
	_mat.set_shader_parameter(&"shown", _shown)
	_through.set_shader_parameter(&"shown", _shown * 0.3)
	if not on: return
	var to := _place(s)
	if _shown < 0.3 or global_position.distance_to(to.origin) > 0.5: global_transform = to
	else: global_transform = global_transform.interpolate_with(to, 1.0 - exp(-18.0 * dt))


func _place(s: CatFinder.Spot) -> Transform3D:
	var at := s.now()
	var eye := World.cam.global_position
	var far := eye.distance_to(at)
	var size := clampf(far * 0.55, 0.9, 1.7)
	if s.kind == &"cling": return Transform3D(CatLeap.on_wall(s.normal).scaled(Vector3.ONE * size), at + s.normal * 0.008)
	var toes := Vector3(-sin(s.yaw), 0.0, -cos(s.yaw))
	var flat := Basis(toes.cross(Vector3.UP), Vector3.UP, -toes)
	var out := Vector3(eye.x - at.x, 0.0, eye.z - at.z).normalized()
	var up_n := (out + Vector3.UP * 0.35).normalized()
	var up_y := (Vector3.UP - up_n * up_n.y).normalized()
	var upright := Basis(up_y.cross(up_n), up_n, -up_y)
	var above := smoothstep(0.0, 0.16, (eye.y - at.y) / maxf(far, 0.1))
	var edge := at + out * (CatFinder.INSET - 0.02) + Vector3.UP * (SIZE * 0.42 * size)
	return Transform3D(upright.slerp(flat, above).scaled(Vector3.ONE * size), edge.lerp(at + Vector3.UP * 0.006, above))
