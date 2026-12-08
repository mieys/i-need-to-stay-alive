const vec3 PEMBE_R0 = vec3(178.0, 52.0, 128.0) / 255.0;
const vec3 PEMBE_R1 = vec3(232.0, 104.0, 182.0) / 255.0;
const vec3 PEMBE_R2 = vec3(250.0, 150.0, 210.0) / 255.0;
const vec3 PEMBE_R3 = vec3(255.0, 204.0, 234.0) / 255.0;
const vec3 PEMBE_ROSE = vec3(150.0, 40.0, 100.0) / 255.0;
const vec3 PEMBE_DEEP = vec3(200.0, 70.0, 145.0) / 255.0;
const vec3 PEMBE_MID = vec3(240.0, 120.0, 190.0) / 255.0;
const vec3 PEMBE_LITE = vec3(252.0, 168.0, 216.0) / 255.0;
const vec3 PEMBE_PALE = vec3(255.0, 210.0, 236.0) / 255.0;
const vec3 PEMBE_WHITE = vec3(255.0, 244.0, 251.0) / 255.0;

vec3 pembe_tint_color(vec3 bg, float shift) {
	float lum = dot(bg, vec3(0.30, 0.59, 0.11));
	float l2 = clamp((lum - 0.30) / 0.45 + shift, 0.0, 1.0);
	l2 = floor(l2 * 4.0 + 0.5) / 4.0;
	float x = l2 * 3.0;
	float i0 = clamp(floor(x), 0.0, 2.0);
	float fr = x - i0;
	vec3 a = i0 < 0.5 ? PEMBE_R0 : (i0 < 1.5 ? PEMBE_R1 : PEMBE_R2);
	vec3 b = i0 < 0.5 ? PEMBE_R1 : (i0 < 1.5 ? PEMBE_R2 : PEMBE_R3);
	return mix(a, b, fr);
}

vec3 pembe_tint(vec3 c, float k, float shift) {
	return mix(c, pembe_tint_color(c, shift), clamp(k, 0.0, 1.0));
}

vec3 pembe_glass(vec3 c, float k, float lift) {
	float lum = dot(c, vec3(0.30, 0.59, 0.11));
	vec3 g = mix(c, vec3(lum), 0.30) * vec3(1.12, 0.74, 1.0) + PEMBE_R1 * (0.12 + lift);
	return mix(c, min(g, vec3(1.0)), clamp(k, 0.0, 1.0));
}

vec3 pembe_over(vec3 c, vec3 col, float a) {
	return mix(c, col, clamp(a, 0.0, 1.0));
}

vec2 pembe_texel_uv(vec2 screen_uv, vec2 lp, vec2 pc_world) {
	vec2 dl = vec2(dFdx(lp.x), dFdy(lp.y));
	vec2 duv = vec2(dFdx(screen_uv.x), dFdy(screen_uv.y));
	vec2 k = vec2(abs(dl.x) > 1e-6 ? duv.x / dl.x : 0.0, abs(dl.y) > 1e-6 ? duv.y / dl.y : 0.0);
	return screen_uv + (pc_world - lp) * k;
}
