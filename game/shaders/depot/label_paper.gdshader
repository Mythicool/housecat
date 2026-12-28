shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/depot/steel_light.gdshaderinc"

uniform vec4 dye : source_color;
uniform int stamp;
instance uniform float curl = 0.0;
instance uniform float flutter = 0.0;

void vertex() {
	// A paper edge comes unstuck before the rest. The middle wraps onto the flank.
	float x = UV.x - 0.5;
	float corner = smoothstep(1.36, 1.96, UV.x + UV.y);
	VERTEX.z += (0.004 + 0.009 * flutter * (0.6 + 0.4 * sin(TIME*26.0 + UV.x*2.0))) * corner;
	VERTEX.z -= curl * x * x;
	NORMAL = normalize(vec3(curl * 19.0 * x, 0.0, 1.0));
}

float line_d(vec2 p, vec2 a, vec2 b) {
	vec2 v = b-a;
	return length(p-a-v*clamp(dot(p-a, v)/dot(v,v),0.0,1.0));
}

float symbol_d(vec2 p) {
	vec2 q = vec2(abs(p.x),p.y);
	// Winged arrow, wine glass, flame, iron weight, cat and return arrow.
	if (stamp == 0) {
		float arrow = min(line_d(p, vec2(-.14,0),vec2(.28,0)),line_d(vec2(p.x,abs(p.y)),vec2(.28,0),vec2(.06,.20)));
		return min(arrow-.043,line_d(vec2(p.x,abs(p.y)),vec2(-.29,.10), vec2(-.09,.10))-.025);
	}
	if (stamp == 1) {
		float bowl = max(length(vec2(q.x,(q.y+.09)*.82))-.162,max(-.265-q.y, q.y-.09));
		float foot = min(line_d(p,vec2(0,.06),vec2(0,.25)),line_d(q,vec2(0,.25),vec2(.15,.25)));
		return min(max(bowl, -abs(q.y+.18)+.022),foot-.028);
	}
	if (stamp == 2) {
		vec2 f=vec2(p.x-.28*p.y,p.y);
		float flame = max(length(vec2(f.x, f.y*.67))-.205,abs(f.x)+max(-f.y,0.0)*.58-.196);
		return max(flame, .085-length((p-vec2(.04,.18))*vec2(1,.6)));
	}
	if (stamp == 3) {
		float ring = abs(length(p-vec2(0,-.15))-.092)-.034;
		return min(ring,max(abs(p.y-.08)-.17,q.x-p.y*.28-.196));
	}
	if (stamp == 4) {
		float cat = min(length(vec2(q.x,(q.y-.02)*1.15))-.255,max(-q.y-.27,abs(q.x-.17)-.16*(q.y+.27)*.3-(q.y+.27)*.50));
		cat = max(cat,q.y-.09-.7*(.22-q.x));
		return max(cat,.041-length(vec2(q.x-.102,q.y-.018)));
	}
	float hook = min(line_d(p, vec2(-.26,-.08),vec2(.12,-.08)),line_d(vec2(p.x,abs(p.y+.08)),vec2(-.26,0),vec2(-.10,.15)));
	hook=min(hook, min(line_d(p,vec2(.12,-.08),vec2(.12,.17)),line_d(p,vec2(.12,.17),vec2(-.08,.17))));
	return hook-.046;
}

void fragment() {
	vec2 p = (UV-.5)*vec2(1.43,1.0);
	float aa=max(.004,fwidth(p.x)+fwidth(p.y));
	float edge = max(abs(p.x)-.67,abs(p.y)-.45);
	float sheet = 1.0-smoothstep(-aa,aa,edge);
	float glyph = 1.0-smoothstep(-aa,aa,symbol_d(p+vec2(.139,0.0)));
	float bars = step(.34,p.x) * step(abs(p.y),.33) * step(.06,sin(p.x*134.) + .75*cos(p.x*274.));
	float wear = fract(sin(dot(floor(UV*vec2(310.,210.)),vec2(15.32,116.92)))*1547.12);
	vec3 ink = stamp == 2 ? vec3(.014) : vec3(.93,.91,.83);
	ALBEDO = mix(vec3(.84,.82,.75),mix(dye.rgb,ink,max(glyph,bars)),sheet)*(.94+.06*wear);
	EMISSION = ALBEDO * .10;
	ROUGHNESS = .55;
	vec3 wp=(INV_VIEW_MATRIX*vec4(VERTEX,1.0)).xyz;
	vec3 wn=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
	IRRADIANCE=vec4(hall_light(wp,wn),1.0);
}
