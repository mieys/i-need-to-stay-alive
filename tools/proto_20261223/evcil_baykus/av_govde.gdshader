shader_type canvas_item;
render_mode unshaded;

uniform float guc = 0.0;
uniform float tarama = 2.0;
uniform float vurus = 0.0;
uniform float pence = 0.0;
uniform float cizik = 0.0;
uniform float ust = -40.0;
uniform float alt = 20.0;
uniform vec2 orta = vec2(0.0);
uniform vec3 koyu = vec3(0.45, 0.20, 0.14);
uniform vec3 kehribar = vec3(0.94, 0.62, 0.22);
uniform vec3 acik = vec3(1.0, 0.90, 0.62);

varying vec2 yer;
varying vec4 ton;

void vertex() {
	yer = VERTEX;
	ton = COLOR;
}

float govde(sampler2D t, vec2 uv) {
	return step(0.85, texture(t, uv).a);
}

void fragment() {
	vec2 s = TEXTURE_PIXEL_SIZE;
	vec2 p = floor(yer) + 0.5;
	float ic = govde(TEXTURE, UV);
	float h = (p.y - ust) / max(1.0, alt - ust);
	float ac = clamp((tarama - h) * 5.0, 0.0, 1.0);
	vec4 c = vec4(0.0);
	float yan = max(max(govde(TEXTURE, UV + vec2(s.x, 0.0)), govde(TEXTURE, UV - vec2(s.x, 0.0))), max(govde(TEXTURE, UV + vec2(0.0, s.y)), govde(TEXTURE, UV - vec2(0.0, s.y))));
	float yan2 = max(max(govde(TEXTURE, UV + vec2(2.0 * s.x, 0.0)), govde(TEXTURE, UV - vec2(2.0 * s.x, 0.0))), max(govde(TEXTURE, UV + vec2(0.0, 2.0 * s.y)), govde(TEXTURE, UV - vec2(0.0, 2.0 * s.y))));
	vec2 capraz = vec2(s.x, s.y);
	yan2 = max(yan2, max(max(govde(TEXTURE, UV + capraz), govde(TEXTURE, UV - capraz)), max(govde(TEXTURE, UV + vec2(s.x, -s.y)), govde(TEXTURE, UV + vec2(-s.x, s.y)))));
	if (ic < 0.5) {
		if (yan > 0.5) {
			c = vec4(mix(kehribar, acik, vurus), 0.92 * guc);
		} else if (yan2 > 0.5) {
			c = vec4(mix(kehribar, acik, vurus), (0.26 + 0.24 * vurus) * guc);
		}
	} else {
		float kenar = 1.0 - min(govde(TEXTURE, UV + vec2(0.0, -s.y)), govde(TEXTURE, UV + vec2(-s.x, 0.0)));
		c = vec4(mix(kehribar, acik, 0.35 + 0.65 * vurus), 0.5 * kenar * guc);
		if (pence > 0.0) {
			vec2 q = p - orta;
			for (int i = 0; i < 3; i++) {
				float k = float(i) - 1.0;
				float boy = i == 1 ? 7.5 : 5.5;
				vec2 yn = normalize(vec2(-0.42, 1.0));
				float u = dot(q, yn) / boy;
				float v = dot(q, vec2(yn.y, -yn.x)) - k * 4.0 + 1.4 * u * u;
				if (abs(u) < 1.0 && (u * 0.5 + 0.5) < cizik) {
					float en = 1.05 * sqrt(1.0 - u * u);
					if (abs(v) < en + 0.8) {
						c = vec4(koyu, 0.8 * pence);
					}
					if (abs(v) < en) {
						c = vec4(mix(kehribar, acik, vurus), pence);
					}
				}
			}
		}
	}
	c.a *= ac;
	COLOR = c * ton;
}
