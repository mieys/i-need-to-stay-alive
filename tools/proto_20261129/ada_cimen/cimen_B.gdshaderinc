// B - OT TUTAMLARI: leke neredeyse yok (çok soluk tek ton), zemine el çizimi 5x4 ot tutamları serpilir (çiftlik oyunlarının çimeni gibi).
// Tutamlar tamamen rastgele değil: yavaş değişen bir alanla yer yer sıklaşır, yer yer seyrelir (öbeklenme).
#include "res://tools/proto_20261129/ada_cimen/ortak.gdshaderinc"

vec3 cimen_desen(vec3 tex, vec2 px) {
	float z = ac_leke(px, 0.004, 40.0);
	vec3 hedef = z > 0.62 ? ac_ara(AC_TABAN, AC_KOYU1, 0.35) : AC_TABAN;
	vec3 c = ac_ton(tex, hedef);

	// tutam (11 px hücre, 5x4): 1 koyu sap, 2 açık sap, 3 uç ışığı, 4 dip gölgesi
	vec2 ci = floor(px / 11.0);
	float sik = ac_leke(ci * 11.0 + 5.0, 0.012, 20.0);
	float olas = mix(0.18, 0.62, smoothstep(0.38, 0.66, sik));
	ivec2 t = ac_hucre_yerel(px, 11.0, vec2(2.2, 6.1), 5, 4);
	if (t.x >= 0 && ac_hash(ci + vec2(7.1, 0.4)) < olas) {
		int ra[4] = int[4](0x03000, 0x02030, 0x21120, 0x04440);
		int rb[4] = int[4](0x00300, 0x30200, 0x21120, 0x04440);
		int rc[4] = int[4](0x00000, 0x00030, 0x03120, 0x00440);
		float tur = ac_hash(ci + vec2(3.9, 8.8));
		int satir = tur < 0.4 ? ra[t.y] : (tur < 0.75 ? rb[t.y] : rc[t.y]);
		// yarısı aynalı (sola / sağa yatık)
		int x = ac_hash(ci + vec2(6.6, 1.1)) < 0.5 ? t.x : 4 - t.x;
		int v = ac_satir(satir, x, 5);
		if (v == 1) { return ac_ton(tex, AC_KOYU2); }
		if (v == 2) { return ac_ton(tex, AC_ACIK1); }
		if (v == 3) { return ac_ton(tex, AC_ACIK2); }
		if (v == 4) { return ac_ton(tex, AC_KOYU1); }
	}
	return c;
}
