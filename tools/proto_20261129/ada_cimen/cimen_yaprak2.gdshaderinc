// ÇİMEN "Yaprak Kümeleri" 2. tur (madde 831): kullanıcı 1. turu "verdiğim örneğe hiç benzemiyor" buldu. Örnek 10x yakından incelendi:
// sanat pikseli ~2.7 ekran px, küme 7-9 px, içinde iki tonlu (orta #268948 / parlak #289b45) küçük EĞİK yaprakçıklar, diplerinde koyu
// teal #226459, kümeler ~18 px arayla + tek parlak nokta. Asıl fark RENKTİ: harita_renk (yeşil x0.88, ton +0.02) + gün ışığı zemini
// koyulaştırıp maviye çekiyordu -> EKRAN_DUZELT ile önceden telafi (öğlen ekranda zemin ~#23774d). Damgalar elle (görsel kopyalanmadı).
#include "res://tools/proto_20261129/ada_cimen/renk_ortak.gdshaderinc"

const vec3 EKRAN_DUZELT = vec3(1.13, 1.165, 1.0);
const vec3 YK_YAPRAK = vec3(0.149, 0.537, 0.282);
const vec3 YK_PARLAK = vec3(0.157, 0.608, 0.271);
const vec3 YK_KOYU = vec3(0.133, 0.392, 0.349);

int yk_satir(int k, int y) {
	if (k == 0) { int r[11] = int[11](10, 165, 2647, 9552, 27072, 169600, 611680, 1403732, 1545268, 3234816, 114688); return r[y]; }
	if (k == 1) { int r[8] = int[8](10, 37, 167, 2640, 9632, 21848, 23765, 49165); return r[y]; }
	if (k == 2) { int r[4] = int[4](10, 37, 87, 112); return r[y]; }
	if (k == 3) { int r[9] = int[9](40, 660, 2388, 6768, 42250, 152869, 351319, 376944, 786432); return r[y]; }
	return 0;
}

const ivec2 YK_BOY[4] = ivec2[4](ivec2(11, 11), ivec2(8, 8), ivec2(4, 4), ivec2(10, 9));

int yk_damga(vec2 px, float H, vec2 tohum, float olas, int k) {
	ivec2 b = YK_BOY[k];
	vec2 ci = floor(px / H);
	if (ac_hash(ci + tohum + 0.37) >= olas) { return 0; }
	vec2 o = ci * H + floor(vec2(ac_hash(ci + tohum), ac_hash(ci + tohum.yx + 3.7)) * (H - vec2(b) + 1.0));
	vec2 l = px - o;
	if (l.x < 0.0 || l.y < 0.0 || l.x >= float(b.x) || l.y >= float(b.y)) { return 0; }
	int x = ac_hash(ci + tohum * 1.9) < 0.5 ? int(l.x) : b.x - 1 - int(l.x);
	return (yk_satir(k, int(l.y)) >> ((b.x - 1 - x) * 2)) & 3;
}

vec3 cimen_desen(vec3 tex, vec2 px) {
	vec3 oran = tex / max(cim_taban.rgb, vec3(0.001));
	if (ac_duz(tex) > 0.5) {
		// küme (13x10 / 12x9 / 9x8, 5-7 yaprakçık): 17 px hücre %85, arada tek yaprakçık 8 px hücre %30, tek parlak nokta 7 px hücre %5
		vec2 ci = floor(px / 17.0);
		float t = ac_hash(ci + vec2(6.6, 1.2));
		int k = t < 0.40 ? 0 : (t < 0.75 ? 1 : 3);
		int v = yk_damga(px, 17.0, vec2(2.9, 7.4), 0.85, k);
		if (v == 0) { v = yk_damga(px, 8.0, vec2(9.3, 4.1), 0.30, 2); }
		if (v == 0) {
			vec2 cn = floor(px / 7.0);
			vec2 np = cn * 7.0 + floor(vec2(ac_hash(cn + vec2(1.1, 5.5)), ac_hash(cn + vec2(5.5, 1.1))) * 7.0);
			if (px == np && ac_hash(cn + vec2(3.2, 8.8)) < 0.05) { v = 2; }
		}
		if (v > 0) {
			vec3 hedef = v == 1 ? YK_YAPRAK : (v == 2 ? YK_PARLAK : YK_KOYU);
			return hedef * EKRAN_DUZELT * oran;
		}
	}
	return ac_ornek_renk(tex) * EKRAN_DUZELT;
}
