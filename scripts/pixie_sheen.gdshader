shader_type canvas_item;

uniform vec4 rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform float phase = 0.0;
uniform float power = 1.0;

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	if (t.a < 0.5) {
		discard;
	}
	vec2 q = (floor(UV / TEXTURE_PIXEL_SIZE) * TEXTURE_PIXEL_SIZE - rect.xy) / rect.zw;
	float s = fract(TIME * 0.85 + phase) * 3.0 - 0.5;
	float b = 1.0 - smoothstep(0.10, 0.24, abs(q.x + q.y - s));
	COLOR = vec4(mix(vec3(1.0, 0.72, 0.95), vec3(1.0), b), (0.16 + 0.72 * b) * power);
}
