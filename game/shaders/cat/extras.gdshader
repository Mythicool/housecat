shader_type spatial;
// Collar, claws, teeth, tongue and bell. What the vertices carry is written in src/cat/cat_body_extras.gd.
#include "res://src/gen/sdf_mesher_lib.gdshaderinc"
#include "room.gdshaderinc"
#include "flow.gdshaderinc"
uniform float claws = 0.0;               // 0 hidden .. 1 out
uniform float tongue = 0.0;              // 0 in the mouth .. 1 far out
uniform vec3 jaw_up = vec3(0.0, 1.0, 0.0);
uniform float mouth_open = 0.0;          // behind closed lips it is dark
uniform vec3 collar_color : source_color = vec3(0.42, 0.105, 0.115);
uniform float collar_on = 1.0;
varying float kind;
varying float metal;
varying float far_;
varying vec3 at;

void vertex() {
	kind = CUSTOM0.y;
	metal = CUSTOM0.w;
	far_ = CUSTOM0.z;
	at = VERTEX * 1000.0;
	if (kind > 2.5 && kind < 3.5) {
		VERTEX += TANGENT * CUSTOM0.x * (claws - 1.0);
	} else if (kind > 1.5 && kind < 2.5) {
		// the tongue stretches ahead, climbs over the lower lip and hangs down at its tip
		float s = pow(far_, 1.4) * tongue;
		VERTEX += TANGENT * CUSTOM0.x * s + jaw_up * tongue * (0.0062 * sin(3.14 * min(pow(far_, 0.8), 1.0)) - 0.0035 * pow(far_, 5.0));
	} else if (kind < 0.5 && collar_on < 0.5) {
		VERTEX = vec3(0.0 / 0.0);
	}
	if (kind < 3.5 && flows()) {              // the bell hangs in a space of its own
		vec3 v = VERTEX, n = NORMAL, t = vec3(0.0, 0.0, 1.0);
		if (arm.w != 0.0 && kind > 2.5 && distance(v, arm_at) < 0.05) v += arm.xyz;
		flow(vec3(0.0), vec4(smoothstep(-0.11, -0.17, v.z), 0.0, 0.0, 0.0), v, n, t);
		VERTEX = v;
		NORMAL = n;
	}
}

void fragment() {
	if (lens_eats(FRAGCOORD.xy, lens_line(CAMERA_POSITION_WORLD, lens_a, lens_b), 0.46, 0.22, 0.10)) discard;
	vec3 c = COLOR.rgb;
	float rough = COLOR.a, m = metal;
	vec3 n = normalize(NORMAL);
	if (kind < 0.5 && metal < 0.5) {
		// leather with a rounded back, two seams, small pores
		c = collar_color * (0.86 + 0.20 * noise(vec3(UV * vec2(0.35, 6.0), 1.0)) + 0.10 * noise(vec3(UV * vec2(2.6, 11.0), 5.0)));
		float seam = smoothstep(0.075, 0.035, abs(abs(UV.y) - 0.74)), stitch = smoothstep(0.42, 0.30, abs(fract(UV.x / 1.9) - 0.5));
		c = mix(c * mix(1.0, 0.55, seam), collar_color * 1.9 + 0.05, seam * stitch * 0.8);
		c *= mix(1.0, 0.55, smoothstep(0.86, 1.0, abs(UV.y)));
	} else if (kind < 1.5 && kind > 0.5) {
		c *= mix(vec3(0.90, 0.80, 0.68), vec3(1.0), smoothstep(0.0, 0.5, far_));
	} else if (kind < 2.5 && kind > 1.5) {
		// the tongue: a groove in the middle and rows of small hooks
		float middle = exp(-pow((UV.x - 0.25) / 0.035, 2.0));
		vec2 g = vec2(UV.x * 34.0, UV.y * 30.0 + 0.5 * mod(floor(UV.x * 34.0), 2.0));
		float hook = smoothstep(0.42, 0.10, length(fract(g) - 0.5)) * smoothstep(0.0, 0.10, UV.x) * smoothstep(0.5, 0.40, UV.x);
		c = c * (1.0 - 0.35 * middle) * mix(0.55, 1.0, smoothstep(0.1, 0.8, far_)) + hook * vec3(0.10, 0.055, 0.05);
	} else if (kind < 3.5 && kind > 2.5) {
		c = mix(vec3(0.42, 0.24, 0.23), c, smoothstep(0.05, 0.45, far_));       // the quick shows through at the root
	} else if (kind > 3.5) {
		// the slit of the bell with a round hole at each end
		float slit = min(max(abs(at.z) - 0.42, at.y + 1.0), length(vec2(abs(at.x) - 4.8, at.z) - vec2(0.0)) + step(0.0, at.y) * 9.0 - 1.15);
		float hole = smoothstep(0.10, -0.10, slit) * step(at.y, 3.0);
		c *= 0.92 + 0.12 * noise(at * 0.8);
		c = mix(c, vec3(0.004), hole);
		m = 0.85 * (1.0 - hole);
		rough += 0.10 * noise(at * 1.7) + 0.5 * hole;
	}
	if (kind > 0.5 && kind < 2.5) { c *= mix(0.05, 1.0, mouth_open); rough = mix(1.0, rough, mouth_open); }
	ALBEDO = c;
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	METALLIC = m;
	SPECULAR = 0.5;
	vec4 light_ = room_here(VERTEX, n, INV_VIEW_MATRIX);
	IRRADIANCE = vec4(light_.rgb * (kind > 0.5 ? 0.6 : 1.0), light_.a);      // teeth and claws are bright by themselves
	RADIANCE = m > 0.3 ? room_mirror(VERTEX, normalize(NORMAL), ROUGHNESS, INV_VIEW_MATRIX) : light_;
}
