shader_type canvas_item;
render_mode unshaded;

uniform float kabuk = 1.0;
uniform float cap = 11.0;
uniform float dolgu = 0.46;
uniform float dikis = 0.8;
uniform bool arka = false;
uniform bool buyuyor = false;

varying vec2 yer;
varying vec4 ton;

void vertex() {
	yer = VERTEX;
	ton = COLOR;
}

vec3 yon(float lon, float lat) {
	return vec3(cos(lat) * sin(lon), sin(lat), cos(lat) * cos(lon));
}

void fragment() {
	vec4 b = texture(TEXTURE, UV);
	vec2 px = floor(yer) + 0.5;
	float inis = (px.y + cap) / (2.0 * cap);
	float acik = kabuk >= 0.999 ? 1.0 : step(inis, kabuk * 1.12 - 0.06);
	vec4 c = b;
	float uzak = length(px);
	if (arka) {
		c = vec4(0.0);
	}
	if (b.a > 0.01 && acik > 0.5 && (buyuyor || uzak < cap)) {
		vec2 q = px / cap;
		q.y = -q.y;
		float r2 = dot(q, q);
		vec3 n = vec3(q, sqrt(max(0.0, 1.0 - r2)));
		float d1 = -2.0;
		float d2 = -2.0;
		vec3 en = vec3(0.0);
		for (int i = 0; i < 19; i++) {
			int s = i % 5;
			int k = i / 5;
			float lon = float(s - 2) * 0.86;
			float lat = 1.12 - float(k) * 0.72 - (abs(s - 2) == 1 ? 0.36 : 0.0);
			vec3 v = yon(lon, lat);
			float d = dot(n, v);
			if (d > d1) {
				d2 = d1;
				d1 = d;
				en = v;
			} else if (d > d2) {
				d2 = d;
			}
		}
		float ara = acos(clamp(d2, -1.0, 1.0)) - acos(clamp(d1, -1.0, 1.0));
		float isik = dot(en, normalize(vec3(-0.45, 0.62, 0.64)));
		vec3 renk = isik > 0.62 ? vec3(0.93, 0.62, 0.36) : (isik > 0.15 ? vec3(0.82, 0.48, 0.26) : vec3(0.65, 0.35, 0.21));
		float a = dolgu;
		if (uzak > cap - 1.0) {
			renk = vec3(0.36, 0.19, 0.18);
			a = dikis;
		} else if (ara < 0.105) {
			renk = vec3(0.42, 0.22, 0.19);
			a = dikis;
		} else if (px.x < -4.0 && px.y < -4.0 && b.r > 0.5) {
			renk = vec3(1.0, 0.88, 0.70);
			a = arka ? a : 0.7;
		}
		c = vec4(renk, a);
	}
	COLOR = c * ton;
}
