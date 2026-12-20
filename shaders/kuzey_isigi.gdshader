shader_type canvas_item;

uniform float guc : hint_range(0.0, 1.0) = 0.0;
uniform float bant = 0.16;
uniform float en_cok = 0.38;
uniform vec3 yesil : source_color = vec3(0.35, 1.0, 0.62);
uniform vec3 mor : source_color = vec3(0.62, 0.42, 1.0);

void fragment() {
	float x = UV.x;
	float t = TIME;
	float dalga = sin(x * 7.0 + t * 0.11) * 0.45 + sin(x * 13.0 - t * 0.07 + 1.3) * 0.25 + sin(x * 3.1 + t * 0.05) * 0.3;
	float alt = bant * (0.62 + 0.22 * dalga);
	float y = UV.y;
	float perde = smoothstep(alt, alt * 0.35, y) * smoothstep(0.0, alt * 0.25, y);
	float isin = 0.6 + 0.4 * sin(x * 41.0 + sin(x * 5.0 + t * 0.2) * 2.0 + t * 0.15);
	float kume = 0.5 + 0.5 * sin(x * 2.3 - t * 0.04 + 0.7);
	vec3 renk = mix(yesil, mor, clamp(y / max(alt, 0.001) * 0.9 + (1.0 - kume) * 0.3, 0.0, 1.0));
	COLOR = vec4(renk, perde * isin * mix(0.45, 1.0, kume) * en_cok * guc);
}
