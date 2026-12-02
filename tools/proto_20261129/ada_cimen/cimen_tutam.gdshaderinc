// 1 - OT TUTAMLARI: tek saplara ek olarak yer yer 3-5 sapın bir arada durduğu küçük tutamlar; sap boyları 2 / 3 / 4 px.
// Ton alanı yok - tutam yalnız sap çizgileri + 1 px koyu dip (yere değdiği yer).
#include "res://tools/proto_20261129/ada_cimen/sap_ortak.gdshaderinc"

vec3 cimen_desen(vec3 tex, vec2 px) {
	// tutam: 15 px hücrede %30, 7x4 çizim. 1 = koyu dip/gövde (KOYU2), 2 = sap (ACIK1), 3 = uç ışığı (ACIK2)
	vec2 ci = floor(px / 15.0);
	ivec2 t = ac_hucre_yerel(px, 15.0, vec2(4.6, 1.9), 7, 4);
	if (t.x >= 0 && ac_hash(ci + vec2(5.2, 7.7)) < 0.30) {
		// A: 5 sap, ortası uzun (4 px) | B: 3 sap, yatık | C: 4 kısa sap
		int ra[4] = int[4](0x0003000, 0x0302030, 0x0212020, 0x0111110);
		int rb[4] = int[4](0x0000000, 0x3003000, 0x0202030, 0x0011110);
		int rc[4] = int[4](0x0000000, 0x0030300, 0x0320230, 0x0111110);
		float tur = ac_hash(ci + vec2(1.3, 3.1));
		int satir = tur < 0.4 ? ra[t.y] : (tur < 0.7 ? rb[t.y] : rc[t.y]);
		int x = ac_hash(ci + vec2(9.9, 2.2)) < 0.5 ? t.x : 6 - t.x;
		int v = ac_satir(satir, x, 7);
		if (v == 1) { return ac_ton(tex, AC_KOYU2); }
		if (v == 2) { return ac_ton(tex, AC_ACIK1); }
		if (v == 3) { return ac_ton(tex, AC_ACIK2); }
		if (t.y >= 1) { return tex; } // tutamın içi boş kalsın (tek sap üstüne binmesin)
	}
	vec3 s = ac_sap(tex, px, 0.16, 0.0, false, false);
	return s.x >= 0.0 ? s : tex;
}
