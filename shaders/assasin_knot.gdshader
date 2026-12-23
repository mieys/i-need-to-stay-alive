shader_type canvas_item;
render_mode unshaded, blend_disabled;

varying vec4 vcol;

void vertex() {
	vcol = COLOR;
}

void fragment() {
	COLOR = vec4(vcol.rgb * vcol.a, vcol.a);
}
