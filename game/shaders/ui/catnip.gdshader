shader_type canvas_item;
// The world as a cat sees it with catnip in the nose: it breathes. Slow waves and slow colours, nothing flickers.
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
global uniform float game_time;
uniform float how = 0.0;         // 0 nothing .. 1 all of it
uniform float moves = 1.0;       // 0: only colours, for people who get sick
uniform float rush = 0.0;        // 0 .. 1 in the last two seconds

vec3 turn(vec3 c, float a) {     // turns the colour circle
	const vec3 k = vec3(0.57735);
	return c * cos(a) + cross(k, c) * sin(a) + k * dot(k, c) * (1.0 - cos(a));
}

void fragment() {
	vec2 p = SCREEN_UV - 0.5;
	float r = length(p * vec2(1.7, 1.0));
	float edge = smoothstep(0.12, 0.85, r);
	float t = game_time;
	vec2 wave = vec2(sin(p.y * 9.0 + t * 1.1) + 0.5 * sin(p.y * 17.0 - t * 0.8), cos(p.x * 8.0 + t * 0.9) + 0.5 * sin(p.x * 15.0 + t * 0.7));
	vec2 off = (wave * 0.0065 * (0.25 + edge) + p * 0.030 * sin(t * 0.75) * edge) * how * moves * (1.0 + rush * 0.8);
	vec2 rim = min(SCREEN_UV, 1.0 - SCREEN_UV);           // nothing is there beyond the edge of the picture
	float inner = smoothstep(0.0, 0.09, min(rim.x, rim.y));
	off *= inner;
	vec2 uv = clamp(SCREEN_UV + off, vec2(0.001), vec2(0.999));
	vec2 split = p * 0.012 * edge * how * inner * (1.0 + rush);
	vec3 c = vec3(textureLod(screen, clamp(uv + split, vec2(0.0), vec2(1.0)), 0.0).r, textureLod(screen, uv, 0.0).g, textureLod(screen, clamp(uv - split, vec2(0.0), vec2(1.0)), 0.0).b);
	vec3 warm = turn(c, 0.28 * sin(t * 0.55 + r * 2.4) + 0.95 * edge * sin(t * 0.38));
	float g = dot(c, vec3(0.30, 0.59, 0.11));
	warm = mix(vec3(g), warm, 1.35);
	vec3 glow = 0.5 + 0.5 * cos(vec3(0.0, 2.1, 4.2) + r * 5.0 - t * 0.9);
	warm += glow * edge * (0.10 + 0.10 * rush);
	COLOR = vec4(mix(c, max(warm, vec3(0.0)), how), 1.0);
}
