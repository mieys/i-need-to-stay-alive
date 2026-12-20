shader_type canvas_item;

uniform int part = 1;
uniform vec2 rect_size = vec2(264.0, 202.0);
uniform vec2 center_px = vec2(132.0, 132.0);
uniform float radius = 124.0;
uniform float k = 0.5;
uniform float t = 0.0;
uniform float ward_alpha = 1.0;
uniform float break_t = 0.0;
uniform float break_dur = 0.9;
uniform vec4 hits[6];
uniform float feed_glow = 0.0;
uniform vec4 inner_tint : source_color = vec4(0.62, 0.84, 1.0, 0.075);

const float HIT_LIFE = 0.7;

float h11(float n) {
	uint x = uint(int(floor(n)) + 4096) * 747796405u + 2891336453u;
	x = ((x >> ((x >> 28u) + 4u)) ^ x) * 277803737u;
	x = (x >> 22u) ^ x;
	return float(x & 65535u) / 65535.0;
}

float band(float a, float steps) {
	return floor(clamp(a, 0.0, 1.0) * steps + 0.5) / steps;
}

vec4 over(vec4 base, vec3 c, float a) {
	a = clamp(a, 0.0, 1.0);
	float oa = a + base.a * (1.0 - a);
	vec3 oc = oa > 0.0 ? (c * a + base.rgb * base.a * (1.0 - a)) / oa : vec3(0.0);
	return vec4(oc, oa);
}

bool dome_n(vec2 q, int which, out vec3 n, out float rim) {
	float R = radius;
	float S = k;
	float C = sqrt(1.0 - k * k);
	float d2 = dot(q, q);
	n = vec3(0.0);
	rim = 0.0;
	if (d2 >= R * R) {
		return false;
	}
	float T = sqrt(R * R - d2);
	float fy = which == 1 ? -q.y * C + T * S : -q.y * C - T * S;
	if (fy < 0.0) {
		return false;
	}
	float fz = which == 1 ? q.y * S + T * C : q.y * S - T * C;
	n = vec3(q.x, fy, fz) / R;
	rim = 1.0 - T / R;
	return true;
}

float hit_ring(vec2 q, float speed, float width) {
	float a = 0.0;
	for (int i = 0; i < 6; i++) {
		vec4 h = hits[i];
		if (h.z < 0.0 || h.z > HIT_LIFE) {
			continue;
		}
		float d = length(q - h.xy);
		float r = h.z * speed;
		float life = 1.0 - h.z / HIT_LIFE;
		a = max(a, (1.0 - smoothstep(0.0, width, abs(d - r))) * life * h.w);
	}
	return a;
}

float hit_flash(vec2 q, float size) {
	float a = 0.0;
	for (int i = 0; i < 6; i++) {
		vec4 h = hits[i];
		if (h.z < 0.0 || h.z > 0.2) {
			continue;
		}
		vec2 d = abs(q - h.xy);
		float s = size * (1.0 - h.z / 0.2);
		float star = (d.x < 1.0 && d.y < s) || (d.y < 1.0 && d.x < s) ? 1.0 : 0.0;
		float core = length(q - h.xy) < s * 0.45 ? 1.0 : 0.0;
		a = max(a, max(star, core) * h.w);
	}
	return a;
}

vec4 style_glass(vec2 q) {
	vec3 n;
	float rim;
	vec4 col = vec4(0.0);
	if (!dome_n(q, part, n, rim)) {
		return col;
	}
	float breath = 0.86 + 0.14 * sin(t * 1.6);
	float back = part == 0 ? 0.5 : 1.0;
	vec3 edge = vec3(0.45, 0.72, 0.95);
	vec3 mid = vec3(0.68, 0.86, 1.0);
	vec3 core = vec3(0.92, 0.98, 1.0);
	if (part == 1) {
		col = over(col, inner_tint.rgb, inner_tint.a);
	}
	float a = band(0.035 + 0.55 * pow(rim, 3.0) * (breath + 0.55 * feed_glow), 5.0) * back;
	if (a > 0.0) {
		col = over(col, mix(core, edge, rim), a);
	}
	float az = atan(n.x, n.z);
	for (int i = 0; i < 9; i++) {
		float fi = float(i);
		float off = h11(fi * 3.1) * 2.0 * PI;
		float sp = 0.05 + 0.04 * h11(fi * 7.7);
		float da = abs(mod(az - off - t * sp + PI, 2.0 * PI) - PI) * radius * sqrt(max(0.0, 1.0 - n.y * n.y));
		float top = 0.25 + 0.6 * h11(fi * 5.3);
		if (da < 0.7 && n.y < top && n.y > 0.04) {
			col = over(col, mid, band(0.22 * (1.0 - n.y / top), 4.0) * back);
		}
	}
	if (part == 1) {
		float dn = length(q) / radius;
		float ang = degrees(atan(q.y, q.x));
		if (dn > 0.86 && dn < 0.9 && ang > -152.0 && ang < -122.0) {
			col = over(col, vec3(1.0), 0.75);
		}
		if (length(q - vec2(-0.5, -0.62) * radius) < 2.2) {
			col = over(col, vec3(1.0), 0.7);
		}
		if (n.y < 1.2 / radius) {
			col = over(col, core, band(0.55 * breath, 4.0));
		}
		float ring = hit_ring(q, 120.0, 2.2);
		col = over(col, vec3(0.9, 0.98, 1.0), band(ring * 0.85, 4.0));
		col = over(col, vec3(1.0), hit_flash(q, 9.0));
	}
	return col;
}

const float POP_T = 0.2;

float seg_dist(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	float h = clamp(dot(p - a, ab) / max(dot(ab, ab), 0.0001), 0.0, 1.0);
	return length(p - a - ab * h);
}

vec4 ground_ring(vec4 col, vec2 q, float rr, float width, vec3 c, float a) {
	if ((part == 1) != (q.y >= 0.0)) {
		return col;
	}
	vec2 e = vec2(q.x, q.y / k);
	if (abs(length(e) - rr) < width) {
		col = over(col, c, band(a, 4.0));
	}
	return col;
}

vec4 break_burst(vec2 q, float s) {
	float back = part == 0 ? 0.5 : 1.0;
	vec4 col = vec4(0.0);
	vec3 n;
	float rim;
	if (s < POP_T) {
		float f = s / POP_T;
		float sc = 1.0 - 0.1 * f * f;
		vec2 qs = q / sc;
		col = style_glass(qs);
		if (dome_n(qs, part, n, rim)) {
			col = over(col, vec3(0.72, 0.88, 1.0), band((0.05 + 0.32 * f * f) * (0.5 + rim) * back, 5.0));
		}
		return col;
	}
	float u = s - POP_T;
	if (dome_n(q / 0.9, part, n, rim)) {
		float fa = max(0.0, 1.0 - u / 0.16);
		col = over(col, vec3(0.72, 0.88, 1.0), band(fa * (0.3 + 0.4 * rim) * back, 4.0));
	}
	float w1 = clamp(u / 0.45, 0.0, 1.0);
	float r1 = mix(0.9, 1.32, 1.0 - (1.0 - w1) * (1.0 - w1)) * radius;
	if (w1 < 1.0) {
		col = ground_ring(col, q, r1, 3.2 - 2.0 * w1, vec3(0.9, 0.98, 1.0), 0.95 * (1.0 - w1));
	}
	float w2 = clamp((u - 0.07) / 0.4, 0.0, 1.0);
	float r2 = mix(0.85, 1.18, 1.0 - (1.0 - w2) * (1.0 - w2)) * radius;
	if (u > 0.07 && w2 < 1.0) {
		col = ground_ring(col, q, r2, 1.4, vec3(0.55, 0.8, 1.0), 0.7 * (1.0 - w2));
	}
	if (part == 1) {
		float C = sqrt(1.0 - k * k);
		for (int i = 0; i < 44; i++) {
			float fi = float(i);
			float life = 0.3 + 0.35 * h11(fi * 9.1 + 3.0);
			if (u > life) {
				continue;
			}
			float az = h11(fi * 13.1 + 1.0) * 2.0 * PI;
			float el = 0.08 + 0.85 * h11(fi * 5.7 + 2.0);
			float hz = sqrt(1.0 - el * el);
			vec2 st = vec2(cos(az) * hz, sin(az) * hz * k - el * C) * radius * 0.9;
			vec2 dir = normalize(st - vec2(0.0, -radius * 0.3) + vec2(0.001));
			float sp = 80.0 + 120.0 * h11(fi * 2.3 + 5.0);
			vec2 pos = st + dir * sp * u + vec2(0.0, 160.0 * u * u);
			vec2 vel = dir * sp + vec2(0.0, 320.0 * u);
			float lf = 1.0 - u / life;
			float tail = 0.035 * lf + 0.01;
			if (seg_dist(q, pos - vel * tail, pos) < 0.75) {
				vec3 c = mix(vec3(0.55, 0.8, 1.0), vec3(1.0), lf);
				col = over(col, c, band(0.5 + 0.5 * lf, 4.0));
			}
		}
	}
	return col;
}

void fragment() {
	vec2 p = floor(UV * rect_size) + 0.5;
	vec2 q = p - center_px;
	vec4 col = break_t > 0.0 ? break_burst(q, break_t * break_dur) : style_glass(q);
	col.a = clamp(col.a * ward_alpha, 0.0, 1.0);
	COLOR = col;
}
