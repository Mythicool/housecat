shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Forty keys on a ring in one mesh. COLOR.a * 255 is the number of the key: it turns around the place where it hangs, a little later or earlier than its neighbours. 255 is the ring itself.
#include "res://shaders/under/cave.gdshaderinc"
uniform sampler2D close_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D close_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 sway = vec3(0.0);           // where the keys want to go, in the space of the ring: length 1 = 57 degrees
uniform float shiver = 0.0;              // radians
uniform float lift = 0.0;                // 0 they hang .. 1 they fall upwards
uniform float clock = 0.0;
const float RING = 1.7;
varying vec3 metal;
varying vec3 place;

float number(float n) { return fract(sin(n * 91.345) * 47453.5453); }

vec2 turned(vec2 p, float a) { return vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a)); }

void vertex() {
	metal = COLOR.rgb;
	float no = floor(COLOR.a * 255.0 + 0.5);
	place = VERTEX;
	if (no < 254.0) {
		float h = number(no), h2 = number(no + 7.0), h3 = number(no + 19.0);
		float phi = no * 6.2831853 / 40.0;
		vec3 out_ = vec3(cos(phi), 0.0, sin(phi)), along = vec3(-sin(phi), 0.0, cos(phi));
		vec3 p = VERTEX - out_ * RING;
		float a = dot(out_, sway) * mix(0.7, 1.35, h) + shiver * sin(clock * mix(6.0, 11.0, h2) + h * 40.0) * mix(0.4, 1.2, h3);
		float b = dot(along, sway) * mix(0.5, 0.9, h2) + shiver * 0.45 * sin(clock * mix(5.0, 9.0, h) + h2 * 40.0);
		a += lift * mix(1.5, 2.6, h) + lift * 0.28 * sin(clock * mix(3.0, 7.0, h3) + h2 * 30.0);
		b = clamp(b, -0.5, 0.5);
		vec3 q = vec3(dot(p, out_), p.y, dot(p, along)), n = vec3(dot(NORMAL, out_), NORMAL.y, dot(NORMAL, along));
		q.xy = turned(q.xy, a);
		n.xy = turned(n.xy, a);
		q.zy = turned(q.zy, b);
		n.zy = turned(n.zy, b);
		VERTEX = out_ * (RING + q.x) + along * q.z + vec3(0.0, q.y, 0.0);
		NORMAL = out_ * n.x + along * n.z + vec3(0.0, n.y, 0.0);
	}
}

void fragment() {
	float light_ = max(metal.r, max(metal.g, metal.b));
	float is_metal = smoothstep(0.09, 0.16, light_);
	vec4 fine = texture(close_map, UV / 0.21), mid = texture(close_map, UV / 0.83 + 0.37);
	vec2 s = texture(close_relief, UV / 0.21).xy - 0.5;
	float tarnish = smoothstep(0.42, 0.74, mid.r * 0.6 + mid.g * 0.5);
	vec3 a = metal * mix(0.80, 1.10, fine.r);
	a = mix(a, a * vec3(0.36, 0.31, 0.27), tarnish * 0.75);
	float up = (mat3(INV_VIEW_MATRIX) * NORMAL).y;
	float dust = smoothstep(0.55, 0.95, up + (fine.g - 0.5) * 0.5) * 0.45;
	a = mix(a, vec3(0.20, 0.175, 0.145), dust);
	ALBEDO = a;
	METALLIC = is_metal * (1.0 - dust);
	ROUGHNESS = clamp(mix(0.26, 0.52, fine.g) + tarnish * 0.24 + dust * 0.4 + (1.0 - is_metal) * 0.12, 0.05, 1.0);
	SPECULAR = 0.5;
	vec3 t = normalize(abs(NORMAL.y) < 0.9 ? cross(NORMAL, vec3(0.0, 1.0, 0.0)) : cross(NORMAL, vec3(1.0, 0.0, 0.0)));
	NORMAL = normalize(NORMAL - (t * s.x + cross(NORMAL, t) * s.y) * 0.30);
	vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, wn = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	IRRADIANCE = vec4(cave_light(w, wn), 1.0);
	RADIANCE = vec4(cave_mirror(w, reflect(normalize(mat3(INV_VIEW_MATRIX) * VERTEX), wn), ROUGHNESS), 1.0);
}
