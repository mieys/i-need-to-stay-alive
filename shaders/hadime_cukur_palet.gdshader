shader_type canvas_item;

uniform vec3 src[12];
uniform vec3 dst[12];

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	for (int i = 0; i < 12; i++) {
		if (all(lessThan(abs(c.rgb - src[i]), vec3(0.003)))) {
			c.rgb = dst[i];
			break;
		}
	}
	COLOR = c;
}
