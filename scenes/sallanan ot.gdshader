shader_type canvas_item;
#include "res://shaders/harita_renk.gdshaderinc"

uniform float strength : hint_range(0.0, 6.0) = 1.35;
uniform float salinim_hizi : hint_range(0.0, 8.0) = 1.7;
uniform float dalga_olcegi : hint_range(0.0, 0.2) = 0.035;
uniform float egri_ussu : hint_range(0.5, 4.0) = 1.6;

uniform float plant_grid_size : hint_range(4.0, 64.0) = 56.795;
uniform float hue_shift_amount : hint_range(0.0, 0.2) = 0.064;
uniform float sat_shift_amount : hint_range(0.0, 0.5) = 0.15;
uniform float val_shift_amount : hint_range(0.0, 0.5) = 0.0;

uniform float karo_hucre = 18.0;
uniform float karo_dolgu = 1.0;

uniform sampler2D veri : filter_nearest;
uniform sampler2D komsu_veri : filter_nearest;
uniform bool veri_var = false;
uniform vec2 veri_baslangic = vec2(0.0);
uniform vec2 veri_boyut = vec2(1.0);
uniform vec2 hucre_ofset = vec2(-2.0, 21.0);
uniform sampler2D egilme_veri : filter_nearest;

uniform bool on_katman = false;
uniform int karakter_sayisi = 0;
uniform vec4 karakterler[8];

varying vec2 world_pos;
varying float v_plant_color_id;

float hash_eski(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453123);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	v_plant_color_id = hash_eski(floor(world_pos / plant_grid_size) + vec2(55.3, 114.7));
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv2rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

void fragment() {
	vec2 a = UV / TEXTURE_PIXEL_SIZE;
	vec2 karo = floor(a / karo_hucre) * karo_hucre + karo_dolgu;
	vec2 ac = a - karo;
	vec2 yerel = floor(ac);
	bool ayna = dFdx(UV.x) < 0.0;
	vec2 karo_dunya = floor(world_pos - vec2(ayna ? 16.0 - ac.x : ac.x, ac.y) + 0.5);

	float kok = 15.0;
	float boy = 13.0;
	float egilme = 0.0;
	float grup_faz = 0.0;
	bool sabit = false;
	ivec2 hucre_i = ivec2(-1);
	if (veri_var) {
		vec2 hucre = floor((karo_dunya - hucre_ofset) / 16.0 + 0.5) - veri_baslangic;
		if (hucre.x >= 0.0 && hucre.y >= 0.0 && hucre.x < veri_boyut.x && hucre.y < veri_boyut.y) {
			hucre_i = ivec2(hucre);
			vec4 v4 = texelFetch(veri, hucre_i, 0) * 255.0;
			vec2 v = v4.rg;
			if (v.y > 0.5) {
				kok = v.x;
				boy = v.y;
				grup_faz = v4.b;
				sabit = v4.a > 127.5;
			}
			egilme = sabit ? 0.0 : (texelFetch(egilme_veri, ivec2(hucre), 0).r * 255.0 - 128.0) / 16.0;
		}
	}
	float kok_dunya_y = karo_dunya.y + kok + 1.0;

	if (on_katman) {
		bool onde = false;
		for (int i = 0; i < 8; i++) {
			if (i >= karakter_sayisi) { break; }
			vec4 c = karakterler[i];
			if (kok_dunya_y > c.y && abs(world_pos.x - c.x) <= c.z && world_pos.y >= c.y - c.w && world_pos.y <= c.y + 1.0) {
				onde = true;
				break;
			}
		}
		if (!onde) { discard; }
	}

	bool grup = grup_faz > 0.5;
	float faz = grup ? fract(grup_faz * 0.6180339) : hash12(vec2(karo_dunya.x, kok_dunya_y));
	float h = kok + 1.0 - ac.y;
	float k = pow(clamp(h / max(boy, 1.0), 0.0, 1.0), egri_ussu);
	float t = TIME * salinim_hizi + faz * 6.2832 + (grup ? 0.0 : karo_dunya.x * dalga_olcegi);
	float sway = sabit ? 0.0 : strength * (sin(t) * 0.8 + sin(t * 2.3 + faz * 3.1) * 0.2) + egilme;
	float kaynak = ac.x - (ayna ? -sway * k : sway * k);
	float kaynak_x = floor(kaynak);
	vec2 doku = vec2(karo.x + kaynak_x, karo.y + yerel.y);
	if (kaynak < 0.0 || kaynak >= 16.0) {
		if (hucre_i.x < 0 || grup_faz < 0.5) { discard; }
		float sp = ayna ? 15.0 - kaynak_x : kaynak_x;
		bool sol = sp < 0.0;
		vec4 nb = texelFetch(komsu_veri, ivec2(hucre_i.x * 2 + (sol ? 0 : 1), hucre_i.y), 0) * 255.0;
		if (nb.a < 128.0) { discard; }
		float lsp = sol ? sp + 16.0 : sp - 16.0;
		float lax = nb.b > 128.0 ? 15.0 - lsp : lsp;
		doku = vec2(floor(nb.r + 0.5) * karo_hucre + karo_dolgu + lax, floor(nb.g + 0.5) * karo_hucre + karo_dolgu + yerel.y);
	}
	vec4 col = textureLod(TEXTURE, (doku + 0.5) * TEXTURE_PIXEL_SIZE, 0.0);
	if (col.a < 0.01) {
		discard;
	}
	if (col.a > 0.3 && !sabit) {
		vec3 hsv = rgb2hsv(col.rgb);
		hsv.x += (v_plant_color_id - 0.5) * 2.0 * hue_shift_amount;
		hsv.y += (fract(v_plant_color_id * 3.7) - 0.5) * 2.0 * sat_shift_amount;
		hsv.z += (fract(v_plant_color_id * 7.1) - 0.5) * 2.0 * val_shift_amount;
		hsv.y = clamp(hsv.y, 0.0, 1.0);
		hsv.z = clamp(hsv.z, 0.0, 1.0);
		col.rgb = hsv2rgb(hsv);
	}
	COLOR = col;
	if (COLOR.a > 0.0) { COLOR.rgb = harita_renk_bitki_d(COLOR.rgb, world_pos); }
}
