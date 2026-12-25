shader_type canvas_item;
render_mode unshaded;
const int N = 120;
uniform vec4 b[N];
uniform int cnt = 0;
uniform vec2 size = vec2(330.0, 230.0);
uniform vec2 org = vec2(0.0);
uniform vec2 adv = vec2(0.0);
uniform float t = 0.0;
uniform float al = 0.6;
uniform vec3 pal[6];

float h(vec2 p) {
	uvec2 q = uvec2(ivec2(p) + ivec2(40000));
	uint n = q.x * 1597334677u ^ q.y * 3812015801u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	n ^= n >> 13u;
	return float(n & 65535u) / 65535.0;
}

float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 p = floor(UV * size) + org;
	vec2 w = (p - adv) / 11.0;
	vec2 q = p + (vec2(vn(w + vec2(0.0, t * 0.7)), vn(w + vec2(31.0, -t * 0.6))) - 0.5) * 6.0;
	int k = -1;
	bool inner = false;
	bool halo = false;
	for (int i = cnt - 1; i >= 0; i--) {
		vec2 v = q - b[i].xy;
		v.y *= 1.12;
		float r = b[i].z;
		if (r < 5.0 && b[i].w > 1.0) continue;
		float d = dot(v, v);
		if (d < (r + 4.0) * (r + 4.0)) halo = true;
		if (d < r * r) {
			k = int(b[i].w);
			vec2 z = v + vec2(0.16, 0.2) * r;
			inner = r > 6.0 && dot(z, z) < r * r * 0.4;
			break;
		}
	}
	vec4 c = vec4(0.0);
	if (k >= 0) {
		c = vec4(pal[k], al);
		if (inner && k < 3) c.rgb = mix(c.rgb, pal[max(0, k - 1)], 0.3);
	} else if (halo) {
		c = vec4(pal[5], al * 0.5);
	}
	COLOR = c;
}
