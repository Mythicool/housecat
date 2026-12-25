shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// The bricks inside the fireplace. Years of fires have blackened them: most behind and above the flames, least at the bottom corners, where the heat burns the soot away again.
// The fire lamp stands a hand away from these walls, so its light is limited here. Else the back wall shows a white spot.
#include "res://shaders/house/gi.gdshaderinc"
uniform sampler2D tex_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 tile = vec2(0.5);
uniform float gain = 1.0;
varying vec3 place;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float soft(vec2 p) {
	vec2 i = floor(p), f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() { place = VERTEX; }

void fragment() {
	vec4 c = texture(tex_col, UV / tile);
	vec4 r = texture(tex_relief, UV / tile);
	vec2 g = (r.xy * 2.0 - 1.0) / gain;
	NORMAL = normalize(NORMAL + (TANGENT * g.x + BINORMAL * g.y) * 0.8);
	float cloud = soft(vec2(place.x + place.z, place.y) * 9.0) * 0.6 + soft(vec2(place.x - place.z, place.y) * 27.0) * 0.4;
	// tongues of soot that climb the walls and get wider
	float wide = 0.13 + 0.30 * smoothstep(0.10, 0.65, place.y);
	float black = 1.0 - smoothstep(wide * 0.45, wide * 1.25, abs(place.x) + 0.16 * (cloud - 0.5));
	black = max(black, smoothstep(0.34, 0.60, place.y + 0.22 * (cloud - 0.5)));
	black = max(black * smoothstep(0.03, 0.16, place.y), 0.42 + 0.30 * cloud);
	// Fine deposits darken the mortar and build up in streaks behind
	// the grate, where the brick is protected from the hottest flame.
	vec2 wall = vec2(place.x + sign(place.x) * max(0.0, -place.z - 0.10), place.y);
	float soot = soft(wall * vec2(40.0, 12.0) + cloud);
	float fleck = soft(wall * vec2(118.0, 93.0));
	black = clamp(black + 0.11 + (soot - 0.5) * 0.23 + (fleck - 0.5) * 0.09, 0.0, 0.975);
	vec3 clay = c.rgb * vec3(0.165, 0.212, 0.236);
	// Pale joints pick up carbon too. Blend away the red of fired clay
	// in the small recesses along the sides of the firebox.
	float chalk = dot(clay, vec3(0.30, 0.59, 0.11));
	clay = mix(clay, vec3(chalk), 0.39) * (0.62 + 0.44 * soot);
	vec3 coal = vec3(0.008, 0.007, 0.006) * (0.45 + 0.75 * cloud + 0.30 * fleck);
	ALBEDO = mix(clay, coal, black);
	ROUGHNESS = 1.0;
	AO = r.w;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		IRRADIANCE = vec4(gi_light(wp, wn) * gi_shade(wp, wn), 1.0);
		RADIANCE = vec4(0.0, 0.0, 0.0, 1.0);
	}
}

void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * min(ATTENUATION, 2.0) * LIGHT_COLOR / PI;
}
