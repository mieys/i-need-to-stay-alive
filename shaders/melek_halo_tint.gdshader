shader_type canvas_item;

uniform vec4 ring_col : source_color;
uniform vec4 edge_col : source_color;
uniform vec2 cut = vec2(-1000000.0, 1000000.0);

bool near(vec3 c, vec3 ref) {
	return distance(c, ref / 255.0) < 0.016;
}

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float px = UV.x / TEXTURE_PIXEL_SIZE.x;
	if (t.a < 0.5 || px < cut.x || px > cut.y) {
		discard;
	}
	if (near(t.rgb, vec3(247.0, 203.0, 63.0)) || near(t.rgb, vec3(243.0, 204.0, 65.0)) || near(t.rgb, vec3(239.0, 216.0, 47.0))) {
		COLOR = vec4(ring_col.rgb, COLOR.a);
	} else if (near(t.rgb, vec3(80.0, 54.0, 21.0))) {
		COLOR = vec4(edge_col.rgb, COLOR.a);
	} else {
		discard;
	}
}
