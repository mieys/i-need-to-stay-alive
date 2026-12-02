shader_type canvas_item;
render_mode unshaded;
#include "res://tools/proto_20261116/gok_isik/gi_ortak.gdshaderinc"

// A - 2. TUR (kullanıcı: "A güzel gibi ama daha iyi olabilirler"). Düzen A ile AYNI (seyrek geniş çapraz huzmeler, gündüz sol üstten altın,
// gece sağ üstten gümüş); değişen IŞIK VE CANLILIK (hafıza: kalite = sevilen şekle hale / ışık / canlılık eklemek):
//  - 4 düz kademe, renk içten dışa: krem öz -> açık altın -> altın -> kehribar hale (gece: soluk gümüş -> açık mavi -> mavi -> koyu mavi);
//    A'da tek renk 3 alfayla ekleniyordu. Işık yine EKLENİR (A'nın yumuşaklığı), içe doğru çok hafif sıcak çarpan.
//  - Gökten gelir: tepe ucu parlak, aşağı doğru söner; genişlik boyunca hafifçe şişip incelir (cetvel çizgisi gibi durmasın).
//  - Huzmeler 10-16 sn'de birkaç px yana salınır + nefes alır (her biri kendi fazında).
//  - Su: huzmenin kademesine göre yoğunlaşan pırıltı, iç kademelerde 9 px'e kadar uzar, tepe anında yatay çizgiye dikey kol eklenir (✦).
// Bayraklar (prototip sürümleri): A1 = yalnız yukarıdakiler; A2 = + toz zerreleri (az, 2x2, yavaş süzülür) + huzme boyunca tepeden yere
// süzülen ışık nabzı; A3 = + huzme dışı hafif serin gölge (orman ışığı kontrastı), huzmeler biraz güçlü.
// (konma = huzme havada, yere konduğu yerde ışık havuzu: denendi, kadrajda okunmadı, kapalı.)

uniform bool zerre = false;
uniform bool nabiz = false;
uniform bool konma = false; // denendi, kadrajda okunmadı - prototip sürümlerinde kapalı
uniform bool golge = false; // A3: huzme dışı hafif serin gölge (orman ışığı gibi kontrast), huzmeler parlar

// 4 kademe, dıştan içe: [hale, gövde, iç, öz]. Işık EKLENİR (A'daki yumuşak his), renk dıştan içe kehribar -> altın -> açık altın -> krem;
// içe doğru çok hafif sıcak çarpan. (İlk denemede yüzey ışığı çarpımla verilince çimen fosforlu limon yeşiline döndü - geri alındı.)
const vec3 G_RENK[4] = {vec3(1.0, 0.64, 0.32), vec3(1.0, 0.78, 0.44), vec3(1.0, 0.87, 0.62), vec3(0.953, 0.902, 0.8)};
const float G_ALFA[4] = {0.05, 0.095, 0.145, 0.21};
const vec3 G_SICAK = vec3(1.06, 1.01, 0.94);
// gece: koyu mavi -> mavi -> açık mavi -> soluk gümüş
const vec3 N_RENK[4] = {vec3(0.3, 0.4, 0.75), vec3(0.46, 0.58, 0.92), vec3(0.64, 0.74, 0.98), vec3(0.84, 0.88, 0.95)};
const float N_ALFA[4] = {0.04, 0.07, 0.1, 0.145};
const vec3 N_SICAK = vec3(1.0, 1.02, 1.05);

const vec3 PIR_GUN_KOL = vec3(1.0, 0.8, 0.46);
const vec3 PIR_GECE_OZ = vec3(0.86, 0.88, 0.92);
const vec3 PIR_GECE_KOL = vec3(0.6, 0.7, 0.95);

// Huzme alanı. Dönüş: x = huzme (havadaki) gücü 0..1, y = yere konma havuzu gücü 0..1 (yalnız konma), z = nabız katkısı.
vec3 huzme(vec2 px, vec2 yon, float W, float yog, vec2 hw, float P, vec2 L, vec2 nefes, float paralaks, float tohum) {
	vec2 cam = floor(kamera * paralaks);
	vec2 q = px - cam;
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
		float w = mix(hw.x, hw.y, gi_hash(vec2(c, tohum + 2.0)));
		float kay = gi_hash(vec2(c, tohum + 3.0)) * P;
		float seg = floor((v + kay) / P);
		float vl = (v + kay) - (seg + 0.5) * P;
		float len = mix(L.x, L.y, gi_hash(vec2(c + seg * 7.0, tohum + 4.0)));
		float per = mix(nefes.x, nefes.y, gi_hash(vec2(c, tohum + 5.0)));
		float b = 0.62 + 0.38 * sin(zaman * 6.2832 / per + 6.2832 * gi_hash(vec2(c + seg, tohum + 6.0)));
		float guc = mix(0.75, 1.0, gi_hash(vec2(c, tohum + 7.0)));
		// genişlik boyunca hafif şişip incelir (cetvel çizgisi gibi durmasın)
		float x = abs(u - uc) / (w * (1.0 + 0.16 * sin(vl * 0.017 + c * 1.7 + seg * 2.3)));
		if (konma) {
			// havuz: huzmenin alt ucunda, ekrana hizalı yatık elips (üstten bakışta yer basık), kenarı yavaş gürültüyle bozulur
			vec2 pc = uc * dik + ((seg + 0.5) * P - kay + 0.86 * len) * yon + cam;
			vec2 d = px - pc;
			float e = length(vec2(d.x / (w * 1.75), d.y / (w * 0.85))) * (0.88 + 0.24 * gi_vnoise(d * 0.08 + vec2(c * 3.1, seg * 1.7)));
			if (e < 1.0) {
				r.y = max(r.y, (1.0 - e * e) * b * guc);
			}
		}
		if (x >= 1.0) {
			continue;
		}
		float pv;
		if (konma) {
			// tepeden (hava) yere doğru güçlenir, havuzda biter
			pv = smoothstep(-len, 0.2 * len, vl) * (1.0 - smoothstep(0.7 * len, 0.9 * len, vl));
		} else {
			// gökten gelir: tepe ucu (vl < 0) daha parlak, aşağı doğru söner
			pv = (1.0 - smoothstep(len * 0.4, len, abs(vl))) * mix(1.0, 0.62, smoothstep(-len, len, vl));
		}
		if (pv <= 0.0) {
			continue;
		}
		float pu = 1.0 - x * x;
		float I = pu * pv * b * guc;
		if (nabiz) {
			// huzme boyunca tepeden yere süzülen yumuşak ışık nabzı (her huzme kendi fazında, ~13 sn'de bir)
			float yol = 2.0 * len + 160.0;
			float pp = -len + mod(zaman * 45.0 + gi_hash(vec2(c + seg, tohum + 10.0)) * yol, yol);
			float nd = abs(vl - pp);
			if (nd < 30.0) {
				r.z = max(r.z, 0.24 * (1.0 - nd / 30.0) * pu * pv);
			}
		}
		r.x = max(r.x, I);
	}
	return r;
}

// Yatay pırıltı + tepe anında dikey kol (✦). 0 yok, 1 kol, 2 öz. boy = en uzun yarı boy (4 -> 7 px, 5 -> 9 px).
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

// Toz zerresi: 2x2 öz (+ parlak olanlarda 1 px kollar), huzme boyunca yavaşça aşağı süzülür, hafif salınır, 3 basamakla belirip söner.
// Dönüş: 0 yok, 1 kol, 2 öz (alfa ayrıca o_a'da).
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
			float a = gi_basamak(min(f / 0.2, 1.0) * min((1.0 - f) / 0.25, 1.0), 3.0);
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

// kad: 0 yok, 1-4 kademe. guc_k: alfa çarpanı.
vec3 isikla(vec3 c, float kad, bool gece, float guc_k) {
	if (kad < 0.5) {
		return c;
	}
	int i = int(kad) - 1;
	vec3 renk = gece ? N_RENK[i] : G_RENK[i];
	float a = (gece ? N_ALFA[i] : G_ALFA[i]) * guc_k;
	vec3 carp = mix(vec3(1.0), gece ? N_SICAK : G_SICAK, kad / 4.0);
	vec3 r = c * carp + renk * a * (1.0 - c * 0.55);
	return min(r, max(c, KREM));
}

float kademe4(float v) {
	return v > 0.8 ? 4.0 : (v > 0.56 ? 3.0 : (v > 0.32 ? 2.0 : (v > 0.1 ? 1.0 : 0.0)));
}

void fragment() {
	vec2 px = floor(dunya_sol_ust + SCREEN_UV * dunya_boyut);
	vec3 c = texture(ekran, SCREEN_UV).rgb;
	vec3 col = c;
	bool su = gi_su(px, c);
	float gun = 1.0 - karanlik;
	for (int g = 0; g < 2; g++) {
		bool gece = g == 1;
		float k = gece ? karanlik : gun;
		if (k <= 0.0) {
			continue;
		}
		vec3 h = gece
			? huzme(px, normalize(vec2(-0.25, 1.0)), 140.0, 0.55, vec2(8.0, 16.0), 820.0, konma ? vec2(150.0, 230.0) : vec2(220.0, 340.0), vec2(14.0, 22.0), 0.4, 23.0)
			: huzme(px, normalize(vec2(0.45, 1.0)), 128.0, 0.55, vec2(16.0, 34.0), 760.0, konma ? vec2(140.0, 220.0) : vec2(200.0, 320.0), vec2(9.0, 15.0), 0.35, 11.0);
		float kad = kademe4(h.x + h.z);
		float kh = konma ? kademe4(h.y) : 0.0;
		vec3 yeni = col;
		if (golge && kad < 1.5) {
			// huzme dışı: hafif serin gölge (hale kademesinde yarısı) -> huzmeler parlar
			vec3 g = gece ? vec3(0.94, 0.95, 0.98) : vec3(0.92, 0.94, 0.99);
			yeni *= kad > 0.5 ? mix(vec3(1.0), g, 0.5) : g;
		}
		yeni = isikla(yeni, kad, gece, (konma ? 0.85 : 1.0) * (golge ? 1.15 : 1.0));
		if (konma) {
			// yere konduğu yerde ışık havuzu (havadaki huzmeden biraz güçlü)
			yeni = isikla(yeni, kh, gece, 1.1);
		}
		col = mix(col, yeni, k);
		if (su) {
			float kp = konma ? kh : kad;
			// (her iki satırda bir kırık çizgiden "ışık yolu" denendi: geniş huzmede düzenli nokta dokusu = parazit -> kaldırıldı)
			// huzmenin içinde pırıltı daha sık ve iç kademelerde daha UZUN (9 px'e kadar)
			float yog = kp > 3.5 ? 0.46 : (kp > 2.5 ? 0.38 : (kp > 1.5 ? 0.26 : (kp > 0.5 ? 0.12 : 0.025)));
			float p = piril(px, gece ? yog * 0.85 : yog, gece ? zaman * 0.8 : zaman, gece ? 4.0 : 0.0, kp > 2.5 ? 5.0 : 4.0);
			if (p > 1.5) {
				col = mix(col, gece ? PIR_GECE_OZ : KREM, (gece ? 0.88 : 0.95) * k);
			} else if (p > 0.5) {
				col = mix(col, gece ? PIR_GECE_KOL : PIR_GUN_KOL, (gece ? 0.62 : 0.72) * k);
			}
		}
		if (zerre && kad >= 1.5) {
			float za;
			float z = zerreler(px, gece ? normalize(vec2(-0.25, 1.0)) : normalize(vec2(0.45, 1.0)), gece ? 0.4 : 0.35, gece ? 0.38 : 0.55, zaman, gece ? 9.0 : 0.0, za);
			if (z > 1.5) {
				col = mix(col, gece ? PIR_GECE_OZ : KREM, 0.8 * za * k);
			} else if (z > 0.5) {
				col = mix(col, gece ? PIR_GECE_KOL : PIR_GUN_KOL, 0.4 * za * k);
			}
		}
	}
	COLOR = vec4(col, 1.0);
}
