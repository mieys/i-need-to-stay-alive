shader_type canvas_item;

uniform float band_y = 0.0;
uniform float strength = 0.0;

const float HALF = 11.0;
const vec3 C_EDGE = vec3(86.0, 220.0, 100.0) / 255.0;
const vec3 C_CORE = vec3(214.0, 255.0, 204.0) / 255.0;

varying float row;

void vertex() {
	row = VERTEX.y;
}

void fragment() {
	float k = clamp(1.0 - abs(floor(row) + 0.5 - band_y) / HALF, 0.0, 1.0);
	COLOR = vec4(mix(C_EDGE, C_CORE, k), step(0.1, texture(TEXTURE, UV).a) * k * strength);
}
