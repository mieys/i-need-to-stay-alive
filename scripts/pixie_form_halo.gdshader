shader_type canvas_item;

uniform vec4 rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform float reach = 6.0;
uniform float power = 1.0;
const vec3 INNER = vec3(1.0, 1.0, 0.86);
const vec3 OUTER = vec3(0.70, 0.96, 0.28);
const vec2 AXES[4] = { vec2(1.0, 0.0), vec2(0.0, 1.0), vec2(1.0, 1.0), vec2(1.0, -1.0) };

float in_frame(vec2 u, vec4 r) {
	vec2 q = (u - r.xy) / r.zw;
	return step(0.0, q.x) * step(0.0, q.y) * step(q.x, 1.0) * step(q.y, 1.0);
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec2 at = (floor(UV / px) + 0.5) * px;
	float s = 0.0;
	float w = 0.0;
	for (int i = 1; i <= 4; i++) {
		for (int k = 0; k < 14; k++) {
			float an = float(k) * 0.4488 + float(i) * 0.2;
			float g = 1.25 - float(i) / 4.0;
			vec2 u = at + vec2(cos(an), sin(an)) * float(i) / 4.0 * reach * px;
			s += in_frame(u, rect) * step(0.5, textureLod(TEXTURE, u, 0.0).a) * g;
			w += g;
		}
	}
	float h = s / w;
	float shut = 0.0;
	for (int k = 0; k < 4; k++) {
		float ahead = 0.0;
		float behind = 0.0;
		for (int i = 1; i <= 8; i++) {
			vec2 d = AXES[k] * float(i) * px;
			ahead = max(ahead, in_frame(at + d, rect) * step(0.5, textureLod(TEXTURE, at + d, 0.0).a));
			behind = max(behind, in_frame(at - d, rect) * step(0.5, textureLod(TEXTURE, at - d, 0.0).a));
		}
		shut += ahead * behind;
	}
	float beat = 0.86 + 0.14 * sin(TIME * 5.0);
	float edge = (1.0 - smoothstep(0.50, 0.60, h)) * step(shut, 2.5);
	COLOR = vec4(mix(OUTER, INNER, smoothstep(0.16, 0.55, h)), smoothstep(0.0, 0.42, h) * 0.92 * power * beat * edge);
}
