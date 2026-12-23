shader_type canvas_item;
render_mode unshaded;

uniform int kip = 0;
uniform float guc = 0.0;
uniform float tarama = 0.0;
uniform float ayak = 0.0;
uniform float boy = 38.0;

varying vec2 yer;

void vertex() {
	yer = VERTEX;
}

vec2 altigen(vec2 p) {
	vec2 r = vec2(1.0, 1.7320508);
	vec2 h = r * 0.5;
	vec2 a = mod(p, r) - h;
	vec2 b = mod(p - h, r) - h;
	vec2 g = dot(a, a) < dot(b, b) ? a : b;
	vec2 q = abs(g);
	return vec2(0.5 - max(q.x, dot(q, vec2(0.5, 0.8660254))), g.y - g.x * 0.6);
}

void fragment() {
	float a = texture(TEXTURE, UV).a;
	vec2 p = floor(yer) + 0.5;
	float h = (ayak - p.y) / boy;
	vec4 c = vec4(0.0);
	if (kip == 0) {
		vec2 x = altigen(p / 9.0);
		float on = tarama - h;
		if (a > 0.5 && on > 0.0 && on < 0.62) {
			c = x.x < 0.09 ? vec4(0.80, 0.50, 0.30, 0.80) : (x.y < -0.08 ? vec4(0.90, 0.60, 0.36, 0.34) : vec4(0.74, 0.44, 0.26, 0.34));
			c.a *= on < 0.4 ? 1.0 : (on < 0.52 ? 0.6 : 0.3);
		}
	} else {
		vec2 s = TEXTURE_PIXEL_SIZE;
		float k = max(max(texture(TEXTURE, UV + vec2(s.x, 0.0)).a, texture(TEXTURE, UV - vec2(s.x, 0.0)).a), max(texture(TEXTURE, UV + vec2(0.0, s.y)).a, texture(TEXTURE, UV - vec2(0.0, s.y)).a));
		if (a < 0.5 && k > 0.5) {
			c = vec4(0.90, 0.60, 0.34, 0.95);
		} else if (a > 0.5) {
			c = vec4(0.84, 0.50, 0.28, 0.30);
		}
	}
	COLOR = vec4(c.rgb, c.a * guc);
}
