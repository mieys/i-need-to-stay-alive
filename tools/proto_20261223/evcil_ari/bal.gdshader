shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

uniform float akis = -1.0;
uniform float guc = 0.0;
uniform float kalan = 0.0;
uniform float parilti = -1.0;
uniform float bas = -20.0;
uniform float boy = 40.0;
uniform float k = 1.0;
uniform float ortadan = 0.0;
uniform float acik = 1.0;

varying vec2 yer;

void vertex() {
	yer = VERTEX;
}

vec3 bal(float l) {
	vec3 c = vec3(0.80, 0.42, 0.08);
	c = l > 0.09 ? vec3(0.93, 0.56, 0.11) : c;
	c = l > 0.20 ? vec3(1.0, 0.71, 0.20) : c;
	c = l > 0.42 ? vec3(1.0, 0.83, 0.38) : c;
	c = l > 0.66 ? vec3(1.0, 0.94, 0.70) : c;
	return c;
}

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	vec2 p = floor(yer);
	float h = (p.y - bas) / boy;
	float dal = 0.075 * sin(p.x * 0.62 * k + 0.6) + 0.05 * sin(p.x * 0.29 * k + 2.1);
	vec4 c = vec4(0.0);
	if (t.a > 0.5) {
		float l = dot(t.rgb, vec3(0.299, 0.587, 0.114));
		float on = ortadan > 0.5 ? akis - abs(h - 0.42) + dal : akis + dal - h;
		vec2 s = TEXTURE_PIXEL_SIZE;
		float ust = min(texture(TEXTURE, UV - vec2(0.0, s.y)).a, texture(TEXTURE, UV - vec2(s.x, 0.0)).a);
		if (on > 0.0) {
			float ka = on < 0.34 ? 0.84 : (on < 0.46 ? 0.56 : (on < 0.58 ? 0.28 : 0.0));
			ka = on < 0.05 && ortadan < 0.5 ? 1.0 : ka;
			c = vec4(on < 0.05 && ortadan < 0.5 ? vec3(1.0, 0.95, 0.74) : bal(l), ka * guc);
		}
		if (kalan > 0.0 && ust < 0.5 && c.a < 0.5 && (ortadan < 0.5 || on > 0.0)) {
			float y = p.x * k * 0.5 + p.y * k - parilti;
			vec3 r = (parilti > -900.0 && abs(y) < 5.0) || (ortadan > 0.5 && on < 0.16) ? vec3(1.0, 0.96, 0.78) : vec3(1.0, 0.76, 0.27);
			c = vec4(r, 0.9 * kalan);
		}
	}
	COLOR = vec4(c.rgb * min(1.0, c.a * acik), c.a);
}
