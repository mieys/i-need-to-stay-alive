shader_type canvas_item;
render_mode unshaded;

uniform sampler2D ekran : hint_screen_texture, filter_nearest, repeat_disable;
uniform float guz : hint_range(0.0, 1.0) = 0.0;
uniform float bahar : hint_range(0.0, 1.0) = 0.0;

varying vec2 dunya;

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv2rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

void vertex() {
	dunya = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec3 c = textureLod(ekran, SCREEN_UV, 0.0).rgb;
	vec3 h = rgb2hsv(c);
	float yesil = smoothstep(0.13, 0.18, h.x) * (1.0 - smoothstep(0.47, 0.52, h.x)) * smoothstep(0.10, 0.22, h.y);
	float n = 0.5 + 0.27 * sin(dunya.x * 0.017 + 1.7 * sin(dunya.y * 0.011)) + 0.23 * sin(dunya.y * 0.023 + 1.3 * sin(dunya.x * 0.014 + 2.0));
	vec3 sonbahar = hsv2rgb(vec3(mix(0.082, 0.150, clamp(n, 0.0, 1.0)), clamp(h.y * 0.88, 0.0, 0.74), clamp(h.z * 1.22, 0.0, 1.0)));
	vec3 cicek = hsv2rgb(vec3(h.x - 0.018, min(h.y * 1.06, 1.0), min(h.z * 1.06, 1.0)));
	c = mix(c, mix(c, cicek, yesil), bahar);
	c = mix(c, mix(c, sonbahar, yesil), guz);
	COLOR = vec4(c, 1.0);
}
