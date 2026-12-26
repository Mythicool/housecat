shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The light behind the crack below the sofa (src/under/way_in.gd): a hall that is far too deep for a floor. UV in metres: x along the crack, y up from the floor.
global uniform float game_time;
uniform vec2 size = vec2(0.492, 0.036);
uniform float glow = 1.0;          // already divided by the exposure of the house

float ripple(float x) { return sin(x * 7.1) * 0.5 + sin(x * 17.3 + 1.7) * 0.3 + sin(x * 41.0 + 4.1) * 0.2; }

void fragment() {
	vec2 at = UV / size;
	float x = at.x * 2.0 - 1.0;
	// The deeper place slides against the edge when the eye moves, so the crack is a window and not a lamp.
	float deep = x + VIEW.x * 0.35 / max(abs(VIEW.z), 0.25);
	float beam = (1.0 - smoothstep(0.25, 1.0, abs(x))) * (0.62 + 0.24 * ripple(deep * 1.6 + game_time * 0.05));
	// A few motes that rise, each in a lane of its own.
	float lane = floor(deep * 14.0), r = fract(sin(lane * 127.1) * 43758.5);
	vec2 mote = vec2((fract(deep * 14.0) - 0.3 - 0.4 * r) / 14.0 * size.x * 0.5, (at.y - fract(r * 7.0 + game_time * (0.05 + 0.07 * r))) * size.y);
	float dust = (1.0 - smoothstep(0.0004, 0.0011, length(mote))) * step(0.35, r);
	float breath = 0.90 + 0.10 * sin(game_time * 1.3);
	vec3 far = mix(vec3(1.0, 0.36, 0.05), vec3(1.0, 0.56, 0.16), smoothstep(0.0, 1.0, beam));
	ALBEDO = far * (beam * mix(1.0, 0.45, at.y) + dust * 0.6) * breath * glow;
}
