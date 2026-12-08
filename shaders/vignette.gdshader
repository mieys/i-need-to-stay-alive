shader_type canvas_item;

uniform float intensity : hint_range(0.0, 1.0) = 0.35;
uniform float radius : hint_range(0.0, 1.5) = 0.85;
uniform float softness : hint_range(0.01, 1.5) = 0.65;
uniform vec4 vignette_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);

void fragment() {
	vec2 centered_uv = (UV - 0.5) * 2.0;
	float dist = length(centered_uv);
	float vig = smoothstep(radius, radius + softness, dist);
	COLOR = vec4(vignette_color.rgb, vig * intensity);
}
