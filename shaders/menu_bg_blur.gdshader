shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float blur_lod = 2.6;

void fragment() {
	float ui_scale = 1.0 / max(1080.0 * SCREEN_PIXEL_SIZE.y, 0.0001);
	float lod = max(blur_lod + log2(ui_scale), 0.0);
	vec2 d = SCREEN_PIXEL_SIZE * exp2(lod);
	vec3 c = textureLod(screen_tex, SCREEN_UV, lod).rgb * 0.25;
	c += textureLod(screen_tex, SCREEN_UV + vec2(d.x, 0.0), lod).rgb * 0.125;
	c += textureLod(screen_tex, SCREEN_UV - vec2(d.x, 0.0), lod).rgb * 0.125;
	c += textureLod(screen_tex, SCREEN_UV + vec2(0.0, d.y), lod).rgb * 0.125;
	c += textureLod(screen_tex, SCREEN_UV - vec2(0.0, d.y), lod).rgb * 0.125;
	c += textureLod(screen_tex, SCREEN_UV + d, lod).rgb * 0.0625;
	c += textureLod(screen_tex, SCREEN_UV - d, lod).rgb * 0.0625;
	c += textureLod(screen_tex, SCREEN_UV + vec2(d.x, -d.y), lod).rgb * 0.0625;
	c += textureLod(screen_tex, SCREEN_UV + vec2(-d.x, d.y), lod).rgb * 0.0625;
	COLOR = vec4(c, 1.0);
}
