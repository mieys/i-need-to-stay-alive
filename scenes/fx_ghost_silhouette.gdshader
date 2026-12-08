shader_type canvas_item;

varying vec4 v_col;

void vertex() {
	v_col = COLOR;
}

void fragment() {
	COLOR = vec4(v_col.rgb, v_col.a * texture(TEXTURE, UV).a);
}
