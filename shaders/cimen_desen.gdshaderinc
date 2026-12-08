uniform vec4 cim_taban : source_color = vec4(0.478, 0.678, 0.333, 1.0);
uniform vec4 cim_koyu : source_color = vec4(0.420, 0.627, 0.318, 1.0);
uniform vec4 cim_daha_koyu : source_color = vec4(0.373, 0.580, 0.306, 1.0);
uniform vec4 cim_acik : source_color = vec4(0.510, 0.702, 0.341, 1.0);
uniform vec4 cim_gunes : source_color = vec4(0.541, 0.718, 0.345, 1.0);
uniform vec4 yaprak_govde : source_color = vec4(0.561, 0.741, 0.353, 1.0);
uniform vec4 yaprak_isik : source_color = vec4(0.612, 0.765, 0.365, 1.0);
uniform vec4 yaprak_golge : source_color = vec4(0.361, 0.553, 0.294, 1.0);
uniform vec4 cicek_beyaz : source_color = vec4(0.851, 0.847, 0.773, 1.0);
uniform vec4 cicek_sari : source_color = vec4(0.875, 0.776, 0.431, 1.0);
uniform vec4 cicek_pembe : source_color = vec4(0.824, 0.624, 0.698, 1.0);

uniform float cim_leke_olcegi : hint_range(0.003, 0.03) = 0.0080;
uniform float cim_kivrim : hint_range(0.0, 80.0) = 38.0;
uniform float cim_koyu_esik : hint_range(0.3, 0.9) = 0.60;
uniform float cim_daha_koyu_esik : hint_range(0.3, 0.95) = 0.71;
uniform float cim_acik_esik : hint_range(0.1, 0.7) = 0.42;
uniform float cim_gunes_esik : hint_range(0.0, 0.6) = 0.31;

uniform float kume_seyrek : hint_range(0.0, 1.0) = 0.10;
uniform float kume_sik : hint_range(0.0, 1.0) = 0.45;
uniform float cicek_yogunlugu : hint_range(0.0, 0.6) = 0.16;
uniform float yonca_yogunlugu : hint_range(0.0, 0.6) = 0.20;

uniform float cim_tolerans : hint_range(0.0, 0.2) = 0.045;
uniform float cim_efekt : hint_range(0.0, 1.0) = 1.0;
uniform int cim_stil : hint_range(0, 1) = 0;
uniform bool cim_zeytin = false;
uniform vec3 cim_renk_donus = vec3(0.0, 1.0, 1.0);

float cd_hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float cd_vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float a = cd_hash12(i);
	float b = cd_hash12(i + vec2(1.0, 0.0));
	float c = cd_hash12(i + vec2(0.0, 1.0));
	float d = cd_hash12(i + vec2(1.0, 1.0));
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float cd_fbm(vec2 p) {
	return cd_vnoise(p) * 0.55 + cd_vnoise(p * 2.03) * 0.30 + cd_vnoise(p * 4.01) * 0.15;
}

float cd_lekeler(vec2 px) {
	vec2 w = vec2(cd_fbm(px * 0.011), cd_fbm(px * 0.011 + vec2(31.7, 7.3))) - 0.5;
	return cd_fbm((px + w * cim_kivrim) * cim_leke_olcegi);
}

vec3 cd_ton(vec3 tex, vec3 hedef) {
	return tex * (hedef / max(cim_taban.rgb, vec3(0.001)));
}

int cd_yaprak(vec2 l, float tur) {
	int x = int(l.x);
	int y = int(l.y);
	if (x < 0 || y < 0 || x > 5 || y > 4) { return 0; }
	int ra[5] = int[5](0x022000, 0x211300, 0x011130, 0x003300, 0x004400);
	int rb[5] = int[5](0x002000, 0x021130, 0x211130, 0x033300, 0x044000);
	int satir = tur < 0.5 ? ra[y] : rb[y];
	return (satir >> ((5 - x) * 4)) & 0xF;
}

float cd_duz(vec3 rgb) {
	return 1.0 - smoothstep(cim_tolerans * 0.55, cim_tolerans * 1.55, distance(rgb, cim_taban.rgb));
}

float cimen_maske(vec3 rgb) {
	if (cim_stil == 1) {
		if (cim_zeytin) {
			float mx = max(rgb.r, max(rgb.g, rgb.b));
			float mn = min(rgb.r, min(rgb.g, rgb.b));
			float d = max(mx - mn, 1e-4);
			float h = mx == rgb.r ? mod((rgb.g - rgb.b) / d, 6.0) * 60.0 : (mx == rgb.g ? ((rgb.b - rgb.r) / d + 2.0) * 60.0 : ((rgb.r - rgb.g) / d + 4.0) * 60.0);
			if (mx > 0.0 && (mx - mn) / mx > 0.56 && h >= 44.0 && h <= 90.0) { return 1.0; }
		}
		return (rgb.g > rgb.r * 1.05 && rgb.g > rgb.b * 1.1) ? 1.0 : 0.0;
	}
	return cd_duz(rgb);
}

vec3 cd_ornek_renk(vec3 rgb) {
	float L = dot(rgb, vec3(0.299, 0.587, 0.114));
	float a[8] = float[8](0.25, 0.4256, 0.4798, 0.5104, 0.5789, 0.6721, 0.7472, 0.90);
	vec3 c[8] = vec3[8](vec3(0.059, 0.231, 0.173), vec3(0.106, 0.357, 0.231), vec3(0.082, 0.412, 0.337), vec3(0.110, 0.408, 0.282),
		vec3(0.133, 0.463, 0.298), vec3(0.145, 0.533, 0.278), vec3(0.184, 0.600, 0.373), vec3(0.204, 0.725, 0.396));
	if (L <= a[0]) { return c[0] * (L / a[0]); }
	for (int i = 1; i < 8; i++) {
		if (L <= a[i]) { return mix(c[i - 1], c[i], (L - a[i - 1]) / (a[i] - a[i - 1])); }
	}
	return c[7];
}

vec3 cim_renk_cevir(vec3 c) {
	if (cim_renk_donus == vec3(0.0, 1.0, 1.0)) { return c; }
	float y = dot(c, vec3(0.299, 0.587, 0.114)) * cim_renk_donus.z;
	vec2 iq = vec2(dot(c, vec3(0.596, -0.274, -0.322)), dot(c, vec3(0.211, -0.523, 0.312)));
	float r = radians(cim_renk_donus.x);
	iq = vec2(iq.x * cos(r) - iq.y * sin(r), iq.x * sin(r) + iq.y * cos(r)) * cim_renk_donus.y;
	return clamp(vec3(y + 0.95617 * iq.x + 0.62143 * iq.y, y - 0.27269 * iq.x - 0.64681 * iq.y, y - 1.10374 * iq.x + 1.70062 * iq.y), 0.0, 1.0);
}

vec3 cd_ornek_cayir(vec3 tex, vec2 px) {
	if (cd_duz(tex) > 0.5) {
		vec2 ci = floor(px / 6.0);
		vec2 o = ci * 6.0 + floor(vec2(cd_hash12(ci + vec2(8.2, 1.4)), cd_hash12(ci + vec2(1.4, 8.2) + 3.7)) * vec2(2.0, 4.0));
		vec2 l = px - o;
		if (l.x >= 0.0 && l.y >= 0.0 && l.x < 4.0 && l.y < 2.0 && cd_hash12(ci + vec2(2.2, 9.6)) < 0.72) {
			int r0 = cd_hash12(ci + vec2(5.5, 3.3)) < 0.5 ? 0x1010 : 0x1001;
			int r1 = r0 == 0x1010 ? 0x0100 : 0x0110;
			int x = cd_hash12(ci + vec2(7.7, 0.9)) < 0.5 ? int(l.x) : 3 - int(l.x);
			if ((((l.y < 1.0 ? r0 : r1) >> ((3 - x) * 4)) & 0xF) == 1) {
				vec3 iz = cd_hash12(ci + vec2(4.8, 6.6)) < 0.55 ? vec3(0.063, 0.353, 0.290) : vec3(0.180, 0.580, 0.330);
				return iz * (tex / max(cim_taban.rgb, vec3(0.001)));
			}
		}
	}
	return cd_ornek_renk(tex);
}

vec3 cimen_desen(vec3 tex_rgb, vec2 px) {
	if (cim_stil == 1) { return cim_renk_cevir(cd_ornek_cayir(tex_rgb, px)); }
	vec4 tex = vec4(tex_rgb, 1.0);
	float z = cd_lekeler(px);
	vec3 hedef = cim_taban.rgb;
	bool koyu = false;
	if (z > cim_koyu_esik) { hedef = cim_koyu.rgb; koyu = true; }
	if (z > cim_daha_koyu_esik) { hedef = cim_daha_koyu.rgb; }
	if (z < cim_acik_esik) { hedef = cim_acik.rgb; }
	if (z < cim_gunes_esik) { hedef = cim_gunes.rgb; }
	vec3 c = cd_ton(tex.rgb, hedef);

	const float HUCRE = 13.0;
	vec2 ci = floor(px / HUCRE);
	vec2 o = floor(vec2(cd_hash12(ci + vec2(3.1, 6.2)), cd_hash12(ci + vec2(6.2, 3.1) + 3.7)) * (vec2(HUCRE) - vec2(6.0, 5.0) - 1.0));
	vec2 l = px - ci * HUCRE - o;
	float zc = cd_lekeler(ci * HUCRE + 6.0);
	float olasilik = mix(kume_seyrek, kume_sik, smoothstep(0.42, 0.68, zc));
	if (cd_hash12(ci + vec2(1.9, 7.3)) < olasilik) {
		int t = cd_yaprak(l, cd_hash12(ci + vec2(4.6, 2.8)));
		if (t == 1) { c = cd_ton(tex.rgb, koyu ? cim_acik.rgb : yaprak_govde.rgb); }
		else if (t == 2) { c = cd_ton(tex.rgb, koyu ? yaprak_govde.rgb : yaprak_isik.rgb); }
		else if (t == 3 || t == 4) { c = cd_ton(tex.rgb, koyu ? yaprak_golge.rgb : cim_daha_koyu.rgb); }
	}

	const float H2 = 19.0;
	vec2 cj = floor(px / H2);
	vec2 o2 = floor(vec2(cd_hash12(cj + vec2(8.1, 2.6)), cd_hash12(cj + vec2(2.6, 8.1))) * (H2 - 4.0));
	vec2 m = px - cj * H2 - o2;
	float zj = cd_lekeler(cj * H2 + 9.0);
	float r = cd_hash12(cj + vec2(5.5, 5.5));
	if (zj < 0.55 && r < cicek_yogunlugu) {
		float tur = cd_hash12(cj + vec2(1.3, 9.7));
		vec3 yaprakcik = tur < 0.45 ? cicek_beyaz.rgb : (tur < 0.8 ? cicek_sari.rgb : cicek_pembe.rgb);
		vec3 orta = tur < 0.45 ? cicek_sari.rgb : cicek_beyaz.rgb;
		if (m == vec2(1.0, 1.0)) { c = orta; }
		else if (m == vec2(1.0, 0.0) || m == vec2(0.0, 1.0) || m == vec2(2.0, 1.0) || m == vec2(1.0, 2.0)) { c = yaprakcik; }
		else if (m == vec2(1.0, 3.0) || m == vec2(2.0, 2.0)) { c = cd_ton(tex.rgb, cim_daha_koyu.rgb); }
	} else if (zj > 0.58 && r < yonca_yogunlugu) {
		bool y1 = (m.x >= 0.0 && m.x <= 1.0 && m.y >= 1.0 && m.y <= 2.0);
		bool y2 = (m.x >= 2.0 && m.x <= 3.0 && m.y >= 1.0 && m.y <= 2.0);
		bool y3 = (m.x >= 1.0 && m.x <= 2.0 && m.y == 0.0);
		if (m == vec2(1.0, 1.0) || m == vec2(2.0, 1.0)) { c = cd_ton(tex.rgb, yaprak_golge.rgb); }
		else if (y1 || y2 || y3) { c = cd_ton(tex.rgb, (m.y == 0.0 || m.x == 0.0) ? yaprak_govde.rgb : cim_acik.rgb); }
		else if (m.y == 3.0 && m.x >= 1.0 && m.x <= 2.0) { c = cd_ton(tex.rgb, yaprak_golge.rgb); }
	}
	return c;
}
