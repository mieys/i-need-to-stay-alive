// A - YUMUŞAK ÇAYIR: çok iri, çok soluk iki ton leke (bugünkü koyu lekelerin yarısından az kontrast) + seyrek küçük ot tutamı + nadir çiçek.
// Uzaktan neredeyse düz ve sakin, yakından hafif el çizimi dokusu.
#include "res://tools/proto_20261129/ada_cimen/ortak.gdshaderinc"

vec3 cimen_desen(vec3 tex, vec2 px) {
	float z = ac_leke(px, 0.0045, 46.0);
	bool golge = z > 0.60;
	vec3 hedef = AC_TABAN;
	if (golge) { hedef = ac_ara(AC_TABAN, AC_KOYU1, 0.5); }
	if (z < 0.40) { hedef = ac_ara(AC_TABAN, AC_ACIK1, 0.35); }
	vec3 c = ac_ton(tex, hedef);

	// küçük tutam (15 px hücre %22, 3x3): 1 = koyu sap, 2 = açık uç
	ivec2 t = ac_hucre_yerel(px, 15.0, vec2(4.1, 2.6), 3, 3);
	if (t.x >= 0 && ac_hash(floor(px / 15.0) + vec2(0.9, 7.7)) < 0.32) {
		int r[3] = int[3](0x202, 0x121, 0x010);
		int v = ac_satir(r[t.y], t.x, 3);
		if (v == 1) { return ac_ton(tex, AC_KOYU2); }
		if (v == 2) { return ac_ton(tex, AC_ACIK2); }
	}

	// nadir çiçek (31 px hücre %6, artı biçimi + altında gölge); gölgeli lekede yok
	ivec2 f = ac_hucre_yerel(px, 31.0, vec2(8.3, 1.4), 3, 4);
	vec2 fc = floor(px / 31.0);
	if (!golge && f.x >= 0 && ac_hash(fc + vec2(5.5, 3.3)) < 0.10) {
		float tur = ac_hash(fc + vec2(1.3, 9.7));
		vec3 yap = tur < 0.5 ? AC_C_BEYAZ : AC_C_SARI;
		vec3 orta = tur < 0.5 ? AC_C_SARI : AC_C_BEYAZ;
		if (f == ivec2(1, 1)) { return orta; }
		if (f == ivec2(1, 0) || f == ivec2(0, 1) || f == ivec2(2, 1)) { return yap; }
		if (f == ivec2(1, 2)) { return ac_ton(tex, ac_ara(hedef, AC_KOYU2, 0.5)); }
	}
	return c;
}
