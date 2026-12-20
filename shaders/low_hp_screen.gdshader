shader_type canvas_item;

#include "res://shaders/low_hp_screen.gdshaderinc"

uniform vec4 edge_color : source_color = vec4(0.42, 0.01, 0.025, 1.0);
uniform float edge_alpha_min = 0.13;
uniform float edge_alpha_max = 0.23;
uniform float death : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	COLOR = vec4(edge_color.rgb, blood_rim(UV) * mix(edge_alpha_min, edge_alpha_max, edge) * (1.0 + death));
}
