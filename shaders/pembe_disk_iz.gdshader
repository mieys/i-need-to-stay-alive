shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

#include "res://shaders/pembe_ramp.gdshaderinc"

const int N = 14;

uniform vec2 pts[14];
uniform float width = 10.0;
uniform float squash = 2.6;
uniform float alpha_k = 1.0;

varying vec2 lp;

void vertex() {
	lp = VERTEX;
}

void fragment() {
	vec2 p = (floor(lp) + 0.5) * vec2(1.0, squash);
	float body = 0.0;
	float core = 0.0;
	for (int i = 0; i < N - 1; i++) {
		vec2 a = pts[i] * vec2(1.0, squash);
		vec2 b = pts[i + 1] * vec2(1.0, squash);
		vec2 ab = b - a;
		float s = clamp(dot(p - a, ab) / max(dot(ab, ab), 1e-4), 0.0, 1.0);
		float age = (float(i) + s) / float(N - 1);
		float q = length(p - a - ab * s) / (width * (1.0 - 0.55 * age));
		float fade = pow(1.0 - age, 1.6);
		body = max(body, (1.0 - smoothstep(0.55, 1.0, q)) * fade);
		core = max(core, (1.0 - smoothstep(0.0, 0.42, q)) * fade);
	}
	if (body <= 0.003) {
		discard;
	}
	float al = 0.52 * body;
	vec3 col = mix(PEMBE_R1, PEMBE_R3, 0.55 * core);
	COLOR = vec4(col * al + vec3(0.20, 0.0, 0.16) * body, al) * alpha_k;
}
