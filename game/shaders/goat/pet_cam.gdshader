shader_type canvas_item;
// What a cheap camera makes of a picture: a lens that bends, a little grain, blocks in the dark, and at night the gray of its infrared lamp.
uniform float night = 0.0;          // 0 day .. 1 infrared
uniform float dice = 0.0;           // another number for each picture
uniform vec2 size = vec2(384.0, 216.0);

float hash(vec2 p) { return fract(sin(dot(p + dice, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec2 q = UV - 0.5;
	vec2 w = q * vec2(1.0, size.y / size.x);
	float r = dot(w, w);
	vec2 uv = 0.5 + q * (0.80 + 0.70 * r);                    // the corners reach the edge of the view, the middle bulges
	vec2 px = 1.0 / size;
	vec3 c = texture(TEXTURE, uv).rgb;
	vec3 soft = (texture(TEXTURE, uv + px * vec2(1.3, 0.4)).rgb + texture(TEXTURE, uv - px * vec2(1.3, 0.4)).rgb + texture(TEXTURE, uv + px * vec2(-0.4, 1.3)).rgb + texture(TEXTURE, uv + px * vec2(0.4, -1.3)).rgb) * 0.25;
	c = max(c + (c - soft) * 0.75, 0.0);                      // sharpened far too much, as they all do
	float l = dot(c, vec3(0.30, 0.59, 0.11));
	c = mix(vec3(l), c, 0.80);
	c = mix(c, vec3(0.90, 1.0, 0.95) * pow(l, 0.86) * 1.12, night);
	vec2 block = floor(UV * size / 8.0);
	float g = hash(floor(UV * size)) - 0.5, b = hash(block + 71.0) - 0.5;
	float dark = 1.0 - smoothstep(0.0, 0.7, l);
	c += g * mix(0.050, 0.11, max(dark * 0.6, night)) + b * 0.020 * dark;
	c *= 1.0 - 1.15 * r * mix(1.0, 1.9, night);               // darker corners, the lamp does not reach them
	c = floor(c * 40.0 + 0.5 + g * 0.6) / 40.0;
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
