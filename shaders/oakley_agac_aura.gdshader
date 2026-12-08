shader_type canvas_item;

uniform sampler2D leaf_tex : filter_nearest;
uniform vec2 origin;
uniform vec2 size;
uniform float rx = 350.0;
uniform float ry = 175.0;
uniform float t = 0.0;
uniform float za = 0.0;
uniform float ring_f = -1.0;

const float N = 60.0;
const float SLOT = 6.28318530718 / 60.0;
const float OMEGA = 0.1122;
const float CYCLE = 2.8;
const vec3 BAND_C = vec3(226.0, 250.0, 170.0) / 255.0;
const vec3 SHADOW = vec3(28.0, 48.0, 22.0) / 255.0;
const vec3 RING_C = vec3(255.0, 248.0, 214.0) / 255.0;
const vec3 SPARK_CORE = vec3(255.0, 255.0, 236.0) / 255.0;
const vec3 SPARK_ARM = vec3(228.0, 186.0, 76.0) / 255.0;

vec4 over(vec4 dst, vec3 c, float a) {
	if (a <= 0.0) {
		return dst;
	}
	float oa = a + dst.a * (1.0 - a);
	return vec4((c * a + dst.rgb * dst.a * (1.0 - a)) / oa, oa);
}

float band(float a, float n) {
	return clamp(floor(a * n + 0.5) / n, 0.0, 1.0);
}

vec4 ground_band(vec2 px) {
	vec2 q = (px + 0.5) / vec2(rx, ry);
	float r = length(q);
	if (r > 1.0) {
		return vec4(0.0);
	}
	float e = (r - 0.955) / 0.05;
	float f = exp(-e * e) * 0.6 + pow(clamp(1.0 - r, 0.0, 1.0), 2.0) * 0.3;
	float lv = band(f, 4.0);
	return over(vec4(0.0), BAND_C, lv * 0.26 * za);
}

vec4 leaves(vec2 px, bool front, vec4 col) {
	vec2 q = vec2((px.x + 0.5) / rx, (px.y + 9.5) / ry);
	float rq = length(q);
	if (rq < 0.86 || rq > 1.08) {
		return col;
	}
	float k = floor((atan(q.y, q.x) - OMEGA * t) / SLOT + 0.5);
	for (float d = -1.0; d <= 1.0; d += 1.0) {
		float fi = mod(k + d, N);
		int v = int(mod(fi, 3.0));
		float th = fi * SLOT + (v == 1 ? 0.031 : (v == 2 ? -0.027 : 0.0)) + OMEGA * t;
		float rr = v == 0 ? 0.985 : (v == 1 ? 0.955 : 1.0);
		vec2 g = floor(vec2(rx * rr * cos(th), ry * rr * sin(th)) + 0.5);
		bool is_front = sin(th) >= 0.0;
		if (!front && px.y == g.y) {
			float sw = v == 0 ? 6.0 : (v == 1 ? 7.0 : 4.0);
			float x0 = g.x - floor(sw * 0.5);
			if (px.x >= x0 && px.x < x0 + sw) {
				col = over(col, SHADOW, band(0.35 * za, 5.0));
			}
		}
		if (is_front != front) {
			continue;
		}
		float h = floor(7.0 + 3.0 * sin(th * 6.0 + 2.0 * TAU * t / CYCLE) + 0.5);
		vec2 lp = px - vec2(g.x - 4.0, g.y - h - 6.0);
		if (lp.x >= 0.0 && lp.y >= 0.0 && lp.x < 8.0 && lp.y < 6.0) {
			float fl = mod(floor(8.0 * t / CYCLE + 13.0 * th / TAU), 2.0);
			float sx = fl > 0.5 ? 7.0 - lp.x : lp.x;
			vec4 tx = texelFetch(leaf_tex, ivec2(int(sx), int(lp.y) + v * 6), 0);
			if (tx.a > 0.0) {
				col = over(col, tx.rgb, za);
			}
		}
		float gp = fract(t / 3.2 + fi * 0.618);
		if (gp < 0.075) {
			vec2 dd = px - vec2(g.x, g.y - h - 9.0);
			float m = max(abs(dd.x), abs(dd.y));
			float arm = (gp < 0.025 || gp >= 0.05) ? 1.0 : 2.0;
			if ((dd.x == 0.0 || dd.y == 0.0) && m <= arm) {
				col = over(col, m < 0.5 ? SPARK_CORE : SPARK_ARM, za);
			}
		}
	}
	return col;
}

vec4 ring(vec2 px) {
	vec4 col = vec4(0.0);
	if (ring_f < 0.0) {
		return col;
	}
	float k = clamp(ring_f / 14.0 / 0.42, 0.0, 1.0);
	float q = 1.0 - pow(1.0 - k, 3.0);
	float r1 = 18.0 + (rx * 1.3 - 18.0) * q;
	for (int j = 0; j < 2; j++) {
		float r = j == 0 ? r1 : r1 * 0.82;
		float th = j == 0 ? 3.0 - 1.5 * q : 1.5;
		float al = band((j == 0 ? 0.9 : 0.4) * (1.0 - q), 5.0);
		vec2 e = (px + 0.5) / vec2(r, r * 0.5);
		float dd = dot(e, e);
		float inner = (r - th) / r;
		if (dd <= 1.0 && dd >= inner * inner) {
			col = over(col, RING_C, al);
		}
	}
	return col;
}

void fragment() {
	float layer = texture(TEXTURE, vec2(0.5)).r;
	vec2 px = floor(UV * size) + origin;
	if (layer > 0.75) {
		COLOR = ring(px);
	} else if (layer > 0.25) {
		COLOR = leaves(px, true, vec4(0.0));
	} else {
		COLOR = leaves(px, false, ground_band(px));
	}
}
