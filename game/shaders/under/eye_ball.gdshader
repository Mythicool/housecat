shader_type spatial;
// The ball of the great eye: a wet cornea, the iris behind it seen through bent light, veins. As shaders/human/eye.gdshader, but 146 times as big, in the light of the hall.
// In the cornea one sees the lit patch on the floor, and in it, very small, a cat.
#include "res://src/gen/sdf_mesher_lib.gdshaderinc"
#include "res://shaders/under/cave.gdshaderinc"
#include "eye_shape.gdshaderinc"
float sq(float x) { return x * x; }
uniform vec3 iris_inner : source_color = vec3(0.60, 0.38, 0.17);
uniform vec3 iris_outer : source_color = vec3(0.27, 0.36, 0.26);
uniform float pupil = 0.5;               // 0 small .. 1 large
uniform float red = 0.0;                 // after dust
uniform vec3 back_light = vec3(0.0);     // what the lit floor throws back
uniform vec3 patch_at = vec3(0.0);       // the lit patch, world
uniform float patch_on = 0.0;
uniform float cat_in_it = 0.0;
const float CORNEA = 7.8;
const float CORNEA_AT = 5.35;
const float IRIS_AT = 9.6;
const float IRIS = 6.0;
varying vec3 at;
varying vec3 camera;

void vertex() {
	mat3 g = gaze_axes();
	vec3 d = normalize(VERTEX * g);
	float along = CORNEA_AT * max(-d.z, 0.0), t = along + sqrt(max(along * along - CORNEA_AT * CORNEA_AT + CORNEA * CORNEA, 0.0));
	float r = -d.z > 0.7 ? max(12.0, t) : 12.0;
	VERTEX = normalize(VERTEX) * r / MM;
	at = d * r;
	camera = ((inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz * MM) * g;
}

// A sitting cat from behind, in units of its height.
float cat_shape(vec2 p) {
	float d = length(p - vec2(0.0, 0.30)) - 0.30;
	d = min(d, length(p - vec2(0.0, 0.76)) - 0.19);
	for (float s = -1.0; s < 2.0; s += 2.0) {
		vec2 q = p - vec2(s * 0.115, 0.99);
		d = min(d, max(abs(q.x) + q.y * 0.42 - 0.085, -q.y - 0.14));
	}
	return min(d, abs(length(p - vec2(0.36, 0.16)) - 0.16) - 0.045);
}

void fragment() {
	vec3 mid = vec3(0.0, 0.0, -CORNEA_AT);
	float far_ = length(at.xy), clear_ = (1.0 - smoothstep(5.5, 6.4, far_)) * step(at.z, 0.0);
	vec3 n = normalize(mix(at, at - mid, clear_)), d = normalize(at - camera), r = refract(d, n, 1.0 / 1.336);
	vec2 hit = (at + r * ((-IRIS_AT - at.z) / max(abs(r.z), 0.05) * sign(r.z + 1e-5))).xy;
	float f = length(hit), ang = atan(hit.y, hit.x);
	float hole = mix(1.0, 3.5, pupil) + 0.05 * noise(vec3(cos(ang) * 6.0, sin(ang) * 6.0, 2.0)), px = max(fwidth(f), 0.015);
	float t = clamp((f - hole) / (IRIS - hole), 0.0, 1.0);
	// threads from the pupil to the rim, and between them deep gaps
	float thread = noise(vec3(cos(ang) * 14.0, sin(ang) * 14.0, f * 0.35)) * 0.5 + noise(vec3(cos(ang) * 37.0, sin(ang) * 37.0, f * 0.6)) * 0.5;
	float gap = smoothstep(0.25, 0.75, noise(vec3(cos(ang) * 5.0, sin(ang) * 5.0, f * 0.9 + 7.0))) * smoothstep(0.15, 0.35, t) * smoothstep(0.9, 0.6, t);
	vec3 c = mix(iris_inner, iris_outer, smoothstep(0.10, 0.60, t + thread * 0.22)) * (0.80 + 0.75 * thread);
	c *= 1.0 - 0.45 * gap;
	c = mix(c, iris_inner * 1.5, 0.45 * exp(-sq((t - 0.20 - 0.04 * thread) / 0.05)));          // the frill around the pupil
	c *= mix(1.0, 0.16, smoothstep(0.76, 1.0, t));
	c = mix(c, vec3(0.003), smoothstep(hole + px, hole - px, f));
	// the white is never white
	vec3 q = at * 0.42;
	q += 0.7 * vec3(noise(q * 1.3), noise(q * 1.3 + 9.0), noise(q * 1.3 + 21.0));
	float v1 = 1.0 - abs(noise(q * 0.9 + 3.0)), v2 = 1.0 - abs(noise(q * 2.6 + 11.0)), out_ = smoothstep(6.6, 11.5, far_);
	float vein = smoothstep(0.93, 0.995, v1) * smoothstep(0.1, 0.5, out_ + red * 0.4) + 0.55 * smoothstep(0.93, 0.995, v2) * smoothstep(0.35, 0.9, out_ + red * 0.5);
	vec3 white = vec3(0.79, 0.745, 0.70) * mix(1.0, 0.80, out_) * (0.96 + 0.05 * noise(at * 1.7));
	white = mix(white, vec3(0.74, 0.40, 0.35), clamp(0.13 * out_ + 0.40 * red, 0.0, 0.6));
	white = mix(white, vec3(0.62, 0.13, 0.10), clamp(vein * (0.42 + 0.4 * red), 0.0, 0.85));
	white = mix(vec3(0.46, 0.42, 0.40), white, smoothstep(5.8, 7.0, far_));          // the rim of the iris goes over softly
	c = mix(white, c, clear_);
	// below the lids it is dark
	mat3 g = gaze_axes();
	vec3 e = g * normalize(at);
	float ay = asin(clamp(e.y, -1.0, 1.0)), ax = atan(e.x, -e.z);
	float above = lid_line(ax, 1.0) - ay, below = ay - lid_line(ax, -1.0);
	float shade = mix(0.30, 1.0, smoothstep(-0.02, 0.17, above)) * mix(0.55, 1.0, smoothstep(-0.02, 0.06, below));
	float tear = exp(-sq((below - 0.022) / 0.012)) * smoothstep(WIDE, WIDE - 0.2, abs(ax));          // water stands on the lower lid
	float flesh = smoothstep(WIDE - 0.15, WIDE - 0.03, abs(ax) + 0.05 * noise(at * 0.9));          // the pink hill in the corner
	c = mix(c, vec3(0.70, 0.31, 0.28), flesh);
	shade = mix(shade, 0.9, flesh);
	ALBEDO = c * shade;
	AO = shade;
	AO_LIGHT_AFFECT = 0.5;
	ROUGHNESS = 0.055;
	SPECULAR = 0.5;
	vec3 bump = vec3(noise(at * 0.8), noise(at * 0.8 + 5.0), noise(at * 0.8 + 13.0)) * 0.012 * (1.0 - clear_);
	vec3 local = normalize(g * (n + bump) + vec3(0.0, 0.8, 0.0) * tear);
	mat3 to_world = mat3(MODEL_MATRIX);
	vec3 wn = normalize(to_world * local);
	NORMAL = normalize(mat3(VIEW_MATRIX) * wn);
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, look = normalize(wp - CAMERA_POSITION_WORLD), m = reflect(look, wn);
	IRRADIANCE = vec4((cave_light(wp, wn) * 1.4 + back_light * (0.35 + 0.65 * max(-wn.y, 0.0))) * shade, 1.0);
	vec3 seen = cave_mirror(wp, m, 0.05);
	vec3 to = normalize(patch_at - wp), side = normalize(cross(vec3(0.0, 0.0, 1.0), to)), up = cross(to, side);
	vec2 s = vec2(dot(m, side), dot(m, up)) / 0.34 - vec2(1.45, 1.05);          // three times as big as it could be, or nobody would ever find the cat
	if (dot(m, to) > 0.0) {
		float disc = smoothstep(1.0, 0.86, length(s)) * patch_on * smoothstep(5.2, 4.2, far_);
		float cat = smoothstep(0.03, -0.03, cat_shape((s + vec2(0.0, 0.42)) / 0.85)) * cat_in_it;
		seen = mix(seen, mix(vec3(4.6, 4.3, 3.7), vec3(0.10, 0.10, 0.12), cat), disc);
	}
	RADIANCE = vec4(seen * mix(0.35, 1.0, shade) + vec3(1.2) * tear, 1.0);
}
