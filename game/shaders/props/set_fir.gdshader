shader_type spatial;
// Needles of the fir tree, real geometry: one triangle each. UV.x: side of the needle (-1, 0 at the tip, 1), UV.y: 0 at the twig .. 1 at the tip of the needle. TANGENT: across the needle.
// COLOR.rgb: tone of the twig, COLOR.a: how deep it is inside of the tree (0) or outside (1).
render_mode world_vertex_coords, cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"
#include "res://shaders/props/set_fir.gdshaderinc"
uniform float open_up = 0.0;        // 1 while the cat climbs: twigs between the eye and the cat make room
global uniform vec4 cat_pos;
varying vec3 tone;
varying float depth;
varying vec3 swell;                 // away from the trunk: the light on a tree follows its round shape, not single needles

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;       // where the twig grows out of its branch
	if (open_up > 0.0) {
		vec3 eye = CAMERA_POSITION_WORLD;
		vec3 way = cat_pos.xyz + vec3(0.0, 0.06, 0.0) - eye;
		float t = clamp(dot(root - eye, way) / max(dot(way, way), 1e-4), 0.0, 1.0);
		float aside = length(root - eye - way * t);
		VERTEX = mix(root, VERTEX, 1.0 - open_up * (1.0 - smoothstep(0.13, 0.26, aside)) * (1.0 - smoothstep(0.90, 1.0, t)));
	}
	vec3 p = give_way(VERTEX);
	// far away a needle stays at least one pixel wide, else the tree would sparkle
	float pixel = distance(p, CAMERA_POSITION_WORLD) * 1.6 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	p += TANGENT * UV.x * max(pixel * 0.5 - 0.0008, 0.0) * (1.0 - UV.y);
	VERTEX = p;
	vec3 d = p - axis_at;
	swell = normalize(d - axis_up * dot(d, axis_up) + vec3(0.0, 0.12, 0.0));
	tone = COLOR.rgb;
	depth = COLOR.a;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 round_n = normalize((VIEW_MATRIX * vec4(swell, 0.0)).xyz);
	n = normalize(n * 0.75 + round_n * 0.65);
	vec3 a = tone * (0.55 + 0.75 * UV.y);
	if (!FRONT_FACING) a = mix(a, vec3(0.075, 0.110, 0.090), 0.40);
	// Each needle is a triangle. Follow its taper to roll the light over
	// the midrib and show the two pale stripes only on a resolved underside.
	float fine = 1.0 - smoothstep(0.3, 1.1, fwidth(UV.x));
	if (fine > 0.0) {
		float across = clamp(UV.x / max(1.0 - UV.y, 0.24), -1.0, 1.0);
		float ridge = 1.0 - smoothstep(0.0, 0.28, abs(across));
		float stripe = 1.0 - smoothstep(0.10, 0.34, abs(abs(across) - 0.49));
		a *= 1.0 + fine * (FRONT_FACING ? 0.22 * ridge - 0.08 * abs(across) : 0.44 * stripe);
		n = normalize(n + TANGENT * (fine * across * 0.34));
	}
	ALBEDO = a;
	NORMAL = n;
	ROUGHNESS = 0.55;
	SPECULAR = 0.18;
	BACKLIGHT = a * 0.25;
	float shade = mix(0.30, 1.0, depth);
	AO = shade;
	AO_LIGHT_AFFECT = 0.75;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
		vec3 l = gi_light(wp, wn) * shade;
		IRRADIANCE = vec4(l, 1.0);
		RADIANCE = vec4(l * 0.45, 1.0);
	}
}
