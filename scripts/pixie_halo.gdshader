shader_type canvas_item;

uniform vec4 rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform float reach = 6.0;
uniform float power = 1.0;
const vec3 INNER = vec3(1.0, 0.93, 0.99);
const vec3 OUTER = vec3(0.93, 0.40, 0.86);

void fragment() {
	float s = 0.0;
	float w = 0.0;
	for (int r = 1; r <= 4; r++) {
		for (int k = 0; k < 14; k++) {
			float an = float(k) * 0.4488 + float(r) * 0.2;
			vec2 d = vec2(cos(an), sin(an)) * float(r) / 4.0 * reach * TEXTURE_PIXEL_SIZE;
			float g = 1.25 - float(r) / 4.0;
			vec2 u = UV + d;
			vec2 q = (u - rect.xy) / rect.zw;
			float inside = step(0.0, q.x) * step(0.0, q.y) * step(q.x, 1.0) * step(q.y, 1.0);
			s += inside * step(0.5, textureLod(TEXTURE, u, 0.0).a) * g;
			w += g;
		}
	}
	float h = s / w;
	float beat = 0.86 + 0.14 * sin(TIME * 5.0);
	COLOR = vec4(mix(OUTER, INNER, smoothstep(0.16, 0.55, h)), smoothstep(0.0, 0.42, h) * 0.92 * power * beat);
}
