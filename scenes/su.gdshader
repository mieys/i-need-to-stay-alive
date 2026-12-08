shader_type canvas_item;
#include "res://shaders/harita_renk.gdshaderinc"
#include "res://shaders/su_dalgacik.gdshaderinc"
#include "res://shaders/su_bulanik.gdshaderinc"

uniform bool sabit_renk = false;
uniform vec4 su_rengi : source_color = vec4(0.243, 0.557, 0.588, 1.0);
uniform float su_alfa = 0.8;

varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

bool mavi_mi(vec3 c) {
	return c.b > c.g + 0.03 && c.b > c.r + 0.1;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (!sabit_renk && !mavi_mi(tex.rgb)) {
		COLOR = vec4(mix(tex.rgb, vec3(0.18, 0.48, 0.68), 0.12), tex.a * 0.73);
		if (COLOR.a > 0.0) { COLOR.rgb = harita_renk_d(COLOR.rgb, world_pos); }
	} else {
		vec2 px = floor(world_pos);
		float d = kiyi(px);
		vec3 col = sabit_renk ? su_rengi.rgb : tex.rgb;
		float a = su_alfa;
		if (bulanik) {
			col = su_bulanik(col, px, TIME);
			a = 1.0;
		}
		if (dalgacik_acik && d > 3.5 && dalgacik(px, TIME)) {
			col = mix(col, sirt_renk.rgb, sirt_guc);
			a = max(a, 0.88);
		}
		COLOR = vec4(col, tex.a * a);
		if (COLOR.a > 0.0) { COLOR.rgb = harita_renk_d(COLOR.rgb, world_pos); }
	}
}
