shader_type spatial;
render_mode unshaded;
// The skin of face and hands. Light goes a little way through it: red the farthest, so the edge of every shadow is warm. That is done in light(), without a pass of its own.
#include "res://shaders/web_bones.gdshaderinc"
#include "res://shaders/house/near_lens.gdshaderinc"
#include "res://shaders/house/gi.gdshaderinc"
#include "res://src/gen/sdf_mesher_lib.gdshaderinc"
#include "moves.gdshaderinc"
uniform vec3 skin_tone : source_color = vec3(0.80, 0.605, 0.50);
uniform vec3 blush : source_color = vec3(0.80, 0.42, 0.34);
uniform vec3 lip_tone : source_color = vec3(0.70, 0.40, 0.36);
uniform vec3 freckle : source_color = vec3(0.55, 0.36, 0.25);
uniform mat3 hand_axes;                  // nails: places and axes in the space of the right hand, see HumanBody._nails
uniform vec3 hand_at;
uniform vec3 nail_at[5];
uniform vec3 nail_side[5];
uniform vec3 nail_way[5];
uniform float nail_r[5];
uniform float freckles = 0.55;
uniform vec3 hair_tone : source_color = vec3(0.150, 0.098, 0.066);
uniform float soft_gain = 1.25;          // faces count a little more in soft light than walls do, because everybody looks at them
varying vec3 rest;
varying vec4 mask;
varying flat float piece;

vec3 q_hand(vec3 mm) { return vec3(abs(mm.x), mm.yz); }

void vertex() {
	WEB_BONES
	rest = CUSTOM0.xyz;
	piece = CUSTOM0.w;
	mask = COLOR;
	if (piece < 0.5) live_face(rest, CUSTOM1.xyz * 2.0 - 1.0, VERTEX, NORMAL);
}

void sun_on(vec3 L_, vec3 C_, vec3 N_, vec3 V_, vec3 A_, float R_, inout vec3 D_, inout vec3 S_) {
	vec3 n = N_, h = normalize(L_ + V_);
	float nl = dot(n, L_);
	vec3 wrap = vec3(0.20, 0.105, 0.075);                                                    // how far around the edge the light creeps
	vec3 d = clamp((vec3(nl) + wrap) / ((1.0 + wrap) * (1.0 + wrap)), 0.0, 1.0);
	float open_ = smoothstep(0.0, 1.0, 1.0);
	vec3 sss = vec3(1.0) + vec3(0.10, 0.02, 0.0) * 1.0 * (1.0 - open_);
	D_ += C_ * sss * d / PI;
	float nh = clamp(dot(n, h), 0.0, 1.0), a = R_ * R_, a2 = a * a, k = nh * nh * (a2 - 1.0) + 1.0;
	float f = 0.028 + 0.972 * pow(1.0 - clamp(dot(L_, h), 0.0, 1.0), 5.0);
	float v = 0.25 / max(mix(clamp(nl, 0.0, 1.0), 1.0, a) * mix(clamp(dot(n, V_), 0.0, 1.0), 1.0, a), 0.05);
	S_ += C_ * 1.0 * 1.0 * min(a2 / (PI * k * k) * v * f, 8.0) * clamp(nl, 0.0, 1.0);
}

void fragment() {
	if (lens_eats(FRAGCOORD.xy, length(VERTEX), 0.62, 0.30, 0.0)) discard;
	vec3 mm = rest * 1000.0, h = mm - vec3(0.0, 1606.0, -78.0), q = vec3(abs(h.x), h.yz);
	float n1 = noise(mm * 0.05), n2 = noise(mm * 0.16), n3 = noise(mm * 0.7);
	n3 *= smoothstep(0.9, 0.3, fwidth(mm.y) + fwidth(mm.x));                                                              // too fine to be seen from far away
	vec3 c = web_lin3(skin_tone) * (1.0 + 0.05 * n1 + 0.04 * n2 + 0.03 * n3);
	float rough = 0.50, shine = 0.42, shade = mix(0.45, 1.0, mask.r);
	if (piece < 0.5) {
		float red = 0.34 * exp(-dot(q - vec3(40.0, -30.0, -5.0), q - vec3(40.0, -30.0, -5.0)) / 420.0);              // cheeks
		red += 0.42 * exp(-dot(q - vec3(5.0, -36.0, -38.0), q - vec3(5.0, -36.0, -38.0)) / 150.0);                    // tip of the nose
		red += 0.40 * exp(-dot((q - vec3(76.0, -10.0, 88.0)) / vec3(12.0, 30.0, 24.0), (q - vec3(76.0, -10.0, 88.0)) / vec3(12.0, 30.0, 24.0)));     // ears
		red += 0.12 * exp(-dot(q.xy - vec2(0.0, -98.0), q.xy - vec2(0.0, -98.0)) / 250.0);
		c = mix(c, web_lin3(blush), clamp(red * (0.85 + 0.4 * n2), 0.0, 0.7));
		vec2 under = (q.xy - vec2(30.0, -9.0)) / vec2(15.0, 7.0);
		c *= 1.0 - vec3(0.10, 0.14, 0.12) * exp(-dot(under, under)) * step(h.z, 5.0);                                  // tired eyes
		c *= 1.0 - vec3(0.10, 0.12, 0.12) * smoothstep(6.0, 1.0, abs(q.x - 31.0) * 0.25 + abs(h.y - 9.0)) * step(h.z, 2.0);
		// freckles: small spots of many sizes over nose and cheeks
		vec3 g = floor(mm * 0.36), f = fract(mm * 0.36) - 0.5, r = hash3(g);
		float spot = smoothstep(0.36, 0.12, length(f - (r - 0.5) * 0.5) / (0.45 + 0.9 * r.y)) * step(0.56, r.x);
		float zone = exp(-pow((h.y + 24.0) / 21.0, 2.0)) * smoothstep(66.0, 30.0, q.x) + 0.18 * smoothstep(10.0, 40.0, h.y);
		c = mix(c, web_lin3(freckle), freckles * spot * zone * step(h.z, 20.0) * (0.4 + 0.6 * r.z));
		float lip = lip_red(q);
		c = mix(c, web_lin3(lip_tone) * (1.0 + 0.10 * n2 + 0.10 * noise(vec3(h.x * 1.6, h.y * 0.25, 3.0))), lip * 0.80);
		rough = mix(rough, 0.36, lip);
		rough = mix(rough, 0.40, exp(-q.x * q.x / 160.0) * smoothstep(-50.0, -20.0, h.y));                              // forehead and nose shine
		// inside of the mouth: dark, and darker towards the throat
		c = mix(c, vec3(0.30, 0.070, 0.060) * mix(1.0, 0.03, smoothstep(-14.0, 16.0, h.z)), mask.b);
		shine *= 1.0 - 0.8 * mask.b;
		shade *= mix(1.0, 0.4, mask.b);
		float line = exp(-pow(q.y - mouth_y(q.x), 2.0) / 0.9) * step(q.x, MOUTH) * step(h.z, 0.0);
		c *= 1.0 - 0.55 * line * (1.0 - mask.b);
		float hairy = smoothstep(-3.0, 9.0, scalp(h) + 4.0 * n3 + 3.0 * n2) * (1.0 - smoothstep(69.0, 71.0, q.x) * smoothstep(30.0, 20.0, h.y));                                              // the scalp below the hair
		c = mix(c, web_lin3(hair_tone) * 0.5, hairy * 0.95);
		rough = mix(rough, 0.75, hairy);
		shine *= 1.0 - 0.8 * hairy;
		vec2 u = on_ball(q - vec3(EYE_X, 0.0, 0.0));                                                                    // the wet rim of the lids
		float wet = step(length(q - vec3(EYE_X, 0.0, 0.0)), BALL + LID + 1.2) * smoothstep(1.1, 0.2, min(abs(u.y - lid_up(u.x)), abs(u.y - lid_down(u.x)))) * step(h.z, 0.0);
		c = mix(c, vec3(0.62, 0.36, 0.32), wet * 0.6);
		rough = mix(rough, 0.22, wet);
		c *= mix(vec3(1.0), vec3(0.93, 0.90, 0.89), smoothstep(-118.0, -150.0, h.y));
	} else {
		c = mix(c, web_lin3(blush), 0.16 + 0.16 * n2 + 0.10 * n1);
		rough = 0.56;
		vec3 g = (q_hand(mm) - hand_at) * hand_axes;                                                                    // into the space of the hand
		for (int f = 0; f < 5; f++) {
			vec3 n = g - nail_at[f], way = nail_way[f], side = nail_side[f];
			float r = nail_r[f], a = dot(n, side) / (r * 0.76), b = dot(n, way) / (r * 1.02), up = dot(n, cross(way, side));
			if (abs(a) > 1.4 || abs(b) > 1.6 || up < -r * 0.45) continue;
			float d = pow(pow(abs(a), 3.0) + pow(abs(b), 3.0), 0.333), px = fwidth(d) + 0.02, on_ = smoothstep(1.0 + px, 1.0 - px, d);
			c *= 1.0 - 0.22 * exp(-pow((d - 1.05) / 0.09, 2.0));                                                         // the fold of skin around it
			vec3 tone = mix(vec3(0.80, 0.555, 0.475), vec3(0.86, 0.70, 0.62), smoothstep(-0.55, -0.85, b - 0.25 * a * a));      // with a pale moon at its root
			tone = mix(tone, vec3(0.88, 0.80, 0.72), smoothstep(0.80, 0.90, b + 0.12 * a * a));
			c = mix(c, tone, on_ * 0.85);
			rough = mix(rough, 0.33, on_);
		}
	}
	// pores, only near the eye
	float close = smoothstep(1.2, 0.3, -VERTEX.z);
	vec3 bump = vec3(noise(mm * 1.9), noise(mm * 1.9 + 17.0), noise(mm * 1.9 + 41.0)) * close * 0.045;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(bump, 0.0)).xyz);
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = shine;
	AO = shade;
	AO_LIGHT_AFFECT = 0.4;
	LIGHT_VERTEX = VERTEX + NORMAL * 0.004;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), look = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
		float dim = gi_shade(wp, wn);
		vec3 l = gi_light(wp, wn);
		l = mix(l, l * vec3(1.12, 0.97, 0.90), 0.5) * dim * soft_gain;
		IRRADIANCE = vec4(l, 1.0);
		RADIANCE = vec4(gi_mirror(wp, reflect(look, wn), rough) * dim, 1.0);
	}
	WEB_LIGHT_OWN
}

