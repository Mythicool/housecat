shader_type spatial;
render_mode unshaded;
// The clothes of Robin. Every point knows its place in the rest pose (CUSTOM0, metres, w = which piece), and from there the way of the threads is worked out:
// around and along the trunk, the arms, the legs and the feet. So the stitches follow the body without any seam but the real ones.
// Pieces: 2 sweater, 3 trousers, 4 socks, 5 pyjama shirt, 6 pyjama trousers, 7 bathrobe.
#include "res://shaders/web_bones.gdshaderinc"
#include "res://shaders/house/near_lens.gdshaderinc"
#include "res://shaders/house/gi.gdshaderinc"
#include "res://src/gen/sdf_mesher_lib.gdshaderinc"
#include "cloth.gdshaderinc"

uniform sampler2D knit_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D knit_relief : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D cloth_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D cloth_relief : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D pile_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D pile_relief : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform float knit_gain = 0.0;               // 0: no texture
uniform float cloth_gain = 0.0;
uniform float pile_gain = 0.0;
uniform vec2 cloth_tile = vec2(0.256);
uniform vec2 pile_tile = vec2(0.256);
uniform vec3 top_tint : source_color = vec3(0.585, 0.290, 0.185);
uniform vec3 leg_tint : source_color = vec3(0.27, 0.30, 0.35);
uniform vec3 sock_tint : source_color = vec3(0.93, 0.87, 0.77);
uniform vec3 sock_mark : source_color = vec3(0.60, 0.22, 0.13);
uniform vec3 sock_mark2 : source_color = vec3(0.20, 0.33, 0.27);
uniform vec2 bare = vec2(0.0);               // 1: this sock (left, right) is gone, a cat has it
uniform vec3 pyjama_tint : source_color = vec3(0.900, 0.865, 0.790);
uniform vec3 pyjama_mark : source_color = vec3(0.270, 0.380, 0.490);
uniform vec3 pyjama_mark2 : source_color = vec3(0.640, 0.270, 0.180);
uniform vec3 robe_tint : source_color = vec3(0.440, 0.520, 0.560);
uniform float breath = 0.0;                  // 0 .. 1 lungs full
uniform vec4 bends = vec4(0.0);              // radians: elbow left, right, knee left, right
uniform vec3 sway = vec3(0.0);               // how far the loose hems lag behind, metres, in the space of the body
// joints of the right side in the rest pose, millimetres
uniform vec3 j_upperarm;
uniform vec3 j_forearm;
uniform vec3 j_hand;
uniform vec3 j_thigh;
uniform vec3 j_shin;
uniform vec3 j_foot;
varying vec3 rest;
varying flat float piece;

void vertex() {
	WEB_BONES
	rest = CUSTOM0.xyz * 1000.0;
	piece = CUSTOM0.w;
	if (piece < 2.5 || abs(piece - 5.0) < 0.5 || piece > 6.5) {
		float lungs = bell(rest.y - 1290.0, 120.0) * smoothstep(190.0, 120.0, abs(rest.x));
		VERTEX += NORMAL * lungs * breath * 0.0055;
		VERTEX += sway * (piece > 6.5 ? smoothstep(1000.0, 520.0, rest.y) * 1.6 : smoothstep(1120.0, 880.0, rest.y) * smoothstep(230.0, 200.0, abs(rest.x)));
	}
}

// Height of the folds that a bent joint makes, metres.
float bend_folds(vec4 l, float at, float bend, float inside) {
	float n = noise(rest * 0.02 + 9.0);
	return 0.0055 * smoothstep(0.35, 1.6, bend) * inside * ridge((l.x - at) / 9.5 + 1.3 * n) * bell(l.x - at, 46.0);
}

// Checks of a pyjama. m: millimetres around and along, they repeat every 48.
vec3 checks(vec2 m) {
	vec2 f = abs(fract(m / 48.0) - 0.5) * 48.0, px = max(fwidth(m) * 0.5, vec2(0.01)), wide = smoothstep(vec2(8.0) + px, vec2(8.0) - px, f), thin = smoothstep(vec2(22.8) - px, vec2(22.8) + px, f);
	float twill = 0.5 + 0.12 * sin((m.x + m.y) * 2.6) * smoothstep(0.8, 0.2, max(px.x, px.y));
	vec3 c = mix(web_lin3(pyjama_tint), web_lin3(pyjama_mark), wide.x * twill);
	c = mix(c, web_lin3(pyjama_mark), wide.y * (1.0 - twill) * 1.1);
	return mix(c, web_lin3(pyjama_mark2), max(thin.x * twill, thin.y * (1.0 - twill)) * 1.3);
}

void fragment() {
	if (lens_eats(FRAGCOORD.xy, length(VERTEX), 0.62, 0.30, 0.0)) discard;
	vec3 p = rest, q = vec3(abs(p.x), p.yz);
	int side = p.x < 0.0 ? 0 : 1;
	bool sweater = piece < 2.5, shirt = abs(piece - 5.0) < 0.5, robe = piece > 6.5, pyjama = piece > 4.5 && piece < 6.5, is_top = sweater || shirt || robe, is_sock = abs(piece - 4.0) < 0.5, is_leg = !is_top && !is_sock;
	vec2 r;                                  // the way out from the axis: its angle counts the stitches
	float along_, girth, shade = mix(0.60, 1.0, smoothstep(0.02, 0.60, COLOR.a)) * mix(0.62, 1.0, COLOR.r), high = 0.0, rib = 0.0, button = 0.0;
	vec2 tile = vec2(0.096);
	vec3 a = vec3(0.5);
	if (is_top) {
		vec4 l = limb(q, j_upperarm, j_forearm, j_hand, vec3(-0.35, 0.0, -1.0));
		float cut = 0.986 * (q.x - 170.0) - 0.164 * (q.y - 1350.0), far = length(l.yz);
		bool sleeve = cut > 0.0 && far < (sweater ? 96.0 : 104.0) && l.x > -40.0 && !(robe && p.y < 1000.0 && q.x < 290.0);
		float end = length(j_forearm - j_upperarm) + length(j_hand - j_forearm) - (side == 0 ? 100.0 : 44.0);
		if (sleeve) {
			r = l.yz;
			along_ = -l.x;
			girth = 61.115;
			rib = sweater ? smoothstep(end - 4.0, end + 4.0, l.x) : 0.0;
			if (shirt) shade *= 1.0 - 0.45 * bell(l.x - (length(j_forearm - j_upperarm) + length(j_hand - j_forearm) - 38.0), 0.7);
			high += bend_folds(l, length(j_forearm - j_upperarm), side == 0 ? bends.x : bends.y, 0.5 + 0.5 * l.y / max(far, 1.0));
			float seam = exp(-cut * cut / 6.0);
			shade *= 1.0 - 0.45 * seam;
			high -= 0.0012 * seam;
		} else {
			vec2 e = vec2(p.x, -(p.z - 1.0));
			r = normalize(e) + normalize(e / vec2(180.0, 122.0));
			along_ = p.y;
			girth = 152.79;
			vec3 c = p - vec3(0.0, 1447.0, 22.0);
			c.yz = vec2(c.y * 0.955 - c.z * 0.296, c.z * 0.955 + c.y * 0.296);
			float ring = length(c.xz);
			if (sweater) {
				rib = max(smoothstep(930.0, 922.0, p.y), smoothstep(89.0, 85.0, ring) * smoothstep(-22.0, -14.0, c.y));
				if (ring < 95.0 && c.y > -24.0) { r = c.xz; along_ = c.y - ring; girth = 91.673; }
			}
			if (shirt && p.z < 0.0 && p.y < 1376.0) {                        // buttons
				float d = length(vec2(p.x - 2.0, mod(p.y - 900.0, 90.0) - 45.0)), hole = length(abs(vec2(p.x - 2.0, mod(p.y - 900.0, 90.0) - 45.0)) - 1.3);
				button = smoothstep(6.4, 6.0, d);
				high += 0.0013 * button - 0.0006 * smoothstep(3.6, 3.0, abs(d - 1.0)) * button;
				shade *= 1.0 - 0.5 * bell(d - 6.8, 1.1) - 0.8 * smoothstep(1.0, 0.7, hole);
			}
		}
		a = sweater ? web_lin3(top_tint) : web_lin3(robe_tint);
		if (!sweater) tile = robe ? pile_tile : cloth_tile;
	} else if (is_leg) {
		vec4 l = limb(q, j_thigh, j_shin, j_foot, vec3(0.0, 0.0, -1.0));
		r = l.yz;
		along_ = -l.x;
		girth = 81.487;
		tile = cloth_tile;
		if (pyjama) girth = 84.034;
		high += bend_folds(l, length(j_shin - j_thigh), side == 0 ? bends.z : bends.w, 0.5 - 0.5 * l.y / max(length(l.yz), 1.0));
		float stitch = pyjama ? 94.0 : 133.0, hem = smoothstep(stitch + 1.0, stitch, q.y);
		shade *= 1.0 - 0.5 * bell(q.y - stitch, 1.2);
		high += 0.0008 * hem;
		a = web_lin3(leg_tint);
	} else {
		vec3 f = q - vec3(j_foot.x, 0.0, j_foot.z);
		float up = smoothstep(-10.0, 14.0, dot(f - vec3(0.0, 70.0, -6.0), normalize(vec3(0.0, 0.80, 0.60))));
		bool shaft = up > 0.5;
		tile = vec2(0.072);
		girth = 45.837;
		if (shaft) { r = vec2(f.x - 3.0 - (q.y - 80.0) * -0.115, -f.z); along_ = q.y; }
		else { r = vec2(f.x - 4.0, f.y - 26.0); along_ = 62.0 - f.z; }
		a = web_lin3(sock_tint);
		vec2 cell = floor(vec2(atan(r.y, r.x) * girth / 4.5, along_ / 3.6));
		if (shaft) {
			float row = cell.y - 24.0, c = abs(mod(cell.x, 12.0) - 6.0);
			bool on_ = row == 0.0 || row == 12.0 || (row > 1.0 && row < 11.0 && (c + abs(row - 6.0) == 4.0 || c + abs(row - 6.0) == 1.0)) || (row == 6.0 && c >= 5.0);
			if (on_) a = (row == 0.0 || row == 12.0) ? web_lin3(sock_mark2) : web_lin3(sock_mark);
			rib = smoothstep(150.0, 156.0, q.y);
		} else if (f.z < -128.0 || (f.z > 10.0 && f.y < 52.0)) a = web_lin3(sock_mark);
		if (!shaft && (abs(f.z + 128.0) < 2.0)) shade *= 0.75;
	}
	// threads: derivatives by hand, so that the angle has no edge where it starts again
	bool naked = is_sock && (side == 0 ? bare.x : bare.y) > 0.5;
	if (naked) {
		vec3 f = q - vec3(j_foot.x, 0.0, j_foot.z);
		a = vec3(0.52, 0.285, 0.20);
		float toes = 1.0 - smoothstep(-142.0, -128.0, f.z), line = min(min(abs(f.x + 14.0), abs(f.x)), min(abs(f.x - 11.0), abs(f.x - 21.0)));
		a = mix(a, vec3(0.60, 0.27, 0.20), (1.0 - smoothstep(-150.0, -110.0, f.z)) * 0.6);
		shade *= 1.0 - 0.55 * toes * smoothstep(2.6, 0.6, line);
		rib = 0.0;
	}
	float two = max(dot(r, r), 1e-6);
	vec2 uv = vec2(atan(r.y, r.x) * girth, along_) * 0.001;
	vec2 rx = dFdx(r), ry = dFdy(r);
	vec2 ux = vec2((r.x * rx.y - r.y * rx.x) / two * girth, dFdx(along_)) * 0.001, uy = vec2((r.x * ry.y - r.y * ry.x) / two * girth, dFdy(along_)) * 0.001;
	bool wool = sweater || is_sock && !naked;
	float gain = wool ? knit_gain : robe ? pile_gain : cloth_gain;
	if (pyjama) a = mix(checks(uv * 1000.0), vec3(0.62, 0.55, 0.44), button);
	vec4 c = vec4(0.72, 0.70, 0.67, 1.0), t = vec4(0.5, 0.5, 0.95, 1.0);
	if (gain > 0.0) {
		c = wool ? web_lin4(textureGrad(knit_col, uv / tile, ux / tile, uy / tile)) : robe ? web_lin4(textureGrad(pile_col, uv / tile, ux / tile, uy / tile)) : web_lin4(textureGrad(cloth_col, uv / tile, ux / tile, uy / tile));
		t = wool ? textureGrad(knit_relief, uv / tile, ux / tile, uy / tile) : robe ? textureGrad(pile_relief, uv / tile, ux / tile, uy / tile) : textureGrad(cloth_relief, uv / tile, ux / tile, uy / tile);
	}
	a *= c.rgb * (pyjama ? 1.05 : 1.25);
	if (rib > 0.0) {
		float w = is_sock ? 9.0 : 24.0, s = sin(uv.x * 1000.0 * TAU / w), bump = smoothstep(-0.55, 0.45, s);
		high += rib * bump * (is_sock ? 0.0011 : 0.0024);
		shade *= mix(1.0, mix(0.50, 1.0, bump), rib);
	}
	// relief: threads from the texture, folds and ribs from their height
	vec3 n = NORMAL, px = dFdx(VERTEX), py = dFdy(VERTEX), r1 = cross(py, n), r2 = cross(n, px);
	float det = dot(px, r1), hx = dFdx(high), hy = dFdy(high);
	if (abs(det) > 1e-12) {
		vec3 tu = (r1 * ux.x + r2 * uy.x) / det, tv = (r1 * ux.y + r2 * uy.y) / det;
		vec2 s = gain > 0.0 ? (t.xy * 2.0 - 1.0) / gain : vec2(0.0);
		vec3 lean = tu * s.x + tv * s.y - (r1 * hx + r2 * hy) / det;
		n = normalize(n + lean * min(1.0, 2.2 / max(length(lean), 0.001)));
	}
	if (!FRONT_FACING) n = -n;
	float dark = 1.0 - (sweater ? 0.80 : 0.55) * COLOR.g;                                         // inside of a hem
	a *= dark;
	// wool and pile are brighter where they turn away from the eye, because fibres stand up
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0), sheen = pyjama ? 0.12 : is_leg ? 0.35 : robe ? 0.7 : 0.5;
	a = mix(a, min(mix(a, vec3(dot(a, vec3(0.2126, 0.7152, 0.0722))), 0.2) * (1.0 + 2.0 * sheen) + 0.03 * sheen, vec3(0.95)), edge);
	ALBEDO = a * mix(0.75, 1.0, shade);
	NORMAL = n;
	ROUGHNESS = 0.94;
	SPECULAR = 0.25;
	AO = shade * t.w * mix(1.0, sweater ? 0.25 : 0.45, COLOR.g);
	AO_LIGHT_AFFECT = 0.55;
	LIGHT_VERTEX = VERTEX + NORMAL * 0.004;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, wn = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
		vec3 l = gi_light(wp, wn) * gi_shade(wp, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz));
		IRRADIANCE = vec4(l, 1.0);
		RADIANCE = vec4(l, 1.0);
	}
	WEB_LIGHT
}
