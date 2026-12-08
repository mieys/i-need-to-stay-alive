shader_type canvas_item;
#include "res://shaders/harita_renk.gdshaderinc"

uniform float strength : hint_range(0.0, 6.0) = 1.4;
uniform float salinim_hizi : hint_range(0.0, 4.0) = 0.9;
uniform float faz = 0.0;
varying vec2 hr_dunya;

void vertex() {
	hr_dunya = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	float k = clamp(1.0 - UV.y, 0.0, 1.0);
	VERTEX.x += sin(TIME * salinim_hizi * 1.7 + faz) * strength * k;
}

void fragment() {
	if (COLOR.a > 0.0) { COLOR.rgb = harita_renk_d(COLOR.rgb, hr_dunya); }
}
