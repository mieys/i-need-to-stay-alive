shader_type canvas_item;

uniform vec3 stone_tint : source_color = vec3(0.95, 0.80, 0.72);
uniform float flick_amount = 0.6;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float flick = 0.93 + 0.045 * sin(TIME * 7.3) + 0.03 * sin(TIME * 12.7 + 1.3) + 0.02 * sin(TIME * 3.1 + 0.4);
	float f = mix(1.0, flick / 0.93, flick_amount);
	float e = smoothstep(0.34, 0.28, c.b) * smoothstep(0.66, 0.74, c.r);
	vec3 stone = c.rgb * stone_tint * f;
	COLOR = vec4(mix(stone, c.rgb, e), c.a);
}
