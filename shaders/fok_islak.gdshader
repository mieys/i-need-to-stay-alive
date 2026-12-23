shader_type canvas_item;
render_mode unshaded;

uniform vec2 yon = vec2(1.0, 0.0);
uniform float sure = 0.0;
uniform float bas = 0.0;
uniform float boy = 192.0;
uniform float saydam = 0.52;
uniform vec4 koyu : source_color = vec4(0.110, 0.392, 0.620, 1.0);
uniform vec4 orta : source_color = vec4(0.180, 0.573, 0.769, 1.0);
uniform vec4 acik : source_color = vec4(0.675, 0.918, 0.925, 1.0);

varying vec2 yer;

void vertex() {
	yer = VERTEX;
}

float en(float s) {
	float j = floor(s);
	if (j < 4.0 || j > bas) {
		return 0.0;
	}
	float f = clamp((j - 10.0) / (boy - 10.0), 0.0, 1.0);
	float yas = sure - 1.1 * (1.0 - pow(1.0 - f, 1.0 / 1.7));
	float w = (10.0 + 28.0 * pow(clamp(j / boy, 0.0, 1.0), 0.65)) * 0.9 * (0.93 + 0.07 * sin(j * 0.17) + 0.05 * sin(j * 0.41 + 1.0));
	float uc = 1.0 - clamp((bas - j) / 34.0, 0.0, 1.0);
	w *= sqrt(clamp((j - 4.0) / 20.0, 0.0, 1.0)) * sqrt(max(0.0, 1.0 - uc * uc));
	return w * (1.0 - smoothstep(0.35, 1.15, yas));
}

vec2 coz(vec2 p, vec2 yan) {
	float d = yon.x * yan.y - yon.y * yan.x;
	return vec2(p.x * yan.y - p.y * yan.x, yon.x * p.y - yon.y * p.x) / d;
}

void fragment() {
	vec2 p = floor(yer) + 0.5;
	vec2 yan = vec2(-yon.y, yon.x * mix(1.0, 0.82, abs(yon.x)));
	vec2 a = coz(p, yan);
	vec2 b = coz(p - vec2(0.0, 1.0), yan);
	float w = en(a.x);
	float alt = en(b.x);
	vec4 c = vec4(0.0);
	if (alt > 0.6 && abs(b.y) <= alt) {
		c = koyu;
	}
	if (w > 0.6 && abs(a.y) <= w * 0.86) {
		c = orta;
		for (int i = 0; i < 5; i++) {
			float serit = i == 0 ? -0.62 : (i == 1 ? 0.3 : (i == 2 ? -0.18 : (i == 3 ? 0.68 : 0.02)));
			float ilk = (i == 0 ? 0.2 : (i == 1 ? 0.34 : (i == 2 ? 0.52 : (i == 3 ? 0.6 : 0.78)))) * boy;
			float f = (a.x - ilk - sure * 26.0) / 34.0;
			if (f > 0.0 && f < 1.0) {
				float r = 1.5 * sin(PI * f) * min(1.0, w / 12.0);
				if (r > 0.45 && abs(a.y - w * serit) <= max(r, 0.5)) {
					c = acik;
				}
			}
		}
	}
	COLOR = vec4(c.rgb, c.a * saydam * COLOR.a);
}
