// 3 - ESİNTİ: oyundaki saplar; çayırın üstünden çapraz, yavaş bir rüzgâr dalgası geçer: dalganın üstündeki sapların ucu 1 px sağa yatar
// ve bir ton açılır (ince parıltı). Hareket piksel adımlı (ara ton / bulanıklık yok), dalga bandı dar, aralar sakin.
#include "res://tools/proto_20261129/ada_cimen/sap_ortak.gdshaderinc"

vec3 cimen_desen(vec3 tex, vec2 px) {
	// sap hücresinin merkezine göre (sap tek parça yatsın): faz = çapraz konum - zaman; iki dalga katarı, her ~8 s bir katar
	vec2 c = floor(px / 7.0) * 7.0 + 3.5;
	float faz = dot(c, vec2(0.82, 0.57)) * 0.004 - TIME * 0.12 + ac_vnoise(c * 0.006) * 0.4;
	float d = fract(faz);
	float ruzgar = (d < 0.06 || (d > 0.45 && d < 0.48)) ? 1.0 : 0.0; // dalga boyu ~250 px, ~30 px/s
	vec3 s = ac_sap(tex, px, 0.22, ruzgar, ruzgar > 0.5, false);
	return s.x >= 0.0 ? s : tex;
}
