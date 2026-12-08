shader_type canvas_item;

uniform int part = 0;
uniform float ang = 0.0;
uniform float half_w = 0.35;
uniform float len = 820.0;
uniform float t = 0.0;
uniform float warn = -1.0;
uniform float texel = 1.2;

const vec3 CREAM = vec3(1.0, 0.973, 0.941);
const vec3 LILAC = vec3(0.847, 0.698, 1.0);
const vec3 VIOLET = vec3(0.580, 0.337, 0.957);
const vec3 MAGENTA = vec3(0.957, 0.376, 0.886);
const vec3 VOID_A = vec3(0.110, 0.047, 0.212);
const vec3 VOID_B = vec3(0.243, 0.098, 0.420);
const vec3 VOID_C = vec3(0.471, 0.165, 0.627);

varying vec2 lp;

void vertex() {
	lp = VERTEX;
}

float h1(float n) {
	return fract(sin(n * 127.1 + 11.7) * 43758.5453);
}

float sdiff(float a, float b) {
	return mod(a - b + PI, TAU) - PI;
}

float stars(vec2 q) {
	float best = 0.0;
	for (int k = 0; k < 9; k++) {
		float fk = float(k);
		float acr = (h1(fk) * 1.6 - 0.8) * half_w;
		float rr = mod(h1(fk + 3.1) * len + t * 160.0 * (0.7 + 0.6 * h1(fk + 7.3)), len);
		vec2 c = (floor(rr * vec2(cos(ang + acr), sin(ang + acr)) / texel) + 0.5) * texel;
		vec2 dd = abs(q - c) / texel;
		float arm = 1.5 + floor(1.5 * (0.5 + 0.5 * sin(t * 9.0 + fk * 2.3)));
		if ((dd.x < 0.5 && dd.y < arm) || (dd.y < 0.5 && dd.x < arm)) {
			best = max(best, (dd.x < 0.5 && dd.y < 0.5) ? 1.0 : 0.7);
		}
	}
	return best;
}

vec4 beam_warn(float r, float ac, float rn) {
	float k = clamp(warn, 0.0, 1.0);
	vec3 col = VIOLET;
	float a = 0.10 + 0.12 * k;
	if ((ac > 0.94 || ac < 0.04) && mod(r + t * 180.0, 26.0) < 14.0) {
		col = ac > 0.94 ? LILAC : mix(LILAC, CREAM, 0.5);
		a = 0.45 + 0.35 * (0.5 + 0.5 * sin(t * 16.0));
	}
	if (rn > 0.9) {
		a *= rn > 0.96 ? 0.33 : 0.66;
	}
	return vec4(col, a);
}

vec4 beam(vec2 q, float r, float d, float ac, float rn) {
	float wob = 0.035 * sin(r * 0.05 - t * 7.0 + sign(d) * 2.0);
	float x = ac + wob;
	if (x > 0.995) {
		return vec4(0.0);
	}
	if (x > 0.86) {
		return x < 0.9 ? vec4(CREAM, 0.95) : vec4(MAGENTA, 0.85);
	}
	float n = sin(r * 0.034 - t * 4.2 + d / half_w * 3.0) + sin(r * 0.012 + t * 1.6 - d / half_w * 5.0);
	vec3 col = n > 0.9 ? VOID_C : (n > -0.2 ? VOID_B : VOID_A);
	float a = 0.78;
	float br = 1.0 + 0.16 * sin(t * 6.0);
	float cx = ac + wob * 0.6;
	if (cx < 0.06 * br) {
		col = CREAM; a = 0.95;
	} else if (cx < 0.16 * br) {
		col = mix(MAGENTA, LILAC, 0.45); a = 0.88;
	}
	if (mod(r - t * 300.0, 96.0) < 7.0) {
		col = mix(col, cx < 0.16 * br ? CREAM : LILAC, 0.6); a = max(a, 0.9);
	}
	float s = stars(q);
	if (s > 0.0) {
		col = mix(col, CREAM, s); a = max(a, s);
	}
	if (rn > 0.88) {
		a *= rn > 0.95 ? 0.35 : 0.65;
	}
	return vec4(col, a);
}

vec4 orb(vec2 q) {
	float k = warn >= 0.0 ? clamp(warn, 0.0, 1.0) : 1.0;
	float r = length(q) / texel;
	float s = (0.45 + 0.55 * k) * (1.0 + 0.12 * (0.5 + 0.5 * sin(t * 7.0)));
	vec4 c = vec4(0.0);
	if (r < 4.0 * s) {
		c = vec4(VOID_A, 1.0);
	} else if (r < 6.0 * s) {
		c = vec4(CREAM, 1.0);
	} else if (r < 9.0 * s) {
		c = vec4(MAGENTA, 0.7);
	} else if (r < 13.0 * s) {
		c = vec4(VIOLET, 0.35);
	}
	float fa = atan(q.y, q.x) - t * 1.6;
	for (int i = 0; i < 4; i++) {
		float ra = fa - float(i) * PI * 0.5;
		float pd = abs(length(q) * sin(ra)) / texel;
		if (cos(ra) > 0.0 && pd < 0.5 && r < 18.0 * s && r > 6.0 * s) {
			c = vec4(CREAM, max(c.a, 0.9 * (1.0 - r / (18.0 * s))));
		}
	}
	if (warn >= 0.0 && warn < 1.0) {
		for (int i = 0; i < 6; i++) {
			float fi = float(i);
			float pr = (1.0 - fract(t * 1.4 + fi / 6.0)) * 30.0;
			float pa = fi * TAU / 6.0 + t * 2.0;
			vec2 pc = (floor(pr * vec2(cos(pa), sin(pa)) / texel) + 0.5) * texel;
			vec2 dd = abs(q - pc) / texel;
			if (dd.x < 1.0 && dd.y < 1.0) {
				c = vec4(LILAC, 0.9);
			}
		}
	}
	return c;
}

void fragment() {
	vec2 q = (floor(lp / texel) + 0.5) * texel;
	if (part == 1) {
		COLOR = orb(q);
	} else {
		float r = length(q);
		float th = atan(q.y, q.x);
		float d = sdiff(th, ang);
		float ac = abs(d) / max(half_w, 0.01);
		float rn = r / max(len, 1.0);
		if (ac > 1.0 || r < texel) {
			COLOR = vec4(0.0);
		} else if (warn >= 0.0) {
			COLOR = beam_warn(r, ac, rn);
		} else {
			COLOR = beam(q, r, d, ac, rn);
		}
	}
}
