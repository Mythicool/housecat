shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The cellar walls: every brick is one of its own, and every joint too. The shader counts rows and columns as shell_walls.gd has laid them, so it knows for each point which brick it is and how far the next joint.
// Over both lies what a century does to a wall: damp that climbs up from the floor and leaves salt where it dries, soot above the pipe, runs of water, and an old coat of lime that comes off in plates.
// COLOR: 1, darker inside of the holes where a brick is missing.
#include "res://shaders/under/cave.gdshaderinc"
uniform sampler2D stone_map : filter_linear_mipmap_anisotropic, repeat_enable;          // stone_tex.gdshaderinc
uniform sampler2D stone_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D close_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D close_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 mid = vec3(18.0, 0.0, 0.0);          // the middle of this wall, the way along it, half its length, its number
uniform vec3 way = vec3(0.0, 0.0, -1.0);
uniform vec3 face = vec3(1.0, 0.0, 0.0);          // where it looks
uniform float half_long = 28.0;
uniform float number = 0.0;                       // of the wall
uniform bool mortar = false;
uniform vec4 soot = vec4(0.0);                    // two places on this wall where a fire has smoked: x, y, x, y
const vec2 BRICK = vec2(3.0, 0.92);
const vec2 CELL = vec2(3.16, 1.08);
const float TOP = 24.0;
varying vec3 place;
varying vec3 up;

vec4 luck(vec2 c) {
	vec4 p = fract(vec4(c.xyxy) * vec4(0.1031, 0.1030, 0.0973, 0.1099));
	p += dot(p, p.wzxy + 33.33);
	return fract((p.xxyz + p.yzzw) * p.zywx);
}

// the clay of one brick, from its number. Most are red, a tenth comes from another kiln
vec3 clay(vec4 r) {
	vec3 a = r.z < 0.40 ? vec3(0.285, 0.112, 0.068) : r.z < 0.62 ? vec3(0.365, 0.165, 0.088) : r.z < 0.79 ? vec3(0.185, 0.094, 0.062) : r.z < 0.87 ? vec3(0.098, 0.060, 0.058) : r.z < 0.95 ? vec3(0.400, 0.285, 0.165) : vec3(0.400, 0.235, 0.170);
	return a * mix(0.68, 1.22, r.w);
}

void vertex() {
	place = VERTEX;
	up = NORMAL;
}

void fragment() {
	vec2 p = vec2(dot(place - mid, way), place.y);
	float high = p.y - 0.35 - 0.045 * sin(p.x * 0.23 + number * 1.7) - 0.020 * sin(p.x * 0.61 + number * 4.1);          // the rows have sunk, see sag()
	float row = floor(high / CELL.y);
	bool across = abs(mod(row, 6.0) - 3.0) < 0.5;          // every sixth row shows the short sides
	float cell = across ? CELL.x * 0.5 : CELL.x, long_ = cell - (CELL.x - BRICK.x);
	float x = p.x + half_long + CELL.x * (across ? 0.25 : mod(row, 2.0) * 0.5);
	float col = floor(x / cell);
	vec2 at = vec2(x - col * cell, high - row * CELL.y);
	vec4 r = luck(vec2(col + 7.0, row + 31.0 * number + 3.0));
	vec2 rim = min(at, vec2(long_, BRICK.y) - at);
	float edge = min(rim.x, rim.y);

	vec2 q = p + (mortar ? vec2(2.7, 1.9) : floor(r.xy * 32.0) * 0.2 * vec2(1.0, 1.7));          // each brick has a piece of the skin of its own
	vec4 skin = texture(stone_map, q / 6.4);
	vec4 shape = texture(stone_relief, q / 6.4);
	vec4 wide = texture(stone_map, p / 23.0 + number * 0.27), far = texture(stone_map, vec2(p.x / 5.3 + number * 0.4, p.y / 61.0));
	vec4 fine = texture(close_map, p / 0.31), mild = texture(close_map, p / 1.9 + 0.3);
	vec2 bump = (shape.xy * 2.0 - 1.0) * vec2(1.15, -1.15) + (texture(close_relief, p / 0.31).xy - 0.5) * vec2(0.55, -0.55);          // green looks up in the picture, where the wall counts down
	vec3 lime_mortar = vec3(0.250, 0.226, 0.190) * mix(0.55, 1.25, skin.g) * mix(0.80, 1.18, fine.a);
	vec3 a;
	float open = shape.a, rough = 0.93;
	float raked = smoothstep(0.42, 0.74, wide.g * 0.72 + mild.g * 0.38);          // 0: the joint is filled to the brim, 1: the weather has eaten it out
	if (mortar) {
		a = lime_mortar * mix(1.0, 0.62, raked);
		// deep in a joint it is dark. Light from above falls only on its lower edge
		bool lying = at.y > BRICK.y - 0.03 || at.y < 0.03;
		float v = clamp((at.y - BRICK.y) / (CELL.y - BRICK.y), 0.0, 1.0);
		float in_ = lying ? mix(1.0, 0.13, smoothstep(0.05, 0.85, v)) : 0.26;
		open *= mix(0.88, in_, mix(0.30, 1.0, raked)) * mix(0.75, 1.1, skin.a);
	} else {
		a = clay(r);
		float burnt = smoothstep(0.25, 0.95, abs(at.x / long_ - step(0.5, r.x)) + (skin.g - 0.5) * 0.8) * step(r.y, 0.38);          // the end that lay next to the fire
		a = mix(a, a * vec3(0.36, 0.35, 0.42), burnt * 0.85);
		a *= mix(0.62, 1.34, skin.g) * mix(0.86, 1.14, skin.a) * mix(0.90, 1.10, fine.a);
		a = mix(a, vec3(dot(a, vec3(0.3, 0.55, 0.15))) * vec3(1.08, 1.0, 0.92), 0.16 + 0.24 * mild.g);
		a *= 1.0 - 0.55 * skin.r;
		// its edges are broken: raw clay, lighter than the skin
		float ragged = edge - 0.02 - 0.16 * r.w * smoothstep(0.42, 0.85, mild.g * 0.6 + skin.b * 0.5);
		float broken = 1.0 - smoothstep(-0.02, 0.03, ragged);
		a = mix(a, a * 1.45 + vec3(0.030, 0.018, 0.012), broken * 0.75);
		// and the mason has smeared mortar over some of them
		float smear = 1.0 - smoothstep(-0.015, 0.02, edge - 0.17 * (1.0 - raked) * smoothstep(0.30, 0.75, skin.b * 0.7 + fine.r * 0.35));
		a = mix(a, lime_mortar, smear * 0.9);
		open *= mix(0.55, 1.0, smoothstep(0.0, 0.11, rim.y + (at.y > 0.5 ? 0.09 : 0.0))) * mix(0.75, 1.0, smoothstep(0.0, 0.08, rim.x));          // its underside
		rough = mix(0.95, 0.80, burnt * step(0.8, r.w));
	}
	// lime: two coats, the lower one yellow. It has kept to the middle of the wall
	float firm = (wide.g - 0.5) * 1.15 + 0.10 * smoothstep(3.0, 8.0, p.y) * smoothstep(23.0, 15.0, p.y) - 0.12 - 0.15 * (0.5 - skin.b) + 0.22 * (mild.g - 0.5);
	float lime = smoothstep(0.0, 0.035, firm);
	float lime_rim = lime * (1.0 - smoothstep(0.035, 0.10, firm));
	vec3 white = mix(vec3(0.300, 0.262, 0.200), vec3(0.440, 0.420, 0.375), smoothstep(0.35, 0.60, mild.g)) * mix(0.62, 1.10, far.g) * mix(0.90, 1.06, fine.a);
	a = mix(a, white, lime * 0.93);
	open = mix(open, max(open, 0.72), lime) * (1.0 - 0.45 * lime_rim);
	bump *= 1.0 - 0.55 * lime;
	// water has run down, and salt has come out where it dries
	float run = smoothstep(0.56, 0.74, far.g + (mild.g - 0.5) * 0.18);
	a *= 1.0 - 0.45 * run;
	a = mix(a, vec3(0.36, 0.35, 0.33), smoothstep(0.60, 0.80, far.g * 0.85 + mild.r * 0.15) * 0.35 * smoothstep(0.30, 0.75, fine.r));
	float tide = 1.5 + 4.2 * texture(stone_map, vec2(p.x / 31.0 + number * 0.3, 0.31)).g + 0.9 * (mild.g - 0.5);
	float wet = smoothstep(tide + 0.5, tide - 0.9, p.y);
	a = mix(a, a * vec3(0.40, 0.42, 0.43), wet);
	a = mix(a, vec3(0.040, 0.050, 0.022), wet * smoothstep(2.6, 0.4, p.y) * smoothstep(0.40, 0.75, mild.g) * 0.75);
	rough = mix(rough, 0.76, wet * 0.8);
	a = mix(a, vec3(0.42, 0.41, 0.39), exp(-pow((p.y - tide - 0.35) / 0.42, 2.0)) * smoothstep(0.38, 0.72, skin.b * 0.6 + fine.r * 0.5) * 0.65);
	// soot
	for (int i = 0; i < 2; i++) {
		vec2 s = i == 0 ? soot.xy : soot.zw;
		if (s.y <= 0.0) continue;
		vec2 d = p - s;
		float smoke = exp(-pow(d.x / (1.1 + max(d.y, 0.0) * 0.34), 2.0)) * smoothstep(-0.8, 1.6, d.y) * (1.0 - smoothstep(3.0, 13.0, d.y) * 0.75);
		a *= 1.0 - 0.86 * clamp(smoke * (0.55 + 0.9 * mild.g), 0.0, 1.0);
	}
	// dust on every ledge
	float lies = smoothstep(0.30, 0.85, normalize(up).y + (fine.r - 0.5) * 0.6);
	a = mix(a, vec3(0.165, 0.150, 0.132) * mix(0.7, 1.3, fine.r), lies * 0.85);

	vec3 wn0 = normalize(up);
	vec3 wn = normalize(wn0 + way * bump.x + vec3(0.0, 1.0, 0.0) * bump.y);
	ALBEDO = a;
	NORMAL = normalize(mat3(VIEW_MATRIX) * wn);
	ROUGHNESS = rough;
	SPECULAR = mix(0.16, 0.34, wet);
	// no light gets into the corners: where wall meets wall, below the boards, at the floor
	float nook = max(min(half_long - abs(p.x), TOP - p.y), 0.0);
	open *= (1.0 - 0.50 * exp(-nook / 1.5)) * (1.0 - 0.55 * exp(-max(p.y - 0.55, 0.0) / 0.45));
	// it is lit from the hall alone, mostly from above: that shows every pit and every ledge
	float rake = dot(wn - face, normalize(face * 0.35 + vec3(0.0, 1.0, 0.0)));
	vec3 l = cave_light(place, wn) * clamp(1.0 + 0.85 * rake, 0.18, 1.9) * open * COLOR.r;
	IRRADIANCE = vec4(l, 1.0);
	RADIANCE = vec4(l, 1.0);
}
