shader_type canvas_item;

uniform float k = 1.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float red = step(0.42, c.r) * step(c.g, 0.3);
	vec3 d = mix(vec3(0.07, 0.04, 0.12) + c.rgb * 0.16, vec3(0.95, 0.12, 0.2), red);
	COLOR = vec4(d, c.a * k);
}
