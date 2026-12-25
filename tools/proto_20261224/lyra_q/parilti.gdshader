shader_type canvas_item;
render_mode unshaded;

uniform float progress = 0.0;
uniform float level = 1.0;
uniform vec3 deep : source_color = vec3(0.4, 0.65, 0.95);
uniform vec3 pale : source_color = vec3(0.93, 0.98, 1.0);
uniform float top_y = -22.0;
uniform float bottom_y = 18.0;
uniform float width = 9.0;

varying vec2 lp;

void vertex() {
	lp = VERTEX;
}

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float y = floor(lp.y) + 0.5;
	float line = mix(bottom_y + 2.0, top_y - width, progress);
	float d = y - line;
	float band = d < 0.0 ? smoothstep(-2.5, 0.0, d) : 1.0 - smoothstep(0.0, width, d);
	float lum = dot(t.rgb, vec3(0.3, 0.59, 0.11));
	vec3 c = mix(deep * (0.75 + 0.6 * lum), pale, smoothstep(0.55, 1.0, band) * 0.35);
	COLOR = vec4(c, step(0.5, t.a) * band * 0.85 * level);
}
