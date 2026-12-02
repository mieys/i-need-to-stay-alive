// ÖRNEKTEN ESİNLİ TOPRAK A - "Kesek Toprak" (2026-11-30): ~8 px yuvarlak kesekler, her kesek 3 tondan biri, aralarında sürekli koyu çatlak,
// sol-üst kenarı açık. Örneğe en yakın hâl.
#include "res://tools/proto_20261129/ada_cimen/toprak_ornek_ortak.gdshaderinc"

vec3 toprak_desen(vec3 tex_rgb, vec2 px) {
	return to_kesek(tex_rgb, px, 8.0, 1.2, 0.0);
}
