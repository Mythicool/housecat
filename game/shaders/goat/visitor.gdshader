shader_type spatial;
render_mode unshaded;
// What the man in the chimney wears. CUSTOM0: place in the rest pose (metres), w = which piece: 20 gloves, 21 coat, 22 white wool, 23 belt, 24 trousers, 25 and 31 boots, 26 beard, 27 cap, 28 and 29 white wool of the cap, 30 buckle.
// soot: 0 clean .. 1 straight out of the chimney.
#include "res://shaders/house/near_lens.gdshaderinc"
#include "res://shaders/house/gi.gdshaderinc"
#include "res://src/gen/sdf_mesher_lib.gdshaderinc"
uniform vec3 red : source_color = vec3(0.560, 0.030, 0.036);
uniform vec3 white : source_color = vec3(0.86, 0.84, 0.80);
uniform vec3 beard_tone : source_color = vec3(0.80, 0.785, 0.75);
uniform float soot = 0.0;
uniform float breath = 0.0;
uniform vec3 sway = vec3(0.0);           // how far the skirt of the coat and the beard lag behind, metres
uniform vec3 swing = vec3(0.0);          // how far the bobble of the cap is from its place, metres
uniform float hidden_above = 99.0;       // height in the world: what is above it is not drawn (he is in the chimney)
varying vec3 rest;
varying flat float piece;

void vertex() {
	rest = CUSTOM0.xyz * 1000.0;
	piece = CUSTOM0.w;
	if (piece > 26.5 && piece < 29.5) VERTEX += swing * COLOR.b * COLOR.b - vec3(0.0, 0.5, 0.0) * dot(swing, swing) * 6.0 * COLOR.b;
	else if (piece > 25.5 && piece < 26.5) VERTEX += sway * 0.5 * COLOR.b;
	else if (piece < 23.5 && piece > 20.5 || piece > 29.5 && piece < 30.5) {
		VERTEX += NORMAL * breath * 0.009 * exp(-(rest.y - 1140.0) * (rest.y - 1140.0) / 28900.0) * smoothstep(235.0, 190.0, abs(rest.x));
		VERTEX += sway * smoothstep(960.0, 640.0, rest.y) * 1.4 * step(abs(rest.x), 290.0);
	}
}

void fragment() {
	if (lens_eats(FRAGCOORD.xy, length(VERTEX), 0.62, 0.30, 0.0)) discard;
	if ((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y > hidden_above) discard;
	vec3 p = rest, n = NORMAL, c;
	float open_ = COLOR.r, fold = COLOR.a, rough = 0.9, spec = 0.25, metal = 0.0, sheen = 0.5, high = 0.0, bump = 0.0;
	float px = max(length(fwidth(p)), 0.001), near = smoothstep(1.4, 0.35, px);
	float shade = mix(0.60, 1.0, smoothstep(0.02, 0.62, fold)) * mix(0.55, 1.0, open_);
	int k = int(piece + 0.5);
	if (k == 21 || k == 24 || k == 27) {             // thick felt
		float a = noise(p * 0.8) * 0.6 + noise(p * 1.9) * 0.4, b = noise(p * 0.03);
		c = web_lin3(red) * (1.0 + 0.10 * b + 0.16 * a * near);
		high = 0.00045 * a;
		sheen = 1.0;
	} else if (k == 22 || k == 28 || k == 29) {      // curly wool
		float a = abs(noise(p * 0.24)) + 0.6 * abs(noise(p * 0.53 + 4.0));
		c = web_lin3(white) * mix(0.80, 1.04, smoothstep(0.05, 0.55, a));
		high = 0.0020 * a;
		shade = mix(0.72, 1.0, smoothstep(0.1, 0.7, fold)) * mix(0.62, 1.0, open_);
		sheen = 0.25;
	} else if (k == 26) {
		vec3 w = vec3(p.x * 0.42, p.y * 0.055, p.z * 0.42);
		float a = noise(w) * 0.6 + noise(w * 2.1) * 0.4 * near;
		c = web_lin3(beard_tone) * (0.92 + 0.22 * a);
		high = 0.0016 * a;
		shade = mix(0.50, 1.0, smoothstep(0.0, 0.7, fold)) * mix(0.55, 1.0, open_);
		sheen = 0.2;
	} else if (k == 20) {                            // knitted gloves
		vec2 u = vec2(p.x * 0.8 + p.z * 0.6, p.y) * 1.25;
		float a = sin(u.x) * sin(u.y + 1.2 * sin(u.x)) * smoothstep(2.6, 0.9, px);
		c = web_lin3(white) * vec3(0.98, 0.97, 0.95) * (0.93 + 0.07 * a);
		high = 0.0004 * a;
		sheen = 0.3;
	} else if (k == 30) {                            // old brass
		float a = noise(p * 0.18), b = noise(p * vec3(2.2, 0.6, 2.2));
		c = mix(vec3(0.83, 0.60, 0.24), vec3(0.42, 0.27, 0.10), smoothstep(0.55, 0.05, open_) * 0.8 + 0.18 * smoothstep(0.1, 0.5, a));
		metal = 1.0;
		rough = 0.27 + 0.10 * a + 0.05 * b;
		spec = 0.5;
		sheen = 0.0;
		shade = mix(0.6, 1.0, open_);
	} else {                                         // black leather, waxed and worn
		float a = noise(p * 0.45) * 0.5 + noise(p * 1.1) * 0.5, b = noise(p * 0.028 + 3.0);
		bool sole = k != 23 && p.y < 19.5;
		c = mix(vec3(0.017, 0.015, 0.014), vec3(0.060, 0.048, 0.040), 0.30 * smoothstep(0.55, 0.95, fold) + 0.10 * smoothstep(0.15, 0.6, b));
		rough = 0.40 + 0.08 * smoothstep(0.0, 0.6, b) + 0.06 * a;
		high = 0.00020 * a * near;
		spec = 0.5;
		sheen = 0.0;
		if (sole) { c = vec3(0.050, 0.040, 0.034) * (1.0 + 0.3 * a); rough = 0.85; }
		else if (k != 23) {
			float seam = abs(p.y - 27.0);            // the seam above the sole and the cap over the toes
			shade *= 1.0 - 0.6 * smoothstep(5.0, 1.0, abs(p.y - 21.0));
			c = mix(c, vec3(0.16, 0.13, 0.10), 0.6 * smoothstep(0.9, 0.4, seam) * step(0.5, fract((p.z + p.x) * 0.16)) * near);
		} else shade *= mix(0.8, 1.0, open_);
	}
	c *= 1.0 - 0.75 * COLOR.g;
	if (soot > 0.0) {
		float s = 0.5 + 0.5 * noise(p * 0.012 + 40.0) + 0.30 * noise(p * 0.05) + 0.16 * noise(p * 0.22);
		float on = smoothstep(1.05 - soot * 1.15, 1.45 - soot * 1.15, s + 0.12 * (1.0 - fold));
		c = mix(c, vec3(0.018, 0.017, 0.016), on * 0.93);
		rough = mix(rough, 0.97, on);
		metal *= 1.0 - on;
		sheen *= 1.0 - 0.9 * on;
	}
	vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX), r1 = cross(dy, n), r2 = cross(n, dx);
	float det = dot(dx, r1);
	if (abs(det) > 1e-12) {
		vec3 lean = -(r1 * dFdx(high) + r2 * dFdy(high)) / det;
		n = normalize(n + lean * min(1.0, 1.4 / max(length(lean), 0.001)));
	}
	if (!FRONT_FACING) n = -n;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	c = mix(c, min(c * (1.0 + 1.6 * sheen) + 0.02 * sheen, vec3(0.95)), edge * step(0.01, sheen));
	ALBEDO = c * mix(0.72, 1.0, shade);
	NORMAL = n;
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = spec;
	AO = shade * mix(1.0, 0.4, COLOR.g);
	AO_LIGHT_AFFECT = 0.5;
	LIGHT_VERTEX = VERTEX + NORMAL * 0.004;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, wn = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz), look = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
		float dim = gi_shade(wp, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz));
		IRRADIANCE = vec4(gi_light(wp, wn) * dim, 1.0);
		RADIANCE = vec4((rough < 0.6 ? gi_mirror(wp, reflect(look, wn), rough) : gi_light(wp, wn)) * dim, 1.0);
	}
	WEB_LIGHT
}
