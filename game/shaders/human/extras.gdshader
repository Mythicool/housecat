shader_type spatial;
render_mode unshaded, cull_disabled;
// Frame of the glasses, watch, teeth, gums and tongue (human_extras.gd). CUSTOM0.w says what a point is.
#include "res://shaders/web_bones.gdshaderinc"
#include "res://shaders/house/near_lens.gdshaderinc"
#include "res://shaders/house/gi.gdshaderinc"
#include "res://src/gen/sdf_mesher_lib.gdshaderinc"
const int HORN = 0;
const int METAL = 1;
const int STRAP = 2;
const int DIAL = 3;
const int TOOTH = 4;
const int GUM = 5;
const int TONGUE = 6;
uniform float glasses_on = 1.0;
uniform float watch_on = 1.0;
uniform float clock = 13.0;              // the hour that the watch shows
uniform float mouth_light = 0.35;        // how much light comes into the mouth
varying vec3 rest;
varying flat int kind;

void vertex() {
	WEB_BONES
	rest = CUSTOM0.xyz * 1000.0;
	kind = int(CUSTOM0.w + 0.5);
	bool on_head = rest.y > 1540.0, mouth = kind >= TOOTH;
	if (!mouth && (on_head ? glasses_on : watch_on) < 0.5) VERTEX = vec3(0.0);
}

float hand(vec2 p, float turn, float long_, float wide) {
	vec2 d = vec2(sin(turn), cos(turn));
	float a = dot(p, d), b = abs(dot(p, vec2(d.y, -d.x)));
	return max(b - wide * mix(1.0, 0.5, clamp(a / long_, 0.0, 1.0)), max(a - long_, -a - 2.6));
}

void fragment() {
	if (lens_eats(FRAGCOORD.xy, length(VERTEX), 0.62, 0.30, 0.0)) discard;
	vec3 c = vec3(0.5);
	float rough = 0.4, metal = 0.0, spec = 0.5, ao = 1.0, inside = 0.0;
	vec3 n = normalize(NORMAL);
	if (kind == HORN) {                  // tortoise shell: honey with dark clouds
		float a = noise(rest * vec3(0.16, 0.16, 0.10)), b = noise(rest * 0.42 + 7.0);
		float k = smoothstep(-0.35, 0.40, a + 0.45 * b);
		c = mix(vec3(0.190, 0.072, 0.020), vec3(0.018, 0.0085, 0.0055), k);
		rough = 0.16;
	} else if (kind == METAL) {
		c = vec3(0.62, 0.60, 0.57);
		metal = 1.0;
		rough = 0.24 + 0.06 * noise(rest * 1.7);
	} else if (kind == STRAP) {
		float grain = noise(rest * 1.1) * 0.6 + noise(rest * 2.7) * 0.4, across = abs(fract(UV.x + 0.25) - 0.5) * 4.0;       // 0 .. 2 around the bar
		c = vec3(0.115, 0.050, 0.022) * (1.0 + 0.30 * grain);
		float stitch = smoothstep(0.045, 0.015, abs(abs(across - 1.0) - 0.66)) * step(0.35, fract(UV.y / 2.0));
		c = mix(c, vec3(0.30, 0.20, 0.11), stitch * 0.8);
		rough = 0.55 + 0.1 * grain;
	} else if (kind == DIAL) {
		vec2 p = UV;
		float r = length(p), a = atan(p.x, p.y), px = fwidth(p.x) + 1e-4;
		c = vec3(0.80, 0.765, 0.68);
		float five = abs(mod(a + PI / 12.0, TAU / 12.0) - PI / 12.0) * r, one = abs(mod(a + PI / 60.0, TAU / 60.0) - PI / 60.0) * r;
		float ink = max(smoothstep(0.45 + px, 0.45 - px, five) * step(11.2, r) * step(r, 14.6), 0.7 * smoothstep(0.14 + px, 0.14 - px, one) * step(13.4, r) * step(r, 14.6));
		ink = max(ink, smoothstep(px, -px, min(hand(p, clock * TAU / 12.0, 8.2, 0.75), hand(p, clock * TAU, 12.6, 0.50))));
		ink = max(ink, smoothstep(1.3 + px, 1.3 - px, r));
		c = mix(c, vec3(0.030, 0.034, 0.045), ink);
		rough = 0.5;
	} else if (kind == TOOTH) {
		c = mix(vec3(0.74, 0.685, 0.575), vec3(0.76, 0.735, 0.67), smoothstep(-60.0, -68.0, rest.y - 1606.0)) * (1.0 + 0.03 * noise(rest * 0.4));
		rough = 0.18;
		inside = 1.0;
	} else {
		float bumps = noise(rest * 1.5) * 0.5 + noise(rest * 0.4) * 0.5;
		c = (kind == GUM ? vec3(0.44, 0.150, 0.135) : vec3(0.56, 0.215, 0.200)) * (1.0 + 0.12 * bumps);
		if (kind == TONGUE) c *= 1.0 - 0.25 * exp(-rest.x * rest.x / 3.0);
		rough = 0.30;
		inside = 1.0;
	}
	if (inside > 0.5) ao = mouth_light * mix(1.0, 0.10, smoothstep(-16.0, kind == TONGUE ? 34.0 : 14.0, rest.z + 78.0));
	if (!FRONT_FACING) n = -n;
	ALBEDO = c * mix(1.0, max(ao * 1.6, 0.05), inside);
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = spec * mix(1.0, ao, inside);
	NORMAL = n;
	AO = ao;
	AO_LIGHT_AFFECT = inside;
	LIGHT_VERTEX = VERTEX + n * 0.004;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, wn = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz), w = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
		float dim = gi_shade(wp, wn);
		IRRADIANCE = vec4(gi_light(wp, wn) * dim, 1.0);
		RADIANCE = vec4(gi_mirror(wp, reflect(w, wn), rough) * dim, 1.0);
	}
	WEB_LIGHT
}
