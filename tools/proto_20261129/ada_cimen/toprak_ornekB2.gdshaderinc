// ÖRNEKTEN ESİNLİ TOPRAK B2 (madde 826): B "Sakin Kesek" + örneğin toprak renkleri (daha koyu, az doygun kahve).
#include "res://tools/proto_20261129/ada_cimen/toprak_renk_ortak.gdshaderinc"

vec3 toprak_desen(vec3 tex_rgb, vec2 px) {
	return to_kesek(tex_rgb, px, 11.0, 0.9, 0.35);
}
