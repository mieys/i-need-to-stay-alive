shader_type canvas_item;
render_mode unshaded;

uniform vec4 start_ctl = vec4(0.0);
uniform vec4 end_grid = vec4(0.0, 0.0, 1.0, 1.0);
uniform float phase = 0.0;
uniform float width = 1.0;
uniform vec4 tip_start_ctl = vec4(0.0);
uniform vec2 tip_end = vec2(0.0);
uniform float bow = 0.0;
uniform float sweep = 0.0;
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

vec2 arc(vec2 a, vec2 c, vec2 b, float u) {
	return mix(mix(a, c, u), mix(c, b, u), u);
}

vec2 limb_side(vec2 p, float u) {
	vec2 root = arc(start_ctl.xy, start_ctl.zw, end_grid.xy, u);
	vec2 limb = arc(tip_start_ctl.xy, tip_start_ctl.zw, tip_end, u) - root;
	float len = max(length(limb), 0.001);
	vec2 ax = limb / len;
	vec2 d = p - root;
	float v = dot(d, ax) / len;
	float w = clamp(v, 0.0, 1.0);
	return vec2(dot(d, vec2(-ax.y, ax.x)) - bow * (1.0 - u) * 2.0 * w * (1.0 - w), v);
}

float limb_wake(vec2 p) {
	vec2 a = limb_side(p, 0.0);
	for (int i = 1; i <= STEPS; i++) {
		vec2 b = limb_side(p, float(i) / float(STEPS));
		if (a.x * b.x <= 0.0 && abs(a.x - b.x) > 0.0001) {
			float k = a.x / (a.x - b.x);
			float v = mix(a.y, b.y, k);
			if (v >= 0.0 && v <= 1.0) {
				float u = (float(i - 1) + k) / float(STEPS);
				float fade = 1.0 - u;
				return pow(fade, 1.4) * (1.0 - smoothstep(0.6, 1.0, v));
			}
		}
		a = b;
	}
	return 0.0;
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
		float r = mix(1.9, 0.6, pow(u, 0.8)) * width;
		float d = distance(p, prev + seg * k) / r;
		if (d < best) {
			best = d;
			at = u;
		}
		prev = next;
	}
	float wake = sweep > 0.0 ? limb_wake(p) : 0.0;
	if (best > 1.0 && wake <= 0.004) {
		discard;
	}
	vec3 col = mix(deep, mid, smoothstep(0.0, 0.45, wake));
	float a = wake * sweep;
	if (best <= 1.0) {
		float line = (1.0 - smoothstep(0.35, 1.0, at)) * (best < 0.72 ? 0.9 : 0.75);
		if (line >= a) {
			col = best < 0.34 ? core : (best < 0.72 ? mid : deep);
			a = line;
		}
	}
	COLOR = vec4(col * COLOR.rgb, a * COLOR.a);
}
