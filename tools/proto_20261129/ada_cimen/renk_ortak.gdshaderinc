// (madde 826 kopya: ortak.gdshaderinc + örnek rengi) DÖRT KÖŞE ADASI ÇİMEN PROTOTİPLERİ (2026-11-29, kullanıcı: "küçük haritanın çalı zeminindeki çimenlerin shaderlarından pek hoşlanmıyorum ...
// yeni 4 prototip hazırla ada için, göz yormayan cozy hissettiren pixel tarzda olmalı"; oyuna bağlı DEĞİL).
// Her varyant dosyası (cimen_A..D.gdshaderinc) bu dosyayı içerir ve shaders/cimen_desen.gdshaderinc ile AYNI arayüzü yazar:
//   uniform cim_taban / cim_efekt, float cimen_maske(vec3), vec3 cimen_desen(vec3 tex, vec2 px)
// Yakalayıcı "çimen yaprak.gdshader" + "orman_parcalari_doku.gdshader" kaynaklarında include satırını varyantınkiyle değiştirip
// zemine VE plato tepelerine aynı anda takar (dikişsiz). Kural: dither / tek piksel kumlanma yok, ton geçişleri tek adım düz piksel,
// desen dünya pikselinde, yalnız DÜZ çimen pikselleri değişir (karo kenar çizimleri aynen kalır).

// ---- Ana haritanın çimen paleti (Ground_grass.png): koyu #51814b / #5b9252 / #649b51, TABAN #7aad55, açık #96c55f / #bad362
const vec3 AC_KOYU3 = vec3(0.318, 0.506, 0.294);
const vec3 AC_KOYU2 = vec3(0.357, 0.573, 0.322);
const vec3 AC_KOYU1 = vec3(0.392, 0.608, 0.318);
const vec3 AC_TABAN = vec3(0.478, 0.678, 0.333);
const vec3 AC_ACIK1 = vec3(0.588, 0.773, 0.373);
const vec3 AC_ACIK2 = vec3(0.729, 0.827, 0.384);

// ---- Çiçek pastelleri (göz almasın diye doygunluk düşük)
const vec3 AC_C_BEYAZ = vec3(0.886, 0.890, 0.800);
const vec3 AC_C_SARI = vec3(0.925, 0.835, 0.490);
const vec3 AC_C_PEMBE = vec3(0.871, 0.690, 0.737);
const vec3 AC_C_LILA = vec3(0.722, 0.678, 0.851);

uniform vec4 cim_taban : source_color = vec4(0.478, 0.678, 0.333, 1.0);   // #7aad55
uniform float cim_tolerans : hint_range(0.0, 0.2) = 0.045;
uniform float cim_efekt : hint_range(0.0, 1.0) = 1.0;

float ac_hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float ac_vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(ac_hash(i), ac_hash(i + vec2(1.0, 0.0)), f.x), mix(ac_hash(i + vec2(0.0, 1.0)), ac_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float ac_fbm(vec2 p) {
	return ac_vnoise(p) * 0.55 + ac_vnoise(p * 2.03) * 0.30 + ac_vnoise(p * 4.01) * 0.15;
}

// kıvrımlı leke alanı 0..1 (ölçek: küçük = büyük leke)
float ac_leke(vec2 px, float olcek, float kivrim) {
	vec2 w = vec2(ac_fbm(px * 0.011), ac_fbm(px * 0.011 + vec2(31.7, 7.3))) - 0.5;
	return ac_fbm((px + w * kivrim) * olcek);
}

// hedef tonu karonun kendi rengine ORANLA uygula (düz karoda paletin birebir aynısı)
vec3 ac_ton(vec3 tex, vec3 hedef) {
	return tex * (hedef / max(cim_taban.rgb, vec3(0.001)));
}

vec3 ac_ara(vec3 a, vec3 b, float t) {
	return mix(a, b, t);
}

// 4 bitlik palet dizinli küçük çizim: satır = onaltılık sayı, soldan sağa 1 hane = 1 px (0 = boş)
int ac_satir(int satir, int x, int w) {
	return (satir >> ((w - 1 - x) * 4)) & 0xF;
}

// Hücre içinde rastgele konumlu w x h çizimin yerel koordinatı; kapsam dışı -> (-1, -1)
ivec2 ac_hucre_yerel(vec2 px, float H, vec2 tohum, int w, int h) {
	vec2 ci = floor(px / H);
	vec2 o = ci * H + floor(vec2(ac_hash(ci + tohum), ac_hash(ci + tohum.yx + 3.7)) * (H - vec2(float(w), float(h))));
	vec2 l = px - o;
	if (l.x < 0.0 || l.y < 0.0 || l.x >= float(w) || l.y >= float(h)) { return ivec2(-1); }
	return ivec2(l);
}

// RENK (madde 826, kullanıcı: "renkleri değişmemiş verdiğim örnekteki gibi"): maske artık TÜM yeşil pikseller (karo kenar çizimleri dahil) ->
// cimen_desen hepsini örneğin paletine taşır; desen yalnız düz çimen pikselinde (ac_duz).
float cimen_maske(vec3 rgb) {
	return (rgb.g > rgb.r * 1.05 && rgb.g > rgb.b * 1.1) ? 1.0 : 0.0;
}

float ac_duz(vec3 rgb) {
	return 1.0 - smoothstep(cim_tolerans * 0.55, cim_tolerans * 1.55, distance(rgb, cim_taban.rgb));
}

// Oyunun yeşil rampası (parlaklığa göre) -> örneğin koyu serin yeşili (örnek görselden sayıldı: taban #22764c, koyu iz #156956,
// açık #258847 / #2f995f / #34b965, en koyu #1b5b3b). Parçalı doğrusal: girdi renkleri ayrık olduğu için çıktı da ayrık (ara ton yok).
vec3 ac_ornek_renk(vec3 rgb) {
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
