shader_type spatial;
render_mode specular_schlick_ggx;
// A cat's eye: clear glass with three coloured blades that turn around its middle, and a few bubbles. Behind them one sees the hall upside down, as through every glass ball.
#include "res://shaders/under/cave.gdshaderinc"
uniform sampler2D close_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float radius = 0.27;
uniform vec3 inner : source_color = vec3(0.99, 0.74, 0.12);
uniform vec3 outer : source_color = vec3(0.80, 0.16, 0.03);
varying vec3 place;

const int STEPS = 22;

void vertex() { place = VERTEX / radius; }

float hash(vec3 p) { return fract(sin(dot(p, vec3(12.99, 78.23, 37.72))) * 43758.54); }

void fragment() {
	mat3 own = mat3(MODEL_MATRIX);
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 look = normalize(mat3(INV_VIEW_MATRIX) * VERTEX);
	vec3 n = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	vec3 p = normalize(place);
	vec3 d = normalize(refract(look, n, 0.667) * own);          // into the glass, in the space of the ball
	float far = max(-2.0 * dot(p, d), 0.0);
	vec3 light = cave_light(world, vec3(0.0, 1.0, 0.0)) * 0.65 + cave_light(world, vec3(-1.0, 0.0, 0.0)) * 0.35;
	vec3 seen = vec3(0.0);
	float left = 1.0;
	float part = far / float(STEPS), first = hash(vec3(FRAGCOORD.xy, 1.0));
	for (int i = 0; i < STEPS; i++) {
		vec3 q = p + d * part * (float(i) + first);
		float r = length(q.xz);
		float wide = 0.66 * sqrt(max(1.0 - q.y * q.y / 0.72, 0.0));          // the blades end in a point above and below
		if (r > wide) continue;
		float turn = mod(atan(q.z, q.x) + q.y * 1.7 + 0.35 * r, TAU / 3.0) - TAU / 6.0;
		float off = r * abs(sin(turn));
		float thick = mix(0.085, 0.030, r / max(wide, 0.01));
		float much = smoothstep(thick, thick * 0.55, off) * (1.0 - exp(-part * 34.0));
		float rim = r / max(wide, 0.01);
		vec3 c = mix(inner, outer, smoothstep(0.45, 0.85, rim + 0.10 * sin(q.y * 23.0 + turn * 9.0)));
		c = mix(c, vec3(0.95, 0.92, 0.84), smoothstep(0.90, 0.97, rim) * 0.8);
		seen += left * much * c * light * (0.62 + 0.38 * smoothstep(0.9, -0.2, float(i) / float(STEPS)));
		left *= 1.0 - much;
	}
	// bubbles, each in a cell of its own
	for (int i = 0; i < 3; i++) {
		vec3 q = p + d * far * (0.22 + 0.27 * float(i));
		vec3 cell = floor(q * 3.0);
		vec3 at = fract(q * 3.0) - 0.5 - 0.5 * (vec3(hash(cell), hash(cell + 3.1), hash(cell + 7.7)) - 0.5);
		float b = length(at) / (0.03 + 0.05 * hash(cell + 1.3));
		if (hash(cell + 9.0) > 0.62) seen += left * light * 0.8 * smoothstep(1.0, 0.75, b) * smoothstep(0.35, 0.95, b);
	}
	vec3 e = normalize(p + d * far);
	vec3 out_ = refract(d, -e, 1.5);
	if (dot(out_, out_) < 0.01) out_ = reflect(d, -e);
	vec3 hall = cave_mirror(world, normalize(own * out_), 0.10) * vec3(0.80, 0.93, 0.88);
	float mirror = 0.04 + 0.96 * pow(1.0 - clamp(dot(-look, n), 0.0, 1.0), 5.0);
	// forty years on a shelf: dust on its back, and small chips where it has met others
	vec4 lint = texture(close_map, place.xz * 0.9 + place.y * 0.4), fine = texture(close_map, place.xy * 2.6);
	float dust = smoothstep(0.42, 0.78, lint.r * 0.6 + lint.g * 0.4) * 0.16 + 0.035;
	float chip = smoothstep(0.74, 0.80, fine.r) * 0.35;
	ALBEDO = mix(vec3(0.21, 0.18, 0.15), vec3(0.6), chip) * (dust + chip);
	EMISSION = (hall * left + seen) * (1.0 - mirror) * (1.0 - dust - chip);
	ROUGHNESS = clamp(0.06 + dust * 0.9 + chip, 0.05, 0.8);
	SPECULAR = 0.5;
	IRRADIANCE = vec4(cave_light(world, n), 1.0);
	RADIANCE = vec4(cave_mirror(world, reflect(look, n), 0.08), 1.0);
}
