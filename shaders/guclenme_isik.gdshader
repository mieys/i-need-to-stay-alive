shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;

uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 spots[16];
uniform int spot_count = 0;
uniform vec3 ring = vec3(1.0, 1.0, 0.0);
uniform bool front = false;

varying vec2 cell_pos;

void vertex() {
	cell_pos = VERTEX;
}

void fragment() {
	vec2 c = floor(cell_pos);
	float a = 0.0;
	for (int i = 0; i < spot_count; i++) {
		float d = 1.0 - length(c - spots[i].xy) / spots[i].z;
		a += d > 0.0 ? spots[i].w * d * d : 0.0;
	}
	if (ring.z > 0.0 && (c.y > 0.0) == front) {
		float d = (length(c / ring.xy) - 1.0) * ring.x * (0.45 + 0.55 * abs(c.x) / ring.x);
		float k = max(0.0, 1.0 - abs(d) / 4.0);
		a += ring.z * 0.4 * k * k;
	}
	a = min(a, 1.0);
	COLOR = vec4(tint.rgb * a, min(0.85, a * 0.7));
}
