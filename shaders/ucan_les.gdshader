shader_type canvas_item;

void fragment() {
	if (texture(TEXTURE, UV).a < 0.9) {
		COLOR.a = 0.0;
	}
}
