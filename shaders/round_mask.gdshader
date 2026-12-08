shader_type canvas_item;

uniform vec2 merkez = vec2(26.0);
uniform float yaricap = 24.0;

varying vec2 yerel;

void vertex() {
	yerel = VERTEX;
}

void fragment() {
	if (distance(yerel, merkez) > yaricap) {
		discard;
	}
}
