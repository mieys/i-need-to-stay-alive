shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

#include "res://shaders/pembe_ramp.gdshaderinc"

uniform vec2 radius = vec2(12.0, 4.5);
uniform float thick = 3.0;
uniform float t = 0.0;
uniform float alpha_k = 1.0;
uniform float flash = 0.0;
uniform float glow = 0.55;
uniform float breath_speed = 5.0;

varying vec2 lp;
varying vec4 vcol;

void vertex() {
	lp = VERTEX;
	vcol = COLOR;
}

bool in_top(vec2 p) {
	vec2 q = p / max(radius, vec2(0.01));
	return dot(q, q) <= 1.0;
}

bool in_body(vec2 p) {
	float qx = p.x / max(radius.x, 0.01);
	if (abs(qx) > 1.0) {
		return false;
	}
	float yy = radius.y * sqrt(1.0 - qx * qx);
	return p.y >= -yy && p.y <= yy + thick;
}

void over(inout vec4 c, vec3 col, float a) {
	c = vec4(mix(c.rgb, col, a), mix(c.a, 1.0, a));
}

void fragment() {
	vec2 p = floor(lp) + 0.5;
	vec4 c = vec4(0.0);
	float breathe = 1.0 + 0.07 * sin(t * 6.2831853 / 1.4);
	if (in_body(p)) {
		bool top = in_top(p);
		bool outl = !(in_body(p + vec2(1.0, 0.0)) && in_body(p - vec2(1.0, 0.0)) && in_body(p + vec2(0.0, 1.0)) && in_body(p - vec2(0.0, 1.0)));
		if (top) {
			c = vec4(PEMBE_R1 * 0.50 * breathe, 0.34);
			float sv = mod(p.x + p.y * 1.8 - t * 22.0, 44.0);
			if (sv < 3.0) {
				over(c, PEMBE_WHITE, 0.42);
			} else if (sv >= 5.0 && sv < 6.0) {
				over(c, PEMBE_WHITE, 0.26);
			}
			if (!in_top(p + vec2(0.0, 1.0))) {
				over(c, thick < 1.5 ? PEMBE_DEEP : PEMBE_PALE, 0.75);
			}
		} else {
			c = vec4(PEMBE_R1 * 0.52 * breathe, 0.55);
			if (!in_body(p + vec2(0.0, 2.0))) {
				over(c, PEMBE_DEEP, 0.70);
			}
		}
		if (outl) {
			over(c, p.y > radius.y * 0.2 ? PEMBE_PALE : PEMBE_WHITE, 0.92);
		}
		over(c, PEMBE_WHITE, 0.85 * flash);
	} else {
		bool r1 = in_body(p + vec2(1.0, 0.0)) || in_body(p - vec2(1.0, 0.0)) || in_body(p + vec2(0.0, 1.0)) || in_body(p - vec2(0.0, 1.0));
		float gk = glow * (0.85 + 0.15 * sin(TIME * breath_speed));
		if (r1) {
			c = vec4(PEMBE_R1 * 0.42, 0.42) + vec4(PEMBE_MID * 0.18 * gk, 0.0);
		} else {
			vec2 q = vec2(p.x, p.y - clamp(p.y, 0.0, thick));
			float l = length(q / max(radius, vec2(0.01)));
			float d = (l - 1.0) * length(q) / max(l, 0.001);
			float f = clamp(1.0 - d / 5.0, 0.0, 1.0);
			c = vec4(PEMBE_MID * 0.50 * gk * f * f, 0.0);
		}
	}
	COLOR = c * (alpha_k * vcol.a);
}
