shader_type canvas_item;
render_mode blend_add;

uniform vec4 glow : source_color = vec4(0.8, 1.0, 0.82, 1.0);
uniform float amount = 0.0;

void fragment() {
	float a = texture(TEXTURE, UV).a;
	vec2 px = TEXTURE_PIXEL_SIZE;
	float n = max(max(texture(TEXTURE, UV + vec2(px.x, 0.0)).a, texture(TEXTURE, UV - vec2(px.x, 0.0)).a),
			max(texture(TEXTURE, UV + vec2(0.0, px.y)).a, texture(TEXTURE, UV - vec2(0.0, px.y)).a));
	float rim = step(0.5, n) * (1.0 - step(0.5, a));
	COLOR = vec4(glow.rgb, (step(0.5, a) * 0.45 + rim * 0.8) * amount);
}
