// İKİNCİ TUR ADA ÇİMEN PROTOTİPLERİ (2026-11-29, kullanıcı: düz zemin + ince saplar "çok sıkıcı görünüyor" -> 4 öneri, "hepsini ayrı ayrı").
// Taban = oyundaki hâl (madde 819: düz karo rengi + seyrek 2 px ot sapı); her varyant (cimen_tutam / cicek / esinti / kenar) bunun
// üstüne TEK bir şey ekler ki etkisi ayrı ayrı görülsün. Leke / ton alanı / dither YOK (kullanıcı 818-819'da kaldırttı).
#include "res://tools/proto_20261129/ada_cimen/ortak.gdshaderinc"

// Oyundaki ince sap (shaders/cimen_desen.gdshaderinc cd_gunes_benekleri ile aynı formül, hash'i ac_hash):
// 7 px hücre, olas = hücrenin sap çıkarma olasılığı (oyunda 0.22), ruzgar = 0..1 (1 -> uç bir piksel sağa yatar), parla = uç ACIK2.
// Sap 3x2 kutuda (uzun = 3x3): dip (1, boy-1), uç (1 + eğim, 0); eğim -1 / 0 / +1. Kapsam dışı -> vec3(-1).
vec3 ac_sap(vec3 tex, vec2 px, float olas, float ruzgar, bool parla, bool uzun) {
	vec2 ci = floor(px / 7.0);
	vec2 o = ci * 7.0 + floor(vec2(ac_hash(ci + vec2(3.3, 9.1)), ac_hash(ci + vec2(9.1, 3.3) + 3.7)) * 4.0);
	vec2 l = px - o;
	float boy = uzun ? 3.0 : 2.0;
	if (l.x < 0.0 || l.y < 0.0 || l.x >= 3.0 || l.y >= boy || ac_hash(ci + vec2(2.8, 6.3)) >= olas) { return vec3(-1.0); }
	float yat = ac_hash(ci + vec2(8.4, 0.2));
	float egim = yat < 0.33 ? -1.0 : (yat < 0.66 ? 0.0 : 1.0);
	if (ruzgar > 0.5) { egim = min(egim + 1.0, 1.0); }
	if (l == vec2(1.0 + egim, 0.0)) { return ac_ton(tex, parla ? AC_ACIK2 : AC_ACIK1); }
	if (uzun && l == vec2(1.0, 1.0)) { return ac_ton(tex, AC_ACIK1); }
	if (l == vec2(1.0, boy - 1.0)) { return ac_ton(tex, AC_KOYU2); }
	return vec3(-1.0);
}

// Oyundaki hâl: düz + sap
vec3 ac_taban_sap(vec3 tex, vec2 px) {
	vec3 s = ac_sap(tex, px, 0.22, 0.0, false, false);
	return s.x >= 0.0 ? s : tex;
}
