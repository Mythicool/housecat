shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
// The thread of the giant ball of yarn, see welcome/thread.gd. Three strands of soft wool, twisted, with single hairs that stand off. points: row 0 the places, row 1 which way is up there.
#include "res://shaders/under/cave.gdshaderinc"
uniform sampler2D points : filter_nearest, repeat_disable, hint_default_black;
uniform vec4 dye : source_color = vec4(0.62, 0.09, 0.10, 1.0);
uniform float count = 0.0;
uniform float thick = 0.0185;
uniform float step_ = 0.08;
varying vec3 at_world;
varying vec3 out_world;
varying vec2 where;          // metres along it, and the turn 0..1

vec3 point_of(float i) { return texelFetch(points, ivec2(int(clamp(i, 0.0, count - 1.0)), 0), 0).xyz; }

vec3 line_at(float i) {
	float a = floor(i), t = i - a;
	vec3 p0 = point_of(a - 1.0), p1 = point_of(a), p2 = point_of(a + 1.0), p3 = point_of(a + 2.0);
	return 0.5 * (2.0 * p1 + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t + (3.0 * p1 - p0 - 3.0 * p2 + p3) * t * t * t);
}

void vertex() {
	float i = min(UV.x, max(count - 1.0, 0.0));
	vec3 mid = line_at(i), t = line_at(min(i + 0.2, count - 1.0)) - line_at(max(i - 0.2, 0.0));
	t = dot(t, t) > 1e-8 ? normalize(t) : vec3(1.0, 0.0, 0.0);
	vec3 up = mix(texelFetch(points, ivec2(int(i), 1), 0).xyz, texelFetch(points, ivec2(int(min(i + 1.0, count - 1.0)), 1), 0).xyz, fract(i));
	up = normalize(up - t * dot(up, t) + vec3(0.0, 1e-5, 0.0));
	vec3 side = cross(t, up);
	float a = UV.y * TAU;
	where = vec2(i * step_, UV.y);
	float ply = 0.5 + 0.5 * cos(3.0 * (a - where.x * 52.0));
	float ends = smoothstep(0.0, 1.0, i + 0.25) * step(UV.x, count - 0.99);
	vec3 o = up * cos(a) + side * sin(a);
	at_world = mid + o * thick * (0.84 + 0.20 * sqrt(ply)) * ends;
	out_world = o;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at_world, 1.0)).xyz;
	NORMAL = o;
	TANGENT = t;
	BINORMAL = cross(o, t);
}

float bit(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	float a = where.y * TAU, turn = a - where.x * 52.0;
	float strand = 3.0 * turn / TAU, in_it = abs(fract(strand) - 0.5) * 2.0;          // 0 in the middle of a strand, 1 between two
	float clear = 1.0 - smoothstep(0.25, 0.9, fwidth(strand));
	// the hairs of a strand turn the other way
	vec2 q = vec2(strand * 7.0 + where.x * 240.0, where.x * 95.0);
	float near = 1.0 - smoothstep(0.3, 1.0, fwidth(q.x));
	float hair = mix(0.5, bit(floor(vec2(q.x, q.y + bit(vec2(floor(q.x), 3.0)) * 7.0))), near);
	float groove = in_it * in_it * in_it * clear;
	vec3 n = normalize(out_world);
	vec3 along = normalize(cross(n, vec3(0.31, 0.2, 0.93)));
	n = normalize(n + along * (fract(strand) - 0.5) * 1.1 * clear + (hair - 0.5) * 0.35 * cross(n, along));
	vec3 v = normalize(CAMERA_POSITION_WORLD - at_world);
	float rim = pow(1.0 - clamp(dot(normalize(out_world), v), 0.0, 1.0), 2.2);
	vec3 c = dye.rgb * mix(1.12, 0.34, groove) * mix(0.80, 1.18, hair);
	c = mix(c, dye.rgb * 1.7 + 0.05, rim * 0.55);          // a cloud of single hairs around it
	c = mix(c, vec3(0.23, 0.20, 0.17), 0.22 * smoothstep(0.5, 1.0, out_world.y) * hair);
	ALBEDO = c;
	NORMAL = normalize(mat3(VIEW_MATRIX) * n);
	ROUGHNESS = 1.0;
	IRRADIANCE = vec4(cave_light(at_world, n) * mix(0.35, 1.0, smoothstep(-0.9, 0.1, out_world.y)), 1.0);          // it lies on something
	RADIANCE = vec4(0.0, 0.0, 0.0, 1.0);
}
