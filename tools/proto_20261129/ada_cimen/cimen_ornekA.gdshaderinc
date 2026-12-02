// ÖRNEKTEN ESİNLİ ÇİMEN A - "Sık Çayır" (2026-11-30, kullanıcı örnek görseli: koyu yeşil zemin baştan sona küçük "v" ot izleriyle kaplı;
// "oyunumun çimen ve toprak shaderı için örnekten esinlenerek yeni shader yapar mısın"). Leke / ton alanı / dither YOK: zemin düz, üstünde
// sık ve düzenli dağılmış küçük ot izleri. İki tonlu: izin ucu bir ton AÇIK, dibi bir ton KOYU (minik tutam). Renkler oyunun paleti.
#include "res://tools/proto_20261129/ada_cimen/ortak.gdshaderinc"

// 5x3 iz kalıpları (1 = iz pikseli): küçük v / geniş v / çift v / saplı v
int oa_kalip(int k, int y) {
	if (k == 0) { int r[3] = int[3](0x10100, 0x01000, 0x00000); return r[y]; }
	if (k == 1) { int r[3] = int[3](0x10010, 0x01100, 0x00000); return r[y]; }
	if (k == 2) { int r[3] = int[3](0x10101, 0x01010, 0x00000); return r[y]; }
	int r[3] = int[3](0x10100, 0x01000, 0x01000);
	return r[y];
}

vec3 cimen_desen(vec3 tex, vec2 px) {
	// 7 px hücre, %75 iz; kalıp hücre içinde 0..2 px kayar -> düzenli ama ızgara hissi yok
	ivec2 t = ac_hucre_yerel(px, 7.0, vec2(1.7, 5.3), 5, 3);
	vec2 ci = floor(px / 7.0);
	if (t.x >= 0 && ac_hash(ci + vec2(6.1, 2.9)) < 0.75) {
		int k = int(ac_hash(ci + vec2(3.4, 7.8)) * 4.0);
		int x = ac_hash(ci + vec2(0.6, 4.2)) < 0.5 ? t.x : 4 - t.x;
		if (ac_satir(oa_kalip(k, t.y), x, 5) == 1) {
			return ac_ton(tex, t.y == 0 ? AC_ACIK1 : AC_KOYU1);
		}
	}
	return tex;
}
