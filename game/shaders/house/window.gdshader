shader_type spatial;
// Window glass. It reflects the room, darkens the bright garden a little (as a camera filter would), and grows ice ferns in its corners. UV: metres from the lower left corner, UV2: size of the pane.
render_mode blend_premul_alpha, depth_draw_never, cull_disabled, specular_schlick_ggx, shadows_disabled;
#include "res://shaders/house/gi.gdshaderinc"

global uniform vec3 sun_dir;
global uniform vec3 sun_color;
global uniform float night;
uniform float milk = 0.0;           // 1: bath window, nothing can be seen through it
uniform float frost = 1.0;          // how far the ice has grown
uniform float filter_day = 0.58;    // part of the outside light that is taken away by day
uniform float filter_night = 0.66;  // and at night, so that the moonlight on the floor is brighter than the garden
varying vec3 wpos;
varying vec3 wn;

float hash(vec2 p) { uvec2 q = uvec2(ivec2(p) + 65536); uint n = q.x * 1597334677u ^ q.y * 3812015801u; n = n * 1664525u + 1013904223u; n ^= n >> 16u; n *= 1664525u; return float(n ^ (n >> 15u)) / 4294967295.0; }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { return 0.5 * noise(p) + 0.27 * noise(p * 2.03 + 7.1) + 0.15 * noise(p * 4.1 + 3.3) + 0.08 * noise(p * 8.3); }

// Keep each plume's orientation stable along its length. Rotating a whole
// world position by pixel noise used to turn the side branches into static.
float ferns(vec2 p, float footprint) {
	float best = 0.0;
	float detail = 1.0 - smoothstep(0.001, 0.0045, footprint);
	for (int k = 0; k < 3; k++) {
		float a = float(k) * 1.0472 + 0.43;
		vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * p;
		q.y += 0.021 * noise(q * 13.0 + float(k) * 5.0);
		float stem = abs(fract(q.y * 26.0) - 0.5) * 2.0;
		float side = abs(fract(q.x * 160.0 + stem * 1.9) - 0.5) * 2.0;
		float barbs = mix(0.33, max(0.0, 1.0 - side * 1.5), detail);
		float n = max(1.0 - stem * 7.0, barbs * (1.0 - stem) * 1.1);
		best = max(best, n * (0.45 + 0.55 * noise(q * 18.0 + 11.0)));
	}
	return clamp(best, 0.0, 1.0);
}

// A strip of condensation just above the frost. An elongated bead has a
// clear belly and a small highlight on the side facing the winter sky.
vec2 dew(vec2 p, float footprint) {
	vec2 cell = p * vec2(88.0, 65.0);
	vec2 id = floor(cell);
	vec2 center = vec2(hash(id), hash(id + 43.0)) * 0.56 + 0.22;
	vec2 local = (fract(cell) - center) / vec2(88.0, 65.0);
	float r = 0.0019 * pow(hash(id + 83.0), 2.5);
	vec2 q = local * vec2(1.0, 0.76);
	float dist = length(q);
	float aa = max(footprint * 0.55, 0.00008);
	float wet = (1.0 - smoothstep(r - aa, r + aa, dist)) * smoothstep(0.0, aa, r);
	float glint = 1.0 - smoothstep(0.0, aa + r * 0.54, length(q - vec2(-0.26, 0.46) * r));
	return vec2(wet, wet * glint);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec2 s = UV2;
	vec2 w = wpos.xz + wpos.yy * vec2(0.31, 0.77);
	vec2 c = vec2(min(UV.x, s.x - UV.x), UV.y);
	float top = s.y - UV.y;
	// ice starts in the lower corners, creeps along the lower edge, a little in the upper corners
	float low = exp(-length(c * vec2(1.0, 1.25)) / 0.052) + 0.40 * exp(-c.y / 0.018) + 0.16 * exp(-c.x / 0.012) + 0.42 * exp(-length(vec2(c.x, top)) / 0.026);
	float uneven = fbm(w * 13.0);
	float grow = low * (0.45 + 1.15 * uneven) * frost;
	float ice = smoothstep(0.16, 0.52, grow);
	float footprint = max(length(dFdx(UV)), length(dFdy(UV)));
	vec2 glass = vec2(dot(wpos.xz, vec2(wn.z, -wn.x)), wpos.y);
	float needle = 0.0;
	if (grow > 0.03) needle = ferns(glass, footprint) * smoothstep(0.05, 0.30, grow);
	float cover = clamp(ice * (0.42 + 0.35 * needle) + needle * 0.42, 0.0, 0.88);
	vec2 drops = vec2(0.0);
	if (footprint < 0.0028 && grow > 0.012 && milk < 0.5) {
		float wet = smoothstep(0.012, 0.09, grow) * (1.0 - ice);
		drops = dew(glass, footprint) * wet * (1.0 - smoothstep(0.001, 0.0028, footprint));
	}
	float haze = 0.008 * fbm(w * 5.0) + 0.012 * smoothstep(0.55, 0.8, fbm(w * 21.0)) * (1.0 - smoothstep(0.3, 0.9, UV.y));
	cover = max(cover + haze, milk * (0.90 + 0.06 * uneven));
	// ice and milk glass throw the light of the garden into the room
	float behind = max(dot(sun_dir, -wn), 0.0);
	vec3 glow = (sky_side * 0.42 + sky_down * 0.16 + sun_color * 0.10 * behind) * (1.0 - 0.5 * night);
	ALBEDO = vec3(0.62, 0.68, 0.74) * cover * 0.55;
	EMISSION = glow * (cover + 0.44 * drops.y) * vec3(0.90, 0.95, 1.0);
	ROUGHNESS = mix(0.035 + 0.05 * uneven, 0.55, clamp(cover * 1.6, 0.0, 1.0));
	SPECULAR = 0.5;
	float f = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 4.0);
	float take = mix(mix(filter_day, filter_night, night), 1.0, 0.75 * f);
	take = mix(take, 0.90, drops.x * 0.55);
	ALPHA = clamp(1.0 - (1.0 - take) * (1.0 - cover), 0.0, 1.0);
	PREMUL_ALPHA_FACTOR = 1.0;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		IRRADIANCE = vec4(gi_light(wp + wn * 0.18, n), 1.0);
		RADIANCE = vec4(gi_mirror(wp + wn * 0.18, reflect(normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz), n), ROUGHNESS), 1.0);
	}
}

// Lamps make a bright spot in the glass. Sun and moon are left out: a pane gets no shadow, so they would shine on its inner side right through the house. Their part comes from behind (glow).
void light() {
	if (!LIGHT_IS_DIRECTIONAL) {
		float nl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
		vec3 h = normalize(LIGHT + VIEW);
		float nh = clamp(dot(NORMAL, h), 0.0, 1.0), a = max(ROUGHNESS * ROUGHNESS, 0.003);
		float d = a * a / (PI * pow(nh * nh * (a * a - 1.0) + 1.0, 2.0));
		float f = 0.04 + 0.96 * pow(1.0 - clamp(dot(LIGHT, h), 0.0, 1.0), 5.0);
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * ATTENUATION * nl;
		SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * nl * min(d, 400.0) * f * 0.25;
	}
}
