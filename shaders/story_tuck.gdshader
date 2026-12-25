shader_type canvas_item;

uniform float cut_y = 100000.0;
uniform vec4 hole = vec4(-1000000.0, -1000000.0, 1000000.0, 1000000.0);
uniform float spill : hint_range(0.0, 1.0) = 0.0;
uniform vec3 dusk : source_color = vec3(0.2, 0.18, 0.22);
uniform float shade : hint_range(0.0, 1.0) = 0.0;
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	if (world.y > cut_y || world.y > hole.w) {
		discard;
	}
	if (world.x < hole.x || world.y < hole.y || world.x > hole.z) {
		COLOR.a *= spill;
	}
	COLOR.rgb = mix(COLOR.rgb, dusk, shade);
}
