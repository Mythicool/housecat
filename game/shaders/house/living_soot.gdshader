shader_type spatial;
render_mode unshaded;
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

void sun_on(vec3 L_, vec3 C_, vec3 N_, vec3 V_, vec3 A_, float R_, inout vec3 D_, inout vec3 S_) {
	D_ += clamp(dot(N_, L_), 0.0, 1.0) * min(1.0, 2.0) * C_ / PI;
}

void fragment() {
	vec4 c = web_lin4(texture(tex_col, UV / tile));
	vec4 r = texture(tex_relief, UV / tile);
	vec2 g = (r.xy * 2.0 - 1.0) / gain;
	NORMAL = normalize(NORMAL + (TANGENT * g.x + BINORMAL * g.y) * 0.8);
	float cloud = soft(vec2(place.x + place.z, place.y) * 9.0) * 0.6 + soft(vec2(place.x - place.z, place.y) * 27.0) * 0.4;
	// tongues of soot that climb the walls and get wider
	float wide = 0.13 + 0.30 * smoothstep(0.10, 0.65, place.y);
	float black = 1.0 - smoothstep(wide * 0.45, wide * 1.25, abs(place.x) + 0.16 * (cloud - 0.5));
	black = max(black, smoothstep(0.34, 0.60, place.y + 0.22 * (cloud - 0.5)));
	black = max(black * smoothstep(0.03, 0.16, place.y), 0.42 + 0.30 * cloud);
	ALBEDO = mix(c.rgb * vec3(0.40, 0.36, 0.33), vec3(0.009, 0.0085, 0.008) * (0.7 + 0.7 * cloud), clamp(black, 0.0, 0.97));
	ROUGHNESS = 1.0;
	AO = r.w;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		IRRADIANCE = vec4(gi_light(wp, wn) * gi_shade(wp, wn), 1.0);
		RADIANCE = vec4(0.0, 0.0, 0.0, 1.0);
	}
	WEB_LIGHT_OWN
}

