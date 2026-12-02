// D - GÜNEŞ BENEKLERİ: koyu leke yerine yaprak arasından düşen gibi SICAK, soluk ışık benekleri (orta boy yuvarlak, iki basamak), çok iri
// hafif gölge alanı derinlik verir; aralara seyrek ince ot sapları (2 px). Sıcak ikindi çayırı hissi.
#include "res://tools/proto_20261129/ada_cimen/ortak.gdshaderinc"

const vec3 AC_SICAK = vec3(0.640, 0.776, 0.380); // ACIK1'in biraz sarıya kaymışı

vec3 cimen_desen(vec3 tex, vec2 px) {
	float g = ac_leke(px, 0.0035, 50.0);
	vec3 hedef = g > 0.63 ? ac_ara(AC_TABAN, AC_KOYU1, 0.38) : AC_TABAN;
	float s = ac_leke(px + vec2(911.0, 333.0), 0.018, 14.0);
	bool isik = s > 0.63 && g <= 0.63;
	if (isik) { hedef = ac_ara(AC_TABAN, AC_SICAK, s > 0.72 ? 0.75 : 0.42); }
	vec3 c = ac_ton(tex, hedef);

	// ince ot sapı (7 px hücre %16, 2x2): düz / sola / sağa yatık; uç ışıkta daha açık
	ivec2 t = ac_hucre_yerel(px, 7.0, vec2(3.3, 9.1), 2, 2);
	vec2 ci = floor(px / 7.0);
	if (t.x >= 0 && ac_hash(ci + vec2(2.8, 6.3)) < 0.22) {
		float yat = ac_hash(ci + vec2(8.4, 0.2));
		ivec2 uc = yat < 0.33 ? ivec2(0, 0) : (yat < 0.66 ? ivec2(1, 0) : ivec2(0, 0));
		ivec2 dip = yat < 0.66 ? ivec2(0, 1) : ivec2(1, 1);
		if (t == uc) { return ac_ton(tex, isik ? AC_ACIK2 : AC_ACIK1); }
		if (t == dip) { return ac_ton(tex, AC_KOYU2); }
	}
	return c;
}
