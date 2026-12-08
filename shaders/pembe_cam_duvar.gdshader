shader_type canvas_item;
render_mode unshaded, blend_mix;

#include "res://shaders/pembe_ramp.gdshaderinc"

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float texel = 0.903;
uniform int mode = 0;
uniform vec2 d = vec2(1.0, 0.0);
uniform vec2 n = vec2(0.0, 1.0);
uniform vec2 center = vec2(0.0);
uniform float hl = 48.0;
uniform float h = 26.0;
uniform float zb = 0.0;
uniform float thick = 7.0;
uniform float t = 0.0;
uniform float alpha_k = 1.0;
uniform float flash = 0.0;
uniform float expire = 0.0;
uniform float qmin = 0.0;
uniform float glow_a = 0.0;
uniform float brk = -1.0;
uniform float shard_a = 1.0;
uniform vec4 shard_ab[48];
uniform vec4 shard_cd[48];

varying vec2 lp;

void vertex() {
	lp = VERTEX;
}

int geom(vec2 pc, out float v, out float u) {
	vec2 q = pc - center;
	float g0 = -1e9;
	float g1 = 1e9;
	bool ok = true;
	if (abs(d.y) > 1e-4) {
		float lo = (-thick * 0.5 - d.x * q.x) / d.y;
		float hi = (thick * 0.5 - d.x * q.x) / d.y;
		g0 = max(g0, min(lo, hi));
		g1 = min(g1, max(lo, hi));
	} else {
		ok = ok && abs(d.x * q.x) <= thick * 0.5;
	}
	if (abs(n.y) > 1e-4) {
		float lo2 = (-hl - n.x * q.x) / n.y;
		float hi2 = (hl - n.x * q.x) / n.y;
		g0 = max(g0, min(lo2, hi2));
		g1 = min(g1, max(lo2, hi2));
	} else {
		ok = ok && abs(n.x * q.x) <= hl;
	}
	float G0 = g0 - q.y;
	float G1 = g1 - q.y;
	float z0 = max(G0, zb);
	float z1 = min(G1, zb + h);
	v = 0.0;
	u = 0.0;
	if (!(z1 >= z0 && ok && G1 >= G0)) {
		return 0;
	}
	v = (z1 - zb) / max(h, 1e-3);
	float gy = q.y + z1;
	u = (q.x * n.x + gy * n.y) / max(hl, 1e-3);
	return G1 >= zb + h ? 2 : 1;
}

bool covp(vec2 pc) {
	float v;
	float u;
	int g = geom(pc, v, u);
	if (g == 0) {
		return false;
	}
	if (expire > 0.0) {
		return g == 1 && v <= 1.0 - expire;
	}
	return true;
}

void shard_edge(vec2 p, vec2 a, vec2 b, inout float lo, inout float hi) {
	vec2 e = b - a;
	float l = length(e);
	if (l < 1e-3) {
		return;
	}
	float s = (e.x * (p.y - a.y) - e.y * (p.x - a.x)) / l;
	lo = min(lo, s);
	hi = max(hi, s);
}

bool in_shard(vec2 p, vec4 ab, vec4 cd) {
	float lo = 1e6;
	float hi = -1e6;
	shard_edge(p, ab.xy, ab.zw, lo, hi);
	shard_edge(p, ab.zw, cd.xy, lo, hi);
	shard_edge(p, cd.xy, cd.zw, lo, hi);
	shard_edge(p, cd.zw, ab.xy, lo, hi);
	return lo >= -0.25 || hi <= 0.25;
}

void fragment() {
	vec2 pc = floor(lp / texel) + 0.5;
	vec3 bg = texture(screen_tex, pembe_texel_uv(SCREEN_UV, lp, pc * texel)).rgb;
	vec3 c = bg;
	if (mode == 1) {
		vec2 q = pc - center;
		float du = dot(q, n);
		float dv = dot(q, d);
		float e1 = (du / (hl + 4.0)) * (du / (hl + 4.0)) + (dv / 5.5) * (dv / 5.5);
		float e2 = (du / (hl + 8.0)) * (du / (hl + 8.0)) + (dv / 9.0) * (dv / 9.0);
		if (e1 <= 1.0) {
			c = pembe_tint(c, 0.40 * glow_a, 0.2);
		} else if (e2 <= 1.0) {
			c = pembe_tint(c, 0.22 * glow_a, 0.0);
		} else {
			discard;
		}
		COLOR = vec4(c, 1.0);
	} else if (brk >= 0.0) {
		if (brk < 0.06) {
			if (!(covp(pc) || covp(pc + vec2(1.0, 0.0)) || covp(pc - vec2(1.0, 0.0)) || covp(pc + vec2(0.0, 1.0)) || covp(pc - vec2(0.0, 1.0)))) {
				discard;
			}
			c = pembe_over(c, PEMBE_WHITE, 0.75);
		} else {
			int k = int(UV.x + 0.5);
			vec4 ab = shard_ab[k];
			vec4 cd = shard_cd[k];
			if (!in_shard(pc, ab, cd)) {
				discard;
			}
			bool inner = in_shard(pc + vec2(1.0, 0.0), ab, cd) && in_shard(pc - vec2(1.0, 0.0), ab, cd) && in_shard(pc + vec2(0.0, 1.0), ab, cd) && in_shard(pc - vec2(0.0, 1.0), ab, cd);
			if (inner) {
				c = pembe_tint(c, 0.85 * shard_a, 0.15);
			} else {
				c = pembe_over(c, PEMBE_WHITE, 0.95 * shard_a);
			}
		}
		COLOR = vec4(c, 1.0);
	} else {
		float v;
		float u;
		int g = geom(pc, v, u);
		bool cov = g != 0 && (expire <= 0.0 || (g == 1 && v <= 1.0 - expire));
		if (!cov) {
			bool r1 = covp(pc + vec2(1.0, 0.0)) || covp(pc - vec2(1.0, 0.0)) || covp(pc + vec2(0.0, 1.0)) || covp(pc - vec2(0.0, 1.0));
			if (r1) {
				c = pembe_tint(c, 0.55 * alpha_k, 0.25);
			} else {
				bool r2 = covp(pc + vec2(2.0, 0.0)) || covp(pc - vec2(2.0, 0.0)) || covp(pc + vec2(0.0, 2.0)) || covp(pc - vec2(0.0, 2.0))
						|| covp(pc + vec2(1.0, 1.0)) || covp(pc + vec2(-1.0, 1.0)) || covp(pc + vec2(1.0, -1.0)) || covp(pc + vec2(-1.0, -1.0));
				if (!r2) {
					discard;
				}
				c = pembe_tint(c, 0.28 * alpha_k, 0.0);
			}
		} else {
			bool top = g == 2 && expire <= 0.0;
			bool outl = !(covp(pc + vec2(1.0, 0.0)) && covp(pc - vec2(1.0, 0.0)) && covp(pc + vec2(0.0, 1.0)) && covp(pc - vec2(0.0, 1.0)));
			bool face = !outl;
			float breathe = 1.0 + 0.07 * sin(t * 6.2831853 / 1.4);
			if (face && !top) {
				c = pembe_glass(c, 0.80 * breathe * alpha_k, v > 0.62 ? 0.09 : 0.0);
			}
			if (face && top) {
				c = pembe_glass(c, 0.95 * alpha_k, 0.24);
			}
			vec2 pix = pc - 0.5;
			float sv = pix.x + pix.y * 0.9 - qmin - (mod(t * 46.0, 150.0) - 20.0);
			if (face && sv >= 0.0 && sv < 2.0) {
				c = pembe_over(c, PEMBE_WHITE, 0.50 * alpha_k);
			}
			if (face && sv >= 5.0 && sv < 6.0) {
				c = pembe_over(c, PEMBE_WHITE, 0.32 * alpha_k);
			}
			if (abs(u) * hl >= hl - 1.0 && !outl) {
				c = pembe_over(c, PEMBE_PALE, 0.75 * alpha_k);
			}
			if (outl) {
				c = pembe_over(c, PEMBE_WHITE, 0.92 * alpha_k);
			}
			if (!top && v * h < 1.0) {
				c = pembe_over(c, PEMBE_DEEP, 0.85 * alpha_k);
			}
			if (flash > 0.0) {
				c = pembe_over(c, PEMBE_WHITE, 0.45 * flash);
			}
		}
		COLOR = vec4(c, 1.0);
	}
}
