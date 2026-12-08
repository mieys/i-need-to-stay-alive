shader_type canvas_item;

uniform vec2 art_size = vec2(100.0, 160.0);
uniform float shine_pos = -1.0;
uniform float shine_strength = 0.0;
uniform float flash = 0.0;

void fragment() {
	vec4 c = COLOR;
	vec2 px = floor(UV * art_size);
	float d = (px.x + px.y * 0.5) / (art_size.x + art_size.y * 0.5);
	float band = 1.0 - step(0.045, abs(d - shine_pos));
	float band2 = 1.0 - step(0.014, abs(d - (shine_pos - 0.075)));
	float solid = step(0.6, c.a);
	c.rgb += vec3(band + band2 * 0.6) * shine_strength * solid;
	c.rgb = mix(c.rgb, vec3(1.0, 0.97, 0.86), clamp(flash, 0.0, 1.0) * solid);
	COLOR = c;
}
