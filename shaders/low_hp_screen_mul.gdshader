shader_type canvas_item;
render_mode blend_mul;

#include "res://shaders/low_hp_screen.gdshaderinc"

uniform vec3 edge_filter = vec3(1.0, 0.68, 0.70);
uniform vec3 wash_filter = vec3(1.0, 0.95, 0.96);

void fragment() {
	float k = blood_rim(UV) * mix(0.5, 1.0, edge);
	COLOR = vec4(mix(vec3(1.0), edge_filter, k) * mix(vec3(1.0), wash_filter, wash), 1.0);
}
