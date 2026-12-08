shader_type canvas_item;
render_mode unshaded, blend_mix;

#include "res://shaders/pembe_ramp.gdshaderinc"

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;

varying vec4 vcol;
varying vec2 lp;

void vertex() {
	vcol = COLOR;
	lp = VERTEX;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV) * vcol;
	if (c.a <= 0.002) {
		discard;
	}
	if (c.r < 0.004 && c.b < 0.004 && c.g > 0.0) {
		vec2 pc = floor(lp) + 0.5;
		vec3 bg = texture(screen_tex, pembe_texel_uv(SCREEN_UV, lp, pc)).rgb;
		COLOR = vec4(pembe_tint_color(bg, c.g * 1.5 - 0.5), c.a);
	} else {
		COLOR = c;
	}
}
