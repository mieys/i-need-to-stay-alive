shader_type canvas_item;
#include "res://shaders/harita_renk.gdshaderinc"
#include "res://shaders/bataklik_zemin_desen.gdshaderinc"
#include "res://shaders/su_bulanik.gdshaderinc"
uniform vec4 su_rengi : source_color = vec4(0.169, 0.337, 0.255, 1.0);
uniform bool camur_dokulu = false;
uniform sampler2D camur_doku : source_color, filter_nearest, repeat_enable;

varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec2 px = floor(world_pos);
	vec3 rgb = tex.rgb;
	if (bulanik) {
		rgb = su_bulanik_karo(rgb, su_rengi.rgb, px, TIME);
	}
	float mc = bz_cim_maske(tex.rgb);
	if (mc > 0.0) {
		rgb = mix(rgb, bz_cimen(tex.rgb, px), mc);
	}
	float mm = bz_camur_maske(tex.rgb);
	if (mm > 0.0) {
		vec3 cm = camur_dokulu ? texture(camur_doku, (px + 0.5) / vec2(textureSize(camur_doku, 0))).rgb : bz_camur(tex.rgb, px);
		rgb = mix(rgb, cm, mm);
	}
	COLOR = vec4(rgb, tex.a);
	if (COLOR.a > 0.0) { COLOR.rgb = harita_renk(COLOR.rgb); }
}
