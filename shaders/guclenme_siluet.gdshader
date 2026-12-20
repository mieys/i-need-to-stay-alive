shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;

uniform vec4 tint : source_color = vec4(1.0);
uniform float power = 0.0;

void fragment() {
	float a = texture(TEXTURE, UV).a * power;
	COLOR = vec4(tint.rgb * a, a * 0.6);
}
