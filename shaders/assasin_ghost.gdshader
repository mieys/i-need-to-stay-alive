shader_type canvas_item;

uniform vec4 fill_color : source_color = vec4(0.157, 0.071, 0.259, 1.0);
uniform vec4 rim_color : source_color = vec4(0.588, 0.392, 0.863, 1.0);

varying float fade;

void vertex() {
	fade = COLOR.a;
}

float bayer4(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int xy = x ^ y;
	int v = ((xy & 1) << 3) | ((y & 1) << 2) | (((xy >> 1) & 1) << 1) | ((y >> 1) & 1);
	return (float(v) + 0.5) / 16.0;
}

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	if (t.a < 0.5) {
		discard;
	}
	vec2 px = TEXTURE_PIXEL_SIZE;
	float n = texture(TEXTURE, UV + vec2(px.x, 0.0)).a * texture(TEXTURE, UV - vec2(px.x, 0.0)).a
			* texture(TEXTURE, UV + vec2(0.0, px.y)).a * texture(TEXTURE, UV - vec2(0.0, px.y)).a;
	COLOR = vec4(n < 0.25 ? rim_color.rgb : fill_color.rgb, fade);
}
