shader_type canvas_item;
render_mode unshaded;

uniform vec3 core_color = vec3(1.0, 0.914, 0.659);
uniform vec3 edge_color = vec3(1.0, 0.541, 0.165);
uniform vec2 gem_px = vec2(25.2, 7.4);
uniform vec2 box_min = vec2(19.0, 0.0);
uniform float box_bottom = 14.0;
uniform bool ice = false;

varying float v_power;

void vertex() {
	v_power = COLOR.a;
}

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	vec2 p = floor(UV / TEXTURE_PIXEL_SIZE) + 0.5;
	bool gem = ice ? (t.b > 0.588 && t.b > t.r) : (t.r > 0.47 && t.r > t.g * 1.7);
	if (!gem || t.a < 0.5 || p.x < box_min.x || p.y > box_bottom) {
		discard;
	}
	float l = (t.r + t.g + t.b) / 3.0;
	float h = clamp(v_power * (1.35 - distance(p, gem_px) * 0.11) * (0.6 + 0.8 * l), 0.0, 0.97);
	COLOR = vec4(mix(edge_color, core_color, clamp(h * 1.5 - 0.3, 0.0, 1.0)), h);
}
