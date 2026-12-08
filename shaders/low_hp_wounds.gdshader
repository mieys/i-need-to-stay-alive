shader_type canvas_item;

uniform float damage : hint_range(0.0, 1.0) = 0.0;
uniform vec2 region_pos = vec2(0.0);
uniform vec2 rest_region_pos = vec2(0.0);
uniform vec2 frame_size = vec2(48.0, 48.0);
uniform sampler2D sheet : filter_nearest;
uniform float mirror = 1.0;
uniform float seed = 0.0;

varying flat vec2 v_anchor;

const vec2 SITE[7] = vec2[7](vec2(-3.0, -15.0), vec2(4.0, -12.0), vec2(3.0, -24.0), vec2(-2.0, -5.0),
	vec2(-6.0, -13.0), vec2(1.0, -18.0), vec2(4.0, -6.0));
const float THR[7] = float[7](0.0, 0.16, 0.32, 0.48, 0.62, 0.76, 0.88);

float ihash(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + ivec2(4096));
	uint h = q.x * 1597334677u ^ q.y * 3812015801u ^ uint(seed * 977.0) * 2654435761u;
	h = h * 747796405u + 2891336453u;
	h = ((h >> ((h >> 28u) + 4u)) ^ h) * 277803737u;
	h = (h >> 22u) ^ h;
	return float(h) / 4294967295.0;
}

float alpha_at(vec2 rp, vec2 px, vec2 tps) {
	return textureLod(sheet, (rp + px + 0.5) * tps, 0.0).a;
}

float central_top(vec2 rp, vec2 tps) {
	float cx = floor(frame_size.x * 0.5);
	for (int y = 0; y < 64; y++) {
		if (float(y) >= frame_size.y) {
			break;
		}
		for (int dx = -3; dx <= 3; dx++) {
			if (alpha_at(rp, vec2(cx + float(dx), float(y)), tps) > 0.5) {
				return float(y);
			}
		}
	}
	return 0.0;
}

float feet_line(vec2 rp, vec2 tps) {
	float cx = floor(frame_size.x * 0.5);
	for (int i = 0; i < 64; i++) {
		float y = frame_size.y - 1.0 - float(i);
		if (y < 0.0) {
			break;
		}
		for (int dx = -8; dx <= 8; dx++) {
			if (alpha_at(rp, vec2(cx + float(dx), y), tps) > 0.5) {
				return y + 1.0;
			}
		}
	}
	return frame_size.y;
}

void vertex() {
	vec2 tps = 1.0 / vec2(textureSize(sheet, 0));
	float rest_top = central_top(rest_region_pos, tps);
	float feet = feet_line(rest_region_pos, tps);
	float top = central_top(region_pos, tps);
	v_anchor = vec2(floor(frame_size.x * 0.5), top + (feet - rest_top));
}

vec2 site_of(int k) {
	vec2 j = floor(vec2(ihash(vec2(float(k), 11.0)), ihash(vec2(float(k), 23.0))) * 3.0) - 1.0;
	return SITE[k] + j;
}

void fragment() {
	vec4 c = COLOR;
	vec2 tp = TEXTURE_PIXEL_SIZE;
	float tex_a = texture(TEXTURE, UV).a;
	if (damage <= 0.0 || tex_a <= 0.5) {
		COLOR = vec4(0.0);
	} else {
		vec2 fpx = floor(UV / tp) - region_pos;
		vec2 p = floor(fpx - v_anchor + 0.5);
		p.x *= mirror;
		float aL = texture(TEXTURE, UV - vec2(tp.x, 0.0)).a;
		float aR = texture(TEXTURE, UV + vec2(tp.x, 0.0)).a;
		float aU = texture(TEXTURE, UV - vec2(0.0, tp.y)).a;
		float aD = texture(TEXTURE, UV + vec2(0.0, tp.y)).a;
		bool interior = min(min(aL, aR), min(aU, aD)) > 0.5;
		float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
		int mark = 0;
		if (interior) {
			for (int k = 0; k < 7; k++) {
				float g = clamp((damage - THR[k]) / 0.26, 0.0, 1.0);
				if (g <= 0.0) {
					continue;
				}
				vec2 d = p - site_of(k);
				float r = (0.8 + 1.2 * g) * (k == 2 ? 0.7 : 1.0);
				float e = length(d * vec2(1.0, 1.2)) + (ihash(fpx + vec2(float(k) * 7.0, 3.0)) - 0.5) * 1.0;
				if (e < r) {
					mark = max(mark, e < r * 0.45 ? 2 : 1);
				}
				float dx = ihash(vec2(float(k), 37.0)) > 0.5 ? 0.0 : -1.0;
				if (d.x == dx && d.y > 0.0 && d.y < r + floor(1.0 + 2.0 * g)) {
					mark = max(mark, 1);
				}
			}
		}
		float s = 0.18 * damage;
		float kk = 1.0 - 0.10 * damage;
		float a;
		vec3 x;
		if (mark > 0) {
			vec3 blood = (mark == 2 ? vec3(0.33, 0.04, 0.07) : vec3(0.52, 0.06, 0.10)) * (0.75 + l * 0.6);
			a = 1.0 - 0.1 * kk * (1.0 - s);
			x = (0.1 * kk * s * vec3(l) + 0.9 * blood) / a;
		} else {
			a = 1.0 - kk * (1.0 - s);
			x = vec3(kk * s * l / max(a, 0.0001));
		}
		COLOR = vec4(clamp(x, 0.0, 1.0), a * c.a);
	}
}
