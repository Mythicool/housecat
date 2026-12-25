shader_type spatial;
render_mode unshaded;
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
uniform float claw_way[4];                // 1 or -1: z + way * x runs around the corner without turning back
uniform vec4 torn : source_color = vec4(0.63, 0.64, 0.50, 1.0);      // the backing that shows where the pile is gone
varying vec3 place;
varying vec3 pile;                        // direction of the fibres, view space
varying float hurt;

void vertex() {
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), COLOR.rgb));
	place = VERTEX;
}

void sun_on(vec3 L_, vec3 C_, vec3 N_, vec3 V_, vec3 A_, float R_, inout vec3 D_, inout vec3 S_) {
	float nl = clamp((dot(N_, L_) + 0.12) / 1.12, 0.0, 1.0);
	float lf = dot(L_, pile), vf = dot(V_, pile);
	float across = sqrt(max(1.0 - lf * lf, 0.0));
	D_ += nl * mix(0.42 + 0.72 * across, 1.0, hurt) * 1.0 * C_ / PI;
	// light that brushes over the tips glows towards the eye (the "Charlie" sheen: strongest where neither light nor eye look along the fibres)
	vec3 h = normalize(V_ + L_);
	float hf = dot(h, pile), s = sqrt(max(1.0 - hf * hf, 0.0));
	float d = 4.9 * pow(s, 2.9) / TAU;
	float nv = clamp(vf, 0.05, 1.0), l2 = clamp(lf, 0.05, 1.0);
	S_ += (A_ * 0.9 + 0.02) * sheen * (1.0 - hurt) * d / (4.0 * (l2 + nv - l2 * nv)) * nl * 1.0 * C_ / PI * 1.05;
}

void fragment() {
	vec2 uv = UV / tile;
	vec4 c = web_lin4(texture(tex_col, uv));
	vec4 r = texture(tex_relief, uv);
	vec2 grain = (r.xy * 2.0 - 1.0) / gain;
	// patches: large ones from two turned and stretched looks at the mask of the texture, strokes about as wide as a hand
	float p1 = web_lin4(texture(tex_col, mat2(vec2(0.31, 0.17), vec2(-0.12, 0.44)) * uv)).a;
	float p2 = web_lin4(texture(tex_col, mat2(vec2(0.62, -0.95), vec2(0.40, 0.24)) * uv + 0.31)).a;
	float stroke = smoothstep(0.25, 0.75, p1) - 0.5 + 0.7 * (smoothstep(0.35, 0.65, p2) - 0.5);
	vec2 lie = vec2(0.10, -0.24) + brushed * vec2(0.30, 0.42) * stroke + grain * 0.35;
	hurt = 0.0;
	float tear = 0.0;                         // a cut down to the dark cloth below
	for (int i = 0; i < 4; i++) {
		if (claw[i].w <= 0.0) continue;
		vec3 d = (place - claw[i].xyz) / vec3(0.085, 0.17, 0.085);
		float near = 1.0 - smoothstep(0.25, 1.0, length(d));
		if (near <= 0.0) continue;
		// claws pull downwards: long upright scratches that start and end at different heights
		float side = (place.x * claw_way[i] + place.z) * 1.9;
		float s = texture(tex_relief, vec2(side * 1.3, place.y * 0.16 + 0.3 * claw[i].x)).x;
		float f = texture(tex_relief, vec2(side * 4.1, place.y * 0.5)).y;
		float worn = smoothstep(0.62 - 0.30 * claw[i].w * near, 0.72, s * 0.75 + f * 0.40 * near) * smoothstep(0.0, 0.35, near);
		// single claws: four side by side, a finger apart, pulled down again and again at slightly different places
		float lane = side * 50.0 + 0.30 * sin(place.y * 9.0 + 3.0 * claw[i].x) + 0.10 * sin(place.y * 47.0);
		float id = floor(lane);
		float from = fract(sin(id * 91.7 + claw[i].x * 13.0) * 437.5) - 0.5;
		float line = 1.0 - smoothstep(0.05, 0.15 + 0.05 * from, abs(fract(lane) - 0.5 - 0.25 * from));
		line *= step(0.42, fract(sin(id * 17.3) * 751.3)) * smoothstep(0.85, 0.60, abs(d.y * 0.85 + from * 1.1)) * smoothstep(0.02, 0.25, near);
		tear = max(tear, line * claw[i].w);
		hurt = max(hurt, worn);
	}
	lie += vec2(0.0, -0.5) * hurt;
	vec3 n = normalize(NORMAL + (TANGENT * grain.x + BINORMAL * grain.y) * 0.5);
	pile = normalize(NORMAL + TANGENT * lie.x + BINORMAL * lie.y);
	float vf = dot(VIEW, pile);
	float flank = sqrt(max(1.0 - vf * vf, 0.0));
	float bright = mix(0.36, 1.20, pow(flank, 1.6));
	vec3 a = c.rgb * web_lin4(tint).rgb * COLOR.rgb;
	vec3 pale = mix(a, vec3(dot(a, vec3(0.2126, 0.7152, 0.0722))), 0.22) * 2.1 + 0.015;
	a = mix(a * bright, pale, 0.62 * sheen * pow(flank, 6.0));
	a = mix(a, web_lin4(torn).rgb * (0.40 + 0.75 * r.x), hurt * 0.62);
	a = mix(a, a * 0.30 + vec3(0.014, 0.012, 0.008), tear);
	hurt = max(hurt, tear * 0.6);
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
	WEB_LIGHT_OWN
}

