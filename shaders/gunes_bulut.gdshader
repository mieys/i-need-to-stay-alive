shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

uniform int gecis = 0;
uniform sampler2D pisik : filter_nearest, repeat_disable;
uniform bool pisik_kullan = false;
uniform vec2 pisik_koken = vec2(0.0);
uniform vec2 pisik_boyut = vec2(1.0);
uniform bool gunes_hesapla = true;

uniform vec2 dunya_sol_ust = vec2(0.0);
uniform vec2 dunya_boyut = vec2(960.0, 540.0);
uniform vec2 kamera = vec2(0.0);
uniform float zaman = 0.0;

uniform vec2 bulut_ofset = vec2(0.0);
uniform float bulut_guc : hint_range(0.0, 0.4) = 0.15;
uniform float bulut_kaplama : hint_range(0.0, 1.0) = 0.4;
uniform float bulut_olcegi : hint_range(0.0002, 0.005) = 0.0018;
uniform float bulut_yumusaklik : hint_range(0.02, 0.4) = 0.1;

uniform float gunes_guc : hint_range(0.0, 0.5) = 0.16;
uniform vec3 gunes_renk : source_color = vec3(1.0, 0.91, 0.62);
uniform vec2 isik_yonu = vec2(-0.55, 0.835);
uniform float huzme_genisligi : hint_range(4.0, 80.0) = 26.0;
uniform float huzme_boyu : hint_range(40.0, 1200.0) = 420.0;
uniform float paralaks : hint_range(0.0, 1.0) = 0.5;
uniform float yon_egimi : hint_range(0.0, 1.0) = 0.45;
uniform float sicaklik : hint_range(0.0, 0.3) = 0.05;
uniform float parlaklik_esigi : hint_range(0.1, 1.0) = 0.45;
uniform float parlaklik_tavani : hint_range(0.2, 1.5) = 0.7;
uniform float isin_basamak : hint_range(0.05, 0.5) = 0.2;
uniform float isin_dither : hint_range(0.0, 1.0) = 0.0;

const float BAYER4[16] = {
	0.0 / 16.0, 8.0 / 16.0, 2.0 / 16.0, 10.0 / 16.0,
	12.0 / 16.0, 4.0 / 16.0, 14.0 / 16.0, 6.0 / 16.0,
	3.0 / 16.0, 11.0 / 16.0, 1.0 / 16.0, 9.0 / 16.0,
	15.0 / 16.0, 7.0 / 16.0, 13.0 / 16.0, 5.0 / 16.0};

float piksel_basamak(float x, vec2 cell) {
	if (x <= 0.0001) {
		return 0.0;
	}
	float k = x / isin_basamak;
	float f = fract(k);
	float t = isin_dither > 0.001 ? clamp((f - 0.5) / isin_dither + 0.5, 0.0, 1.0) : step(0.5, f);
	ivec2 b = ivec2(mod(cell, 4.0));
	float esik = BAYER4[b.y * 4 + b.x] + 0.5 / 16.0;
	return (floor(k) + (t > esik ? 1.0 : 0.0)) * isin_basamak;
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	return vnoise(p) * 0.55 + vnoise(p * 2.03 + 17.1) * 0.30 + vnoise(p * 4.01 + 5.3) * 0.15;
}

float bulut(vec2 px) {
	vec2 cp = (px + bulut_ofset) * bulut_olcegi;
	vec2 warp = vec2(fbm(cp * 0.7 + zaman * 0.004), fbm(cp * 0.7 + vec2(9.2, 3.7) - zaman * 0.003)) - 0.5;
	float c = fbm(cp + warp * 0.9);
	float esik = 1.0 - bulut_kaplama;
	return smoothstep(esik - bulut_yumusaklik * 0.5, esik + bulut_yumusaklik, c);
}

float gunes_isigi(vec2 px, vec2 uv, float bulut_k) {
	vec2 sp = px - (px - kamera) * paralaks;
	vec2 dir = normalize(isik_yonu);
	vec2 perp = vec2(-dir.y, dir.x);
	float u = dot(sp, perp) / huzme_genisligi;
	float v = dot(sp, dir) / huzme_boyu;
	float n = vnoise(vec2(u, v * 0.35 + zaman * 0.05)) * 0.75 + vnoise(vec2(u * 2.6 + 11.0, v * 0.5 - zaman * 0.07)) * 0.25;
	float huzme = smoothstep(0.46, 0.8, n);
	huzme *= smoothstep(0.3, 0.6, vnoise(vec2(u * 0.5 + 5.0, v * 2.0)));
	huzme *= 0.25 + 0.75 * smoothstep(0.3, 0.58, fbm(sp * 0.0022 + vec2(3.0, 7.0)));
	float egim = mix(1.0 - yon_egimi, 1.0, clamp(uv.x * 0.7 + (1.0 - uv.y) * 0.5, 0.0, 1.0));
	float golge = 1.0 - bulut_k * 0.75;
	float gunes = piksel_basamak(huzme * egim * golge, floor(px)) + sicaklik * golge;
	if (gunes > parlaklik_esigi) {
		float fazla = gunes - parlaklik_esigi;
		gunes = parlaklik_esigi + fazla / (1.0 + fazla / max(parlaklik_tavani - parlaklik_esigi, 0.001));
	}
	return gunes;
}

void fragment() {
	if (gecis == 2) {
		vec2 px = pisik_koken + floor(UV * pisik_boyut) + 0.5;
		vec2 uv = (px - dunya_sol_ust) / dunya_boyut;
		float bk = bulut(px);
		float g = gunes_hesapla ? gunes_isigi(px, uv, bk) : 0.0;
		COLOR = vec4(clamp(g, 0.0, 1.0), bk, 0.0, 1.0);
	} else {
		vec2 world = dunya_sol_ust + SCREEN_UV * dunya_boyut;
		vec2 px = floor(world) + 0.5;
		float bk;
		float g = 0.0;
		if (pisik_kullan) {
			vec4 t = texelFetch(pisik, ivec2(px - pisik_koken), 0);
			bk = t.g;
			g = t.r;
		} else {
			vec2 uv = (px - dunya_sol_ust) / dunya_boyut;
			bk = bulut(px);
			if (gecis == 1) {
				g = gunes_isigi(px, uv, bk);
			}
		}
		if (gecis == 0) {
			COLOR = vec4(0.0, 0.0, 0.0, bk * bulut_guc);
		} else {
			COLOR = vec4(gunes_renk * g * gunes_guc, 0.0);
		}
	}
}
