// ÖRNEKTEN ESİNLİ ÇİMEN B2 (madde 826): B "İnce Çayır" deseni + ÖRNEĞİN RENKLERİ (kullanıcı B'yi seçti: "renkleri değişmemiş verdiğim örnekteki
// gibi"). Desen düz çimen pikselinde (koyu iz KOYU2 -> örneğin #156956'sı, açık iz ACIK1 -> #258847), sonra TÜM yeşil pikseller örnek paletine.
#include "res://tools/proto_20261129/ada_cimen/renk_ortak.gdshaderinc"

vec3 cimen_desen(vec3 tex, vec2 px) {
	vec3 c = tex;
	if (ac_duz(tex) > 0.5) {
		ivec2 t = ac_hucre_yerel(px, 6.0, vec2(8.2, 1.4), 4, 2);
		vec2 ci = floor(px / 6.0);
		if (t.x >= 0 && ac_hash(ci + vec2(2.2, 9.6)) < 0.72) {
			int r0 = ac_hash(ci + vec2(5.5, 3.3)) < 0.5 ? 0x1010 : 0x1001;
			int r1 = r0 == 0x1010 ? 0x0100 : 0x0110;
			int x = ac_hash(ci + vec2(7.7, 0.9)) < 0.5 ? t.x : 3 - t.x;
			if (ac_satir(t.y == 0 ? r0 : r1, x, 4) == 1) {
				// iz rengi DOĞRUDAN örnek paletinde (rampadan geçince taban ile farkı ~10/255 kalıp kayboluyordu): koyu teal / açık yeşil
				vec3 iz = ac_hash(ci + vec2(4.8, 6.6)) < 0.55 ? vec3(0.063, 0.353, 0.290) : vec3(0.180, 0.580, 0.330);
				return iz * (tex / max(cim_taban.rgb, vec3(0.001)));
			}
		}
	}
	return ac_ornek_renk(c);
}
