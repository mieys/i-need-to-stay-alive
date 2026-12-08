shader_type canvas_item;
#include "res://shaders/harita_renk.gdshaderinc"
#include "res://shaders/cimen_desen.gdshaderinc"
#include "res://shaders/su_bulanik.gdshaderinc"
uniform vec4 su_rengi : source_color = vec4(0.169, 0.337, 0.255, 1.0);

varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec2 px = floor(world_pos);
	vec3 rgb = tex.rgb;
	float k = bulanik ? sb_set_su_orani(tex.rgb) : 0.0;
	if (k > 0.0) {
		rgb = su_bulanik_karo(rgb, su_rengi.rgb, px, TIME);
	} else {
		rgb = mix(rgb, cimen_desen(tex.rgb, px), cimen_maske(tex.rgb) * cim_efekt);
	}
	COLOR = vec4(rgb, tex.a);
	if (COLOR.a > 0.0) { COLOR.rgb = harita_renk(COLOR.rgb); }
}
