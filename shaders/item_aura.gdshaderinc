
uniform float cell = 0.903;
uniform vec2 center;
uniform float rx = 19.0;
uniform float ry = 8.5;
uniform float time_s = 0.0;
uniform float pulse_t = 9.0;
uniform float alpha_mult = 1.0;
uniform int layer = 0;
uniform bool runes = false;
uniform vec4 c_base : source_color = vec4(0.98, 0.45, 0.1, 1.0);
uniform vec4 c_light : source_color = vec4(1.0, 0.76, 0.3, 1.0);
uniform vec4 c_hot : source_color = vec4(1.0, 0.97, 0.8, 1.0);

varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

void fragment() {
	vec2 c0 = (floor(center / cell) + 0.5) * cell;
	vec2 rel = floor((world_pos - c0) / cell + 0.5);
	float flash = pow(clamp(1.0 - pulse_t / 0.5, 0.0, 1.0), 2.0);
	float breathe = 0.5 + 0.5 * sin(time_s * 2.2);
	float q = length(rel / vec2(rx, ry));
	vec2 g = vec2(rel.x / (rx * rx), rel.y / (ry * ry)) / max(q, 0.001);
	float band = 0.5 * max(length(g), 0.0001);
	float dq = (q - 1.0) * rx;
	vec4 col = vec4(0.0);
	if (layer == 1) {
		vec3 acc = vec3(0.0);
		if (q < 1.0) {
			acc += c_base.rgb * (0.05 + 0.04 * breathe + 0.06 * flash) * q * q;
		}
		if (abs(dq) < 4.0) {
			float k = 1.0 - abs(dq) / 4.0;
			acc += c_light.rgb * (0.1 + 0.05 * breathe + 0.16 * flash) * k * k;
		}
		col = vec4(acc * alpha_mult, 1.0);
	} else {
		if (abs(q - 1.0) < band) {
			col = vec4(mix(c_base.rgb, c_light.rgb, 0.35 + 0.25 * breathe + 0.4 * flash), 0.75);
		} else if (runes) {
			float qi = length(rel / vec2(rx * 0.7, ry * 0.7));
			if (abs(qi - 1.0) < band / 0.7) {
				float ang = atan(rel.y / ry, rel.x / rx);
				if (fract(ang / TAU * 12.0 + time_s * 0.15) < 0.4) {
					col = vec4(c_base.rgb, 0.35 + 0.35 * flash);
				}
			}
		}
		for (int i = 0; i < 6; i++) {
			float fi = float(i);
			float a2 = hash11(fi * 3.7 + 2.0) * TAU;
			float life = fract(time_s * (0.45 + 0.25 * hash11(fi + 4.0)) + hash11(fi + 9.0));
			vec2 m = vec2(cos(a2) * rx * 0.9 + sin(time_s * 2.0 + fi) * 1.5 * life, sin(a2) * ry * 0.9 - life * 16.0);
			if (all(equal(rel, floor(m + 0.5)))) {
				col = vec4(life < 0.35 ? c_hot.rgb : c_light.rgb, 0.9 * (1.0 - life));
			}
		}
		col.a *= alpha_mult;
	}
	COLOR = col;
}
