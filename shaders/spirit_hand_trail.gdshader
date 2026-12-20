shader_type canvas_item;
render_mode unshaded;

uniform vec4 start_ctl = vec4(0.0);
uniform vec4 end_grid = vec4(0.0, 0.0, 1.0, 1.0);
uniform float phase = 0.0;
uniform vec3 deep : source_color = vec3(0.247, 0.4, 0.706);
uniform vec3 mid : source_color = vec3(0.525, 0.722, 0.933);
uniform vec3 core : source_color = vec3(0.831, 0.925, 1.0);

const float CELL = 0.64;
const int STEPS = 9;

vec2 curve(float u, vec2 nrm, float t) {
	vec2 a = mix(start_ctl.xy, start_ctl.zw, u);
	vec2 b = mix(start_ctl.zw, end_grid.xy, u);
	return mix(a, b, u) + nrm * sin(u * 5.0 - t * 3.2 + phase) * 1.1 * sin(u * PI);
}

void fragment() {
	vec2 p = (floor(UV * end_grid.zw) + 0.5) * CELL;
	vec2 dir = end_grid.xy - start_ctl.xy;
	vec2 nrm = vec2(dir.y, -dir.x) / max(length(dir), 0.001);
	float t = mod(TIME, 62.8318530718);
	float best = 2.0;
	float at = 0.0;
	vec2 prev = curve(0.0, nrm, t);
	for (int i = 1; i <= STEPS; i++) {
		float u1 = float(i) / float(STEPS);
		vec2 next = curve(u1, nrm, t);
		vec2 seg = next - prev;
		float k = clamp(dot(p - prev, seg) / max(dot(seg, seg), 0.0001), 0.0, 1.0);
		float u = u1 - (1.0 - k) / float(STEPS);
		float r = mix(2.5, 0.75, pow(u, 0.8));
		float d = distance(p, prev + seg * k) / r;
		if (d < best) {
			best = d;
			at = u;
		}
		prev = next;
	}
	if (best > 1.0) {
		discard;
	}
	vec3 col = best < 0.34 ? core : (best < 0.72 ? mid : deep);
	float a = (1.0 - smoothstep(0.35, 1.0, at)) * (best < 0.72 ? 0.9 : 0.75);
	COLOR = vec4(col * COLOR.rgb, a * COLOR.a);
}
