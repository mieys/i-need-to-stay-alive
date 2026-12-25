uniform float edge : hint_range(0.0, 1.0) = 0.0;
uniform float wash : hint_range(0.0, 1.0) = 0.0;
uniform float beat : hint_range(0.0, 1.0) = 0.0;
uniform float aspect = 1.7778;
uniform float width_min = 0.07;
uniform float width_max = 0.125;
uniform float corner = 0.16;
uniform float rest_level = 0.22;
uniform float death : hint_range(0.0, 1.0) = 0.0;
uniform float death_rim = 0.35;

float blood_rim(vec2 uv) {
	vec2 half_size = vec2(aspect, 1.0) * 0.5;
	vec2 q = abs((uv - 0.5) * vec2(aspect, 1.0)) - half_size + corner;
	float inside = corner - length(max(q, vec2(0.0))) - min(max(q.x, q.y), 0.0);
	float w = mix(width_min, width_max, edge) * mix(0.85, 1.0, beat);
	float v = 1.0 - smoothstep(0.0, w, max(inside, 0.0));
	return v * v * mix(rest_level, 1.0, beat) * min(edge * 4.0, 1.0) * mix(1.0, death_rim, death);
}
