const vec3 BZ_G_KOYU_ORTA = vec3(0.357, 0.451, 0.220);
const vec3 BZ_G_ORTA = vec3(0.471, 0.557, 0.271);
const vec3 BZ_G_TABAN = vec3(0.565, 0.639, 0.278);
const vec3 BZ_G_ACIK = vec3(0.682, 0.718, 0.314);
const vec3 BZ_G_YARI_KOYU = vec3(0.518, 0.598, 0.2745);
const vec3 BZ_G_YARI_ACIK = vec3(0.6235, 0.6785, 0.296);

const vec3 BZ_M_KOYU_ORTA = vec3(0.392, 0.345, 0.176);
const vec3 BZ_M_TABAN = vec3(0.486, 0.459, 0.220);
const vec3 BZ_M_ACIK = vec3(0.545, 0.541, 0.231);
const vec3 BZ_M_PARLAK = vec3(0.620, 0.627, 0.278);
const vec3 BZ_M_YARI_KOYU = vec3(0.439, 0.402, 0.198);
const vec3 BZ_M_YARI_ACIK = vec3(0.5155, 0.50, 0.2255);

uniform vec4 cim_taban : source_color = vec4(0.565, 0.639, 0.278, 1.0);
uniform float cim_tolerans : hint_range(0.0, 0.2) = 0.045;
uniform vec4 camur_taban : source_color = vec4(0.486, 0.459, 0.220, 1.0);
uniform float camur_tolerans : hint_range(0.0, 0.2) = 0.045;

float bz_hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float bz_vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(bz_hash(i), bz_hash(i + vec2(1.0, 0.0)), f.x), mix(bz_hash(i + vec2(0.0, 1.0)), bz_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float bz_fbm(vec2 p) {
	return bz_vnoise(p) * 0.55 + bz_vnoise(p * 2.03) * 0.30 + bz_vnoise(p * 4.01) * 0.15;
}

float bz_leke(vec2 px, float olcek, float kivrim) {
	vec2 w = vec2(bz_fbm(px * 0.011), bz_fbm(px * 0.011 + vec2(31.7, 7.3))) - 0.5;
	return bz_fbm((px + w * kivrim) * olcek);
}

vec3 bz_ton_c(vec3 tex, vec3 hedef) {
	return tex * (hedef / max(cim_taban.rgb, vec3(0.001)));
}

vec3 bz_ton_m(vec3 tex, vec3 hedef) {
	return tex * (hedef / max(camur_taban.rgb, vec3(0.001)));
}

float bz_cim_maske(vec3 rgb) {
	return 1.0 - smoothstep(cim_tolerans * 0.55, cim_tolerans * 1.55, distance(rgb, cim_taban.rgb));
}

float bz_camur_maske(vec3 rgb) {
	return 1.0 - smoothstep(camur_tolerans * 0.55, camur_tolerans * 1.55, distance(rgb, camur_taban.rgb));
}

int bz_satir(int satir, int x, int w) {
	return (satir >> ((w - 1 - x) * 4)) & 0xF;
}

ivec2 bz_hucre_yerel(vec2 px, float H, vec2 tohum, int w, int h) {
	vec2 ci = floor(px / H);
	vec2 o = ci * H + floor(vec2(bz_hash(ci + tohum), bz_hash(ci + tohum.yx + 3.7)) * (H - vec2(float(w), float(h))));
	vec2 l = px - o;
	if (l.x < 0.0 || l.y < 0.0 || l.x >= float(w) || l.y >= float(h)) { return ivec2(-1); }
	return ivec2(l);
}

vec3 bz_cimen(vec3 tex, vec2 px) {
	float z = bz_leke(px, 0.005, 40.0);
	vec3 c = bz_ton_c(tex, z > 0.6 ? mix(BZ_G_TABAN, BZ_G_YARI_KOYU, 0.5) : BZ_G_TABAN);
	ivec2 t = bz_hucre_yerel(px, 17.0, vec2(4.1, 2.6), 3, 3);
	if (t.x >= 0 && bz_hash(floor(px / 17.0) + vec2(0.9, 7.7)) < 0.18) {
		int r[3] = int[3](0x030, 0x323, 0x121);
		int v = bz_satir(r[t.y], t.x, 3);
		if (v == 3) { return bz_ton_c(tex, BZ_G_ACIK); }
		if (v == 2) { return bz_ton_c(tex, BZ_G_ORTA); }
		if (v == 1) { return bz_ton_c(tex, BZ_G_KOYU_ORTA); }
	}
	vec2 ci = floor(px / 4.0);
	if (bz_hash(ci + vec2(3.7, 1.9)) < 0.5) {
		vec2 o = ci * 4.0 + floor(vec2(bz_hash(ci + vec2(1.2, 8.5)), bz_hash(ci + vec2(6.4, 2.3))) * vec2(3.0, 2.0));
		vec2 l = px - o;
		bool ac = bz_hash(ci + vec2(9.5, 5.5)) < 0.22;
		if (l == vec2(1.0, 0.0)) { c = bz_ton_c(tex, ac ? BZ_G_YARI_ACIK : BZ_G_YARI_KOYU); }
		else if (l == vec2(0.0, 1.0)) { c = bz_ton_c(tex, BZ_G_YARI_KOYU); }
	}
	return c;
}

vec3 bz_camur(vec3 tex, vec2 px) {
	float z = bz_leke(px, 0.006, 36.0);
	vec3 c = bz_ton_m(tex, z > 0.6 ? BZ_M_YARI_KOYU : BZ_M_TABAN);
	ivec2 g = bz_hucre_yerel(px, 11.0, vec2(5.9, 3.4), 2, 2);
	if (g.x >= 0 && bz_hash(floor(px / 11.0) + vec2(8.1, 0.6)) < 0.13) {
		if (g.y == 0) { return g.x == 0 ? bz_ton_m(tex, BZ_M_PARLAK) : bz_ton_m(tex, BZ_M_ACIK); }
		return bz_ton_m(tex, BZ_M_KOYU_ORTA);
	}
	vec2 ci = floor(px / 3.0);
	vec2 o = ci * 3.0 + floor(vec2(bz_hash(ci + vec2(2.0, 0.5)), bz_hash(ci + vec2(7.0, 3.5))) * 3.0);
	if (px == o) {
		float r = bz_hash(ci + vec2(4.4, 9.1));
		if (r < 0.30) { c = bz_ton_m(tex, BZ_M_YARI_KOYU); }
		else if (r < 0.42) { c = bz_ton_m(tex, BZ_M_YARI_ACIK); }
	}
	return c;
}
