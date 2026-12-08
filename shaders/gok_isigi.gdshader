shader_type canvas_item;
render_mode unshaded;

uniform sampler2D ekran : hint_screen_texture, filter_nearest;
uniform vec2 dunya_sol_ust = vec2(0.0);
uniform vec2 dunya_boyut = vec2(960.0, 540.0);
uniform vec2 kamera = vec2(0.0);
uniform float zaman = 0.0;
uniform float karanlik = 0.0;
uniform float guc = 1.0;
uniform sampler2D su_mesafe : hint_default_black, filter_linear, repeat_disable;
uniform vec2 doku_origin = vec2(-576.0, -384.0);
uniform vec2 doku_size = vec2(5248.0, 4864.0);

const vec3 KREM = vec3(0.953, 0.902, 0.8);
const vec3 G_KENAR = vec3(1.0, 0.66, 0.34);
const vec3 G_SICAK = vec3(1.07, 1.01, 0.93);
const float G_GUC = 0.15;
const vec3 N_KENAR = vec3(0.34, 0.44, 0.8);
const vec3 N_OZ = vec3(0.84, 0.88, 0.95);
const vec3 N_SICAK = vec3(1.0, 1.02, 1.06);
const float N_GUC = 0.11;
const float HALE = 2.2;
const vec3 PIR_GUN_KOL = vec3(1.0, 0.8, 0.46);
const vec3 PIR_GECE_OZ = vec3(0.86, 0.88, 0.92);
const vec3 PIR_GECE_KOL = vec3(0.6, 0.7, 0.95);
const vec2 KAYNAK = vec2(0.95, -0.4);
const float ACI0 = 0.02;
const float ACI1 = 1.1;
const vec2 ZERRE_YON = vec2(-0.52, 0.85);

float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec2 hash2(vec2 p) {
	return vec2(hash(p), hash(p + vec2(17.3, 5.9)));
}

float kiyi(vec2 px) {
	return texture(su_mesafe, (px + 0.5 - doku_origin) / doku_size).r * 64.0 - 1.0;
}

bool mavi(vec3 c) {
	return c.b > c.g + mix(0.03, 0.05, karanlik) && c.b > c.r + mix(0.1, 0.12, karanlik);
}

float donem_deger(float c, float d, float tohum, float k) {
	return hash(vec2(c * 1.37 + d * 7.31, tohum + k));
}

vec3 yelpaze(vec2 q, float sy, float hucre, float yog, vec2 hw, vec2 erisim, vec2 nefes, vec2 donem, float tohum) {
	float H = dunya_boyut.y;
	vec2 d = q - KAYNAK * dunya_boyut;
	float r = length(d);
	float a = atan(-d.x, d.y);
	float n = ceil((ACI1 - ACI0) / hucre);
	float ci = floor((a - ACI0) / hucre);
	vec3 res = vec3(0.0);
	for (int k = -3; k <= 3; k++) {
		float c = ci + float(k);
		if (c < 0.0 || c >= n) {
			continue;
		}
		float T = mix(donem.x, donem.y, hash(vec2(c, tohum + 11.0)));
		float tt = zaman / T + hash(vec2(c, tohum + 12.0)) * 4.0;
		float d0 = floor(tt);
		float d1 = d0 + 1.0;
		float s = smoothstep(0.35, 1.0, fract(tt));
		float g0 = donem_deger(c, d0, tohum, 13.0) < yog ? mix(0.55, 1.0, donem_deger(c, d0, tohum, 14.0)) : 0.0;
		float g1 = donem_deger(c, d1, tohum, 13.0) < yog ? mix(0.55, 1.0, donem_deger(c, d1, tohum, 14.0)) : 0.0;
		float guc_s = mix(g0, g1, s);
		if (guc_s <= 0.001) {
			continue;
		}
		float sal = 0.004 * sin(zaman * 6.2832 / (18.0 + 8.0 * hash(vec2(c, tohum + 8.0))) + 6.2832 * hash(vec2(c, tohum + 9.0)));
		float yer = mix(donem_deger(c, d0, tohum, 15.0), donem_deger(c, d1, tohum, 15.0), s);
		float ac = ACI0 + (c + 0.3 + 0.4 * yer) * hucre + sal;
		float gen = mix(donem_deger(c, d0, tohum, 16.0), donem_deger(c, d1, tohum, 16.0), s);
		float w = mix(hw.x, hw.y, gen) * (1.0 + 0.12 * sin(r * 0.017 + c * 1.7)) * (0.85 + 0.25 * clamp(r / H, 0.0, 1.6));
		float x = r * abs(sin(a - ac)) / w;
		if (x >= HALE) {
			continue;
		}
		float oz = x < 1.0 ? (1.0 - x * x) * (1.0 - x * x) : 0.0;
		float xh = x / HALE;
		float hale = (1.0 - xh * xh) * (1.0 - xh * xh);
		float kesit = 0.5 * oz + 0.5 * hale;
		float er = mix(erisim.x, erisim.y, mix(donem_deger(c, d0, tohum, 17.0), donem_deger(c, d1, tohum, 17.0), s));
		float dus = 1.0 - smoothstep(er * 0.2, er, sy);
		if (dus <= 0.0) {
			continue;
		}
		float uc = smoothstep(ACI0 - 0.02, ACI0 + 0.08, ac) * (1.0 - smoothstep(ACI1 - 0.08, ACI1 + 0.02, ac));
		float per = mix(nefes.x, nefes.y, hash(vec2(c, tohum + 5.0)));
		float b = 0.85 + 0.15 * sin(zaman * 6.2832 / per + 6.2832 * hash(vec2(c, tohum + 6.0)));
		float I = kesit * dus * b * guc_s * uc;
		if (I > res.x) {
			res.x = I;
			res.y = oz;
		}
		float py = mod(zaman * 0.045 + hash(vec2(c, tohum + 10.0)) * 2.4, 2.4) - 0.2;
		float nd = (sy - py) / 0.1;
		res.z = max(res.z, 0.18 * exp(-nd * nd) * kesit * dus * guc_s * uc);
	}
	return res;
}

float piril(vec2 px, float yog, float t, float tohum, float boy) {
	vec2 hc = vec2(10.0, 5.0);
	vec2 base = floor(px / hc);
	float sonuc = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 cell = base + vec2(float(i), float(j));
			if (hash(cell + vec2(0.37 + tohum, 1.91)) >= yog) {
				continue;
			}
			float per = 1.6 + 1.4 * hash(cell + vec2(3.1, 0.7 + tohum));
			float dongu = t / per + hash(cell + vec2(5.3 + tohum, 2.2)) * 7.0;
			float faz = fract(dongu);
			if (faz >= 0.5) {
				continue;
			}
			float k = floor(dongu);
			vec2 c = floor(cell * hc + hash2(cell + vec2(k * 1.37 + tohum, k * 2.71)) * hc);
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

float zerreler(vec2 px, float yog, float t, float tohum, out float o_a) {
	vec2 q = px - floor(kamera * 0.35);
	vec2 yon = ZERRE_YON;
	vec2 dik = vec2(yon.y, -yon.x);
	vec2 hc = vec2(40.0);
	vec2 base = floor(q / hc);
	float s = 0.0;
	o_a = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 cell = base + vec2(float(i), float(j));
			if (hash(cell + vec2(tohum, 21.3)) >= yog) {
				continue;
			}
			float T = 6.0 + 3.0 * hash(cell + vec2(tohum, 22.7));
			float dongu = t / T + hash(cell + vec2(tohum, 23.9));
			float f = fract(dongu);
			float k = floor(dongu);
			float hiz = 3.0 + 2.5 * hash(cell + vec2(k, tohum + 24.1));
			vec2 dog = cell * hc + hash2(cell + vec2(k * 2.3, tohum + 25.5)) * hc - yon * hiz * T * 0.4;
			float yas = f * T;
			vec2 m = floor(dog + yon * hiz * yas + dik * 1.5 * sin(yas * 1.3 + k));
			float a = smoothstep(0.0, 0.2, f) * (1.0 - smoothstep(0.75, 1.0, f));
			if (a <= 0.0) {
				continue;
			}
			vec2 d = q - m;
			bool oz = d.x >= 0.0 && d.x <= 1.0 && d.y >= 0.0 && d.y <= 1.0;
			bool buyuk = hash(cell + vec2(k, tohum + 26.6)) < 0.3;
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
	vec3 c = texture(ekran, SCREEN_UV).rgb;
	vec3 col = c;
	if (guc > 0.0) {
		vec2 px = floor(dunya_sol_ust + SCREEN_UV * dunya_boyut);
		vec2 q = px - floor(dunya_sol_ust);
		float sy = (q.y + 0.5) / dunya_boyut.y;
		bool su = kiyi(px) > 0.5 && mavi(c);
		for (int g = 0; g < 2; g++) {
			bool gece = g == 1;
			float k = (gece ? karanlik : 1.0 - karanlik) * guc;
			if (k <= 0.0) {
				continue;
			}
			vec3 h = gece
				? yelpaze(q, sy, 0.17, 0.7, vec2(8.0, 16.0), vec2(0.5, 1.45), vec2(20.0, 32.0), vec2(90.0, 160.0), 23.0)
				: yelpaze(q, sy, 0.15, 0.75, vec2(14.0, 36.0), vec2(0.55, 1.55), vec2(18.0, 28.0), vec2(70.0, 130.0), 11.0);
			float gok = 0.84 + 0.16 * sin(zaman * 6.2832 / (gece ? 190.0 : 150.0) + (gece ? 2.1 : 0.0)) * cos(zaman * 6.2832 / 290.0);
			float I = min(h.x + h.z, 1.0) * gok;
			if (I > 0.0) {
				vec3 renk = mix(gece ? N_KENAR : G_KENAR, gece ? N_OZ : KREM, smoothstep(0.15, 0.85, h.y));
				float a = I * (gece ? N_GUC : G_GUC);
				vec3 carp = mix(vec3(1.0), gece ? N_SICAK : G_SICAK, min(a * 2.0, 1.0));
				vec3 yeni = min(col * carp + renk * a * (1.0 - col * 0.55), max(col, KREM));
				col = mix(col, yeni, k);
			}
			if (su) {
				float yog = mix(0.02, 0.36, smoothstep(0.06, 0.55, I));
				float p = piril(px, gece ? yog * 0.85 : yog, gece ? zaman * 0.8 : zaman, gece ? 4.0 : 0.0, I > 0.45 ? 5.0 : 4.0);
				if (p > 1.5) {
					col = mix(col, gece ? PIR_GECE_OZ : KREM, (gece ? 0.88 : 0.95) * k);
				} else if (p > 0.5) {
					col = mix(col, gece ? PIR_GECE_KOL : PIR_GUN_KOL, (gece ? 0.62 : 0.72) * k);
				}
			}
			if (I > 0.12) {
				float za;
				float z = zerreler(px, gece ? 0.38 : 0.55, zaman, gece ? 9.0 : 0.0, za);
				float zk = za * smoothstep(0.12, 0.4, I) * k;
				if (z > 1.5) {
					col = mix(col, gece ? PIR_GECE_OZ : KREM, 0.6 * zk);
				} else if (z > 0.5) {
					col = mix(col, gece ? PIR_GECE_KOL : PIR_GUN_KOL, 0.3 * zk);
				}
			}
		}
	}
	COLOR = vec4(col, 1.0);
}
