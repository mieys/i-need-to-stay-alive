shader_type canvas_item;
render_mode blend_premul_alpha;

uniform vec2 region_pos = vec2(0.0);
uniform vec2 cell = vec2(48.0);
uniform float form_t = 10.0;
uniform int crack = 0;
uniform float flash = 0.0;
uniform float shine = -100.0;
uniform float glow = 0.55;
uniform float glow_core = 0.22;
uniform float breath_speed = 5.0;

const vec3 EDGE = vec3(255.0, 168.0, 220.0) / 255.0;
const vec3 FACE = vec3(255.0, 150.0, 212.0) / 255.0;
const vec3 SHADE = vec3(228.0, 92.0, 172.0) / 255.0;
const vec3 DEEP = vec3(186.0, 46.0, 132.0) / 255.0;
const vec3 SPARK = vec3(255.0, 244.0, 251.0) / 255.0;
const vec3 GEM = vec3(255.0, 60.0, 168.0) / 255.0;
const float AIR = 0.30;

varying vec4 v_mod;

void vertex() {
	v_mod = COLOR;
}

float reveal(int p) {
	float o = 0.0;
	if (p == 2) o = 0.10;
	else if (p == 3) o = 0.18;
	else if (p == 4) o = 0.26;
	else if (p == 1) o = 0.36;
	return clamp((form_t - o) / 0.14, 0.0, 1.0);
}

vec4 armor(vec4 d, vec2 px) {
	vec2 q = px - region_pos;
	if (q.x < 0.0 || q.y < 0.0 || q.x >= cell.x || q.y >= cell.y) {
		return vec4(0.0);
	}
	int p = int(round(d.r * 255.0 / 40.0));
	if (p <= 0 || d.a <= 0.0) {
		return vec4(0.0);
	}
	float k = reveal(p);
	if (k <= 0.0 || d.a > k + 0.001) {
		return vec4(0.0);
	}
	int g = int(round(d.g * 255.0));
	int s = g / 20;
	vec4 c = vec4(EDGE, 0.92);
	if (s == 2) c = vec4(FACE, 0.55);
	else if (s == 3) c = vec4(SHADE, 0.50);
	else if (s == 4) c = vec4(DEEP, 0.72);
	else if (s == 5) c = vec4(SPARK, 0.90);
	else if (s == 6) c = vec4(GEM, 1.0);
	if (g - s * 20 >= 10) {
		c.a = min(1.0, c.a + AIR);
	}
	if (abs(q.x + q.y - shine) < 1.5) {
		c = vec4(mix(c.rgb, SPARK, 0.7), min(1.0, c.a + 0.3));
	}
	int cl = int(round(d.b * 255.0 / 100.0));
	if (cl > 0 && crack >= cl) {
		c = p == 1 ? vec4(DEEP * 0.6, 0.95) : vec4(0.0);
	}
	if (k < 1.0 && d.a > k - 0.12) {
		c = vec4(SPARK, 1.0);
	}
	if (flash > 0.0 && c.a > 0.0) {
		c = vec4(mix(c.rgb, vec3(1.0), 0.8 * flash), min(1.0, c.a + 0.35 * flash));
	}
	return c;
}

void fragment() {
	vec2 px = floor(UV / TEXTURE_PIXEL_SIZE);
	vec4 f = armor(texture(TEXTURE, (px + 0.5) * TEXTURE_PIXEL_SIZE), px);
	vec3 halo = vec3(0.0);
	if (glow > 0.0) {
		for (int i = 0; i < 8; i++) {
			float ang = float(i) * 0.785398;
			vec2 dir = vec2(cos(ang), sin(ang));
			vec2 pa = px + floor(dir * 2.0 + 0.5);
			vec2 pb = px + floor(dir * 4.0 + 0.5);
			vec4 a = armor(texture(TEXTURE, (pa + 0.5) * TEXTURE_PIXEL_SIZE), pa);
			vec4 b = armor(texture(TEXTURE, (pb + 0.5) * TEXTURE_PIXEL_SIZE), pb);
			halo += a.rgb * a.a * 0.09 + b.rgb * b.a * 0.035;
		}
		halo *= glow * (0.85 + 0.15 * sin(TIME * breath_speed));
	}
	f.rgb *= v_mod.rgb;
	f.a *= v_mod.a;
	halo *= v_mod.rgb * v_mod.a;
	COLOR = vec4(f.rgb * f.a + halo * (1.0 - f.a * (1.0 - glow_core)), f.a);
}
