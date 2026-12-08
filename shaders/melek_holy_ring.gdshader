shader_type canvas_item;
render_mode blend_premul_alpha;

uniform vec2 center = vec2(0.0);
uniform float radius1 = 0.0;
uniform float radius2 = 0.0;
uniform float fade = 1.0;
uniform float glow_px = 9.0;
uniform float texel = 1.212;
uniform vec4 col1 : source_color = vec4(1.0, 0.82, 0.22, 1.0);
uniform vec4 col2 : source_color = vec4(1.0, 0.95, 0.6, 1.0);

varying vec2 v_local;

void vertex() {
	v_local = VERTEX;
}

float ring_line(float dist, float half_px) {
	return 1.0 - smoothstep(half_px - 0.25, half_px + 0.75, dist);
}

float ring_halo(float dist) {
	float k = max(0.0, 1.0 - dist / glow_px);
	return k * k;
}

void fragment() {
	vec2 cell = floor(v_local / texel + 0.5) * texel;
	float dd = length(cell - center);
	float d1 = abs(dd - radius1) / texel;
	float d2 = abs(dd - radius2) / texel;
	float a1 = ring_line(d1, 1.0) * fade;
	float a2 = ring_line(d2, 0.5) * 0.6 * fade;
	float a = a1 + a2 * (1.0 - a1);
	vec3 rgb = col1.rgb * a1 + col2.rgb * a2 * (1.0 - a1);
	vec3 halo = (col1.rgb * ring_halo(d1) * 0.34 + col2.rgb * ring_halo(d2) * 0.16) * fade;
	COLOR = vec4(rgb + halo * (1.0 - a * 0.7), a);
}
