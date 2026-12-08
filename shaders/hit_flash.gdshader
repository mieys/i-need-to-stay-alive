shader_type canvas_item;

uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec3 flash_color : source_color = vec3(0.953, 0.902, 0.8);

void fragment() {
	vec4 c = COLOR;
	COLOR = vec4(mix(c.rgb, flash_color, flash_amount), c.a);
}
