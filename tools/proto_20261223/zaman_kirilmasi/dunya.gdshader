shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest, repeat_disable;
uniform vec2 view_tl;
uniform vec2 view_size;
uniform vec2 center;
uniform float front = 0.0;
uniform float front_k = 0.0;
uniform float grade = 0.0;
uniform float tick = 0.0;
uniform vec3 tint = vec3(0.72, 0.9, 1.16);
uniform vec3 glow_col = vec3(0.75, 0.92, 1.0);
uniform float keep_sat = 0.38;
uniform float cracks = 0.0;
uniform float crack_line = 0.0;
uniform vec2 heroes[4];
uniform int hero_n = 1;
uniform vec2 seeds[34];

vec2 h2(vec2 p) {
	uvec2 u = uvec2(ivec2(p) + 4096);
	uint n = u.x * 1597334677u ^ u.y * 3812015801u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	uint m = (n ^ (n >> 13u)) * 3266489917u;
	return vec2(float(n >> 16u), float(m >> 16u)) / 65535.0;
}

void fragment() {
	vec2 wp = floor(view_tl + SCREEN_UV * view_size) + 0.5;
	vec2 p = wp - center;
	float d = length(p * vec2(1.0, 1.25));
	vec2 dir = p / max(length(p), 1.0);
	float inside = 1.0 - smoothstep(front - 26.0, front, d);

	float bubble = 0.0;
	for (int i = 0; i < hero_n; i++) {
		float hd = length((wp - heroes[i]) * vec2(1.0, 0.85));
		bubble = max(bubble, 1.0 - smoothstep(17.0, 40.0, hd));
	}

	vec2 off = vec2(0.0);
	float b = exp(-pow((d - front + 14.0) / 15.0, 2.0)) * front_k;
	off -= dir * b * 7.0;

	float line = 0.0;
	float shade = 0.0;
	float dark = 0.0;
	if (cracks > 0.001) {
		float f1 = 1e9;
		int c1 = 0;
		for (int i = 0; i < 34; i++) {
			float dd = distance(p, seeds[i]);
			if (dd < f1) { f1 = dd; c1 = i; }
		}
		float edge = 99.0;
		vec2 en = vec2(0.0);
		for (int i = 0; i < 34; i++) {
			if (i == c1) continue;
			vec2 n = normalize(seeds[i] - seeds[c1]);
			float e = dot(0.5 * (seeds[i] + seeds[c1]) - p, n);
			if (e < edge) { edge = e; en = n; }
		}
		float reach = 1.0 - smoothstep(95.0, 190.0, d);
		vec2 rnd = h2(vec2(float(c1), 77.0)) - 0.5;
		off += (rnd * 14.0) * cracks * reach * inside;
		shade = (h2(vec2(float(c1), 31.0)).x - 0.42) * 0.42 * cracks * reach * inside;
		float lit = dot(en, normalize(vec2(-0.6, -0.8)));
		line = edge < 1.0 ? (lit > 0.0 ? 0.35 + 0.65 * lit : 0.0) * crack_line * reach * inside : 0.0;
		dark = edge < 1.0 && lit <= 0.0 ? 0.5 * crack_line * reach * inside : 0.0;
	}

	vec3 c = texture(screen_tex, SCREEN_UV + floor(off + 0.5) / view_size).rgb;
	float y = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 g = mix(vec3(y), c, keep_sat) * tint;
	float k = grade * inside * (1.0 - bubble);
	c = mix(c, g * (1.0 - 0.1 * tick), k);
	c += c * shade * (1.0 - bubble);
	c = mix(c, glow_col, clamp(b * 0.34, 0.0, 1.0));
	c *= 1.0 - dark * (1.0 - bubble * 0.8);
	c = mix(c, glow_col, line * (1.0 - bubble * 0.8));
	COLOR = vec4(c, 1.0);
}
