shader_type canvas_item;
render_mode unshaded;

#include "res://scenes/zaman_saat.gdshaderinc"

uniform vec2 size = vec2(128.0, 96.0);
uniform float alpha = 1.0;

void fragment() {
	vec4 c = clock_at(floor(UV * size) + 0.5 - size * 0.5);
	COLOR = vec4(c.rgb, c.a * alpha);
}
