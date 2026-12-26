shader_type spatial;
render_mode specular_schlick_ggx, cull_disabled;
// The lids of the great eye and the face around it. UV.x: -1 .. 1 along the eye, UV.y: 0 at the edge of the lid .. 1 far out, UV2.x: 1 upper, -1 lower. Every place is worked out from the angles, so a blink costs nothing.
#include "res://src/gen/sdf_mesher_lib.gdshaderinc"
#include "res://shaders/under/cave.gdshaderinc"
#include "eye_shape.gdshaderinc"
float sq(float x) { return x * x; }
uniform vec3 skin_tone : source_color = vec3(0.80, 0.605, 0.50);
uniform vec3 blush : source_color = vec3(0.80, 0.42, 0.34);
uniform vec3 back_light = vec3(0.0);
uniform float squeeze = 0.0;             // 1: pressed shut, all wrinkles
varying vec3 rest;
varying vec2 where;                      // ax, distance from the edge of the lid in radians
varying float side;
varying float lip;
varying float shut_;

vec3 lid_place(vec2 uv, float s) {
	float ax = uv.x * 1.55, m = lid_line(ax, s), v = max(uv.y, 0.0);
	float edge = smoothstep(0.0, 0.05, v), far_ = pow(max(v - 0.03, 0.0) / 0.97, 1.7);
	float ay = mix(m, s * 1.5, far_), d = abs(ay - m), corner = smoothstep(WIDE - 0.10, WIDE + 0.10, abs(ax));
	float h = mix(-0.06, 0.085, max(edge * (2.0 - edge), smoothstep(WIDE + 0.03, WIDE + 0.16, abs(ax))));          // the rim goes down into the wet, so there is no gap
	float o = s > 0.0 ? lids.x : lids.y;
	if (s > 0.0) h += (0.075 * smoothstep(0.17, 0.30, d) - 0.045 * exp(-sq((d - 0.165) / 0.022))) * smoothstep(0.15, 0.7, o) * (1.0 - 0.6 * corner);
	else h += (0.045 * exp(-sq((d - 0.26) / 0.10)) - 0.020 * exp(-sq((d - 0.13) / 0.015))) * (1.0 - corner);
	// pressed shut: folds run together at the corners
	h += squeeze * 0.035 * sin(d * 58.0 + ax * ax * 5.0) * smoothstep(0.02, 0.12, d) * smoothstep(1.0, 0.2, d);
	return face_place(ax, ay, h + cornea_lift(ax, ay));
}

void vertex() {
	side = UV2.x;
	const float e = 0.004;
	vec3 p = lid_place(UV, side), a = lid_place(UV + vec2(e, 0.0), side), b = lid_place(UV + vec2(0.0, e), side);
	vec3 n = normalize(cross(b - p, a - p)) * side;
	NORMAL = dot(n, vec3(0.0, 0.0, -1.0)) < -0.2 ? -n : n;
	VERTEX = p;
	float ax = UV.x * 1.55, m = lid_line(ax, side), far_ = pow(max(UV.y - 0.03, 0.0) / 0.97, 1.7);
	where = vec2(ax, abs(mix(m, side * 1.5, far_) - m));
	// marks stay on the skin while it moves: measured from the edge outwards
	rest = vec3(sin(clamp(ax, -1.0, 1.0)) * 12.0 + ax, side * (3.0 + where.y * 11.0), side * 5.0);
	lip = 1.0 - smoothstep(0.012, 0.050, UV.y);
	shut_ = 1.0 - clamp(side > 0.0 ? lids.x : lids.y, 0.0, 1.0);
}

void fragment() {
	vec3 mm = rest;
	float corner = smoothstep(WIDE - 0.12, WIDE + 0.02, abs(where.x));
	float n1 = noise(mm * 0.35), n2 = noise(mm * 1.1), n3 = noise(mm * 4.6);
	vec3 c = skin_tone * (1.0 + 0.07 * n1 + 0.06 * n2 + 0.05 * n3);
	float near_ = exp(-where.y * 7.0);
	c = mix(c, blush, clamp(near_ * 0.34 + 0.10 * n1 + (side < 0.0 ? 0.13 : 0.05), 0.0, 0.7));
	c = mix(c, vec3(0.52, 0.30, 0.30), (side < 0.0 ? 0.30 : 0.14) * exp(-sq((where.y - 0.24) / 0.13)));          // tired
	// blue and red threads below the thin skin of the upper lid
	float thread = smoothstep(0.93, 1.0, 1.0 - abs(noise(vec3(mm.xy * 0.42 + n1, 3.0)))) * smoothstep(0.55, 0.05, where.y);
	c = mix(c, vec3(0.50, 0.33, 0.40), thread * 0.30);
	// creases run along the lid, crow's feet away from the outer corner
	float along = noise(vec3(mm.x * 0.35, mm.y * 3.2, 9.0)) * 0.6 + noise(vec3(mm.x * 0.8, mm.y * 8.0, 2.0)) * 0.4;
	vec2 foot = vec2(where.x - WIDE * 0.92, (rest.y - side * 3.0) / 11.0);
	float ray = atan(foot.y, max(foot.x, 0.001)), crow = smoothstep(0.02, 0.2, foot.x) * smoothstep(0.75, 0.3, foot.x) * smoothstep(0.55, 1.0, sin(ray * 17.0 + n1)) * (0.4 + squeeze);
	float crease = smoothstep(0.18, 0.55, along) * (0.6 + 0.8 * shut_) * (1.0 - 0.75 * corner) + crow;
	c *= 1.0 - 0.22 * clamp(crease, 0.0, 1.0);
	float pore = smoothstep(0.42, 0.75, noise(mm * vec3(7.5, 7.5, 1.0) + 31.0)) * smoothstep(0.05, 0.2, where.y);
	c *= 1.0 - 0.14 * pore;
	float rough = 0.50 + 0.10 * n2, shine = 0.45;
	// the wet rim, and the little pink hill in the inner corner
	float wet = lip * (1.0 - smoothstep(WIDE, WIDE + 0.06, abs(where.x)));
	c = mix(c, vec3(0.68, 0.33, 0.30), wet * 0.80);
	c = mix(c, vec3(0.70, 0.30, 0.28), smoothstep(-WIDE + 0.17, -WIDE + 0.02, where.x) * smoothstep(-WIDE - 0.05, -WIDE + 0.02, where.x) * exp(-where.y * 24.0));
	rough = mix(rough, 0.16, wet);
	vec3 bump = vec3(noise(mm * 2.4), noise(mm * vec3(1.2, 6.0, 1.0) + 17.0), noise(mm * 2.4 + 41.0)) * 0.10 + vec3(n3) * 0.03;
	bump.y += (crease * 0.10 + 0.30 * dFdy(crease)) * side;
	vec3 wn0 = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(bump, 0.0)).xyz * (1.0 - wet));
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, wn = normalize(mat3(INV_VIEW_MATRIX) * NORMAL), look = normalize(wp - CAMERA_POSITION_WORLD);
	float deep = mix(1.0, 0.55, exp(-sq((where.y - 0.165) / 0.03)) * step(0.0, side) * (1.0 - shut_) * (1.0 - corner));
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = shine;
	AO = deep;
	AO_LIGHT_AFFECT = 0.5;
	vec3 l = cave_light(wp, wn) * 1.4 + back_light * (0.35 + 0.65 * max(-wn.y, 0.0));
	IRRADIANCE = vec4(mix(l, l * vec3(1.14, 0.96, 0.88), 0.6) * deep, 1.0);
	RADIANCE = vec4(cave_mirror(wp, reflect(look, wn), rough) * deep, 1.0);
}

#include "eye_light.gdshaderinc"
