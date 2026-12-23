shader_type canvas_item;
render_mode blend_premul_alpha;

uniform float guc = 1.0;

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	COLOR = t.a > 0.01 ? t * guc : vec4(0.0);
}
