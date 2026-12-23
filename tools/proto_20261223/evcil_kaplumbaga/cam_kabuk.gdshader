shader_type canvas_item;
render_mode unshaded;

uniform vec3 c0 = vec3(0.055, 0.086, 0.275);
uniform vec3 c1 = vec3(0.141, 0.275, 0.643);
uniform vec3 c2 = vec3(0.290, 0.533, 0.910);
uniform vec3 c3 = vec3(0.588, 0.800, 1.0);
uniform vec3 c4 = vec3(0.894, 0.957, 1.0);
uniform float yaricap = 32.0;
uniform float don = 0.0;
uniform float ac = 1.0;
uniform float kapan = 0.0;
uniform float parilti = -1.0;
uniform bool arka = false;

varying vec2 yer;
varying vec4 ton;

void vertex() {
	yer = VERTEX;
	ton = COLOR;
}

vec3 yon(float lon, float lat) {
	return vec3(cos(lat) * sin(lon), sin(lat), cos(lat) * cos(lon));
}

float katla(float x) {
	return floor(clamp(x, 0.0, 1.0) * 4.0 + 0.5) / 4.0;
}

void fragment() {
	vec2 px = floor(yer) + 0.5;
	float uzak = length(px);
	vec4 c = vec4(0.0);
	if (uzak < yaricap) {
		vec2 q = vec2(px.x, -px.y) / yaricap;
		vec3 n = vec3(q, sqrt(max(0.0, 1.0 - dot(q, q))));
		float d1 = -2.0;
		float d2 = -2.0;
		vec3 en = vec3(0.0);
		float kim = 0.0;
		for (int i = 0; i < 30; i++) {
			vec3 v;
			if (i >= 28) {
				v = vec3(0.0, i == 28 ? 1.0 : -1.0, 0.0);
			} else {
				int s = i % 8;
				int k = i / 8;
				float lat = s % 2 == 0 ? 1.08 - 0.72 * float(k) : 0.72 - 0.72 * float(k);
				if (k == 3 && s % 2 == 1) {
					continue;
				}
				v = yon(float(s) * 0.7853982 + don, lat);
			}
			float d = dot(n, v);
			if (d > d1) {
				d2 = d1;
				d1 = d;
				en = v;
				kim = float(i);
			} else if (d > d2) {
				d2 = d;
			}
		}
		float kenar = (acos(clamp(d2, -1.0, 1.0)) - acos(clamp(d1, -1.0, 1.0))) * 0.5 * yaricap * mix(0.55, 1.0, n.z);
		vec3 isik = normalize(vec3(-0.5, 0.65, 0.57));
		float plaka = dot(en, isik);
		float egim = dot(n - en * d1, isik);
		float sira = 0.5 - 0.5 * en.y + 0.10 * fract(kim * 0.618);
		float var_ = katla((ac * 1.35 - (1.0 - sira)) / 0.22);
		float yok = katla((kapan * 1.35 - (1.0 - sira)) / 0.28);
		float guc = var_ * (1.0 - yok);
		float yeni = var_ < 1.0 ? 1.0 : 0.0;
		float fresnel = 1.0 - n.z;
		if (arka) {
			vec3 r = plaka > 0.55 ? c2 : (plaka > -0.05 ? mix(c1, c2, 0.5) : c1);
			c = vec4(r, (0.46 + 0.16 * step(0.55, fresnel)) * guc);
		} else {
			vec3 r = plaka > 0.55 ? c3 : c2;
			float a = plaka > 0.55 ? 0.20 : 0.13;
			if (kenar > 4.4) {
				r = mix(r, c3, 0.5);
				a += 0.06;
			}
			if (kenar < 0.75) {
				r = c0;
				a = 0.60;
			} else if (kenar < 1.75) {
				r = egim > 0.0 ? c4 : c1;
				a = egim > 0.0 ? 0.62 : 0.50;
			} else if (kenar < 2.75 && egim > 0.08) {
				r = c3;
				a = 0.34;
			}
			if (yeni > 0.5) {
				r = mix(r, c4, 0.7);
				a = max(a, 0.5);
			}
			float bant = px.x * 0.75 + px.y - parilti;
			if (parilti > -900.0 && bant > -9.0 && bant < 0.0 && kenar > 0.75) {
				r = c4;
				a = max(a, bant > -6.0 ? 0.42 : 0.26);
			}
			vec2 hv = (px - vec2(-0.44, -0.50) * yaricap) * mat2(vec2(0.77, 0.64), vec2(-0.64, 0.77));
			if (dot(hv / vec2(6.5, 3.0), hv / vec2(6.5, 3.0)) < 1.0) {
				r = c4;
				a = 0.78;
			}
			if (length(px - vec2(-0.66, -0.20) * yaricap) < 1.8) {
				r = c4;
				a = 0.7;
			}
			c = vec4(r, a * guc);
			if (uzak > yaricap - 1.05) {
				c = vec4(c3, 0.80 * (1.0 - katla(kapan)));
			} else if (uzak > yaricap - 2.1) {
				c = vec4(c1, 0.66 * (1.0 - katla(kapan)));
			}
		}
	}
	COLOR = c * ton;
}
