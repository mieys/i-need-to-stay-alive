shader_type canvas_item;
#include "res://shaders/harita_renk.gdshaderinc"
#include "res://shaders/bataklik_zemin_desen.gdshaderinc"
#include "res://shaders/su_bulanik.gdshaderinc"
uniform vec4 su_rengi : source_color = vec4(0.169, 0.337, 0.255, 1.0);
uniform bool camur_dokulu = false;
uniform sampler2D camur_doku : source_color, filter_nearest, repeat_enable;

uniform float islak : hint_range(0.0, 1.0) = 0.0;
uniform float islak_yagmur : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D islak_maske : filter_linear, repeat_disable, hint_default_black;

varying vec2 world_pos;

float ic_halka(vec2 px, float t) {
	vec2 ci = floor(px / 22.0);
	float c = t * 0.55 + bz_hash(ci + vec2(3.3, 8.2)) * 9.0;
	float f = fract(c);
	float k = floor(c);
	if (bz_hash(ci + vec2(k, 1.7)) >= 0.5) { return 0.0; }
	vec2 o = ci * 22.0 + 7.0 + floor(vec2(bz_hash(ci + vec2(k, 5.1)), bz_hash(ci + vec2(2.9, k))) * 8.0);
	vec2 d = px - o;
	float e = length(vec2(d.x, d.y * 2.0)) - (1.0 + f * 6.0);
	return abs(e) < 0.75 ? (1.0 - f) * 0.55 : 0.0;
}

vec3 ic_islak(vec3 c, vec2 px, float t) {
	vec3 nem = c * mix(vec3(1.0), vec3(0.72, 0.74, 0.80), islak);
	float s = texture(islak_maske, (px + 0.5) / (2.0 * vec2(textureSize(islak_maske, 0)))).r - mix(1.05, 0.15, islak);
	if (s < 0.0) { return nem; }
	vec3 su = su_bulanik(su_rengi.rgb, px, t);
	if (s < 0.05) { su = mix(su, vec3(0.561, 0.663, 0.522), 0.3); }
	return mix(su, vec3(0.66, 0.72, 0.60), ic_halka(px, t) * islak_yagmur);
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
