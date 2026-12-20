shader_type canvas_item;
#include "res://shaders/harita_renk.gdshaderinc"
#include "res://shaders/su_bulanik.gdshaderinc"

uniform vec4 su_rengi : source_color = vec4(0.141, 0.404, 0.294, 1.0);
uniform vec4 parilti_rengi : source_color = vec4(0.537, 0.729, 0.569, 1.0);

float bs_hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

uniform sampler2D maske : filter_nearest, repeat_disable;
uniform sampler2D camur_maske : filter_linear, repeat_disable, hint_default_black;
uniform float camur_esik = 2.0;
uniform vec2 maske_boyut = vec2(1.0, 1.0);
uniform float maske_teksel = 2.0;
uniform vec2 ayak = vec2(0.0);
uniform float yari_genislik = 8.0;
uniform float derinlik = 4.0;
uniform vec4 halkalar = vec4(1.0, 0.0, 1.0, 0.0);
uniform float halka_maks = 9.0;
uniform float ortu_ust : hint_range(0.0, 1.0) = 0.5;
uniform float ortu_alt : hint_range(0.0, 1.0) = 0.9;
uniform float cizgi_alfa : hint_range(0.0, 1.0) = 0.85;
uniform float halka_alfa : hint_range(0.0, 1.0) = 0.8;

varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float halka(vec2 d, float faz, float guc) {
	if (guc <= 0.0 || faz >= 1.0) { return 0.0; }
	float rx = yari_genislik + 1.0 + faz * halka_maks;
	float ry = max(1.5, rx * 0.42);
	if (d.y < 0.0 && abs(d.x) < yari_genislik * 0.75) { return 0.0; }
	float e = length(vec2(d.x / rx, d.y / ry));
	float px_kalinlik = 0.75 / min(rx, ry * 1.6);
	if (abs(e - 1.0) > px_kalinlik) { return 0.0; }
	return guc * (1.0 - faz) * (1.0 - faz * 0.4);
}

void fragment() {
	vec4 modu = COLOR;
	vec2 px = floor(world_pos);
	float m = texture(maske, (px + 0.5) / (maske_teksel * maske_boyut)).r;
	if (m <= 0.0 && (camur_esik > 1.04 || texture(camur_maske, (px + 0.5) / (maske_teksel * maske_boyut)).r < camur_esik)) {
		discard;
	}
	vec3 su = bulanik ? su_bulanik(su_rengi.rgb, px, TIME) : su_rengi.rgb;
	float dx = px.x - ayak.x;
	float dy = px.y - ayak.y;
	float wy = dy + derinlik;
	vec4 c = vec4(0.0);
	if (wy >= 0.0 && dy <= 1.0 && abs(dx) <= yari_genislik) {
		float k = clamp(wy / max(derinlik, 1.0), 0.0, 1.0);
		c = vec4(su, mix(ortu_ust, ortu_alt, k));
	}
	if (wy == -1.0 && abs(dx) <= yari_genislik + 1.0) {
		float k = bs_hash12(vec2(dx, floor(TIME * 5.0)));
		if (k > 0.3) {
			float uc = abs(dx) > yari_genislik - 1.0 ? 0.55 : 1.0;
			c = vec4(mix(su, parilti_rengi.rgb, 0.8), cizgi_alfa * uc);
		}
	}
	vec2 d = vec2(dx, wy);
	float h = max(halka(d, halkalar.x, halkalar.y), halka(d, halkalar.z, halkalar.w));
	if (h > 0.0) {
		vec4 hc = vec4(mix(su, parilti_rengi.rgb, 0.75), halka_alfa * h);
		c = c.a > 0.0 ? vec4(mix(c.rgb, hc.rgb, hc.a), max(c.a, hc.a)) : hc;
	}
	if (c.a <= 0.0) {
		discard;
	}
	c.rgb = harita_renk(c.rgb);
	COLOR = c * modu;
}
