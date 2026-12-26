shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"
#include "res://shaders/house/package_ink.gdshaderinc"

uniform int product = 0;

// Grain beds carry a continuous printed pattern behind the individual
// modelled pieces. A vertex tag selects the wall, top or loose pieces.
void vertex() {
	COLOR.rgb = pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4));
}

vec3 seed_at(vec2 xy) {
	vec3 p = fract(xy.xyx * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.xxy + p.yzz) * p.zyx);
}

float stitch_holes(vec2 v, float aa) {
	vec2 q = abs(v - 0.5) - vec2(0.102);
	return pk_ink(length(q) - 0.051, aa);
}

vec3 old_button(float h) {
	if (h < 0.23) return vec3(0.12, 0.239, 0.264);
	if (h < 0.45) return vec3(0.43, 0.151, 0.064);
	if (h < 0.71) return vec3(0.67, 0.50, 0.28);
	return h > 0.86 ? vec3(0.23, 0.326, 0.209) : vec3(0.82, 0.73, 0.55);
}

void fragment() {
	vec3 flat_n = NORMAL;
	vec3 c = COLOR.rgb;
	vec2 mm = UV * (COLOR.a > 0.9 ? vec2(276.0, 82.0) : vec2(88.0));
	float footprint = max(length(fwidth(mm)), 0.001);
	float aa = 0.53 * length(fwidth(UV)) + 0.001;
	float sheen = 0.71;
	vec2 slope = vec2(0.0);
	if (COLOR.a > 0.65) {
		// The fine powders only need granular variations in value.
		int id = clamp(product, 0, 14);
		const float widths[15] = {0.79, 1.36, 3.5, 5.1, 8.3, 7.9, 3.8, 1.34, 8.8, 4.8, 10.4, 7.3, 2.75, 12.3, 13.7};
		float columns = round(276.0 / widths[id]);
		float width = 276.0 / columns;
		float focus = 1.0 - smoothstep(0.23, 1.22, footprint / width);
		vec2 p = mm / width;
		if (id == 0 || id == 1 || id == 7 || id == 12) {
			vec3 grit = seed_at(floor(p * 2.0));
			float depth = id == 12 ? 0.45 : 0.22;
			c *= 1.0 + depth * (grit.x - 0.5) * focus;
			slope = (grit.yz - 0.5) * focus * depth;
		} else if (focus > 0.0) {
			// Pick the foremost seed among overlapping, independently
			// tilted ovals, wrapping the lookup at the back of the glass.
			float best = 5.0;
			vec2 q = vec2(0.0);
			vec2 local = vec2(0.0);
			vec3 rnd = vec3(0.0);
			for (int y = -1; y <= 1; y++) {
				for (int x = -1; x <= 1; x++) {
					vec2 cell = floor(p) + vec2(float(x), float(y));
					vec3 hash = seed_at(vec2(mod(cell.x, columns), cell.y) + float(id) + 0.752);
					vec3 tilt = fract(hash.zyx * vec3(83.4, 43.5, 17.6));
					vec2 delta = p - cell - 0.5 - (hash.xy - 0.5) * 0.88;
					vec2 axis = normalize(tilt.xy - 0.4999);
					vec2 test = vec2(dot(delta, axis), dot(delta, vec2(-axis.y, axis.x)));
					float aspect = id == 2 || id == 6 ? 1.99 : (id == 14 ? 1.04 : 1.05 + 0.83 * tilt.z);
					test *= vec2(0.82, aspect) * (0.87 + 0.30 * hash.z);
					float dist = length(test);
					float weight = max(0.0, dist - 0.42) + dist * 0.28 - hash.z * 0.137;
					if (weight < best) {
						best = weight;
						q = test;
						rnd = tilt;
						local = delta;
					}
				}
			}
			float edge = max(0.015, footprint * 0.47 / width);
			float d = length(q) - 0.548;
			float gloss = 1.0 - smoothstep(0.02, 0.62, length(q + vec2(0.07, 0.16)));
			vec3 grain = c * (0.52 + 0.54 * rnd.z + 0.51 * gloss);
			if (id == 4) {
				float opening = length((q - vec2(0.18, 0.0)) * vec2(1.45, 1.0));
				grain *= 1.0 - 0.78 * pk_ink(opening - 0.29, edge);
				grain *= 1.0 + 0.17 * pk_ink(abs(opening - 0.34) - 0.044, edge);
			} else if (id == 5 || id == 8) {
				float crack = abs(q.y + 0.064 * sin(q.x * 9.0) + (id == 8 ? 0.22 : 0.0));
				grain *= 1.0 - 0.72 * pk_ink(crack - 0.049, edge);
			} else if (id == 13) {
				grain = old_button(rnd.x) * (0.72 + gloss * 0.27);
				grain *= 1.0 + 0.41 * pk_ink(abs(d + 0.079) - 0.038, edge);
				grain *= 1.0 - 0.92 * stitch_holes(q + 0.5, edge);
			} else if (id == 14) {
				float angle = atan(q.x + 0.0001, 0.60 - q.y);
				float rib = cos(angle * 27.0);
				d += 0.026 * rib + 0.23 * max(0.0, q.y);
				grain *= vec3(1.11, 0.80, 0.67) + vec3(0.22 * rib + 0.19 * rnd.x);
			}
			float kernel = pk_ink(d, edge);
			c = mix(c, mix(c * (0.24 + 0.34 * rnd.y), grain, kernel), focus);
			slope = local * kernel * focus * 0.54;
		}
	} else if (product == 13 && COLOR.a > 0.36) {
		c *= 1.0 - 0.94 * stitch_holes(UV, aa);
		sheen = 0.36;
	}
	ALBEDO = c;
	NORMAL = normalize(NORMAL + TANGENT * slope.x + BINORMAL * slope.y);
	ROUGHNESS = sheen;
	SPECULAR = 0.31;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
		vec4 irr, rad;
		gi_all(wp, wn, normalize((INV_VIEW_MATRIX * vec4(flat_n, 0.0)).xyz), wv, ROUGHNESS, irr, rad);
		IRRADIANCE = irr;
		RADIANCE = rad;
	}
}
