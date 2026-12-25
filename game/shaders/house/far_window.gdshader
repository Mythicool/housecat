shader_type spatial;
// Windows of the neighbours. Some are lit in the evening. lights: share of the windows with light, set by the garden every hour.
render_mode unshaded;
uniform float lights = 0.0;
global uniform vec3 sky_side;
varying flat float id;
varying flat float lantern;

void vertex() {
	id = fract(sin(dot(vec3(COLOR.r * 91.0, COLOR.g * 47.0, COLOR.b * 13.0), vec3(12.9898, 78.233, 37.719))) * 43758.5453);
	lantern = step(dot(COLOR.rgb, COLOR.rgb), 0.00001);
}

void fragment() {
	float on = lights > 0.0 ? step(id, lights) : 0.0;
	vec3 warm = mix(vec3(1.0, 0.57, 0.23), vec3(1.0, 0.80, 0.55), id);
	vec2 px = max(fwidth(UV), vec2(0.0001));
	vec2 edge = min(UV, 1.0 - UV);
	vec2 bar = min(abs(UV - vec2(0.50, 0.44)), edge);
	// Coverage of the sash, even when only a few pixels high through the glass.
	vec2 area = clamp((vec2(0.020, 0.016) - bar) / px + 0.5, 0.0, 1.0);
	area = min(area, vec2(0.040, 0.032) / px);
	float sash = 1.0 - (1.0 - area.x) * (1.0 - area.y);
	float hem = 0.06 + 0.49 * fract(id * 19.7);
	float blind = 1.0 - smoothstep(hem - px.y, hem + px.y, UV.y);
	float t = 2.0 * UV.y - 1.0;
	float border = 0.05 + 0.12 * fract(id * 13.1) + 0.12 * t * t;
	float folds = 1.0 - smoothstep(border - px.x, border + px.x, edge.x);
	float curtain = mix(blind, folds, step(0.48, fract(id * 7.1)));
	float shade = 1.0 - (0.44 + 0.25 * id) * curtain;
	vec3 glass = sky_side * mix(0.36, 0.12, UV.y) * (0.85 + 0.3 * id);
	vec3 room = warm * (0.91 - 0.45 * UV.y) * shade;
	vec3 pane = mix(glass * (0.85 + 0.36 * curtain), room + glass * 0.18, on);
	pane *= 0.78 + 0.22 * smoothstep(0.0, 0.13, min(edge.x, edge.y));
	vec3 wood = sky_side * 0.22 + on * warm * 0.11;
	vec3 bulb = mix(sky_side * 0.18, warm * 1.3, on);
	ALBEDO = mix(mix(pane, wood, sash), bulb, lantern);
}
