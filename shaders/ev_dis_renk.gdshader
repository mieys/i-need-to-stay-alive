shader_type canvas_item;

#include "res://shaders/harita_renk.gdshaderinc"
#include "res://shaders/ev_dis_renk.gdshaderinc"

varying vec2 hr_dunya;

void vertex() {
	hr_dunya = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	if (COLOR.a > 0.0) { COLOR.rgb = ev_dis_renk(harita_renk_d(COLOR.rgb, hr_dunya)); }
}
