shader_type canvas_item;
#include "res://shaders/harita_renk.gdshaderinc"
#include "res://shaders/su_dalgacik.gdshaderinc"

uniform vec2 dunya_origin = vec2(0.0, 0.0);
uniform vec2 dunya_size = vec2(320.0, 180.0);
uniform float zaman_olcek = 1.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 px = floor(dunya_origin + UV * dunya_size);
	if (dalgacik_acik && kiyi(px) > 3.5 && dalgacik(px, TIME * zaman_olcek)) {
		c.rgb = mix(c.rgb, harita_renk(sirt_renk.rgb), sirt_guc * 0.88);
	}
	COLOR = c;
}
