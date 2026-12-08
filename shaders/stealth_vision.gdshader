shader_type canvas_item;

uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint : source_color = vec4(0.07, 0.05, 0.13, 1.0);
uniform float center_dark = 0.16;
uniform float edge_dark = 0.58;
uniform float inner = 0.30;
uniform float outer = 1.30;

void fragment() {
	vec2 q = (UV - vec2(0.5)) * 2.0;
	float e = length(q);
	float v = smoothstep(inner, outer, e);
	float a = mix(center_dark, edge_dark, v * v * (3.0 - 2.0 * v)) * amount;
	COLOR = vec4(tint.rgb, a);
}
