shader_type canvas_item;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec3 c = tint.rgb;
	vec3 outc = tex.rgb;
	if (any(lessThan(c, vec3(0.995)))) {
		float g = tex.g;
		if (g < 0.25) {
			outc = c * 0.9;
		} else if (g < 0.47) {
			outc = mix(c, vec3(1.0), 0.22);
		} else if (g < 0.7) {
			outc = mix(c, vec3(1.0), 0.45);
		} else {
			outc = mix(c, vec3(1.0), 0.7);
		}
	}
	COLOR = vec4(outc, tex.a * tint.a);
}
