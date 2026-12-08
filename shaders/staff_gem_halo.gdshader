shader_type canvas_item;
render_mode world_vertex_coords, blend_premul_alpha, unshaded;

uniform vec3 core_color = vec3(1.0, 0.914, 0.659);
uniform vec3 edge_color = vec3(1.0, 0.541, 0.165);
uniform float radius = 12.5;
uniform float texel = 0.903;

varying float v_power;
varying vec2 v_world;
varying flat vec2 v_center;

void vertex() {
	v_center = MODEL_MATRIX[3].xy;
	v_power = COLOR.a;
	VERTEX = v_center + (UV - 0.5) * 2.0 * (radius + texel);
	v_world = VERTEX;
}

void fragment() {
	vec2 cell = (floor(v_world / texel) + 0.5) * texel;
	float f = max(0.0, 1.0 - distance(cell, v_center) / radius);
	float v = f * f * 0.95 * v_power;
	vec3 c = mix(edge_color, core_color, clamp(v * 1.5 - 0.35, 0.0, 1.0));
	COLOR = vec4(c * v * 1.15, v * 0.55);
}
