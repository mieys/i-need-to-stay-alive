uniform float clock_radius = 47.0;
uniform float broken = 0.0;
uniform float clock_t = 0.0;
uniform float hour_a = 0.0;
uniform float min_a = 0.0;
uniform float grow = 1.0;

const float CLOCK_FLAT = 0.56;
const vec3 OUT = vec3(0.23, 0.13, 0.10);
const vec3 G1 = vec3(0.67, 0.42, 0.16);
const vec3 G2 = vec3(0.93, 0.70, 0.27);
const vec3 G3 = vec3(1.0, 0.92, 0.62);
const vec3 FACE1 = vec3(0.42, 0.66, 0.86);
const vec3 FACE2 = vec3(0.72, 0.90, 1.0);

vec2 shard_seed(int i) {
	if (i == 0) return vec2(-0.55, -0.45);
	if (i == 1) return vec2(0.12, -0.72);
	if (i == 2) return vec2(0.68, -0.26);
	if (i == 3) return vec2(0.55, 0.50);
	if (i == 4) return vec2(-0.12, 0.66);
	if (i == 5) return vec2(-0.72, 0.24);
	return vec2(-0.02, -0.06);
}

int shard_of(vec2 q) {
	int b = 0;
	float m = 99.0;
	for (int i = 0; i < 7; i++) {
		float dd = distance(q, shard_seed(i));
		if (dd < m) {
			m = dd;
			b = i;
		}
	}
	return b;
}

bool on_hand(vec2 q, float a, float len, float w) {
	vec2 u = vec2(sin(a), -cos(a));
	float s = dot(q, u);
	float n = abs(dot(q, vec2(-u.y, u.x)));
	return s > -0.12 && s < len && n < w * (s > len - 0.22 ? (len - s) / 0.22 * 1.5 + 0.2 : 1.0);
}

vec4 dial(vec2 q) {
	float r = length(q);
	if (r > 1.0) return vec4(0.0);
	if (r > 0.965) return vec4(OUT, 0.9);
	if (r > 0.915) return vec4(q.y < -0.1 ? G3 : G2, 1.0);
	if (r > 0.865) return vec4(G1, 1.0);
	if (r > 0.835) return vec4(OUT, 0.75);
	if (on_hand(q, min_a, 0.74, 0.042)) return vec4(G3, 1.0);
	if (on_hand(q, hour_a, 0.46, 0.055)) return vec4(G2, 1.0);
	if (r < 0.085) return vec4(G1, 1.0);
	float s = atan(q.x, -q.y) / TAU * 12.0;
	float hs = abs(s - floor(s + 0.5)) * TAU / 12.0 * r;
	bool quarter = int(mod(floor(s + 0.5) + 12.0, 3.0)) == 0;
	if (r > (quarter ? 0.60 : 0.70) && r < 0.79 && hs < (quarter ? 0.05 : 0.028)) return quarter ? vec4(G3, 1.0) : vec4(FACE2, 0.95);
	if (r > 0.52 && r < 0.55) return vec4(FACE2, 0.55);
	return r < 0.52 ? vec4(FACE2, 0.30) : vec4(FACE1, 0.40);
}

vec4 clock_at(vec2 p) {
	vec4 o = vec4(0.0);
	float rr = clock_radius * grow;
	float e = 1.6 / rr;
	for (int i = 0; i < 7; i++) {
		vec2 s = shard_seed(i);
		float ph = float(i) * 1.9;
		vec2 push = i == 6 ? vec2(0.0) : normalize(s) * broken * (5.5 + 2.0 * sin(ph * 3.0));
		float lift = broken * (3.0 + 2.2 * sin(clock_t * 1.3 + ph));
		vec2 w = p - floor(push * vec2(1.0, CLOCK_FLAT) - vec2(0.0, lift) + 0.5);
		vec2 q = vec2(w.x, w.y / CLOCK_FLAT) / rr;
		vec2 cq = q - s;
		float rot = broken * 0.13 * sin(ph * 2.0 + clock_t * 0.6);
		q = s + vec2(cq.x * cos(rot) - cq.y * sin(rot), cq.x * sin(rot) + cq.y * cos(rot));
		if (length(q) > 1.0 || shard_of(q) != i) continue;
		o = dial(q);
		if (broken > 0.05) {
			if (shard_of(q + vec2(0.0, e * 1.7)) != i || shard_of(q + vec2(e, 0.0)) != i) {
				o = vec4(mix(o.rgb, OUT, 0.55), max(o.a, 0.7));
			} else if (shard_of(q - vec2(0.0, e * 1.7)) != i || shard_of(q - vec2(e, 0.0)) != i) {
				o = vec4(mix(o.rgb, vec3(1.0), 0.6), max(o.a, 0.85));
			}
		}
	}
	return o;
}
