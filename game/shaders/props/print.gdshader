shader_type spatial;
// INSTANCE_CUSTOM holds colour and birth time. COLOR.a is strength, COLOR.r
// is zero in snow and COLOR.g then distinguishes left and right paws.
render_mode blend_mix, depth_draw_never;
#include "res://shaders/house/gi.gdshaderinc"
global uniform float game_time;
uniform float life = 75.0;
varying vec4 tone;
varying float wet;

void vertex() {
	tone = INSTANCE_CUSTOM;
	wet = COLOR.a * (1.0 - smoothstep(life * 0.5, life, game_time - tone.w));
}

float dot_at(vec2 p, vec2 at, vec2 r) { return 1.0 - smoothstep(0.72, 1.0, length((p - at) / r)); }

// Two lobes towards the toes, three scallops at the heel. The inner
// middle toe leads and the outer toes curl towards it. No claw marks.
float snow_edge(vec2 p) {
	vec2 q = vec2(abs(p.x), p.y);
	float pad = length(q - vec2(0.135, 0.222)) - 0.219;
	pad = min(pad, length(q - vec2(0.252, 0.439)) - 0.207);
	pad = min(pad, length(q - vec2(0.0, 0.488)) - 0.190);
	vec2 side = q - vec2(0.583, -0.122 + 0.033 * sign(p.x));
	side.x -= 0.24 * side.y;
	float outer = length(side * vec2(1.0, 0.74)) - 0.174;
	float inner = min(length((p - vec2(-0.211, -0.521)) * vec2(1.0, 0.71)),
	                  length((p - vec2(0.211, -0.427)) * vec2(1.0, 0.71))) - 0.174;
	return min(pad, min(inner, outer));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	if (COLOR.r < 0.5) {
		p.x *= COLOR.g * 2.0 - 1.0;
		vec2 pixel = fwidth(p);
		float width = max(pixel.x, pixel.y);
		float detail = 1.0 - smoothstep(0.025, 0.12, width);
		// A print keeps the same broken edge as the camera moves. Resolve
		// the coarse clumps before showing individual crumbs on the lip.
		float seed = fract(tone.w * 0.732) * 6.283;
		vec2 lump = sin(vec2(13.0 * p.x + 9.0 * p.y, 17.0 * p.y - 6.0 * p.x) + seed);
		vec2 grain = sin(vec2(31.0 * p.x - 25.0 * p.y, 34.0 * p.y + 14.0 * p.x) + 3.7 * lump.yx - seed);
		float broken = detail * (lump.x * lump.y + 0.44 * grain.x * grain.y);
		float edge = snow_edge(p) + 0.017 * broken;
		float blur = min(0.093, width * 0.38);
		float hollow = 1.0 - smoothstep(-0.083 - blur, 0.025 + blur, edge);
		float lip = 1.0 - smoothstep(0.0, 0.096, abs(edge - 0.025));
		// Differentiate in view space so even a turned paw catches light
		// on the inward slope of its hollow and on the opposite outer rim.
		float rise = (0.00057 + 0.00018 * broken) * lip - 0.00126 * hollow;
		vec3 x = dFdx(VERTEX);
		vec3 y = dFdy(VERTEX);
		vec3 sx = cross(y, NORMAL);
		vec3 sy = cross(NORMAL, x);
		float det = dot(x, sx);
		vec3 slope = (sx * dFdx(rise) + sy * dFdy(rise)) * (sign(det) / max(abs(det), 1e-12));
		NORMAL = normalize(NORMAL - detail * slope);
		ALBEDO = mix(vec3(0.82, 0.86, 0.92), tone.rgb * (0.56 + 0.075 * broken), hollow);
		ALPHA = wet * (1.0 - smoothstep(0.008 - blur, 0.116 + blur, edge));
		ROUGHNESS = 0.75;
		SPECULAR = 0.25;
		// Match the lawn's skylight. Indoor mirror and bounce probes would
		// darken the displaced powder even when the surrounding snow is lit.
		vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec3 sky_light = mix(sky_side, sky_up * 1.15, max(n.y, 0.0));
		IRRADIANCE = vec4(sky_light * 0.75 + sky_side * 0.15, 1.0);
		RADIANCE = vec4(sky_light * 0.5, 1.0);
	} else {
		float a = dot_at(p, vec2(0.0, 0.34), vec2(0.42, 0.36));
		a = max(a, dot_at(p, vec2(-0.56, -0.04), vec2(0.19, 0.25)));
		a = max(a, dot_at(p, vec2(0.56, -0.04), vec2(0.19, 0.25)));
		a = max(a, dot_at(p, vec2(-0.22, -0.46), vec2(0.19, 0.26)));
		a = max(a, dot_at(p, vec2(0.22, -0.46), vec2(0.19, 0.26)));
		ALBEDO = tone.rgb;
		ALPHA = a * wet;
		ROUGHNESS = 0.18;
		if (gi_on > 0.5) {
			vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
			vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
			IRRADIANCE = vec4(gi_light(wp, n) * gi_shade(wp, n), 1.0);
			RADIANCE = vec4(gi_mirror(wp, reflect(normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz), n), ROUGHNESS), 1.0);
		}
	}
}
