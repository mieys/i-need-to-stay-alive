shader_type canvas_item;
render_mode unshaded;
#include "res://tools/proto_20261116/gok_isik/gi_ortak.gdshaderinc"

// A - 3. TUR "GÖKTEN" (kullanıcı: "ışıkların kademe kademe olmasını istemiyorum ayrıca gökten gelen ışık gökten geliyormuş gibi görünmeli
// ortadan geliyormuş gibi görünüyorlar"). A'nın düzeni aynı (seyrek geniş çapraz huzmeler, gündüz sol üstten altın, gece sağ üstten gümüş,
// suda pırıltı); değişen:
//  - KADEMESİZ: huzme kesiti (dar parlak öz + geniş yumuşak hale, çan eğrileri), renk geçişi (kenar kehribar/koyu mavi -> öz krem/gümüş),
//    aşağı sönüş, nefes, nabız, gölge hepsi SÜREKLİ. Dither de yok: her dünya pikseli tek değer, 8 bit renk adımı göze görünmez.
//  - GÖKTEN: huzmeler sonsuz uzun şeritler (havada, paralaks 0,35-0,4; uçları yok, A'daki gibi ekranın ortasında başlayan parça yok).
//    Parlaklık EKRANIN ÜST KENARINDA en güçlü, aşağı doğru söner; her huzme ekran boyunun %70-150'sine kadar iner (uzunlar suya ulaşır,
//    pırıltı orada). Hepsi üst kenardan girer.
// Bayraklar: G1 sade; G2 = + toz zerreleri (yumuşak belirip söner) + tepeden aşağı süzülen ışık nabzı; G3 = + huzme dışı hafif serin gölge.

uniform bool zerre = false;
uniform bool nabiz = false;
uniform bool golge = false;
uniform float ekran_ust_y = 0.0; // sönüşün ölçüldüğü "ekran"ın üst kenarı (dünya y) ve boyu; boy 0 ise görünen alan (dunya_sol_ust / dunya_boyut)
uniform float ekran_boy_y = 0.0;

const vec3 G_KENAR = vec3(1.0, 0.66, 0.34);
const vec3 G_OZ = vec3(0.953, 0.902, 0.8);
const vec3 G_SICAK = vec3(1.07, 1.01, 0.93);
const float G_GUC = 0.24;
const vec3 N_KENAR = vec3(0.34, 0.44, 0.8);
const vec3 N_OZ = vec3(0.84, 0.88, 0.95);
const vec3 N_SICAK = vec3(1.0, 1.02, 1.06);
const float N_GUC = 0.17;
const vec3 PIR_GUN_KOL = vec3(1.0, 0.8, 0.46);
const vec3 PIR_GECE_OZ = vec3(0.86, 0.88, 0.92);
const vec3 PIR_GECE_KOL = vec3(0.6, 0.7, 0.95);

// x = güç 0..1 (kesit x üstten sönüş x nefes), y = öz payı (renk için), z = nabız katkısı
vec3 huzmeler(vec2 px, float sy, vec2 yon, float W, float yog, vec2 hw, vec2 erisim, vec2 nefes, float paralaks, float tohum) {
	vec2 q = px - floor(kamera * paralaks);
	vec2 dik = vec2(yon.y, -yon.x);
	float u = dot(q, dik);
	float v = dot(q, yon);
	float ci = floor(u / W);
	vec3 r = vec3(0.0);
	for (int k = -1; k <= 1; k++) {
		float c = ci + float(k);
		if (gi_hash(vec2(c, tohum)) > yog) {
			continue;
		}
		float sal = 3.0 * sin(zaman * 6.2832 / (10.0 + 6.0 * gi_hash(vec2(c, tohum + 8.0))) + 6.2832 * gi_hash(vec2(c, tohum + 9.0)));
		float uc = (c + 0.15 + 0.7 * gi_hash(vec2(c, tohum + 1.0))) * W + sal;
		float w = mix(hw.x, hw.y, gi_hash(vec2(c, tohum + 2.0))) * (1.0 + 0.12 * sin(v * 0.017 + c * 1.7));
		float x = abs(u - uc) / w;
		if (x >= 1.9) {
			continue;
		}
		float oz = x < 1.0 ? (1.0 - x * x) * (1.0 - x * x) : 0.0;
		float xh = x / 1.9;
		float hale = (1.0 - xh * xh) * (1.0 - xh * xh);
		float kesit = 0.62 * oz + 0.38 * hale;
		float er = mix(erisim.x, erisim.y, gi_hash(vec2(c, tohum + 3.0)));
		float dus = 1.0 - smoothstep(er * 0.2, er, sy);
		if (dus <= 0.0) {
			continue;
		}
		float per = mix(nefes.x, nefes.y, gi_hash(vec2(c, tohum + 5.0)));
		float b = 0.72 + 0.28 * sin(zaman * 6.2832 / per + 6.2832 * gi_hash(vec2(c, tohum + 6.0)));
		float I = kesit * dus * b * mix(0.78, 1.0, gi_hash(vec2(c, tohum + 7.0)));
		if (I > r.x) {
			r.x = I;
			r.y = oz;
		}
		if (nabiz) {
			// tepeden aşağı süzülen yumuşak ışık (ekran boyu / sn 0,1; ~15 sn'de bir, her huzme kendi fazında)
			float donem = 1.5;
			float py = mod(zaman * 0.1 + gi_hash(vec2(c, tohum + 10.0)) * donem, donem) - 0.15;
			float nd = (sy - py) / 0.07;
			r.z = max(r.z, 0.3 * exp(-nd * nd) * kesit * dus);
		}
	}
	return r;
}

// Yatay pırıltı + tepe anında dikey kol (✦). 0 yok, 1 kol, 2 öz. boy = en uzun yarı boy.
float piril(vec2 px, float yog, float t, float tohum, float boy) {
	vec2 hc = vec2(10.0, 5.0);
	vec2 base = floor(px / hc);
	float sonuc = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 cell = base + vec2(float(i), float(j));
			if (gi_hash(cell + vec2(0.37 + tohum, 1.91)) >= yog) {
				continue;
			}
			float per = 1.6 + 1.4 * gi_hash(cell + vec2(3.1, 0.7 + tohum));
			float dongu = t / per + gi_hash(cell + vec2(5.3 + tohum, 2.2)) * 7.0;
			float faz = fract(dongu);
			if (faz >= 0.5) {
				continue;
			}
			float k = floor(dongu);
			vec2 h = gi_hash2(cell + vec2(k * 1.37 + tohum, k * 2.71));
			vec2 c = floor(cell * hc + h * hc);
			float hl = floor(boy * sin(faz * 2.0 * 3.14159) + 0.5);
			if (hl < 1.0) {
				continue;
			}
			vec2 d = px - c;
			if (d.y == 0.0 && abs(d.x) <= hl - 1.0) {
				sonuc = max(sonuc, (abs(d.x) < 0.5 && hl >= 2.0) ? 2.0 : 1.0);
			} else if (hl >= boy && d.x == 0.0 && abs(d.y) == 1.0) {
				sonuc = max(sonuc, 1.0);
			}
		}
	}
	return sonuc;
}

// Toz zerresi: 2x2 öz (+ %30'unda 1 px kollar), huzme boyunca yavaşça aşağı süzülür, hafif salınır, YUMUŞAKÇA belirip söner.
// Dönüş: 0 yok, 1 kol, 2 öz; o_a = alfa (0..1).
float zerreler(vec2 px, vec2 yon, float paralaks, float yog, float t, float tohum, out float o_a) {
	vec2 q = px - floor(kamera * paralaks);
	vec2 dik = vec2(yon.y, -yon.x);
	vec2 hc = vec2(40.0);
	vec2 base = floor(q / hc);
	float s = 0.0;
	o_a = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 cell = base + vec2(float(i), float(j));
			if (gi_hash(cell + vec2(tohum, 21.3)) >= yog) {
				continue;
			}
			float T = 4.0 + 3.0 * gi_hash(cell + vec2(tohum, 22.7));
			float dongu = t / T + gi_hash(cell + vec2(tohum, 23.9));
			float f = fract(dongu);
			float k = floor(dongu);
			float hiz = 5.0 + 4.0 * gi_hash(cell + vec2(k, tohum + 24.1));
			vec2 dog = cell * hc + gi_hash2(cell + vec2(k * 2.3, tohum + 25.5)) * hc - yon * hiz * T * 0.4;
			float yas = f * T;
			vec2 m = floor(dog + yon * hiz * yas + dik * 1.5 * sin(yas * 2.1 + k));
			float a = smoothstep(0.0, 0.2, f) * (1.0 - smoothstep(0.75, 1.0, f));
			if (a <= 0.0) {
				continue;
			}
			vec2 d = q - m;
			bool oz = d.x >= 0.0 && d.x <= 1.0 && d.y >= 0.0 && d.y <= 1.0;
			bool buyuk = gi_hash(cell + vec2(k, tohum + 26.6)) < 0.3;
			bool kol = buyuk && (((d.x == -1.0 || d.x == 2.0) && d.y >= 0.0 && d.y <= 1.0) || ((d.y == -1.0 || d.y == 2.0) && d.x >= 0.0 && d.x <= 1.0));
			if (oz && s < 2.0) {
				s = 2.0;
				o_a = a;
			} else if (kol && s < 1.0) {
				s = 1.0;
				o_a = a;
			}
		}
	}
	return s;
}

void fragment() {
	vec2 px = floor(dunya_sol_ust + SCREEN_UV * dunya_boyut);
	vec3 c = texture(ekran, SCREEN_UV).rgb;
	vec3 col = c;
	bool su = gi_su(px, c);
	float ust = ekran_boy_y > 0.0 ? ekran_ust_y : dunya_sol_ust.y;
	float boy = ekran_boy_y > 0.0 ? ekran_boy_y : dunya_boyut.y;
	float sy = (px.y + 0.5 - ust) / boy;
	float gun = 1.0 - karanlik;
	for (int g = 0; g < 2; g++) {
		bool gece = g == 1;
		float k = gece ? karanlik : gun;
		if (k <= 0.0) {
			continue;
		}
		vec2 yon = gece ? normalize(vec2(-0.25, 1.0)) : normalize(vec2(0.45, 1.0));
		vec3 h = gece
			? huzmeler(px, sy, yon, 140.0, 0.55, vec2(8.0, 16.0), vec2(0.65, 1.4), vec2(14.0, 22.0), 0.4, 23.0)
			: huzmeler(px, sy, yon, 128.0, 0.55, vec2(16.0, 34.0), vec2(0.7, 1.5), vec2(9.0, 15.0), 0.35, 11.0);
		float I = min(h.x + h.z, 1.0);
		vec3 yeni = col;
		if (golge) {
			// huzme dışı hafif serin gölge, huzmeye yaklaştıkça yumuşakça kalkar
			vec3 gg = gece ? vec3(0.94, 0.95, 0.98) : vec3(0.92, 0.94, 0.99);
			yeni *= mix(gg, vec3(1.0), smoothstep(0.0, 0.3, I));
		}
		vec3 renk = mix(gece ? N_KENAR : G_KENAR, gece ? N_OZ : G_OZ, smoothstep(0.15, 0.85, h.y));
		float a = I * (gece ? N_GUC : G_GUC) * (golge ? 1.15 : 1.0);
		vec3 carp = mix(vec3(1.0), gece ? N_SICAK : G_SICAK, min(a * 2.5, 1.0));
		yeni = min(yeni * carp + renk * a * (1.0 - yeni * 0.55), max(yeni, KREM));
		col = mix(col, yeni, k);
		if (su) {
			float yog = mix(0.025, 0.46, smoothstep(0.06, 0.55, I));
			float p = piril(px, gece ? yog * 0.85 : yog, gece ? zaman * 0.8 : zaman, gece ? 4.0 : 0.0, I > 0.45 ? 5.0 : 4.0);
			if (p > 1.5) {
				col = mix(col, gece ? PIR_GECE_OZ : KREM, (gece ? 0.88 : 0.95) * k);
			} else if (p > 0.5) {
				col = mix(col, gece ? PIR_GECE_KOL : PIR_GUN_KOL, (gece ? 0.62 : 0.72) * k);
			}
		}
		if (zerre && I > 0.12) {
			float za;
			float z = zerreler(px, yon, gece ? 0.4 : 0.35, gece ? 0.38 : 0.55, zaman, gece ? 9.0 : 0.0, za);
			float zk = za * smoothstep(0.12, 0.4, I) * k;
			if (z > 1.5) {
				col = mix(col, gece ? PIR_GECE_OZ : KREM, 0.8 * zk);
			} else if (z > 0.5) {
				col = mix(col, gece ? PIR_GECE_KOL : PIR_GUN_KOL, 0.4 * zk);
			}
		}
	}
	COLOR = vec4(col, 1.0);
}
