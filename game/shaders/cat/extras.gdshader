shader_type spatial;
// Collar, claws, teeth, tongue and bell. What the vertices carry is written in src/cat/cat_body_extras.gd.
#include "res://src/gen/sdf_mesher_lib.gdshaderinc"
#include "room.gdshaderinc"
#include "flow.gdshaderinc"
uniform float claws = 0.0;               // 0 hidden .. 1 out
uniform float tongue = 0.0;              // 0 in the mouth .. 1 far out
uniform vec3 jaw_up = vec3(0.0, 1.0, 0.0);
uniform float jaw_open = 0.0;            // how far the jaw has swung down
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
	if (kind > 0.5 && kind < 2.5 && mouth_open <= 0.0) {
		// No glint of enamel through the resting seam between the lips.
		VERTEX = vec3(0.0);
	} else if (kind > 2.5 && kind < 3.5) {
		VERTEX += TANGENT * CUSTOM0.x * (claws - 1.0);
	} else if (kind > 1.5 && kind < 2.5) {
		// the tongue stretches ahead, climbs over the lower lip and hangs down at its tip
		float s = smoothstep(0.0, 1.04, far_) * tongue;
		float x = (UV.x - 0.75) / 0.055;
		float valley = exp(-x * x) * smoothstep(0.25, 0.72, far_) * smoothstep(1.0, 0.90, far_);
		float lift = 0.0056 * sin(PI * far_) - 0.0026 * smoothstep(0.64, 0.96, far_);
		float across = cos(TAU * UV.x);
		float scoop = across * across * sin(PI * far_) * smoothstep(0.18, 0.70, far_);
		// During a yawn the back of the tongue rises away from the floor of the jaw.
		float arch = smoothstep(0.16, 0.86, jaw_open) * (1.0 - 0.78 * tongue);
		lift = tongue * lift + arch * (0.0077 * sin(PI * far_) + 0.0003 * far_);
		// Round the back across the tongue and widen it as it rises.
		// Keep the tip free to curl over the lower teeth.
		float hump = arch * smoothstep(0.0, 0.31, far_) * smoothstep(0.91, 0.45, far_);
		lift += hump * (0.0040 - 0.0033 * across * across - 0.0048 * max(0.0, sin(TAU * UV.x)));
		VERTEX += cross(TANGENT, jaw_up) * (0.0017 * hump * across);
		VERTEX += TANGENT * CUSTOM0.x * s + jaw_up * (lift + 0.0018 * scoop * tongue - 0.00072 * valley);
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
		// The enamel is shaded at the gumline.
		float tip = smoothstep(0.02, 0.87, far_);
		c *= mix(vec3(0.27, 0.18, 0.13), vec3(0.95, 0.98, 1.0), tip);
		rough += 0.10 * (1.0 - tip);
		AO = mix(0.32, 1.0, tip);
		AO_LIGHT_AFFECT = 0.42;
	} else if (kind < 2.5 && kind > 1.5) {
		// the tongue: a groove in the middle and rows of small hooks
		// The tongue runs along -Z. The upper surface of the tube is at three quarters.
		float x = (UV.x - 0.75) / 0.039;
		float middle = exp(-x * x);
		vec2 g = UV * vec2(55.0, 43.0);
		g.y += 0.5 * mod(floor(g.x), 2.0);
		vec3 speck = hash3(vec3(floor(g), 1.5));
		float hook = smoothstep(0.44, 0.07, length(fract(g) - 0.5 + (speck.xy - 0.5) * 0.42));
		hook *= smoothstep(0.50, 0.60, UV.x) * smoothstep(1.0, 0.90, UV.x) * smoothstep(0.99, 0.82, far_) * speck.z;
		float lit = smoothstep(0.21, 0.88, far_);
		c *= vec3(0.64, 0.31, 0.36) * (1.0 - 0.45 * middle) * mix(0.05, 1.0, lit);
		c *= mix(0.29 + 0.23 * far_, 1.0, tongue);
		c += hook * vec3(0.063, 0.030, 0.028) * lit;
		rough = 0.45 + 0.10 * hook - 0.05 * smoothstep(0.58, 0.94, far_) + 0.28 * max(0.0, sin(TAU * UV.x));
		vec3 face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
		NORMAL = normalize(mix(n, dot(face, VIEW) > 0.0 ? face : -face, 0.56 * max(tongue, jaw_open)));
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
	// As the lips part, the front teeth and tongue emerge from deep shadow.
	float light_in = 1.0;
	if (kind > 0.5 && kind < 2.5) {
		light_in = smoothstep(0.010, 0.175, max(jaw_open, tongue));
		c *= mix(0.002, 1.0, light_in * light_in);
		rough = mix(1.0, rough, light_in);
	}
	ALBEDO = c;
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	METALLIC = m;
	SPECULAR = 0.5 * light_in;
	vec4 light_ = room_here(VERTEX, n, INV_VIEW_MATRIX);
	IRRADIANCE = vec4(light_.rgb * (kind > 0.5 ? 0.6 : 1.0), light_.a);      // teeth and claws are bright by themselves
	RADIANCE = m > 0.3 ? room_mirror(VERTEX, normalize(NORMAL), ROUGHNESS, INV_VIEW_MATRIX) : light_;
}
