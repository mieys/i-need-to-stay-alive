shader_type canvas_item;
render_mode unshaded;

uniform float guc = 0.0;
uniform float dalga = -1.0;
uniform float don = 0.0;
uniform float ince = 1.0;
uniform float siddet = 0.8;

varying vec2 yer;
varying vec4 ton;

void vertex() {
	yer = VERTEX;
	ton = COLOR;
}

vec3 yon(float lon, float lat) {
	return vec3(cos(lat) * sin(lon), sin(lat), cos(lat) * cos(lon));
}

vec4 ustune(vec4 alt, vec3 renk, float a) {
	float t = a + alt.a * (1.0 - a);
	return t <= 0.0 ? vec4(0.0) : vec4((renk * a + alt.rgb * alt.a * (1.0 - a)) / t, t);
}

void fragment() {
	vec4 b = texture(TEXTURE, UV);
	vec4 c = b;
	if (guc > 0.0 && b.a > 0.01) {
		vec2 orta = UV - yer * TEXTURE_PIXEL_SIZE;
		float cap = 0.0;
		for (int i = 12; i > 0; i--) {
			if (cap == 0.0 && texture(TEXTURE, orta + vec2(0.5 - float(i), 0.5) * TEXTURE_PIXEL_SIZE).a > 0.01) {
				cap = float(i);
			}
		}
		float r = cap * ince;
		vec2 px = floor(yer * ince) + 0.5;
		vec2 q = vec2(px.x, -px.y) / r;
		float u2 = dot(q, q);
		vec3 n = normalize(vec3(q, sqrt(max(0.02, 1.0 - u2))));
		float d1 = -2.0;
		float d2 = -2.0;
		vec3 en = vec3(0.0);
		for (int i = 0; i < 30; i++) {
			vec3 v;
			if (i >= 28) {
				v = vec3(0.0, i == 28 ? 1.0 : -1.0, 0.0);
			} else {
				int s = i % 8;
				int k = i / 8;
				if (k == 3 && s % 2 == 1) {
					continue;
				}
				v = yon(float(s) * 0.7853982 + don, s % 2 == 0 ? 1.08 - 0.72 * float(k) : 0.72 - 0.72 * float(k));
			}
			float d = dot(n, v);
			if (d > d1) {
				d2 = d1;
				d1 = d;
				en = v;
			} else if (d > d2) {
				d2 = d;
			}
		}
		float kenar = (acos(clamp(d2, -1.0, 1.0)) - acos(clamp(d1, -1.0, 1.0))) * 0.5 * r * mix(0.55, 1.0, n.z) / ince;
		vec3 isik = normalize(vec3(-0.5, 0.65, 0.57));
		float plaka = dot(en, isik);
		float egim = dot(n - en * d1, isik);
		vec2 iri = (floor(yer) + 0.5) / cap;
		float kabuk = guc * (1.0 - smoothstep(0.80, 0.93, length(iri)));
		float boy = 0.5 + 0.5 * q.y;
		float isildama = dalga < 0.0 ? 0.0 : 1.0 - smoothstep(0.0, 0.24, abs(boy - dalga));
		vec4 kom = texture(TEXTURE, orta + normalize(iri) * (cap - 1.5) * TEXTURE_PIXEL_SIZE);
		vec3 oz = mix(b.rgb, kom.rgb, 0.6);
		vec3 acik = mix(oz, vec3(1.0), 0.45);
		vec3 koyu = oz * 0.32;
		if (plaka > 0.55) {
			c = ustune(c, acik, 0.13 * kabuk);
		} else if (plaka < 0.1) {
			c = ustune(c, koyu, 0.16 * kabuk);
		}
		float cizgi = 0.0;
		if (kenar < 0.52) {
			c = egim > 0.0 ? ustune(c, acik, 0.46 * siddet * kabuk) : ustune(c, koyu, 0.42 * siddet * kabuk);
			cizgi = 1.0;
		} else if (kenar < 1.3 && egim > 0.05) {
			c = ustune(c, acik, 0.16 * siddet * kabuk);
		}
		c = ustune(c, mix(oz, vec3(1.0), 0.6), isildama * kabuk * (cizgi > 0.5 ? 0.42 : 0.13));
	}
	COLOR = c * ton;
}
