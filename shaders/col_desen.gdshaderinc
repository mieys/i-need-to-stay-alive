const vec3 CD_KUM_KOYU = vec3(0.796, 0.671, 0.388);
const vec3 CD_KUM_ACIK = vec3(0.843, 0.722, 0.431);
const vec3 CD_KIVRIM_GOLGE = vec3(0.773, 0.643, 0.373);
const vec3 CD_KIVRIM_SIRT = vec3(0.871, 0.757, 0.459);
const vec3 CD_CAKIL = vec3(0.663, 0.537, 0.333);
const vec3 CD_DALGA_KOYU = vec3(223.0, 149.0, 91.0) / 255.0;
const vec3 CD_CAKIL_ISIK = vec3(0.902, 0.808, 0.533);

const vec3 CD_COT_KOYU = vec3(0.498, 0.478, 0.208);
const vec3 CD_COT_ORTA = vec3(0.588, 0.565, 0.251);
const vec3 CD_COT_TABAN = vec3(0.686, 0.627, 0.275);
const vec3 CD_COT_ACIK = vec3(0.769, 0.690, 0.310);
const vec3 CD_COT_PARLAK = vec3(0.851, 0.765, 0.353);

uniform vec4 kum_taban : source_color = vec4(0.824, 0.698, 0.408, 1.0);
uniform vec4 cim_taban : source_color = vec4(0.686, 0.627, 0.275, 1.0);
uniform float taban_tolerans : hint_range(0.0, 0.2) = 0.045;
uniform float kivrim_araligi : hint_range(4.0, 14.0) = 7.0;
uniform float kivrim_payi : hint_range(0.0, 1.0) = 0.42;
uniform float cakil_yogunlugu : hint_range(0.0, 0.2) = 0.035;
uniform int kum_stil = 0;

float cd_hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float cd_vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(cd_hash(i), cd_hash(i + vec2(1.0, 0.0)), f.x), mix(cd_hash(i + vec2(0.0, 1.0)), cd_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float cd_fbm(vec2 p) {
	return cd_vnoise(p) * 0.55 + cd_vnoise(p * 2.03) * 0.30 + cd_vnoise(p * 4.01) * 0.15;
}

float cd_leke(vec2 px, float olcek, float kivrim) {
	vec2 w = vec2(cd_fbm(px * 0.009), cd_fbm(px * 0.009 + vec2(31.7, 7.3))) - 0.5;
	return cd_fbm((px + w * kivrim) * olcek);
}

float cd_kum_maske(vec3 rgb) {
	return 1.0 - smoothstep(taban_tolerans * 0.55, taban_tolerans * 1.55, distance(rgb, kum_taban.rgb));
}

float cd_cim_maske(vec3 rgb) {
	return 1.0 - smoothstep(taban_tolerans * 0.55, taban_tolerans * 1.55, distance(rgb, cim_taban.rgb));
}

vec3 cd_ton(vec3 tex, vec3 taban, vec3 hedef) {
	return tex * (hedef / max(taban, vec3(0.001)));
}

bool cd_dalga(vec2 px) {
	const float EGIM = 0.70;
	const float PERIYOT = 10.0;
	const float KIVRIM = 3.2;
	const float KESIK = 0.85;
	const float PURUZ = 0.48;
	const float ESIK = 0.12;
	float n = sqrt(1.0 + EGIM * EGIM);
	float u = (px.x - px.y * EGIM) / n;
	float v = (px.x * EGIM + px.y) / n;
	float faz = v * (6.2831853 / PERIYOT) + (cd_vnoise(vec2(u * 0.045 + 3.1, v * 0.045 + 7.7)) - 0.5) * 2.0 * KIVRIM
		+ (cd_vnoise(vec2(u * 0.13 + 5.9, v * 0.11 + 1.3)) - 0.5) * 2.0 * KIVRIM * 0.4;
	float t = ESIK + (cd_vnoise(vec2(u * 0.10 + 11.3, v * 0.14 + 2.9)) - 0.5) * 2.0 * KESIK;
	float r = (cd_vnoise(vec2(px.x * 0.42 + 3.3, px.y * 0.42 + 8.1)) - 0.5) * 2.0 * PURUZ;
	return sin(faz) + r > t;
}

vec3 cd_kum(vec3 tex, vec2 px) {
	vec3 b = kum_taban.rgb;
	if (kum_stil == 1) {
		return cd_dalga(px) ? cd_ton(tex, b, CD_DALGA_KOYU) : tex;
	}
	float z = cd_leke(px, 0.0045, 40.0);
	vec3 c = tex;
	if (z > 0.64) { c = cd_ton(tex, b, CD_KUM_KOYU); }
	else if (z < 0.36) { c = cd_ton(tex, b, CD_KUM_ACIK); }
	float bolge = cd_leke(px + vec2(311.0, 97.0), 0.008, 24.0);
	if (bolge > 1.0 - kivrim_payi) {
		float u = px.y + px.x * 0.28 + 2.6 * sin(px.x * 0.043 + cd_fbm(px * 0.02) * 5.0);
		float k = floor(u / kivrim_araligi);
		float f = u - k * kivrim_araligi;
		float seg_l = 10.0 + floor(cd_hash(vec2(k, 3.7)) * 14.0);
		float seg = floor((px.x + cd_hash(vec2(k, 9.1)) * 40.0) / seg_l);
		bool var_mi = cd_hash(vec2(k, seg)) > 0.38;
		bool icerde = bolge > 1.0 - kivrim_payi + 0.035 || cd_hash(vec2(k, seg) + 5.5) > 0.5;
		if (var_mi && icerde) {
			if (f < 1.0) { c = cd_ton(tex, b, CD_KIVRIM_GOLGE); }
			else if (f < 2.0) { c = cd_ton(tex, b, CD_KIVRIM_SIRT); }
		}
	}
	const float HC = 11.0;
	vec2 hc = floor(px / HC);
	if (cd_hash(hc + vec2(2.2, 7.7)) < cakil_yogunlugu) {
		vec2 o = hc * HC + 1.0 + floor(vec2(cd_hash(hc + vec2(4.1, 0.6)), cd_hash(hc + vec2(8.3, 5.2))) * (HC - 3.0));
		if (px == o) { c = cd_ton(tex, b, CD_CAKIL); }
		else if (px == o + vec2(-1.0, -1.0) && cd_hash(hc + 1.3) > 0.5) { c = cd_ton(tex, b, CD_CAKIL_ISIK); }
	}
	return c;
}

int cd_satir(int satir, int x, int w) {
	return (satir >> ((w - 1 - x) * 4)) & 0xF;
}

vec3 cd_cimen(vec3 tex, vec2 px) {
	vec3 b = cim_taban.rgb;
	float z = cd_leke(px, 0.006, 28.0);
	vec3 c = cd_ton(tex, b, z > 0.63 ? mix(CD_COT_TABAN, CD_COT_ORTA, 0.30) : CD_COT_TABAN);
	const float H = 10.0;
	vec2 ci = floor(px / H);
	float yog = mix(0.06, 0.58, smoothstep(0.42, 0.70, cd_leke(ci * H + 5.0, 0.02, 10.0)));
	if (cd_hash(ci + vec2(1.9, 7.3)) >= yog) {
		return c;
	}
	float tur = cd_hash(ci + vec2(4.6, 2.8));
	vec2 o = ci * H + floor(vec2(cd_hash(ci + vec2(3.1, 0.4)), cd_hash(ci + vec2(6.2, 1.9))) * (H - 8.0));
	vec2 l = px - o;
	int x = int(l.x);
	int y = int(l.y);
	int v = 0;
	if (tur < 0.4) {
		if (x >= 0 && y >= 0 && x < 5 && y < 4) {
			int r[4] = int[4](0x00400, 0x04340, 0x33233, 0x12121);
			v = cd_satir(r[y], x, 5);
		}
	} else if (tur < 0.75) {
		if (x >= 0 && y >= 0 && x < 7 && y < 5) {
			int r[5] = int[5](0x0004000, 0x0403040, 0x0303030, 0x3232323, 0x1121211);
			v = cd_satir(r[y], x, 7);
		}
	} else {
		if (x >= 0 && y >= 0 && x < 3 && y < 3) {
			int r[3] = int[3](0x040, 0x343, 0x121);
			v = cd_satir(r[y], x, 3);
		}
	}
	if (v == 1) { c = cd_ton(tex, b, CD_COT_KOYU); }
	else if (v == 2) { c = cd_ton(tex, b, CD_COT_ORTA); }
	else if (v == 3) { c = cd_ton(tex, b, CD_COT_ACIK); }
	else if (v == 4) { c = CD_COT_PARLAK; }
	return c;
}
