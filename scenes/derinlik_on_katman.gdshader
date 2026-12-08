shader_type canvas_item;
#include "res://shaders/harita_renk.gdshaderinc"
#include "res://shaders/ev_dis_renk.gdshaderinc"

uniform sampler2D veri : filter_nearest;
uniform vec2 veri_baslangic = vec2(0.0);
uniform vec2 veri_boyut = vec2(1.0);
uniform vec2 hucre_ofset = vec2(0.0);
uniform int karakter_sayisi = 0;
uniform vec4 karakterler[8];
uniform float karakter_alt[8];
uniform int yaratik_sayisi = 0;
uniform vec4 yaratiklar[32];

varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

bool orter(vec2 p, float kok_y) {
	bool arkada = false;
	for (int i = 0; i < 8; i++) {
		if (i >= karakter_sayisi) { break; }
		vec4 c = karakterler[i];
		if (abs(p.x - c.x) <= c.z && p.y >= c.y - c.w && p.y <= c.y + max(1.0, karakter_alt[i])) {
			if (kok_y > c.y) { arkada = true; } else { return false; }
		}
	}
	for (int i = 0; i < 32; i++) {
		if (i >= yaratik_sayisi) { break; }
		vec4 c = yaratiklar[i];
		if (abs(p.x - c.x) <= c.z && p.y >= c.y - c.w && p.y <= c.y + 1.0) {
			if (kok_y > c.y) { arkada = true; } else { return false; }
		}
	}
	return arkada;
}

void fragment() {
	vec2 hucre = floor((world_pos - hucre_ofset) / 16.0) - veri_baslangic;
	bool onde = false;
	if (hucre.x >= 0.0 && hucre.y >= 0.0 && hucre.x < veri_boyut.x && hucre.y < veri_boyut.y) {
		vec3 v = texelFetch(veri, ivec2(hucre), 0).rgb * 255.0;
		if (v.b > 128.0) {
			onde = orter(world_pos, v.r + v.g * 256.0);
		}
	}
	if (!onde) { discard; }
	if (COLOR.a > 0.0) { COLOR.rgb = ev_dis_renk(harita_renk_d(COLOR.rgb, world_pos)); }
}
