shader_type canvas_item;

#include "res://shaders/harita_renk.gdshaderinc"

varying vec2 hr_dunya;
uniform float do_dis_orman = 0.0;

void vertex() {
	hr_dunya = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	if (do_dis_orman > 0.5) {
		if (COLOR.a > 0.0) { COLOR.rgb = do_agac_guc(COLOR.rgb, hr_dunya, DOB_AGAC_GUC); }
	}
	if (COLOR.a > 0.0) { COLOR.rgb = harita_renk_d(COLOR.rgb, hr_dunya); }
}
