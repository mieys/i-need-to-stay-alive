// ÖRNEKTEN ESİNLİ TOPRAK B - "Sakin Kesek" (2026-11-30): A'dan iri (11 px) ve sakin kesekler; çatlak ince ve yer yer kesik (%35 atlanır),
// zemin daha düz okunur.
#include "res://tools/proto_20261129/ada_cimen/toprak_ornek_ortak.gdshaderinc"

vec3 toprak_desen(vec3 tex_rgb, vec2 px) {
	return to_kesek(tex_rgb, px, 11.0, 0.9, 0.35);
}
