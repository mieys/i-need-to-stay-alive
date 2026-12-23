shader_type canvas_item;
render_mode blend_premul_alpha;

uniform vec3 glow_color = vec3(0.576, 0.961, 0.557);
uniform vec3 core_color = vec3(0.8, 1.0, 0.753);
uniform float strength = 0.0;
uniform float core_strength = 0.0;
uniform vec2 size = vec2(40.0, 24.0);

const float RADIUS = 15.0;
const float CORE = 4.0;
const float SQUASH = 0.55;

float falloff(float d) {
	if (d >= 1.0) {
		return 0.0;
	}
	if (d < 0.35) {
		return mix(1.0, 0.6, d / 0.35);
	}
	if (d < 0.7) {
		return mix(0.6, 0.18, (d - 0.35) / 0.35);
	}
	return mix(0.18, 0.0, (d - 0.7) / 0.3);
}

void fragment() {
	vec2 q = floor(UV * size) + 0.5 - size * 0.5;
	float d = length(vec2(q.x, q.y / SQUASH));
	vec3 s = glow_color * strength * falloff(d / RADIUS);
	vec4 col = vec4(s, max(s.r, max(s.g, s.b)));
	if (d < CORE) {
		col = vec4(core_color * core_strength, core_strength) + col * (1.0 - core_strength);
	}
	COLOR = col;
}
