shader_type canvas_item;

// Matthew R "Yıldırım Kalkanı" (madde 98, kullanıcı: "Matthew bu esnada sarı parıldasın ... kalkanın kırılma noktasına
// yaklaşmasına bağlı olarak artsın"): level 0 = kalkan dolu (parıltı yok), 1 = kırılmak üzere.
// Prototipteki glow_char ile AYNI formül (tools/proto_20261012/gen_matthew_simsek.py):
//  - gövde sarıyla AYDINLANIR (screen karışımı; koyu çizgiler daha az, yüz kaybolmasın),
//  - dış kontur: level %12'den sonra, koyu altından kreme açılır,
//  - level %70'ten sonra ikinci, nabızla yanıp sönen dış halka.
// Nabız kırılmaya yaklaştıkça hızlanır (periyot 1 sn -> 0,25 sn). level 0 iken sprite olduğu gibi çizilir.
//
// ULTİ GÖRÜNÜMÜ (madde 787, kullanıcı 2026-11-19: "ultisi aktifken matthew gözleri sarı parıltılı ve vücudu komple elektrikli halde
// olsun ... patlama hasarı yükseldikçe matthew daha da parıltılı vücudu artık sadece turuncu-sarı parıltılı plazmamsı bir halde ve daha
// elektrikli gözüksün"): ult = 1 iken level yerine bu yol çizer, charge (0..1) = patlamanın büyümesi (matthew_lightning.gd ult_power).
//  - GÖZLER: göz bebeği (77,39,39) ve göz beyazı (255,240,247) renkleri Matthew'in sayfalarında YALNIZ gözlerde geçer -> renkten
//    bulunur, sarı-beyaz yanar, komşu pikseller sarı haleye döner (yeni sayfa çizilirse bu iki renk korunmalı).
//  - ŞİMŞEKLER: gövdenin üstünde ve 1-3 piksel dışında çıtırdayan kırık çizgiler (piksel ızgarasında, 2 pikselde bir 1 piksel kırılır),
//    CRACK_SEC'te bir yeniden çıkar; sayı/uzunluk charge ile artar. Desen karenin kendi pikselinden (48'lik ızgara) - kare değişince kaymaz.
//  - GÖVDE: charge 0'da sarı aydınlanma; charge arttıkça parlaklığa göre turuncu-sarı plazma rampasına geçer (akan yumuşak dalga,
//    nokta deseni/dither YOK), tam güçte gövde yalnız plazma renkleri.
//  - DIŞ KONTUR: 1. halka hep, 2. halka charge %20'den, 3. (soluk turuncu) halka %60'tan; nabız charge ile hızlanır.
uniform float level : hint_range(0.0, 1.0) = 0.0;
uniform float ult : hint_range(0.0, 1.0) = 0.0;
uniform float charge : hint_range(0.0, 1.0) = 0.0;

const vec3 GLOW = vec3(1.0, 0.8706, 0.3137);
const vec3 PAL1 = vec3(0.8, 0.5333, 0.0784);
const vec3 PAL2 = vec3(0.9804, 0.8157, 0.2039);
const vec3 PAL3 = vec3(1.0, 0.9412, 0.549);
const vec3 PAL4 = vec3(1.0, 1.0, 0.9098);

const vec3 EYE_PUPIL = vec3(0.302, 0.153, 0.153);
const vec3 EYE_WHITE = vec3(1.0, 0.941, 0.969);
const vec3 EYE_CORE = vec3(1.0, 1.0, 0.72);
const vec3 EYE_RIM = vec3(1.0, 0.8, 0.1);
const vec3 ARC_CORE = vec3(1.0, 0.98, 0.84);
const vec3 ORANGE = vec3(1.0, 0.6, 0.12);
const vec3 ORANGE_DEEP = vec3(0.95, 0.42, 0.06);
const float FRAME = 48.0; // Matthew sayfalarının kare boyu (sanat pikseli)
const float CRACK_SEC = 0.08;

vec3 pal(int i) {
	if (i <= 1) { return PAL1; }
	if (i == 2) { return PAL2; }
	if (i == 3) { return PAL3; }
	return PAL4;
}

// Turuncu-sarı plazma rampası (koyu -> açık), yumuşak geçişli.
vec3 plasma_ramp(float v) {
	vec3 c0 = vec3(0.52, 0.13, 0.03);
	vec3 c1 = vec3(0.9, 0.36, 0.05);
	vec3 c2 = vec3(1.0, 0.62, 0.12);
	vec3 c3 = vec3(1.0, 0.85, 0.33);
	vec3 c4 = vec3(1.0, 0.97, 0.76);
	if (v < 0.25) { return mix(c0, c1, v / 0.25); }
	if (v < 0.5) { return mix(c1, c2, (v - 0.25) / 0.25); }
	if (v < 0.75) { return mix(c2, c3, (v - 0.5) / 0.25); }
	return mix(c3, c4, clamp((v - 0.75) / 0.25, 0.0, 1.0));
}

// Tam sayı karması (sin karması büyük koordinatta kafes deseni veriyor - hafıza: shader sin hash).
uint hash_u(uint x) {
	x ^= x >> 16u;
	x *= 2146121005u;
	x ^= x >> 15u;
	x *= 2221713035u;
	x ^= x >> 16u;
	return x;
}

float rnd(int a, int b, int c) {
	uint h = hash_u(uint(a) * 1597334677u + hash_u(uint(b) * 3812015801u + hash_u(uint(c) + 977u)));
	return float(h >> 8u) / 16777215.0;
}

// k. şimşeğin bu piksel merkezine (p, karenin kendi pikseli + 0,5) kalınlık payı düşülmüş uzaklığı; 99 = bu karede yok.
// Şimşek dikey ya da yatay bir hat boyunca a0'dan len kadar gider; her 2 pikselde -1/0/+1 kırılır, hafif eğimlidir.
float arc_dist(vec2 p, int k, int ts, float ch) {
	if (rnd(k, ts, 7) < 0.18) { return 99.0; } // arada bir söner: çıtırtı
	bool vert = rnd(k, ts, 1) < 0.72; // çoğu boy boyunca akar (yataylar "çatlak" gibi duruyordu)
	float a = vert ? p.y : p.x;
	float c = vert ? p.x : p.y;
	float a0 = vert ? floor(8.0 + rnd(k, ts, 2) * 26.0) : floor(12.0 + rnd(k, ts, 2) * 16.0);
	float len = floor(4.0 + rnd(k, ts, 3) * 6.0 + ch * 4.0);
	float da = a - a0;
	if (da < 0.0 || da > len) { return 99.0; }
	float c0 = vert ? floor(15.0 + rnd(k, ts, 4) * 18.0) : floor(10.0 + rnd(k, ts, 4) * 26.0);
	float lean = rnd(k, ts, 5) - 0.5;
	float s = da * 0.5;
	float n0 = floor(s);
	int ni = int(n0);
	float o0 = floor(rnd(k * 17 + ni, ts, 6) * 3.0) - 1.0;
	float o1 = floor(rnd(k * 17 + ni + 1, ts, 6) * 3.0) - 1.0;
	float cx = c0 + 0.5 + lean * da + mix(o0, o1, s - n0);
	float slope = abs(o1 - o0) * 0.5 + abs(lean);
	return max(0.0, abs(c - cx) - 0.5 * max(0.0, slope - 1.0));
}

// Makro (işlev DEĞİL): TEXTURE yerleşiğini sampler2D parametresi olarak işleve geçirmek bazı sürücülerde/başsız modda
// "tex_builtin" derleyici hatası veriyor.
#define ALPHA_AT(uv) texture(TEXTURE, (uv)).a
#define IS_EYE(s) ((s).a > 0.5 && (all(lessThan(abs((s).rgb - EYE_PUPIL), vec3(0.03))) || all(lessThan(abs((s).rgb - EYE_WHITE), vec3(0.03)))))

// Godot 4'te fragment() başında COLOR = köşe rengi x DOKU rengi. Dış kontur pikselinde doku saydam olduğu için COLOR ile çarpmak
// konturu siler - bu yüzden köşe rengi (modulate: görünmezlik, ton) ayrı taşınır ve sonuç yalnız onunla çarpılır.
varying vec4 v_modulate;

void vertex() {
	v_modulate = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 px = TEXTURE_PIXEL_SIZE;
	if (ult > 0.5) {
		float ch = clamp(charge, 0.0, 1.0);
		vec2 fp = mod(floor(UV / px), FRAME) + 0.5;
		float period = 0.9 - 0.55 * ch;
		float pulse = 0.5 + 0.5 * sin(TIME * 6.2831853 / period);
		float pm = smoothstep(0.2, 0.95, ch);
		bool body = c.a > 0.5;
		// Gövdeye uzaklık (dış pikseller): 1 / 2 / 3, değilse 9.
		int ring = 0;
		if (!body) {
			ring = 9;
			float n1 = max(max(ALPHA_AT(UV + vec2(px.x, 0.0)), ALPHA_AT(UV - vec2(px.x, 0.0))),
					max(ALPHA_AT(UV + vec2(0.0, px.y)), ALPHA_AT(UV - vec2(0.0, px.y))));
			if (n1 > 0.5) {
				ring = 1;
			} else {
				float n2 = max(max(ALPHA_AT(UV + vec2(2.0 * px.x, 0.0)), ALPHA_AT(UV - vec2(2.0 * px.x, 0.0))),
						max(ALPHA_AT(UV + vec2(0.0, 2.0 * px.y)), ALPHA_AT(UV - vec2(0.0, 2.0 * px.y))));
				n2 = max(n2, max(max(ALPHA_AT(UV + px), ALPHA_AT(UV - px)),
						max(ALPHA_AT(UV + vec2(px.x, -px.y)), ALPHA_AT(UV + vec2(-px.x, px.y)))));
				if (n2 > 0.5) {
					ring = 2;
				} else {
					float n3 = max(max(ALPHA_AT(UV + vec2(3.0 * px.x, 0.0)), ALPHA_AT(UV - vec2(3.0 * px.x, 0.0))),
							max(ALPHA_AT(UV + vec2(0.0, 3.0 * px.y)), ALPHA_AT(UV - vec2(0.0, 3.0 * px.y))));
					n3 = max(n3, max(max(ALPHA_AT(UV + 2.0 * px), ALPHA_AT(UV - 2.0 * px)),
							max(ALPHA_AT(UV + vec2(2.0 * px.x, -2.0 * px.y)), ALPHA_AT(UV + vec2(-2.0 * px.x, 2.0 * px.y)))));
					if (n3 > 0.5) {
						ring = 3;
					}
				}
			}
		}
		// Şimşekler (gövdede ve en çok 2-3 piksel dışında).
		float arc = 99.0;
		int max_ring = ch > 0.5 ? 3 : 2;
		if (ring <= max_ring) {
			int n_arcs = 4 + int(ch * 3.0 + 0.5);
			for (int k = 0; k < 7; k++) {
				if (k >= n_arcs) {
					break;
				}
				int ts = int(floor(TIME / CRACK_SEC + float(k) * 0.37));
				arc = min(arc, arc_dist(fp, k, ts, ch));
			}
		}
		if (body) {
			float luma = dot(c.rgb, vec3(0.3, 0.59, 0.11));
			// Elektrikli gövde: sarı aydınlanma - koyu pikseller (kıyafet, kontur) daha çok, açık ten az (yüz beyazlaşırsa sarı gözler
			// seçilmiyordu); plazmaya geçtikçe rampaya bırakır.
			float t = (0.26 + 0.14 * pulse) * (0.85 - 0.45 * luma);
			vec3 lit = 1.0 - (1.0 - c.rgb) * (1.0 - GLOW * t);
			// Plazma: parlaklığa göre rampa + gövdede yukarı akan yumuşak dalga. Ten rampanın sarısında kalır (en açık uç = gözler/şimşek).
			float flow = sin(fp.y * 0.55 + TIME * 5.0 + sin(fp.x * 0.45 + TIME * 1.7) * 1.8);
			float v = clamp(luma * 0.55 + 0.17 + 0.04 * ch + flow * (0.08 + 0.07 * ch) + (pulse - 0.5) * 0.1 * ch, 0.0, 1.0);
			vec3 col = mix(lit, plasma_ramp(v), pm);
			if (IS_EYE(c)) {
				// Göz: bebek en parlak (sarı-beyaz, plazmada beyaz-sıcak), göz beyazı doygun sarı; nabızla hafif nefes alır.
				bool pupil = all(lessThan(abs(c.rgb - EYE_PUPIL), vec3(0.03)));
				vec3 core = mix(EYE_CORE, vec3(1.0), pm);
				col = pupil ? mix(EYE_RIM, core, 0.7 + 0.3 * pulse) : mix(EYE_RIM, core, 0.1 * pulse + 0.75 * pm);
			} else if (luma > 0.5) {
				// Göz halesi YALNIZ yandaki açık tende ve hafif: kirpik/kaş koyu kalır ki göz kontrastla parlasın (geniş hale gözü
				// sarı bir lekeye çeviriyordu).
				vec4 e1 = texture(TEXTURE, UV + vec2(px.x, 0.0));
				vec4 e2 = texture(TEXTURE, UV - vec2(px.x, 0.0));
				if (IS_EYE(e1) || IS_EYE(e2)) {
					col = mix(col, mix(EYE_RIM, vec3(1.0, 0.9, 0.45), pm), 0.25 + 0.15 * pulse);
				}
			}
			if (arc <= 0.5) {
				col = mix(ARC_CORE, vec3(1.0), 0.6 * ch);
			} else if (arc <= 1.5) {
				col = mix(col, mix(PAL2, ORANGE, pm), 0.45);
			}
			c.rgb = col;
		} else {
			vec4 o = vec4(0.0);
			if (ring == 1) {
				vec3 rim = mix(mix(PAL2, PAL3, pulse), mix(ORANGE, PAL3, pulse * 0.6), pm);
				o = vec4(rim, 1.0);
			} else if (ring == 2 && ch > 0.2) {
				o = vec4(mix(PAL2, ORANGE, pm), smoothstep(0.2, 0.6, ch) * (0.45 + 0.4 * pulse));
			} else if (ring == 3 && ch > 0.6) {
				o = vec4(ORANGE_DEEP, smoothstep(0.6, 1.0, ch) * (0.2 + 0.25 * pulse));
			}
			if (arc <= 0.5) {
				o = vec4(mix(ARC_CORE, vec3(1.0), 0.6 * ch), 1.0);
			} else if (arc <= 1.5 && ring <= 2) {
				o = vec4(mix(o.rgb, mix(PAL2, ORANGE, pm), 0.6), max(o.a, 0.4));
			}
			c = o;
		}
	} else if (level > 0.02) {
		float period = 1.0 - 0.75 * level;
		float pulse = 0.5 + 0.5 * sin(TIME * 6.2831853 / period);
		if (c.a > 0.5) {
			float luma = dot(c.rgb, vec3(0.3, 0.59, 0.11));
			float t = level * (0.5 + 0.28 * pulse) * (0.55 + 0.45 * luma);
			c.rgb = 1.0 - (1.0 - c.rgb) * (1.0 - GLOW * t);
		} else {
			float n1 = max(max(ALPHA_AT(UV + vec2(px.x, 0.0)), ALPHA_AT(UV - vec2(px.x, 0.0))),
					max(ALPHA_AT(UV + vec2(0.0, px.y)), ALPHA_AT(UV - vec2(0.0, px.y))));
			if (n1 > 0.5) {
				if (level > 0.12) {
					c = vec4(pal(1 + min(3, int(level * 3.2 + 0.5 * pulse))), 1.0);
				}
			} else if (level > 0.7 && pulse > 0.45) {
				// ikinci halka: 2 piksel uzaktaki (4-komşuluğun iki kez genişletilmişi) gövde
				float n2 = 0.0;
				n2 = max(n2, ALPHA_AT(UV + vec2(2.0 * px.x, 0.0)));
				n2 = max(n2, ALPHA_AT(UV - vec2(2.0 * px.x, 0.0)));
				n2 = max(n2, ALPHA_AT(UV + vec2(0.0, 2.0 * px.y)));
				n2 = max(n2, ALPHA_AT(UV - vec2(0.0, 2.0 * px.y)));
				n2 = max(n2, ALPHA_AT(UV + px));
				n2 = max(n2, ALPHA_AT(UV - px));
				n2 = max(n2, ALPHA_AT(UV + vec2(px.x, -px.y)));
				n2 = max(n2, ALPHA_AT(UV + vec2(-px.x, px.y)));
				if (n2 > 0.5) {
					c = vec4(level < 0.9 ? PAL2 : PAL3, 1.0);
				}
			}
		}
	}
	COLOR = c * v_modulate;
}
