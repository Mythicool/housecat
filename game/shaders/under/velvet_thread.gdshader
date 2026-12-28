shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
// The thread of the giant ball of yarn, see welcome/thread.gd. Three strands of soft wool, twisted, with single hairs that stand off. points: row 0 the places, row 1 which way is up there.
#include "res://shaders/under/cave.gdshaderinc"
#include "res://shaders/under/velvet_shape.gdshaderinc"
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

// The physics points rest on a plane. Use the same softened fold profile
// as the cushion mesh, only while the thread lies on the cushion.
float drape(vec3 p) {
	vec2 edge = VELVET_HALF - abs(p.xz - VELVET_MID);
	float low = 2.4 + 0.012 + thick * 0.6;
	float on_top = smoothstep(0.11, 0.38, min(edge.x, edge.y))
		* (1.0 - smoothstep(0.004, 0.095, abs(p.y - low)));
	// On the east shoulder the control points already follow the roll.
	on_top *= 1.0 - smoothstep(25.04, 25.18, p.x);
	if (on_top <= 0.0) return 0.0;
	vec4 cloth = velvet_cut(p.xz, 0.07);
	float level = max(cloth.x, -0.042 - 0.04 * smoothstep(0.02, 0.09, cloth.z));
	return (level + 2.4 + thick * 0.86 - low) * on_top;
}

void vertex() {
	// Keep the first collapsed ring after the last point as an end cap.
	// All later rings have zero area, including in shadow passes.
	if (UV.x > count - 0.5 || count < 2.0) {
		at_world = count < 2.0 ? vec3(0.0) : point_of(count - 1.0);
		out_world = vec3(0.0, 1.0, 0.0);
		where = vec2(0.0);
		VERTEX = (inverse(MODEL_MATRIX) * vec4(at_world, 1.0)).xyz;
		NORMAL = out_world;
		TANGENT = vec3(1.0, 0.0, 0.0);
		BINORMAL = vec3(0.0, 0.0, -1.0);
	} else {
		float i = clamp(UV.x, 0.0, max(count - 1.0, 0.0));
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
		vec3 offset = o * thick * (0.84 + 0.20 * sqrt(ply)) * ends;
		if (UV2.y < -0.5) {
			float u = -UV2.y - 1.0;
			float angle = UV2.x * TAU + UV.x * step_ * 42.0 + 0.52 * sin(7.3 * u + UV2.x * 4.0);
			vec3 spread = up * cos(angle) + side * sin(angle);
			mid += spread * thick * (0.38 + 0.30 * u * u);
			offset = o * thick * 0.43 * (1.0 - 0.42 * smoothstep(0.44, 0.90, u))
				* (1.0 - smoothstep(0.89, 1.0, u));
		} else if (UV2.y > 0.0) {
			vec3 eye = normalize(CAMERA_POSITION_WORLD - mid);
			vec3 width = normalize(cross(t, eye) + vec3(0.0, 0.00001, 0.0));
			offset = (o * thick * UV2.y + width * 0.00069 * UV2.x) * step(UV.x, count - 0.99);
			o = normalize(eye + o * 0.65);
		}
		mid += t * min(0.0, UV.x) * step_;
		mid.y += drape(mid);
		at_world = mid + offset;
		out_world = o;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(at_world, 1.0)).xyz;
		NORMAL = o;
		TANGENT = t;
		BINORMAL = cross(o, t);
	}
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
