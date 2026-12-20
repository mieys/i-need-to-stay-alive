shader_type canvas_item;
#include "res://shaders/su_dalgacik.gdshaderinc"

uniform vec4 su_rengi : source_color = vec4(0.141, 0.380, 0.482, 1.0);
uniform vec2 sanat_boyut = vec2(640.0, 360.0);

void fragment() {
	vec2 px = floor(UV * sanat_boyut);
	vec3 col = su_rengi.rgb;
	if (dalgacik_acik && kiyi(px) > 3.5 && dalgacik(px, TIME)) {
		col = mix(col, sirt_renk.rgb, sirt_guc);
	}
	COLOR = vec4(col, 1.0);
}
