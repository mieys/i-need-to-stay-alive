// TOPRAK DESENİ (ortak; madde 475, 2026-11-08): "toprak kir.gdshader"ın deseni burada - zemin toprağı VE kıyı karolarının kumu (Su ayrıntılar 2,
// çimen yaprak.gdshader toprak_kiyi) aynı desende, dikişsiz. Kullanım: c = toprak_desen(tex.rgb, floor(world_pos));
// renk = mix(tex.rgb, c, toprak_maske(tex.rgb) * toprak_efekt). Tekdüze adları eski shader'ınkiyle AYNI (sahnedeki kayıtlı değerler geçerli).

// ---------------- RENKLER (toprak_taban = toprak karosunun rengi; diğerleri ona oranla uygulanır)
uniform vec4 toprak_taban : source_color = vec4(0.588, 0.494, 0.365, 1.0);    // #967e5d
uniform vec4 toprak_koyu : source_color = vec4(0.557, 0.463, 0.341, 1.0);     // sıkışık/koyu leke
uniform vec4 toprak_acik : source_color = vec4(0.616, 0.522, 0.388, 1.0);     // açık leke
uniform vec4 toprak_kuru : source_color = vec4(0.643, 0.553, 0.416, 1.0);     // kuru/tozlu leke (çatlaklar burada)
uniform vec4 catlak_rengi : source_color = vec4(0.522, 0.427, 0.310, 1.0);
uniform vec4 catlak_kenar : source_color = vec4(0.671, 0.584, 0.451, 1.0);    // çatlağın altındaki kalkık kenar
uniform vec4 cakil_acik : source_color = vec4(0.718, 0.647, 0.557, 1.0);
uniform vec4 cakil_orta : source_color = vec4(0.643, 0.573, 0.490, 1.0);
uniform vec4 cakil_koyu : source_color = vec4(0.553, 0.478, 0.400, 1.0);
uniform vec4 cakil_dip : source_color = vec4(0.478, 0.388, 0.294, 1.0);       // çakılın altındaki gölge
uniform vec4 iri_isik : source_color = vec4(0.776, 0.718, 0.643, 1.0);        // iri çakılın sol-üst ışığı

// ---------------- LEKELER
uniform float toprak_leke_olcegi : hint_range(0.003, 0.03) = 0.0080;  // küçük = daha büyük lekeler
uniform float toprak_kivrim : hint_range(0.0, 80.0) = 30.0;
uniform float toprak_koyu_esik : hint_range(0.3, 0.9) = 0.60;         // büyük = daha az koyu leke
uniform float toprak_acik_esik : hint_range(0.1, 0.7) = 0.44;         // küçük = daha az açık leke
uniform float toprak_kuru_esik : hint_range(0.0, 0.6) = 0.36;         // küçük = daha az kuru leke

// ---------------- ÇATLAKLAR
uniform float catlak_esik : hint_range(0.0, 0.7) = 0.42;              // bu lekeden daha kuru yerlerde çatlak olur
uniform float catlak_hucre : hint_range(6.0, 30.0) = 13.0;            // çatlak hücresi (texel) - büyük = seyrek ağ
uniform float catlak_kesik : hint_range(0.0, 1.0) = 0.30;             // büyük = daha kesik/az çatlak

// ---------------- ÇAKILLAR
// OYUNDA bu yoğunluk/renk kayması değerlerinin bir kısmını scripts/map_color_grade.gd CALM_PARAMS ezer (madde 184, sahnedeki değer değil).
uniform float ince_cakil_seyrek : hint_range(0.0, 1.0) = 0.05;        // 5 px hücre: açık/kuru lekelerde
uniform float ince_cakil_sik : hint_range(0.0, 1.0) = 0.32;           // 5 px hücre: koyu lekelerde
uniform float iri_cakil_yogunlugu : hint_range(0.0, 1.0) = 0.12;      // 17 px hücre

// ---------------- GENEL
uniform float toprak_efekt : hint_range(0.0, 1.0) = 1.0;              // 0 = karonun düz rengi, 1 = tam efekt

// Dave Hoskins hash12 / hash22 - tam sayı girdilerde periyot/desen üretmez.
float td_hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec2 td_hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

float td_vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float a = td_hash12(i);
	float b = td_hash12(i + vec2(1.0, 0.0));
	float c = td_hash12(i + vec2(0.0, 1.0));
	float d = td_hash12(i + vec2(1.0, 1.0));
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float td_fbm(vec2 p) {
	return td_vnoise(p) * 0.55 + td_vnoise(p * 2.03) * 0.30 + td_vnoise(p * 4.01) * 0.15;
}

float td_lekeler(vec2 px) {
	vec2 warp = vec2(td_fbm(px * 0.012), td_fbm(px * 0.012 + vec2(31.7, 7.3))) - 0.5;
	return td_fbm((px + warp * toprak_kivrim) * toprak_leke_olcegi);
}

// Voronoi F2-F1 (texel cinsinden) - küçük değer = hücre sınırı (çatlak).
float td_catlak_mesafe(vec2 p) {
	vec2 g = floor(p / catlak_hucre);
	float f1 = 1e9;
	float f2 = 1e9;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 cc = g + vec2(float(x), float(y));
			vec2 pt = (cc + 0.15 + td_hash22(cc) * 0.7) * catlak_hucre;
			float d = length(p - pt);
			if (d < f1) { f2 = f1; f1 = d; } else if (d < f2) { f2 = d; }
		}
	}
	return f2 - f1;
}

// Sadece toprak renkli pikseller (karonun çimen/kontur/kaya/su pikselleri olduğu gibi kalır).
float toprak_maske(vec3 rgb) {
	return smoothstep(0.18, 0.38, rgb.r - rgb.g * 0.55);
}

// ---------------- STİL 1: KESEK TOPRAK (Dört Köşe adası, madde 828; kullanıcının örnek görselinden esinli prototip B2 "Sakin Kesek" +
// örneğin toprak renkleri #826b51 / çatlak #715540). ~11 px yuvarlak kesekler (Voronoi, dünya pikselinde, hafif yassı), her kesek 3 tondan
// biri, aralarında ince koyu çatlak (%35'i kesik), keseğin sol-üst kenarı bir ton açık. Prototip: tools/proto_20261129/ada_cimen/
// toprak_ornekB2.gdshaderinc + toprak_renk_ortak.gdshaderinc (birebir). OYUNDA harita profilinin "toprak_stil"inden map_color_grade.gd
// attach yazar; "toprak_" önekli -> kıyı kumu kopyası (_setup_coast_dirt) da alır.
uniform int toprak_stil : hint_range(0, 1) = 0;
const vec3 TK_TABAN = vec3(0.510, 0.420, 0.318);
const vec3 TK_ACIK = vec3(0.553, 0.459, 0.349);
const vec3 TK_KOYU = vec3(0.475, 0.388, 0.290);
const vec3 TK_CATLAK = vec3(0.443, 0.333, 0.251);
const vec3 TK_KENAR = vec3(0.596, 0.502, 0.384);

// x = en yakın mesafe, y = ikinci en yakın, zw = en yakın hücre
vec4 td_voronoi(vec2 p, float H) {
	vec2 g = floor(p / H);
	float d1 = 1e9;
	float d2 = 1e9;
	vec2 id = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 c = g + vec2(float(i), float(j));
			vec2 q = (c + 0.5 + (td_hash22(c) - 0.5) * 0.8) * H;
			float d = length((p - q) * vec2(1.0, 1.25));
			if (d < d1) { d2 = d1; d1 = d; id = c; } else if (d < d2) { d2 = d; }
		}
	}
	return vec4(d1, d2, id);
}

vec3 td_kesek(vec3 tex, vec2 px) {
	const float H = 11.0;
	const float CATLAK = 0.9;
	vec2 p = px + 0.5;
	vec3 oran = tex / max(toprak_taban.rgb, vec3(0.001));
	vec4 v = td_voronoi(p, H);
	if ((v.y - v.x) < CATLAK && td_hash12(floor(p / 3.0) + v.zw * 7.0) >= 0.35) { return TK_CATLAK * oran; }
	vec4 u = td_voronoi(p + vec2(-1.0, -1.0), H);
	if ((u.y - u.x) < CATLAK && u.zw == v.zw) { return TK_KENAR * oran; }
	float h = td_hash12(v.zw + 11.0);
	return (h < 0.34 ? TK_KOYU : (h < 0.67 ? TK_TABAN : TK_ACIK)) * oran;
}

// px = floor(dünya konumu). Döner: desenli toprak rengi (maske uygulanmamış).
vec3 toprak_desen(vec3 tex_rgb, vec2 px) {
	if (toprak_stil == 1) { return td_kesek(tex_rgb, px); }
	vec4 tex = vec4(tex_rgb, 1.0);

	// LEKELER (keskin kenar)
	float z = td_lekeler(px);
	vec3 hedef = toprak_taban.rgb;
	if (z > toprak_koyu_esik) { hedef = toprak_koyu.rgb; }
	if (z < toprak_acik_esik) { hedef = toprak_acik.rgb; }
	if (z < toprak_kuru_esik) { hedef = toprak_kuru.rgb; }
	vec3 c = tex.rgb * (hedef / max(toprak_taban.rgb, vec3(0.001)));

	// ÇATLAKLAR: sadece kuru lekelerde, 5x5 bloklar halinde kesik kesik.
	if (z < catlak_esik) {
		vec2 pc = px + 0.5;
		float kes = td_hash12(floor(px / 5.0) + vec2(3.0, 9.0));
		if (kes > catlak_kesik) {
			if (td_catlak_mesafe(pc) < 0.8) { c = catlak_rengi.rgb; }
			else if (td_catlak_mesafe(pc - vec2(0.0, 1.0)) < 0.8) { c = catlak_kenar.rgb; }
		}
	}

	// İNCE ÇAKIL: 5x5 hücrede en fazla 1 (1x1 ya da 2x1, üç ton), altında 1 px gölge - koyu lekelerde sık.
	const float H1 = 5.0;
	vec2 ci = floor(px / H1);
	float zc = td_lekeler(ci * H1 + 2.0);
	if (td_hash12(ci + vec2(5.3, 1.7)) < mix(ince_cakil_seyrek, ince_cakil_sik, smoothstep(0.46, 0.68, zc))) {
		vec2 o = floor(vec2(td_hash12(ci + vec2(2.1, 8.4)), td_hash12(ci + vec2(6.6, 3.2))) * vec2(H1 - 2.0, H1 - 2.0));
		vec2 l = px - ci * H1 - o;
		float g = td_hash12(ci + vec2(9.9, 4.4));
		float w = g > 0.55 ? 2.0 : 1.0;
		vec3 tas = g < 0.33 ? cakil_koyu.rgb : (g < 0.7 ? cakil_orta.rgb : cakil_acik.rgb);
		if (l.y == 0.0 && l.x >= 0.0 && l.x < w) { c = (w == 2.0 && l.x == 0.0) ? cakil_acik.rgb : tas; }
		else if (l.y == 1.0 && l.x >= 0.0 && l.x < w) { c = cakil_dip.rgb; }
	}

	// İRİ ÇAKIL: 17x17 hücrede en fazla 1 - 3x2 yuvarlatılmış, sol-üst ışık, altında gölge.
	const float H2 = 17.0;
	vec2 cj = floor(px / H2);
	if (td_hash12(cj + vec2(1.3, 6.1)) < iri_cakil_yogunlugu) {
		vec2 o2 = floor(vec2(td_hash12(cj + vec2(4.2, 7.9)), td_hash12(cj + vec2(8.8, 1.4))) * (H2 - 5.0));
		vec2 m = px - cj * H2 - o2;
		bool tas2 = m.x >= 0.0 && m.x < 3.0 && m.y >= 0.0 && m.y < 2.0 && !(m.y == 1.0 && m.x == 2.0 && td_hash12(cj) > 0.5);
		if (tas2) { c = (m.y == 0.0 && m.x == 0.0) ? iri_isik.rgb : (m.y == 1.0 ? cakil_orta.rgb : cakil_acik.rgb); }
		else if (m.y == 2.0 && m.x >= 0.0 && m.x < 3.0) { c = cakil_dip.rgb; }
	}
	return c;
}
