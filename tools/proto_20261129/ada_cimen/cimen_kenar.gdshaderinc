// 4 - KENAR YOĞUNLUĞU: ağaç / çalı / kaya / ev / kıyı / patika çevresinde saplar sıklaşır ve uzar (3 px), açık çayır ortası sade kalır.
// Kenar bilgisi = ac_kenar dokusu (karo başına 1 texel, 0..1 "engele yakınlık"); prototipte cimen_capture.gd haritadan üretir
// (oyuna alınırsa bake aracı üretir). Ton alanı yok - yalnız sap sayısı/boyu değişir.
#include "res://tools/proto_20261129/ada_cimen/sap_ortak.gdshaderinc"

uniform sampler2D ac_kenar : filter_linear;
uniform vec2 ac_kenar_koken = vec2(0.0);   // dokunun (0,0) texel'inin karo koordinatı
uniform vec2 ac_kenar_boyut = vec2(1.0);   // doku boyutu (karo)

vec3 cimen_desen(vec3 tex, vec2 px) {
	vec2 ci = floor(px / 7.0);
	vec2 uv = ((ci * 7.0 + 3.5) / 16.0 - ac_kenar_koken) / ac_kenar_boyut;
	float k = texture(ac_kenar, uv).r;
	float olas = mix(0.07, 0.60, smoothstep(0.15, 0.85, k));
	vec3 s = ac_sap(tex, px, olas, 0.0, false, k > 0.6); // engele çok yakın saplar 3 px
	return s.x >= 0.0 ? s : tex;
}
