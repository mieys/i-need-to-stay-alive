shader_type canvas_item;

uniform sampler2D renk : filter_nearest, repeat_disable;
uniform vec2 yon = vec2(1.0, 0.0);
uniform float kesim = 10000.0;
uniform float guc = 1.0;

varying vec2 yerel;

void vertex() {
	yerel = VERTEX;
}

void fragment() {
	int i = int(round(texture(TEXTURE, UV).r * 255.0));
	vec4 c = texelFetch(renk, ivec2(i, 0), 0);
	if (c.a <= 0.0 || dot(yerel, yon) > kesim) {
		discard;
	}
	COLOR = vec4(c.rgb, c.a * guc);
}
