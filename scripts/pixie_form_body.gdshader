shader_type canvas_item;

uniform vec4 rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform float power = 0.0;
uniform float white = 0.0;
const vec3 LIT = vec3(1.0, 1.0, 0.86);
const vec3 WING = vec3(0.93, 1.0, 0.66);
const vec3 EYE = vec3(0.20, 0.82, 1.0);
varying float v_alpha;

void vertex() {
	v_alpha = COLOR.a;
}

float same(vec3 a, vec3 b) {
	return step(distance(a, b), 0.012);
}

vec4 over(vec4 base, vec3 col, float a) {
	return vec4(base.rgb * (1.0 - a) + col * a, base.a * (1.0 - a) + a);
}

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	if (t.a < 0.5) {
		discard;
	}
	vec2 q = floor((UV - rect.xy) / TEXTURE_PIXEL_SIZE) / 64.0 - 0.5;
	float bright = same(t.rgb, vec3(0.6314, 0.8118, 0.2980));
	float wing = max(bright, same(t.rgb, vec3(0.4549, 0.6510, 0.1804)));
	float eye = max(same(t.rgb, vec3(0.2157, 0.4549, 0.6314)), same(t.rgb, vec3(0.2196, 0.5608, 0.6353)));
	float band = 1.0 - smoothstep(0.02, 0.08, abs(q.x * 0.8 + q.y * 0.7 - fract(TIME * 0.5) * 2.6 + 1.3));
	vec4 c = over(vec4(0.0), WING, wing * 0.55 * power * (0.55 + 0.45 * bright) * (0.85 + 0.15 * sin(TIME * 4.0)));
	c = over(c, EYE, eye * power);
	c = over(c, vec3(1.0), band * 0.22 * power);
	c = over(c, LIT, white);
	COLOR = vec4(c.rgb / max(c.a, 0.001), c.a * v_alpha);
}
