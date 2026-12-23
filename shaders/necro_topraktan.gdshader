shader_type canvas_item;

uniform float sink = 0.0;
uniform float feet = 0.0;
uniform vec2 hole = vec2(12.0, 5.0);
uniform float soul = 0.0;
uniform vec4 c_dark : source_color = vec4(0.11, 0.05, 0.15, 1.0);
uniform vec4 c_edge : source_color = vec4(0.10, 0.43, 0.43, 1.0);
uniform vec4 c_mid : source_color = vec4(0.24, 0.77, 0.69, 1.0);
uniform vec4 c_light : source_color = vec4(0.59, 0.96, 0.84, 1.0);
uniform vec4 c_core : source_color = vec4(0.90, 1.0, 0.96, 1.0);

varying vec2 p;

void vertex() {
	VERTEX.y += sink;
	p = VERTEX;
}

void fragment() {
	vec2 q = floor(p) + 0.5;
	float e = q.x / hole.x;
	float cut = feet + (abs(e) < 1.0 ? floor(hole.y * sqrt(1.0 - e * e)) : 0.0);
	float d = cut - q.y;
	if (d < 0.0) {
		discard;
	}
	vec4 c = COLOR;
	if (d < soul) {
		float l = dot(c.rgb, vec3(0.3, 0.59, 0.11));
		float r = d / soul;
		if (l < 0.14) {
			c.rgb = c_dark.rgb;
		} else if (r < 0.3) {
			c.rgb = l > 0.42 ? c_core.rgb : c_light.rgb;
		} else if (r < 0.65) {
			c.rgb = l > 0.42 ? c_light.rgb : c_mid.rgb;
		} else {
			c.rgb = l > 0.42 ? c_mid.rgb : c_edge.rgb;
		}
	}
	COLOR = c;
}
