shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"
#include "res://shaders/house/package_ink.gdshaderinc"

uniform int product = 0;

// All coordinates on the glass and the paper are millimetres. Each
// handset has a different winter wallpaper beneath the call overlay.
const vec3 milk = vec3(0.938, 0.846, 0.647);
const vec3 brick = vec3(0.528, 0.037, 0.014);
const vec3 fir = vec3(0.018, 0.152, 0.117);
const vec3 ink = vec3(0.021, 0.044, 0.074);

float fleck(vec2 q) {
	vec3 p = fract(q.xyx * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float snow(vec2 p, float pitch, float aa) {
	vec2 tile = floor(p / pitch);
	vec2 dot_pos = vec2(fleck(tile), fleck(tile + 25.3));
	vec2 q = pitch * (fract(p / pitch) - 0.22 - dot_pos * 0.56);
	float r = pitch * (0.025 + 0.056 * fleck(tile - 1.6));
	return pk_ink(length(q) - r, aa);
}

// A cat sits on the sill. The shape is drawn in the plane of the screen
// so highlights on the cover glass continue across the silhouette.
float silhouette(vec2 p, float aa) {
	vec2 q = vec2(abs(p.x), p.y);
	float head = length(p * vec2(0.863, 1.0)) - 5.45;
	float ears = max(max(-q.y - 8.86, q.y + 1.0), abs(q.x - 4.99) - 0.334 * (q.y + 9.0));
	float body = length(vec2(p.x, (p.y - 12.0) * 0.64)) - 7.03;
	float tail = pk_line(p, vec2(1.0, 17.1), vec2(11.4, 17.1));
	float curl = max(abs(length(p - vec2(11.4, 13.3)) - 3.8), 11.4 - p.x);
	float tip = pk_line(p, vec2(11.4, 9.5), vec2(9.13, 9.5));
	float d = min(min(head, ears), min(body, min(tip, min(tail, curl)) - 1.32));
	return pk_ink(d, aa);
}

vec3 wallpaper(vec2 p, float aa) {
	vec3 dark = vec3(0.004, 0.009, 0.016);
	vec3 sky = product == 0 ? vec3(0.033, 0.114, 0.23) : (product == 1 ?
			vec3(0.035, 0.168, 0.134) : vec3(0.166, 0.058, 0.104));
	vec3 haze = product == 1 ? vec3(0.417, 0.621, 0.408) : vec3(0.761, 0.337, 0.161);
	vec3 color = mix(dark, sky, smoothstep(-66.0, 2.0, p.y));
	color = mix(color, haze, smoothstep(-25.0, 38.0, p.y));
	vec2 moon = p - vec2(product == 1 ? -13.2 : 11.3, -6.0);
	color += 0.074 * milk * exp(-0.111 * length(moon));
	color = mix(color, milk, pk_ink(length(moon) - 8.4, aa));
	color = mix(color, milk, snow(p, 7.0, aa) * smoothstep(-48.0, -12.0, p.y));
	for (int i = 0; i < 3; i++) {
		float j = float(i);
		float y = 16.0 + 7.7 * j + 4.25 * sin(0.113 * p.x + 2.16 * j);
		float cell = floor((p.x + 3.1 * j) / 5.6);
		float height = 3.11 + 6.55 * fleck(vec2(cell, j));
		vec2 q = vec2(abs(mod(p.x + 3.1 * j, 5.6) - 2.8), p.y - y + height);
		float taper = q.x - 0.28 * q.y + 0.465 * floor(clamp(q.y / height * 3.0, 0.0, 2.0));
		float trees = min(taper, y - p.y);
		vec3 layer = mix(sky, dark, 0.31 + 0.28 * j);
		color = mix(color, layer, pk_ink(trees, aa));
	}
	float cat = silhouette(p - vec2(product == 1 ? 3.2 : -7.38, 19.2), aa);
	color = mix(color, dark, max(cat, pk_ink(37.0 - p.y, aa)));
	// The still screen deliberately has no clock. The call code owns
	// the bright surface that appears when the handset rings.
	float status = pk_ink(abs(pk_rect(p - vec2(22.7, -60.0), vec2(4.02, 1.82), 0.66)) - 0.272, aa);
	status += pk_ink(pk_rect(p - vec2(21.83, -60.0), vec2(2.25, 0.958), 0.14), aa);
	status += pk_ink(pk_rect(p - vec2(27.52, -60.0), vec2(0.327, 0.894), 0.15), aa);
	vec2 bars = p + vec2(27.5, 57.9);
	float n = floor(bars.x / 1.996);
	if (n >= 0.0 && n < 4.0) {
		float d = max(abs(mod(bars.x, 1.996) - 0.997) - 0.627, max(bars.y, -bars.y - 1.42 - n));
		status += pk_ink(d, aa);
	}
	vec2 lock = p + vec2(0.0, 48.0);
	float latch = max(abs(length(lock + vec2(0.0, 0.97)) - 2.047) - 0.412, lock.y + 0.55);
	status += pk_ink(min(latch, pk_rect(lock - vec2(0.0, 1.1), vec2(3.04, 2.24), 0.54)), aa);
	status += pk_type(p + vec2(0.0, 32.0), 1.385, aa, 6, // 25 DEC
			ivec4(29, 32, 0, 4), ivec4(5, 3, 0, 0), ivec4(0));
	status += pk_ink(pk_rect(p - vec2(0.0, 61.55), vec2(10.9, 0.574), 0.57), aa);
	return mix(color, vec3(0.745, 0.802, 0.799), clamp(status, 0.0, 1.0));
}

// Perforated two-colour stamps. A postal cancellation runs from the
// stamp onto the envelope.
vec3 stamp(vec3 stock, vec2 p, float aa) {
	float band = pk_rect(p, vec2(13.0, 15.0), 0.22);
	vec2 edge = vec2(mod(p.y + 1.51, 3.0) - 1.5, abs(p.x) - 13.0);
	vec2 ends = vec2(mod(p.x + 1.3, 2.6) - 1.3, abs(p.y) - 15.0);
	float perf = max(band, 0.73 - min(length(edge), length(ends)));
	vec3 dye = product % 2 == 0 ? brick : fir;
	vec3 color = mix(stock, vec3(0.966, 0.918, 0.771), pk_ink(perf, aa));
	color = mix(color, dye, pk_ink(pk_rect(p, vec2(10.85, 12.63), 0.32), aa));
	float tree = min(abs(p.x) - 1.14, max(abs(p.x) - 0.55 * (p.y + 10.1), p.y - 3.12));
	color = mix(color, milk, pk_ink(max(tree, max(-p.y - 10.1, p.y - 5.5)), aa));
	color = mix(color, milk, pk_type(p - vec2(0.0, 9.0), 0.853, aa, 2, // 25
			ivec4(29, 32, 0, 0), ivec4(0), ivec4(0)));
	vec2 q = p - vec2(-17.51, 3.32);
	float ring = min(abs(length(q) - 13.92), abs(length(q) - 11.78));
	float wave = abs(mod(q.y + 1.28 * sin(q.x * 0.411) + 1.874, 3.75) - 1.87);
	float lines = max(max(wave, abs(q.y) - 4.99), max(abs(q.x + 0.55) - 29.0, 6.7 - abs(q.x)));
	float mark = pk_ink(min(ring, lines) - 0.407, aa);
	mark = max(mark, pk_type(q, 1.390, aa, 2, // 24
			ivec4(29, 31, 0, 0), ivec4(0), ivec4(0)));
	return mix(color, ink, 0.658 * mark);
}

vec3 greeting(vec2 p, float aa) {
	vec3 bg = vec3(0.009, 0.109, 0.092);
	float border = abs(pk_rect(p, vec2(79.0, 69.2), 0.8));
	vec3 color = mix(bg, milk, pk_ink(border - 0.71, aa));
	color = mix(color, milk, 0.62 * snow(p, 15.0, aa));
	vec2 q = p + vec2(0.0, 15.0);
	float spruce = min(max(abs(q.x) - 0.61 * (q.y + 36.0), q.y - 4.0),
			max(abs(q.x) - 0.72 * (q.y + 24.0), q.y - 20.0));
	spruce = min(spruce, max(abs(q.x) - 0.87 * (q.y + 14.0), q.y - 34.0));
	color = mix(color, milk, pk_ink(spruce, aa));
	vec2 r = abs(q + vec2(0.0, 38.0));
	float star = r.x + r.y - 7.98 + 1.094 * min(r.x, r.y);
	color = mix(color, vec3(1.0, 0.553, 0.036), pk_ink(star, aa));
	vec2 bulbs = mod(q + vec2(4.0, 9.2), 13.0) - 6.5;
	color = mix(color, brick, pk_ink(max(spruce + 2.5, length(bulbs) - 2.09), aa));
	float title = pk_type(p - vec2(0.0, 33.0), 2.060, aa, 5, // MERRY
			ivec4(13, 5, 18, 18), ivec4(25, 0, 0, 0), ivec4(0));
	title += pk_type(p - vec2(0.0, 52.0), 2.640, aa, 9, // CHRISTMAS
			ivec4(3, 8, 18, 9), ivec4(19, 20, 13, 1), ivec4(19, 0, 0, 0));
	return mix(color, milk, title);
}

vec3 envelope(vec2 p, vec2 extent, float aa) {
	bool tall = product < 9;
	vec3 stock = product == 8 || product == 10 ? vec3(0.567, 0.711, 0.729) : milk;
	if (product == 11 || product == 7) stock = vec3(0.743, 0.482, 0.25);
	vec2 q = p / extent;
	float margin = min(0.5 - abs(q.x), 0.5 - abs(q.y));
	float stripe = mod((p.x - p.y) / 28.0, 1.0);
	float lined = pk_ink(abs(margin - 0.05) * min(extent.x, extent.y) - 2.01, aa);
	vec3 base = mix(stock, stripe < 0.5 ? brick : ink, lined * step(0.224, fract(stripe * 2.0)));
	vec2 pos = p - extent * (tall ? vec2(0.291, -0.323) : vec2(0.326, -0.271));
	float scale = product == 10 ? 0.63 : 1.0;
	base = stamp(base, pos / scale, aa / scale);
	vec2 address = p - vec2(-0.043 * extent.x, tall ? 11.0 : 4.8);
	address.y += address.x * 0.036;
	address /= scale;
	float label = pk_type(address, 1.974, aa / scale, 5, // ROBIN
			ivec4(18, 15, 2, 9), ivec4(14, 0, 0, 0), ivec4(0));
	label += pk_type(address - vec2(16.0, 14.1), 1.246, aa / scale, 12, // NORTH VALLEY
			ivec4(14, 15, 18, 20), ivec4(8, 0, 22, 1), ivec4(12, 12, 5, 25));
	float under = pk_ink(max(abs(address.x - 12.0) - 39.48, abs(address.y - 20.3) - 0.4), aa / scale);
	base = mix(base, ink, max(label, under));
	vec2 barcode = p - vec2(-0.25 * extent.x, 0.339 * extent.y);
	return mix(base, brick, pk_barcode(barcode, vec2(extent.x * 0.142, 2.06), aa));
}

void fragment() {
	vec3 flat_n = NORMAL;
	vec2 extent = product < 3 ? vec2(68.0, 143.0) : vec2(145.0, 180.0);
	if (product == 9) extent = vec2(170.0, 150.0);
	if (product == 10) extent = vec2(120.0, 80.0);
	if (product > 10) extent = vec2(220.0, 110.0);
	vec2 p = (UV - 0.5) * extent;
	float aa = max(0.031, 0.48 * length(fwidth(p)));
	SPECULAR = 0.5;
	if (product < 3) {
		vec3 image_color = wallpaper(p, aa);
		ALBEDO = 0.23 * image_color;
		EMISSION = 0.142 * image_color;
		ROUGHNESS = 0.204;
	} else {
		vec3 dye = product == 9 ? greeting(p, aa) : envelope(p, extent, aa);
		float tooth = (fleck(floor(p * 4.43)) - 0.5) * (1.0 - smoothstep(0.091, 0.42, aa));
		ALBEDO = dye * (1.0 + 0.073 * tooth) * (product >= 11 ? 0.818 : 1.0);
		ROUGHNESS = 0.927;
		SPECULAR = 0.19;
	}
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
