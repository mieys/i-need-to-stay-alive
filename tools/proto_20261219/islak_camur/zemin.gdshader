shader_type canvas_item;
#include "res://shaders/harita_renk.gdshaderinc"
#include "res://shaders/bataklik_zemin_desen.gdshaderinc"
#include "res://shaders/su_bulanik.gdshaderinc"
uniform vec4 su_rengi : source_color = vec4(0.169, 0.337, 0.255, 1.0);
uniform bool camur_dokulu = false;
uniform sampler2D camur_doku : source_color, filter_nearest, repeat_enable;

uniform float islak = 0.0;
uniform int islak_stil = 2;
uniform sampler2D islak_maske : filter_linear, repeat_disable;

varying vec2 world_pos;

float ic_halka(vec2 px, float t) {
	float h = 0.0;
	vec2 ci = floor(px / 22.0);
	float r = bz_hash(ci + vec2(3.3, 8.2));
	float c = t * 0.55 + r * 9.0;
	float f = fract(c);
	float k = floor(c);
	if (bz_hash(ci + vec2(k, 1.7)) < 0.5) {
		vec2 o = ci * 22.0 + 7.0 + floor(vec2(bz_hash(ci + vec2(k, 5.1)), bz_hash(ci + vec2(2.9, k))) * 8.0);
		vec2 d = px - o;
		float rx = 1.0 + f * 6.0;
		float e = length(vec2(d.x, d.y / 0.5)) - rx;
		if (abs(e) < 0.75) { h = (1.0 - f) * 0.55; }
	}
	return h;
}

vec3 ic_islak(vec3 c, vec2 px, float t) {
	float v = texture(islak_maske, (px + 0.5) / (2.0 * vec2(textureSize(islak_maske, 0)))).r;
	float n = bz_fbm(px * 0.045);
	vec3 nem = c * mix(vec3(1.0), vec3(0.72, 0.74, 0.80), islak);
	if (islak_stil == 0) {
		float g = bz_vnoise(vec2(px.x * 0.09 + t * 0.15, px.y * 0.28));
		float a = step(0.74, g) * step(0.02, v);
		return mix(nem, vec3(0.62, 0.66, 0.56), a * 0.35 * islak);
	}
	float s = v > 0.0 ? v + (n - 0.5) * 0.5 - (1.0 - islak * 1.3) : -1.0;
	if (s < 0.0 || islak <= 0.0 || v < 0.06) { return nem; }
	vec3 su = islak_stil == 1 ? su_bulanik(su_rengi.rgb, px, t) : mix(c * 0.62, vec3(0.235, 0.255, 0.170), 0.62);
	if (islak_stil == 2) {
		su = mix(su, su * 0.86, step(0.45, s));
		float g = bz_vnoise(vec2(px.x * 0.05 + t * 0.12, px.y * 0.35));
		su = mix(su, vec3(0.50, 0.55, 0.42), step(0.80, g) * 0.28);
	}
	if (s < 0.07) { su = islak_stil == 1 ? mix(su, vec3(0.561, 0.663, 0.522), 0.35) : mix(su, vec3(0.56, 0.58, 0.42), 0.45); }
	return mix(su, vec3(0.66, 0.72, 0.60), ic_halka(px, t));
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec2 px = floor(world_pos);
	vec3 rgb = tex.rgb;
	if (bulanik) {
		rgb = su_bulanik_karo(rgb, su_rengi.rgb, px, TIME);
	}
	float mc = bz_cim_maske(tex.rgb);
	if (mc > 0.0) {
		rgb = mix(rgb, bz_cimen(tex.rgb, px), mc);
	}
	float mm = bz_camur_maske(tex.rgb);
	if (mm > 0.0) {
		vec3 cm = camur_dokulu ? texture(camur_doku, (px + 0.5) / vec2(textureSize(camur_doku, 0))).rgb : bz_camur(tex.rgb, px);
		if (islak > 0.0) { cm = ic_islak(cm, px, TIME); }
		rgb = mix(rgb, cm, mm);
	}
	COLOR = vec4(rgb, tex.a);
	if (COLOR.a > 0.0) { COLOR.rgb = harita_renk(COLOR.rgb); }
}
