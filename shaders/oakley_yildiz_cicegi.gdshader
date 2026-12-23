shader_type canvas_item;
render_mode blend_premul_alpha;

uniform float t = 0.0;
uniform float seed = 0.0;
uniform float grow = 1.0;
uniform float rad = 18.0;
uniform int stage = 0;
uniform int from_stage = -1;
uniform vec2 origin;
uniform vec2 size;

const float BASE_Y = 20.0;
const float GROUND_Y = 19.0;
const float ROW_BASE = 41.0;
const float CELL_W = 31.0;
const vec3 C_DARK = vec3(12.0, 74.0, 38.0) / 255.0;
const vec3 C_D = vec3(35.0, 165.0, 72.0) / 255.0;
const vec3 C_M = vec3(86.0, 220.0, 100.0) / 255.0;
const vec3 C_L = vec3(147.0, 245.0, 142.0) / 255.0;
const vec3 C_P = vec3(204.0, 255.0, 192.0) / 255.0;
const vec3 C_W = vec3(248.0, 255.0, 240.0) / 255.0;
const vec2 DIM[3] = {vec2(13.0, 17.0), vec2(19.0, 26.0), vec2(25.0, 30.0)};
const float AX[3] = {7.0, 9.0, 11.0};
const vec2 HEAD[9] = {
	vec2(5.0, 4.0), vec2(5.0, 4.0), vec2(5.0, 4.0),
	vec2(5.0, 5.0), vec2(14.0, 9.0), vec2(5.0, 5.0),
	vec2(13.0, 6.0), vec2(5.0, 15.0), vec2(20.0, 16.0)
};

vec4 over(vec4 dst, vec3 c, float a) {
	return vec4(c * a, a) + dst * (1.0 - a);
}

vec4 add_light(vec4 dst, vec3 c, float g) {
	vec3 s = c * g;
	float m = max(s.r, max(s.g, s.b));
	return vec4(s + dst.rgb * (1.0 - s), m + dst.a * (1.0 - m));
}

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

bool in_ell(vec2 q, float rx, float ry) {
	vec2 d = q / vec2(max(rx, 0.01), max(ry, 0.01));
	return dot(d, d) <= 1.0;
}

bool in_flower(vec2 q, float rr, bool inner) {
	vec2 p = vec2(q.x, q.y / 0.52);
	float th = atan(p.y, p.x);
	float a0 = t * 0.35;
	float e = inner ? 0.34 + 0.22 * pow(abs(cos((th + a0 * 1.4) * 2.5)), 0.7) : 0.6 + 0.4 * pow(abs(cos((th - a0) * 3.0)), 0.7);
	return length(p) < e * rr;
}

vec4 crown(vec4 col, vec2 q, float rr, bool inner, float fill, float edge, vec3 cf, vec3 ce) {
	if (!in_flower(q, rr, inner)) {
		return col;
	}
	bool rim = !in_flower(q + vec2(1.0, 0.0), rr, inner) || !in_flower(q - vec2(1.0, 0.0), rr, inner)
			|| !in_flower(q + vec2(0.0, 1.0), rr, inner) || !in_flower(q - vec2(0.0, 1.0), rr, inner);
	return over(col, rim ? ce : cf, rim ? edge : fill);
}

vec4 ground(vec2 px) {
	vec4 col = vec4(0.0);
	if (rad < 0.5) {
		return col;
	}
	vec2 q = px + 0.5 - vec2(0.0, GROUND_Y);
	if (in_ell(q, rad * 0.62, rad * 0.26)) {
		col = over(col, C_DARK, 0.22);
	}
	float b = 0.5 + 0.5 * sin(t * 2.1 + seed);
	col = add_light(col, C_M, (0.55 + 0.2 * b) * falloff(length(vec2(q.x, q.y / 0.52)) / (rad * 1.75)));
	float rr = rad * 1.12;
	if (length(vec2(q.x, q.y / 0.52)) < rr) {
		col = crown(col, q, rr, false, 0.3, 0.72, C_L, C_P);
		col = crown(col, q, rr, true, 0.4, 0.62, C_P, C_W);
	}
	return col;
}

vec2 head_pos(int i) {
	return vec2(HEAD[stage * 3 + i].x - AX[stage], BASE_Y - DIM[stage].y + HEAD[stage * 3 + i].y) + 0.5;
}

vec4 back(vec2 px) {
	float k = 1.0 - pow(1.0 - grow, 3.0);
	vec2 dim = from_stage < 0 ? DIM[stage] : mix(DIM[from_stage], DIM[stage], k);
	float ax = from_stage < 0 ? AX[stage] : mix(AX[from_stage], AX[stage], k);
	float b = 0.5 + 0.5 * sin(t * 2.4 + seed);
	vec2 c = vec2(dim.x * 0.5 - ax, BASE_Y - dim.y * 0.55);
	float a = (0.75 + 0.15 * b) * (from_stage < 0 ? k : 1.0);
	return add_light(vec4(0.0), C_D, a * falloff(length(px + 0.5 - c) / (dim.x * (0.95 + 0.1 * b) + 5.0)));
}

vec4 front(vec2 px) {
	vec4 col = vec4(0.0);
	float k = from_stage < 0 ? grow : 1.0;
	for (int i = 0; i <= stage; i++) {
		float q = pow(0.5 + 0.5 * sin(t * 2.2 + float(i) * 2.1), 3.0);
		col = add_light(col, C_P, (0.35 + 0.6 * q) * k * falloff(length(px + 0.5 - head_pos(i)) / 8.0));
	}
	float slot = floor(t / 0.7);
	float life = (t - slot * 0.7) / 0.6;
	if (life < 1.0 && grow >= 1.0) {
		float h = mod(slot + floor(seed * 7.0), 97.0);
		vec2 sp = floor(head_pos(int(mod(h, float(stage + 1)))) + vec2(fract(h * 0.618034) * 8.0 - 4.0, fract(h * 0.754878) * 7.0 - 3.5));
		float a = sin(PI * life);
		vec2 d = abs(px - sp);
		col = add_light(col, C_L, 0.6 * a * falloff(length(px - sp) / 5.0));
		if (d.x + d.y == 0.0) {
			col = over(col, C_W, a);
		} else if (d.x + d.y == 1.0 && a > 0.5) {
			col = over(col, C_P, a);
		}
	}
	return col;
}

vec4 cell(sampler2D tex, int s, float col, float row) {
	float up = (ROW_BASE - row) / DIM[s].y;
	float x = col - floor(sin(t * 1.9 + seed + up * 2.4) * 0.9 * up + 0.5);
	if (x < 0.0 || x >= CELL_W) {
		return vec4(0.0);
	}
	return texelFetch(tex, ivec2(int(x) + s * int(CELL_W), int(row)), 0);
}

vec4 body(sampler2D tex, vec2 uv, vec2 ts) {
	vec2 p = floor(uv / ts);
	float col = mod(p.x, CELL_W);
	float k = 1.0 - pow(1.0 - grow, 3.0);
	float up = ROW_BASE - p.y;
	vec4 c = vec4(0.0);
	if (up <= DIM[stage].y * k) {
		c = cell(tex, stage, col, p.y);
		float b = 0.5 + 0.5 * sin(t * 2.4 + seed);
		float w = grow < 1.0 ? (1.0 - grow) * 0.3 : (up > DIM[stage].y * 0.3 ? 0.02 + 0.13 * b : 0.0);
		c.rgb = mix(c.rgb, C_W, w);
	} else if (from_stage >= 0 && grow < 1.0) {
		c = cell(tex, from_stage, col, p.y);
		c.a *= 1.0 - grow;
	}
	return vec4(c.rgb * c.a, c.a);
}

void fragment() {
	if (TEXTURE_PIXEL_SIZE.x < 0.5) {
		COLOR = body(TEXTURE, UV, TEXTURE_PIXEL_SIZE);
	} else {
		float layer = texture(TEXTURE, vec2(0.5)).r;
		vec2 px = floor(UV * size) + origin;
		if (t <= 0.0) {
			COLOR = vec4(0.0);
		} else if (layer < 0.25) {
			COLOR = ground(px);
		} else if (layer < 0.75) {
			COLOR = back(px);
		} else {
			COLOR = front(px);
		}
	}
}
