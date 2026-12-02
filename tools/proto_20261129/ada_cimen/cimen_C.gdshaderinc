// C - ÇİÇEKLİ TARLA: orta boy soluk iki ton leke; çiçekler tek tek serpilmez, küçük ÇİÇEK ÖBEKLERİ halinde toplanır (pastel beyaz /
// sarı / pembe / lila), aralarda boş sakin çimen kalır. Gölgeli lekelerde seyrek yonca.
#include "res://tools/proto_20261129/ada_cimen/ortak.gdshaderinc"

vec3 cimen_desen(vec3 tex, vec2 px) {
	float z = ac_leke(px, 0.007, 34.0);
	bool golge = z > 0.62;
	vec3 hedef = golge ? ac_ara(AC_TABAN, AC_KOYU1, 0.45) : AC_TABAN;
	if (z < 0.38) { hedef = ac_ara(AC_TABAN, AC_ACIK1, 0.3); }
	vec3 c = ac_ton(tex, hedef);

	// çiçek öbeği alanı: yavaş alan > eşik -> 9 px hücrede %38 çiçek; dışında 25 px hücrede %4
	float m = ac_leke(px + vec2(400.0, 170.0), 0.016, 18.0);
	bool obek = !golge && m > 0.57;
	float H = obek ? 9.0 : 25.0;
	float yog = obek ? 0.5 : 0.06;
	ivec2 f = ac_hucre_yerel(px, H, vec2(1.7, 4.4), 3, 4);
	vec2 fc = floor(px / H);
	if (!golge && f.x >= 0 && ac_hash(fc + vec2(9.2, 2.1)) < yog) {
		// öbek başına tek renk ailesi (büyük hücreden), içinde hafif karışım
		float aile = ac_hash(floor(px / 64.0) + vec2(2.5, 7.5));
		float tek = ac_hash(fc + vec2(0.3, 5.9));
		vec3 yap = aile < 0.3 ? AC_C_BEYAZ : (aile < 0.55 ? AC_C_SARI : (aile < 0.8 ? AC_C_PEMBE : AC_C_LILA));
		if (tek < 0.25) { yap = AC_C_BEYAZ; }
		vec3 orta = (yap == AC_C_SARI) ? AC_C_BEYAZ : AC_C_SARI;
		if (f == ivec2(1, 1)) { return orta; }
		if (f == ivec2(1, 0) || f == ivec2(0, 1) || f == ivec2(2, 1)) { return yap; }
		if (f == ivec2(1, 2)) { return ac_ton(tex, AC_KOYU2); }
	}

	// yonca (gölgeli lekede, 17 px hücre %16, 3x3): 1 yaprak, 2 yaprak ışığı, 3 sap gölgesi
	ivec2 y = ac_hucre_yerel(px, 17.0, vec2(5.3, 0.8), 3, 3);
	if (golge && y.x >= 0 && ac_hash(floor(px / 17.0) + vec2(4.4, 4.0)) < 0.22) {
		int r[3] = int[3](0x020, 0x111, 0x030);
		int v = ac_satir(r[y.y], y.x, 3);
		if (v == 1) { return ac_ton(tex, AC_ACIK1); }
		if (v == 2) { return ac_ton(tex, AC_ACIK2); }
		if (v == 3) { return ac_ton(tex, AC_KOYU3); }
	}
	return c;
}
