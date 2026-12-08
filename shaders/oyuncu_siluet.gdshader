shader_type canvas_item;
render_mode unshaded;

uniform vec4 renk : source_color = vec4(1.0, 0.92, 0.70, 1.0);
uniform float dolgu = 0.22;
uniform float kontur = 0.9;
uniform float guc = 0.0;

void fragment() {
	float a = texture(TEXTURE, UV).a;
	if (a < 0.5) {
		discard;
	}
	vec2 px = TEXTURE_PIXEL_SIZE;
	float n = min(min(texture(TEXTURE, UV + vec2(px.x, 0.0)).a, texture(TEXTURE, UV - vec2(px.x, 0.0)).a),
			min(texture(TEXTURE, UV + vec2(0.0, px.y)).a, texture(TEXTURE, UV - vec2(0.0, px.y)).a));
	float kenar = 1.0 - step(0.5, n);
	COLOR = vec4(renk.rgb, mix(dolgu, kontur, kenar) * guc * COLOR.a);
}
