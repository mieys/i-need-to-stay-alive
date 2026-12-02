// ÖRNEKTEN ESİNLİ ÇİMEN "Yaprak Kümeleri" (madde 830, 2026-11-30; kullanıcının 2. örnek görseli: koyu yeşil zeminde yelpaze biçimli küçük
// yaprak kümeleri - "shaderın bu tarz olmasını istiyorum çimenin"). Görsel KOPYALANMADI: damgalar elle çizildi (yaprak = ~3 px eğik
// yaprak lekesi 4x3: sol-üst parlak, sol-alt koyu teal; kümede ayrık, gevşek - 1. çizim V/ok gibi okunuyordu). Renkler örnekten sayıldı: zemin #23774d (B2 rampası #22764c ile aynı), yaprak #268948,
// parlak #289b45, koyu #226459. Desen yalnız düz çimende; sonra tüm yeşiller B2 rampasıyla örnek paletine (renk_ortak).
#include "res://tools/proto_20261129/ada_cimen/renk_ortak.gdshaderinc"

const vec3 YK_YAPRAK = vec3(0.149, 0.537, 0.282);
const vec3 YK_PARLAK = vec3(0.157, 0.608, 0.271);
const vec3 YK_KOYU = vec3(0.133, 0.392, 0.349);

// damga satırı: 2 bit / piksel (0 boş, 1 yaprak, 2 parlak, 3 koyu), soldan sağa
int yk_satir(int k, int y) {
	if (k == 0) { int r[9] = int[9](9699476, 39060052, 55612240, 152576, 9916564, 39059605, 55612628, 152576, 217088); return r[y]; }
	if (k == 1) { int r[6] = int[6](9472, 38181, 54421, 151764, 152576, 217088); return r[y]; }
	if (k == 2) { int r[3] = int[3](37, 149, 212); return r[y]; }
	if (k == 3) { int r[7] = int[7](9472, 38181, 54421, 212, 2368, 9536, 13568); return r[y]; }
	return 0;
}

const ivec2 YK_BOY[4] = ivec2[4](ivec2(13, 9), ivec2(9, 6), ivec2(4, 3), ivec2(8, 7));

// hücre içine rastgele konumlu damga; döner 0 boş, 1..3 renk
int yk_damga(vec2 px, float H, vec2 tohum, float olas, int k) {
	ivec2 b = YK_BOY[k];
	vec2 ci = floor(px / H);
	if (ac_hash(ci + tohum + 0.37) >= olas) { return 0; }
	vec2 o = ci * H + floor(vec2(ac_hash(ci + tohum), ac_hash(ci + tohum.yx + 3.7)) * (H - vec2(b) + 1.0));
	vec2 l = px - o;
	if (l.x < 0.0 || l.y < 0.0 || l.x >= float(b.x) || l.y >= float(b.y)) { return 0; }
	int x = ac_hash(ci + tohum * 1.9) < 0.5 ? int(l.x) : b.x - 1 - int(l.x);
	return (yk_satir(k, int(l.y)) >> ((b.x - 1 - x) * 2)) & 3;
}

vec3 cimen_desen(vec3 tex, vec2 px) {
	if (ac_duz(tex) > 0.5) {
		// iri küme (20 px hücre %75: A/B/D), arada tek yaprak (11 px hücre %20: C)
		vec2 ci = floor(px / 20.0);
		float t = ac_hash(ci + vec2(6.6, 1.2));
		int k = t < 0.38 ? 0 : (t < 0.72 ? 1 : 3);
		int v = yk_damga(px, 20.0, vec2(2.9, 7.4), 0.75, k);
		if (v == 0) { v = yk_damga(px, 11.0, vec2(9.3, 4.1), 0.20, 2); }
		if (v > 0) {
			vec3 hedef = v == 1 ? YK_YAPRAK : (v == 2 ? YK_PARLAK : YK_KOYU);
			return hedef * (tex / max(cim_taban.rgb, vec3(0.001)));
		}
	}
	return ac_ornek_renk(tex);
}
