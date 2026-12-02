// ÖRNEKTEN ESİNLİ ÇİMEN B - "İnce Çayır" (2026-11-30, aynı örnek): A'dan daha ince ve sakin - her iz TEK tonlu (yarısı bir ton koyu,
// yarısı bir ton açık), yalnız küçük v'ler, biraz daha sık. Örnekteki gibi zemin "dokulu" ama tutam okunmaz. Leke / dither YOK.
#include "res://tools/proto_20261129/ada_cimen/ortak.gdshaderinc"

vec3 cimen_desen(vec3 tex, vec2 px) {
	ivec2 t = ac_hucre_yerel(px, 6.0, vec2(8.2, 1.4), 4, 2);
	vec2 ci = floor(px / 6.0);
	if (t.x >= 0 && ac_hash(ci + vec2(2.2, 9.6)) < 0.72) {
		int r0 = ac_hash(ci + vec2(5.5, 3.3)) < 0.5 ? 0x1010 : 0x1001;
		int r1 = r0 == 0x1010 ? 0x0100 : 0x0110;
		int x = ac_hash(ci + vec2(7.7, 0.9)) < 0.5 ? t.x : 3 - t.x;
		if (ac_satir(t.y == 0 ? r0 : r1, x, 4) == 1) {
			return ac_ton(tex, ac_hash(ci + vec2(4.8, 6.6)) < 0.55 ? AC_KOYU1 : AC_ACIK1);
		}
	}
	return tex;
}
