shader_type canvas_item;

uniform sampler2D tex : filter_nearest;
uniform vec4 region = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec2 inset = vec2(0.0);
uniform float full_w = 1.0;
uniform bool flip = false;
uniform float power = 0.0;
uniform float surge = 0.0;
uniform float t = 0.0;
uniform vec2 feet = vec2(0.0);
uniform vec2 ring = vec2(14.0, 5.0);
uniform float ring_a = 0.0;
uniform float sink = 0.0;
uniform vec2 hole = vec2(0.0);
uniform vec4 c_edge : source_color = vec4(0.10, 0.43, 0.43, 1.0);
uniform vec4 c_mid : source_color = vec4(0.24, 0.77, 0.69, 1.0);
uniform vec4 c_light : source_color = vec4(0.59, 0.96, 0.84, 1.0);
uniform vec4 c_core : source_color = vec4(0.90, 1.0, 0.96, 1.0);
uniform vec4 c_ring : source_color = vec4(0.51, 0.25, 0.73, 1.0);
uniform vec4 c_ring_hi : source_color = vec4(0.78, 0.58, 1.0, 1.0);

const int REACH = 18;

varying vec2 p;

void vertex() {
	p = VERTEX;
}

float hash(ivec2 v) {
	uint n = uint(v.x + 4096) * 1597334677u ^ uint(v.y + 4096) * 3812015801u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	return float((n ^ (n >> 13u)) & 65535u) / 65535.0;
}

float noise(vec2 v) {
	vec2 i = floor(v);
	vec2 f = v - i;
	f = f * f * (3.0 - 2.0 * f);
	ivec2 c = ivec2(i);
	return mix(mix(hash(c), hash(c + ivec2(1, 0)), f.x), mix(hash(c + ivec2(0, 1)), hash(c + ivec2(1, 1)), f.x), f.y);
}

bool solid(vec2 q) {
	if (flip) {
		q.x = full_w - 1.0 - q.x;
	}
	q.y -= sink;
	q -= inset;
	if (q.x < 0.0 || q.y < 0.0 || q.x >= region.z || q.y >= region.w) {
		return false;
	}
	return texelFetch(tex, ivec2(region.xy + q), 0).a > 0.5;
}

void fragment() {
	vec2 q = floor(p);
	vec4 c = vec4(0.0);
	bool lit = false;

	if (ring_a > 0.0) {
		vec2 r = ring * (1.0 + 0.55 * (1.0 - ring_a));
		vec2 e = (q + 0.5 - feet) / r;
		float l = max(length(e), 0.001);
		float d = (l - 1.0) * l / max(length(e / r), 0.001);
		float turn = atan(e.y, e.x) / TAU;
		if (abs(d) < 0.62) {
			c = fract(turn * 2.0 + t * 1.1) < 0.3 ? c_ring_hi : c_ring;
			c.a = ring_a;
		}
	}

	float n = noise(vec2(q.x * 0.34, q.y * 0.17 + t * 8.0));
	float h = power * (1.2 + 7.5 * n * n + surge * (2.0 + 6.5 * n));
	float sway = round(sin(q.y * 0.35 + t * 9.0) * 0.8);
	float he = (q.x + 0.5 - feet.x) / max(hole.x, 0.001);
	bool buried = hole.x > 0.0 && q.y >= feet.y + (abs(he) < 1.0 ? floor(hole.y * sqrt(1.0 - he * he)) : 0.0);
	for (int k = 1; k <= REACH; k++) {
		float fk = float(k);
		if (buried || fk > h + 0.5) {
			break;
		}
		if (solid(vec2(q.x + (k > 2 ? sway : 0.0), q.y + fk))) {
			float r = fk / max(h, 1.0);
			if (surge > 0.35) {
				c = r < 0.22 ? c_core : (r < 0.55 ? c_light : (r < 0.82 ? c_mid : c_edge));
			} else {
				c = r < 0.3 ? c_light : (r < 0.72 ? c_mid : c_edge);
			}
			lit = true;
			break;
		}
	}
	if (!lit && !buried) {
		if (power > 0.45 && (solid(q + vec2(1.0, 0.0)) || solid(q - vec2(1.0, 0.0)))) {
			c = surge > 0.35 ? c_light : c_mid;
		}
	}
	if (c.a <= 0.0) {
		discard;
	}
	COLOR = vec4(c.rgb, c.a * COLOR.a);
}
