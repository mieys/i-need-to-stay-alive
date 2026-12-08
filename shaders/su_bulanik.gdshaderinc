uniform bool bulanik = false;
uniform float bulanik_alfa : hint_range(0.0, 1.0) = 0.6;
uniform vec4 dip_renk : source_color = vec4(0.333, 0.286, 0.153, 1.0);
uniform vec4 dip_koyu : source_color = vec4(0.259, 0.224, 0.122, 1.0);
uniform vec4 dip_acik : source_color = vec4(0.561, 0.502, 0.290, 1.0);
uniform vec4 yosun_renk : source_color = vec4(0.561, 0.580, 0.318, 1.0);
uniform float yosun_yogunluk = 0.10;

float sb_hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec3 sb_dip(vec2 px) {
	vec3 c = dip_renk.rgb;
	vec2 ci = floor(px / 9.0);
	if (sb_hash(ci + vec2(8.1, 0.6)) < 0.16) {
		vec2 o = ci * 9.0 + floor(vec2(sb_hash(ci + vec2(5.9, 1.1)), sb_hash(ci + vec2(3.4, 9.2))) * 7.0);
		vec2 l = px - o;
		if (l.x >= 0.0 && l.x <= 1.0) {
			if (l.y == 0.0) { return dip_acik.rgb; }
			if (l.y == 1.0) { return dip_koyu.rgb * 0.85; }
		}
	}
	vec2 di = floor(px / 23.0);
	if (sb_hash(di + vec2(1.7, 4.4)) < 0.12) {
		float len = 4.0 + floor(sb_hash(di + vec2(6.6, 2.2)) * 3.0);
		vec2 o = di * 23.0 + floor(vec2(sb_hash(di + vec2(0.3, 7.9)), sb_hash(di + vec2(9.1, 3.3))) * (23.0 - 7.0)) + vec2(0.0, 3.0);
		vec2 l = px - o;
		float yon = sb_hash(di + vec2(4.8, 8.8)) < 0.5 ? 1.0 : -1.0;
		if (l.x >= 0.0 && l.x < len && l.y == yon * floor(l.x * 0.5)) {
			return dip_koyu.rgb * 0.8;
		}
	}
	vec2 bi = floor(px / 3.0);
	vec2 bo = bi * 3.0 + floor(vec2(sb_hash(bi + vec2(2.0, 0.5)), sb_hash(bi + vec2(7.0, 3.5))) * 3.0);
	if (px == bo && sb_hash(bi + vec2(4.4, 9.1)) < 0.25) {
		c = mix(c, dip_koyu.rgb, 0.7);
	}
	return c;
}

float sb_yosun(vec2 px, float t) {
	vec2 ci = floor(px / 13.0);
	float r = sb_hash(ci + vec2(2.3, 7.1));
	if (r >= yosun_yogunluk) { return 0.0; }
	float dongu = t * 0.083 + r / max(yosun_yogunluk, 0.001) * 5.0;
	float faz = fract(dongu);
	if (faz >= 0.7) { return 0.0; }
	float k = floor(dongu);
	vec2 o = ci * 13.0 + floor(vec2(sb_hash(ci + vec2(k * 1.31, 4.2)), sb_hash(ci + vec2(6.8, k * 0.77))) * 10.0);
	vec2 l = px - o;
	if (l.x < 0.0 || l.y < 0.0 || l.x > 3.0 || l.y > 1.0) { return 0.0; }
	int s = int(sb_hash(ci + vec2(k * 2.9, 1.5)) * 4.0);
	int ust[4] = int[4](0x6, 0x4, 0xE, 0x2);
	int alt[4] = int[4](0xF, 0xC, 0x6, 0x7);
	int satir = l.y == 0.0 ? ust[s] : alt[s];
	if (((satir >> (3 - int(l.x))) & 1) == 0) { return 0.0; }
	float g = (faz < 0.08 || faz > 0.62) ? 0.35 : 0.7;
	return g;
}

vec3 su_bulanik(vec3 su, vec2 px, float t) {
	vec3 c = mix(sb_dip(px), su, bulanik_alfa);
	float y = sb_yosun(px, t);
	if (y > 0.0) {
		c = mix(c, yosun_renk.rgb, y);
	}
	return c;
}

float sb_set_su_orani(vec3 c) {
	vec3 p[7] = vec3[7](vec3(0.071, 0.204, 0.180), vec3(0.106, 0.290, 0.243), vec3(0.110, 0.306, 0.251), vec3(0.125, 0.357, 0.271),
		vec3(0.141, 0.404, 0.294), vec3(0.173, 0.478, 0.349), vec3(0.196, 0.565, 0.373));
	float k[7] = float[7](0.515, 0.734, 0.770, 0.888, 1.0, 1.19, 1.38);
	for (int i = 0; i < 7; i++) {
		if (distance(c, p[i]) < 0.012) {
			return k[i];
		}
	}
	return 0.0;
}

vec3 su_bulanik_karo(vec3 c, vec3 su, vec2 px, float t) {
	float k = sb_set_su_orani(c);
	return k > 0.0 ? su_bulanik(su, px, t) * k : c;
}
