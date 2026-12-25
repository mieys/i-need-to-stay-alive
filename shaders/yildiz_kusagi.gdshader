shader_type canvas_item;
render_mode unshaded;
const float PX = 0.903;
varying vec2 lp;
uniform float t = 0.0;
void vertex() { lp = VERTEX; }
float h3(ivec3 q) {
	uint n = (uint(q.x) * 1597334677u) ^ (uint(q.y) * 3812015801u) ^ (uint(q.z) * 2798796415u);
	n = (n ^ (n >> 15u)) * 2246822519u; n ^= n >> 13u; n *= 3266489917u; n ^= n >> 16u;
	return float(n & 65535u) / 65535.0;
}
float vn(vec3 p) {
	ivec3 i = ivec3(floor(p)); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(h3(i), h3(i + ivec3(1,0,0)), f.x), mix(h3(i + ivec3(0,1,0)), h3(i + ivec3(1,1,0)), f.x), f.y);
	float b = mix(mix(h3(i + ivec3(0,0,1)), h3(i + ivec3(1,0,1)), f.x), mix(h3(i + ivec3(0,1,1)), h3(i + ivec3(1,1,1)), f.x), f.y);
	return mix(a, b, f.z);
}
float fbm(vec3 p) { return vn(p) * 0.65 + vn(p * 2.1 + 7.3) * 0.35; }
vec3 ramp(float v) {
	if (v < 0.14) return vec3(0.055, 0.125, 0.345);
	if (v < 0.30) return vec3(0.086, 0.271, 0.608);
	if (v < 0.48) return vec3(0.165, 0.561, 0.878);
	if (v < 0.66) return vec3(0.361, 0.784, 1.0);
	if (v < 0.82) return vec3(0.682, 0.918, 1.0);
	if (v < 0.95) return vec3(0.91, 0.984, 1.0);
	return vec3(1.0);
}
vec2 cellp() { return (floor(lp / PX) + 0.5) * PX; }
float starv(vec2 p, float r, float ang) {
	float c = cos(ang), s = sin(ang);
	vec2 q = abs(vec2(c * p.x - s * p.y, s * p.x + c * p.y)) / r;
	float m = pow(q.x, 0.62) + pow(q.y, 0.62);
	vec2 d = abs(vec2(q.x - q.y, q.x + q.y)) * 0.7071 / 0.6;
	float k = pow(d.x, 0.7) + pow(d.y, 0.7);
	return min(m, k);
}
vec4 starc(vec2 p, float r, float ang) {
	float v = starv(p, r, ang);
	if (v < 1.0) {
		float c = cos(ang), s = sin(ang);
		vec2 q = vec2(c * p.x - s * p.y, s * p.x + c * p.y);
		float side = q.x * q.y > 0.0 ? 0.0 : 0.17;
		return vec4(ramp(clamp(1.08 - v * 0.42 - side * smoothstep(0.35, 0.6, v), 0.5, 1.0)), 1.0);
	}
	if (starv(p, r + 2.6, ang) < 1.0) return vec4(ramp(0.2), 0.9);
	return vec4(0.0);
}

uniform float R = 54.0;
uniform float spin = 0.0;
uniform float grow[8];
uniform float hitf[8];
uniform int count = 6;
uniform float fade = 1.0;
uniform float front = 1.0;
void fragment() {
	vec2 p = cellp();
	vec4 col = vec4(0.0);
	vec2 e = vec2(p.x, p.y / 0.52);
	float rr = length(e);
	float a = atan(e.y, e.x);
	float seg = TAU / float(count);
	if (p.y * front >= 0.0 && abs(rr - R) < 16.0) {
		float rel = mod(spin - a, TAU);
		int idx = int(floor(rel / seg));
		int si = (count - idx) % count;
		float u = fract(rel / seg) / 0.94;
		float g = grow[si];
		if (u < 1.0 && g > 0.02) {
			float w = 8.5 * pow(1.0 - u, 0.8) * g;
			float n = fbm(vec3(e * 0.09, t * 1.6));
			float v = 1.0 - abs(rr - R) / max(w, 0.01) + (n - 0.5) * 0.9 * (0.3 + u) - u * 0.18;
			if (v > 0.12) col = vec4(ramp(clamp(0.40 + v * 0.52 - u * 0.24, 0.2, 0.93)), mix(0.9, 0.5, u));
		}
	}
	for (int i = 0; i < count; i++) {
		float sa = spin + float(i) * seg;
		vec2 sp = vec2(cos(sa) * R, sin(sa) * R * 0.52);
		if (sin(sa) * front < 0.0) continue;
		sp = (floor(sp / PX) + 0.5) * PX;
		float rad = (11.0 + 2.5 * sin(sa) + hitf[i] * 5.0) * grow[i];
		if (rad < 1.0) continue;
		vec4 s = starc(p - sp, rad, sin(t * 2.4 + float(i)) * 0.32);
		if (s.a > 0.0) col = s;
	}
	if (front > 0.0 && col.a < 0.01) {
		float gr = 1.0 - clamp(length(p) / 60.0, 0.0, 1.0);
		float full = 0.0;
		for (int i = 0; i < count; i++) full += grow[i];
		col = vec4(0.45, 0.82, 1.0, 0.10 * gr * gr * full / float(count));
	}
	COLOR = vec4(col.rgb, col.a * fade);
}
