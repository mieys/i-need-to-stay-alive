shader_type canvas_item;

varying vec4 vcol;

void vertex() {
	vcol = COLOR;
}

void fragment() {
	if (texture(TEXTURE, UV).a < 0.5) {
		discard;
	}
	COLOR = vcol;
}
