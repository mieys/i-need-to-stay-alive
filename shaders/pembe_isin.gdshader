shader_type canvas_item;
render_mode unshaded, blend_mix;

#include "res://shaders/pembe_ramp.gdshaderinc"

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float texel = 0.903;
uniform vec2 dirv = vec2(1.0, 0.0);
uniform float w = 14.0;
uniform float grow = 420.0;
uniform float t = 0.0;
uniform float glow = 0.55;
uniform float breath_speed = 5.0;
uniform float root_l = 18.0;
uniform float root_r = 3.6;

varying vec2 lp;

void vertex() {
	lp = VERTEX;
}

float h01(uint x) {
	x ^= x >> 16u;
	x *= 0x7feb352du;
	x ^= x >> 15u;
	x *= 0x846ca68bu;
	x ^= x >> 16u;
	return float(x & 0xffffu) / 65535.0;
}

void fragment() {
	vec2 pc = floor(lp / texel) + 0.5;
	vec2 nrm = vec2(-dirv.y, dirv.x);
	float along = dot(pc, dirv);
	float ps = dot(pc, nrm);
	float perp = abs(ps);
	float r0 = min(root_r, w * 0.5);
	float rk = clamp(along / root_l, 0.0, 1.0);
	float hw = r0 + (w * 0.5 - r0) * (1.0 - (1.0 - rk) * (1.0 - rk));
	float d = perp;
	if (along < 0.0) {
		d = length(vec2(along, perp));
		hw = r0;
	}
	float halo = 1.0 + 3.0 * rk;
	if (along <= -r0 - 1.0 || along >= grow || d > hw + halo + 4.0) {
		discard;
	}
	vec3 bg = texture(screen_tex, pembe_texel_uv(SCREEN_UV, lp, pc * texel)).rgb;
	vec3 c = bg;
	bool touched = false;
	if (d <= hw + halo) {
		c = pembe_tint(c, 0.9, 0.15);
		touched = true;
	}
	if (d <= hw) {
		c = PEMBE_MID;
	}
	if (d <= hw * 0.64) {
		c = PEMBE_LITE;
	}
	if (d <= hw * 0.28 + 0.6) {
		c = PEMBE_WHITE;
	}
	float am = mod(along, 400.0);
	for (uint i = 0u; i < 14u; i++) {
		float s = mod(h01(i * 3u + 1u) * 400.0 + t * 180.0, 400.0);
		float side = h01(i * 3u + 2u) < 0.5 ? -1.0 : 1.0;
		float off = side * (w * 0.5 + (h01(i * 3u + 3u) < 0.5 ? 0.0 : 1.5));
		float ds = mod(am - s + 400.0, 400.0);
		if (along > root_l && ds < 4.0 && abs(ps - off) < 0.5) {
			c = pembe_over(c, PEMBE_WHITE, 0.9);
			touched = true;
		}
	}
	for (uint j = 0u; j < 6u; j++) {
		float s2 = mod(h01(j * 5u + 101u) * 400.0 + t * 120.0, 400.0);
		float cyc = fract(t * 3.0 + float(j) * 0.37);
		float r = floor(sin(cyc * 3.14159265) * 2.0 + 0.5);
		if (r < 1.0) {
			continue;
		}
		float side2 = h01(j * 5u + 102u) < 0.5 ? -1.0 : 1.0;
		float k = floor((along - s2) / 400.0 + 0.5);
		float sa = s2 + k * 400.0;
		if (sa <= root_l || sa >= grow) {
			continue;
		}
		vec2 cen = floor(dirv * sa + nrm * side2 * (w * 0.5 + 2.0)) + 0.5;
		vec2 dd = abs(pc - cen);
		if ((dd.y < 0.5 && dd.x <= r + 0.01) || (dd.x < 0.5 && dd.y <= r + 0.01)) {
			c = PEMBE_WHITE;
			touched = true;
		}
	}
	float gd = ceil(d - hw - halo);
	if (!touched && glow > 0.0 && gd >= 1.0 && gd <= 4.0) {
		float gw = gd <= 2.0 ? 0.37 : 0.1;
		c += PEMBE_MID * (gw * glow * (0.85 + 0.15 * sin(TIME * breath_speed)));
		touched = true;
	}
	if (!touched) {
		discard;
	}
	COLOR = vec4(c, 1.0);
}
