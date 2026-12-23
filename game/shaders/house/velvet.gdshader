shader_type spatial;
render_mode specular_disabled;
// Velvet: a dense pile of short standing fibres. Seen from above one looks into the pile, where light gets lost: dark. Seen from the side one sees the flanks of the fibres: bright.
// Hands and paws have brushed the pile over in patches, so its direction changes, and with it the brightness, without any change of colour. The patches move when you walk past.
// The texture set is shaders/tex/velvet. UV is in metres. claw: up to four scratched places (xyz in the space of the mesh, w how bad, 0..1), see LivingSofa.scratch.
#include "res://shaders/house/gi.gdshaderinc"

uniform sampler2D tex_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D tex_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec2 tile = vec2(0.6);
uniform float gain = 1.5;
uniform float sheen = 1.0;                // strength of the bright edge
uniform float brushed = 1.0;              // how much hands have ruffled it
uniform vec4 claw[4];
uniform vec4 torn : source_color = vec4(0.63, 0.64, 0.50, 1.0);      // the backing that shows where the pile is gone
varying vec3 place;
varying vec3 pile;                        // direction of the fibres, view space
varying float hurt;

void vertex() {
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), COLOR.rgb));
	place = VERTEX;
}

void fragment() {
	vec2 uv = UV / tile;
	vec4 c = texture(tex_col, uv);
	vec4 r = texture(tex_relief, uv);
	vec2 grain = (r.xy * 2.0 - 1.0) / gain;
	// patches: large ones from two turned and stretched looks at the mask of the texture, strokes about as wide as a hand
	float p1 = texture(tex_col, mat2(vec2(0.31, 0.17), vec2(-0.12, 0.44)) * uv).a;
	float p2 = texture(tex_col, mat2(vec2(0.62, -0.95), vec2(0.40, 0.24)) * uv + 0.31).a;
	float stroke = smoothstep(0.25, 0.75, p1) - 0.5 + 0.7 * (smoothstep(0.35, 0.65, p2) - 0.5);
	vec2 lie = vec2(0.10, -0.24) + brushed * vec2(0.30, 0.42) * stroke + grain * 0.35;
	hurt = 0.0;
	for (int i = 0; i < 4; i++) {
		if (claw[i].w <= 0.0) continue;
		vec3 d = (place - claw[i].xyz) / vec3(0.085, 0.17, 0.085);
		float near = 1.0 - smoothstep(0.25, 1.0, length(d));
		if (near <= 0.0) continue;
		// claws pull downwards: long upright scratches that start and end at different heights
		float side = (place.x + place.z) * 1.9;
		float s = texture(tex_relief, vec2(side * 1.3, place.y * 0.16 + 0.3 * claw[i].x)).x;
		float f = texture(tex_relief, vec2(side * 4.1, place.y * 0.5)).y;
		hurt = max(hurt, smoothstep(0.62 - 0.30 * claw[i].w * near, 0.72, s * 0.75 + f * 0.40 * near) * smoothstep(0.0, 0.35, near));
	}
	lie += vec2(0.0, -0.5) * hurt;
	vec3 n = normalize(NORMAL + (TANGENT * grain.x + BINORMAL * grain.y) * 0.5);
	pile = normalize(NORMAL + TANGENT * lie.x + BINORMAL * lie.y);
	float vf = dot(VIEW, pile);
	float flank = sqrt(max(1.0 - vf * vf, 0.0));
	float bright = mix(0.36, 1.20, pow(flank, 1.6));
	vec3 a = c.rgb * tint.rgb * COLOR.rgb;
	vec3 pale = mix(a, vec3(dot(a, vec3(0.2126, 0.7152, 0.0722))), 0.22) * 2.1 + 0.015;
	a = mix(a * bright, pale, 0.62 * sheen * pow(flank, 6.0));
	a = mix(a, torn.rgb * (0.55 + 0.6 * r.x), hurt * 0.8);
	ALBEDO = a;
	NORMAL = n;
	ROUGHNESS = 1.0;
	AO = r.w;
	AO_LIGHT_AFFECT = 0.5;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
		IRRADIANCE = vec4(gi_light(wp, wn) * gi_shade(wp, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz)), 1.0);
		RADIANCE = vec4(0.0, 0.0, 0.0, 1.0);
	}
}

void light() {
	float nl = clamp((dot(NORMAL, LIGHT) + 0.12) / 1.12, 0.0, 1.0);
	float lf = dot(LIGHT, pile), vf = dot(VIEW, pile);
	float across = sqrt(max(1.0 - lf * lf, 0.0));
	DIFFUSE_LIGHT += nl * mix(0.42 + 0.72 * across, 1.0, hurt) * ATTENUATION * LIGHT_COLOR / PI;
	// light that brushes over the tips glows towards the eye (the "Charlie" sheen: strongest where neither light nor eye look along the fibres)
	vec3 h = normalize(VIEW + LIGHT);
	float hf = dot(h, pile), s = sqrt(max(1.0 - hf * hf, 0.0));
	float d = 4.9 * pow(s, 2.9) / TAU;
	float nv = clamp(vf, 0.05, 1.0), l2 = clamp(lf, 0.05, 1.0);
	SPECULAR_LIGHT += (ALBEDO * 0.9 + 0.02) * sheen * (1.0 - hurt) * d / (4.0 * (l2 + nv - l2 * nv)) * nl * ATTENUATION * LIGHT_COLOR / PI * 1.05;
}
