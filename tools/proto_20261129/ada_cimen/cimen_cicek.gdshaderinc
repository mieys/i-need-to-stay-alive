// 2 - SEYREK MİNİK ÇİÇEKLER: oyundaki sapların arasına pastel küçük çiçekler: 3x3 artı (beyaz / pembe / lila yaprak, sarı göbek) ve
// 1-2 px tomurcuk (sarı / beyaz). Çiçek altında 1 px koyu sap gölgesi. Doygunluk düşük, göz almasın.
#include "res://tools/proto_20261129/ada_cimen/sap_ortak.gdshaderinc"

vec3 cimen_desen(vec3 tex, vec2 px) {
	// artı çiçek: 19 px hücrede %16, 3x4 (alt satır = gölge)
	vec2 ci = floor(px / 19.0);
	ivec2 t = ac_hucre_yerel(px, 19.0, vec2(6.4, 2.7), 3, 4);
	if (t.x >= 0 && ac_hash(ci + vec2(0.7, 8.3)) < 0.16) {
		float r = ac_hash(ci + vec2(4.4, 4.9));
		vec3 yaprak = r < 0.45 ? AC_C_BEYAZ : (r < 0.75 ? AC_C_PEMBE : AC_C_LILA);
		int rows[4] = int[4](0x010, 0x121, 0x010, 0x030);
		int v = ac_satir(rows[t.y], t.x, 3);
		if (v == 1) { return yaprak; }
		if (v == 2) { return AC_C_SARI; }
		if (v == 3) { return ac_ton(tex, AC_KOYU2); }
	}
	// tomurcuk: 11 px hücrede %9, 2x2: üst 1 px renk, alt 1 px koyu
	vec2 cb = floor(px / 11.0);
	ivec2 b = ac_hucre_yerel(px, 11.0, vec2(8.1, 5.5), 2, 2);
	if (b.x >= 0 && ac_hash(cb + vec2(3.6, 0.9)) < 0.09) {
		bool sari = ac_hash(cb + vec2(7.2, 6.6)) < 0.5;
		int bx = ac_hash(cb + vec2(1.8, 2.4)) < 0.5 ? 0 : 1;
		if (b == ivec2(bx, 0)) { return sari ? AC_C_SARI : AC_C_BEYAZ; }
		if (b == ivec2(bx, 1)) { return ac_ton(tex, AC_KOYU2); }
	}
	return ac_taban_sap(tex, px);
}
