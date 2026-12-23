shader_type canvas_item;

uniform float amount : hint_range(0.0, 1.0) = 1.0;
uniform vec3 tint : source_color = vec3(0.84, 0.36, 0.42);
uniform float tint_k = 0.85;
uniform float lift = 1.45;
uniform float alpha = 0.78;
uniform float sheen = 0.5;
uniform float phase = 0.0;
uniform float flatten = 0.0;
varying vec4 modulate;

void vertex() {
	modulate = COLOR;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float y = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	vec3 t = tint * (y / max(dot(tint, vec3(0.299, 0.587, 0.114)), 0.001)) * lift;
	t = mix(t, tint * mix(0.5, 1.2, y), flatten);
	vec3 c = mix(tex.rgb, clamp(t, 0.0, 1.0), tint_k);
	vec2 q = floor(UV / TEXTURE_PIXEL_SIZE) * TEXTURE_PIXEL_SIZE;
	float s = fract(TIME * 0.4 + phase) * 3.4 - 0.7;
	float b = 1.0 - smoothstep(0.0, 0.16, abs(q.x + q.y - s));
	c = mix(c, vec3(1.0, 0.99, 0.97), b * sheen);
	COLOR = vec4(mix(tex.rgb, c, amount), tex.a * mix(1.0, alpha, amount)) * modulate;
}
