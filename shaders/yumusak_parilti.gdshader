shader_type canvas_item;
render_mode blend_premul_alpha;

void fragment() {
	vec3 rgb = COLOR.rgb * COLOR.a;
	COLOR = vec4(rgb, max(rgb.r, max(rgb.g, rgb.b)));
}
