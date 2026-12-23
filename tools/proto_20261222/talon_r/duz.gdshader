shader_type canvas_item;

uniform vec3 color : source_color = vec3(1.0);
uniform float keep = 0.35;
varying vec4 modulate;

void vertex() {
	modulate = COLOR;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	COLOR = vec4(mix(color * (0.55 + 0.9 * dot(tex.rgb, vec3(0.299, 0.587, 0.114))), tex.rgb, keep), tex.a) * modulate;
}
