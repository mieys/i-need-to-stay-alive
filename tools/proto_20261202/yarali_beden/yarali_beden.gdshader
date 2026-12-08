shader_type canvas_item;

// Düşük can "hırpalanma" PROTOTİPİ (2026-12-02, kullanıcı: "canı azalınca hırpalanmış bazı yerleri kanamış ... her karakter
// için tek tek çizme ... tüm karakterlerde geçerli"). Karakterin gövde AnimatedSprite2D'sine takılır; çizim yok, kare/klip
// ne olursa olsun çalışır. Yaralar kare içi piksel ızgarasında, "ayak ortası" çapasına göre durur (çapa her karede betikten
// gelir: zıplamayı izler), sol yöne bakan kliplerde aynalanır. Yalnız iç piksellere yazar - siluet/kontur bozulmaz.
// style: 0 = A Pıhtı Lekeleri, 1 = B Yırtık + Toz + Morluk, 2 = C Taze Yara + Damla + Nabız,
// 3 = D1 A + Toz + Ufak Morluk, 4 = D2 Daha Tozlu (A+B karışımı, 2. tur - REDDEDİLDİ "kötü olmuş"),
// 5 = A1 A + Hafif Solgun, 6 = A2 A + Solgun + Bitkin (3. tur: "sadece A'nın canı azalınca birazcık bitkin ve solgun").
// v1 (ilk tur, fazla yoğun A / silik B / çapraz çizgi C): out/_v1_yarali_beden.gdshader

uniform int style = 0;
uniform float damage : hint_range(0.0, 1.0) = 0.0; // 0 = sağlam, 1 = can dibinde
uniform vec2 region_pos = vec2(0.0); // karenin sayfadaki sol üstü (sanat pikseli)
uniform vec2 anchor = vec2(24.0, 41.0); // kare içi ayak ortası (zıplama düzeltmeli)
uniform float mirror = 1.0;
uniform float t = 0.0;
uniform float seed = 0.0;
uniform float breath = 0.0; // 1 = dinlenme (idle) klibi: A2'de baş ağır nefesle 1 px düşer

varying vec4 vcol;

// Yara yerleri: ayak ortasına göre sanat pikseli (y yukarı eksi). 48x48 şablonda baş -33..-20, gövde -20..-9, bacak -9..0.
// 2 = yüz (yanak/kaş).
const vec2 SITE[7] = vec2[7](vec2(-3.0, -15.0), vec2(4.0, -12.0), vec2(3.0, -24.0), vec2(-2.0, -5.0),
	vec2(-6.0, -13.0), vec2(1.0, -18.0), vec2(4.0, -6.0));
// Her yara bu hasar eşiğinde açılır (can düştükçe sırayla).
const float THR[7] = float[7](0.0, 0.16, 0.32, 0.48, 0.62, 0.76, 0.88);

float ihash(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + ivec2(4096));
	uint h = q.x * 1597334677u ^ q.y * 3812015801u ^ uint(seed * 977.0) * 2654435761u;
	h = h * 747796405u + 2891336453u;
	h = ((h >> ((h >> 28u) + 4u)) ^ h) * 277803737u;
	h = (h >> 22u) ^ h;
	return float(h) / 4294967295.0;
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(ihash(i), ihash(i + vec2(1.0, 0.0)), f.x), mix(ihash(i + vec2(0.0, 1.0)), ihash(i + vec2(1.0, 1.0)), f.x), f.y);
}

vec2 site_of(int k) {
	// Oyuncu başına (seed) +-1 px oynama - herkes aynı yerden kanamasın.
	vec2 j = floor(vec2(ihash(vec2(float(k), 11.0)), ihash(vec2(float(k), 23.0))) * 3.0) - 1.0;
	return SITE[k] + j;
}

float grow_of(int k) {
	return clamp((damage - THR[k]) / 0.26, 0.0, 1.0);
}

// Kalp atışı: 1 sn'de çift vuruş, 3 düz kademe (yumuşak geçiş yok).
float beat() {
	float ph = fract(t);
	float b = max(1.0 - abs(ph - 0.06) / 0.09, 0.0);
	b = max(b, 0.7 * max(1.0 - abs(ph - 0.30) / 0.09, 0.0));
	return floor(b * 3.0 + 0.5) / 3.0;
}

// D1/D2 (A + B karışımı, kullanıcı 2026-12-02: "A'nın canı azalınca daha tozlanmış ve ufak morarmalı hali"): küçük morluk yerleri.
// 0 = göz çevresi, 1 = kol, 2 = sol uyluk, 3 = çene/boyun. Kan lekelerinden ayrı yerlerde (üst üste binmesin).
const vec2 BSITE[4] = vec2[4](vec2(-2.0, -23.0), vec2(6.0, -15.0), vec2(-4.0, -9.0), vec2(2.0, -20.0));
const float BTHR[4] = float[4](0.12, 0.4, 0.62, 0.84);

// A'nın kan lekesi işareti (0 yok, 1 leke, 2 koyu çekirdek). rscale: leke boyu, nsites: kaç yara açılabilir.
int blood_mark(vec2 p, vec2 fpx, float rscale, int nsites) {
	int mark = 0;
	for (int k = 0; k < 7; k++) {
		if (k >= nsites) {
			break;
		}
		float g = grow_of(k);
		if (g <= 0.0) {
			continue;
		}
		vec2 d = p - site_of(k);
		float r = (0.8 + 1.2 * g) * (k == 2 ? 0.7 : 1.0) * rscale;
		float e = length(d * vec2(1.0, 1.2)) + (ihash(fpx + vec2(float(k) * 7.0, 3.0)) - 0.5) * 1.0;
		if (e < r) {
			mark = max(mark, e < r * 0.45 ? 2 : 1);
		}
		float dx = ihash(vec2(float(k), 37.0)) > 0.5 ? 0.0 : -1.0;
		if (d.x == dx && d.y > 0.0 && d.y < r + floor(1.0 + 2.0 * g)) {
			mark = max(mark, 1);
		}
	}
	return mark;
}

// Küçük morluk (0 yok, 1 kenar, 2 çekirdek): 2-3 px, kenarı dişli değil yuvarlak.
int bruise_mark(vec2 p, int count, float size) {
	int mark = 0;
	for (int k = 0; k < 4; k++) {
		if (k >= count) {
			break;
		}
		float g = clamp((damage - BTHR[k]) / 0.22, 0.0, 1.0);
		if (g <= 0.0) {
			continue;
		}
		vec2 j = floor(vec2(ihash(vec2(float(k), 71.0)), ihash(vec2(float(k), 83.0))) * 3.0) - 1.0;
		vec2 d = p - BSITE[k] - j;
		float e = length(d * vec2(1.0, 1.25));
		float r = (0.9 + 0.8 * g) * size;
		if (e < r) {
			mark = max(mark, e < r * 0.55 ? 2 : 1);
		}
	}
	return mark;
}

void vertex() {
	vcol = COLOR;
}

void fragment() {
	vec2 tp = TEXTURE_PIXEL_SIZE;
	vec2 uv = UV;
	if (style == 6 && breath > 0.5 && damage > 0.45) {
		vec2 p0 = floor(floor(UV / tp) - region_pos - anchor + 0.5);
		if (p0.y <= -20.0 && fract(t / 1.5) < 0.45) {
			uv -= vec2(0.0, tp.y); // ağır nefes: baş 1,5 sn'de bir 1 px omuzlara çöker
		}
	}
	vec4 c = texture(TEXTURE, uv) * vcol;
	vec2 fpx = floor(uv / tp) - region_pos;
	vec2 p = floor(fpx - anchor + 0.5); // tam sayı: ayak ortası pikseli = (0, 0)
	p.x *= mirror;
	float aL = texture(TEXTURE, uv - vec2(tp.x, 0.0)).a;
	float aR = texture(TEXTURE, uv + vec2(tp.x, 0.0)).a;
	float aU = texture(TEXTURE, uv - vec2(0.0, tp.y)).a;
	float aD = texture(TEXTURE, uv + vec2(0.0, tp.y)).a;
	float tex_a = texture(TEXTURE, uv).a;
	bool solid = tex_a > 0.5;
	bool interior = solid && min(min(aL, aR), min(aU, aD)) > 0.5;
	float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	vec3 rgb = c.rgb;
	float a = c.a;

	if (damage > 0.0) {
		if (style == 0) {
			// A - PIHTI LEKELERİ: koyu bordo, kenarı dişli lekeler; altından 1 px süzülen iz. Hafif solgunluk.
			rgb = mix(rgb, vec3(l), 0.18 * damage) * (1.0 - 0.10 * damage);
			if (interior) {
				int mark = 0;
				for (int k = 0; k < 7; k++) {
					float g = grow_of(k);
					if (g <= 0.0) {
						continue;
					}
					vec2 d = p - site_of(k);
					float r = (0.8 + 1.2 * g) * (k == 2 ? 0.7 : 1.0);
					float e = length(d * vec2(1.0, 1.2)) + (ihash(fpx + vec2(float(k) * 7.0, 3.0)) - 0.5) * 1.0;
					if (e < r) {
						mark = max(mark, e < r * 0.45 ? 2 : 1);
					}
					float dx = ihash(vec2(float(k), 37.0)) > 0.5 ? 0.0 : -1.0;
					if (d.x == dx && d.y > 0.0 && d.y < r + floor(1.0 + 2.0 * g)) {
						mark = max(mark, 1);
					}
				}
				if (mark > 0) {
					vec3 blood = mark == 2 ? vec3(0.33, 0.04, 0.07) : vec3(0.52, 0.06, 0.10);
					rgb = mix(rgb, blood * (0.75 + l * 0.6), 0.9);
				}
			}
		} else if (style == 1) {
			// B - YIRTIK + TOZ + MORLUK: az kan. Renk çekilir; ayaktan yukarı toz; kumaşta yırtık (koyu yarık, açık renkli
			// saçak - koyu kumaşta da okunur); yüzde morluk + burun/dudak kanı; gövdede ince kırmızı çift çizik.
			rgb = mix(rgb, vec3(l), 0.35 * damage) * (1.0 - 0.05 * damage);
			if (solid) {
				float gh = mix(4.0, 14.0, damage);
				float gn = vnoise(fpx * 0.28 + vec2(seed * 3.1, 0.0));
				if (-p.y < gh + gn * 4.0 - 2.0 && gn > 0.5) {
					rgb = mix(rgb, vec3(0.62, 0.54, 0.43) * (0.75 + l * 0.5), 0.45);
				}
			}
			if (interior) {
				int mark = 0;
				for (int k = 0; k < 7; k++) {
					float g = grow_of(k);
					if (g <= 0.0) {
						continue;
					}
					vec2 d = p - site_of(k);
					float slope = ihash(vec2(float(k), 41.0)) > 0.5 ? 1.0 : -1.0;
					if (k == 2) {
						float r = 1.2 + 0.8 * g;
						if (length(d * vec2(1.0, 1.3)) + (ihash(fpx + vec2(2.0, 5.0)) - 0.5) * 0.8 < r) {
							mark = max(mark, 4); // morluk
						}
						if (d.x == 1.0 && d.y >= 2.0 && d.y <= 2.0 + floor(2.0 * g)) {
							mark = max(mark, 3); // burun/dudak kanı
						}
					} else if (k % 2 == 0) {
						float half_len = floor(1.0 + 2.0 * g);
						if (abs(d.x) <= half_len) {
							float yl = floor(d.x * slope * 0.5 + 0.5);
							if (d.y == yl) {
								mark = max(mark, 2); // yarık
							} else if (d.y == yl - 1.0 && abs(d.x) < half_len) {
								mark = max(mark, 1); // saçak (üst kenar, düz çizgi - nokta nokta değil)
							}
						}
					} else {
						float len = floor(2.0 + 2.0 * g);
						for (int s = 0; s < 2; s++) {
							vec2 q = d - vec2(float(s) * 2.0, 0.0);
							if (q.x >= 0.0 && q.x < len && q.y == -q.x * slope) {
								mark = max(mark, 3); // çizik
							}
						}
					}
				}
				if (mark == 2) {
					rgb = vec3(0.14, 0.09, 0.10);
				} else if (mark == 1) {
					rgb = mix(rgb, vec3(0.88, 0.80, 0.66), 0.55);
				} else if (mark == 3) {
					rgb = mix(rgb, vec3(0.78, 0.14, 0.18) * (0.85 + l * 0.3), 0.9);
				} else if (mark == 4) {
					rgb *= vec3(0.72, 0.56, 0.86);
				}
			}
		} else if (style == 5 || style == 6) {
			// A1 (5) / A2 (6): A'nın lekeleri AYNEN + solgunluk. Renk çekilir ve iç piksellere hafif kül rengi bir tül iner
			// (kararma yok - solgun = açık + renksiz). Kontur pikselleri dokunulmaz (siluet koyu kalır). A2 daha solgun,
			// biraz daha soğuk; dinlenirken baş ağır nefesle düşer (yukarıda, uv kayması).
			bool a2 = style == 6;
			if (solid) {
				rgb = mix(rgb, vec3(l), (a2 ? 0.50 : 0.36) * damage);
			}
			if (interior) {
				vec3 ash = (a2 ? vec3(0.78, 0.81, 0.84) : vec3(0.82, 0.82, 0.80)) * (0.55 + 0.6 * l);
				rgb = mix(rgb, ash, (a2 ? 0.20 : 0.12) * damage);
				int mark = blood_mark(p, fpx, 1.0, 7);
				if (mark > 0) {
					vec3 blood = mark == 2 ? vec3(0.33, 0.04, 0.07) : vec3(0.52, 0.06, 0.10);
					rgb = mix(rgb, blood * (0.75 + l * 0.6), 0.9);
				}
			}
		} else if (style == 3 || style == 4) {
			// D1 (3) = A + toz + küçük morluk; D2 (4) = daha tozlu, kan biraz az, morluk biraz çok. Yırtık YOK.
			bool d2 = style == 4;
			rgb = mix(rgb, vec3(l), (d2 ? 0.30 : 0.24) * damage) * (1.0 - 0.08 * damage);
			if (solid) {
				// toz: ayaktan yukarı tırmanır, can azaldıkça yükselir (B'nin tozu); D2'de gövdeye de serpilir
				float gh = mix(3.0, d2 ? 20.0 : 15.0, damage);
				float gn = vnoise(fpx * 0.28 + vec2(seed * 3.1, 0.0));
				bool dusty = -p.y < gh + gn * 4.0 - 2.0 && gn > 0.5;
				if (d2 && p.y < -9.0 && p.y > -21.0 && vnoise(fpx * 0.3 + vec2(7.3, seed)) > mix(1.1, 0.66, damage)) {
					dusty = true;
				}
				if (dusty) {
					rgb = mix(rgb, vec3(0.62, 0.54, 0.43) * (0.75 + l * 0.5), d2 ? 0.52 : 0.42);
				}
			}
			if (interior) {
				int bm = bruise_mark(p, d2 ? 4 : 3, d2 ? 1.15 : 1.0);
				if (bm == 2) {
					rgb = mix(rgb, vec3(0.36, 0.24, 0.50) * (0.75 + l * 0.5), 0.62);
				} else if (bm == 1) {
					rgb = mix(rgb, vec3(0.55, 0.42, 0.68) * (0.75 + l * 0.5), 0.38);
				}
				int mark = blood_mark(p, fpx, d2 ? 0.85 : 1.0, d2 ? 5 : 7);
				if (mark > 0) {
					vec3 blood = mark == 2 ? vec3(0.33, 0.04, 0.07) : vec3(0.52, 0.06, 0.10);
					rgb = mix(rgb, blood * (0.75 + l * 0.6), 0.9);
				}
			}
		} else {
			// C - TAZE YARA + DAMLA + NABIZ: kısa parlak kırmızı kesikler (oyunun isabet kanı paleti) ve altından süzülen kan;
			// ilk iki yaradan ayağa damla düşer, yerde kısa leke bırakır; can dibinde kontur kalp atışıyla kırmızı atar.
			if (interior) {
				int mark = 0;
				for (int k = 0; k < 7; k++) {
					float g = grow_of(k);
					if (g <= 0.0) {
						continue;
					}
					vec2 d = p - site_of(k);
					float slope = ihash(vec2(float(k), 53.0)) > 0.5 ? 1.0 : -1.0;
					float x1 = g >= 0.5 ? 1.0 : 0.0;
					if (d.x >= -1.0 && d.x <= x1 && d.y == d.x * slope) {
						mark = max(mark, d.x == -1.0 ? 3 : 2); // kesik + parlama ucu
					}
					// kesiğin alt ucundan süzülen kan
					float lowx = slope > 0.0 ? x1 : -1.0;
					float lowy = lowx * slope;
					if (d.x == lowx && d.y > lowy && d.y <= lowy + floor(1.0 + 3.0 * g)) {
						mark = max(mark, 1);
					}
				}
				if (mark == 1) {
					rgb = mix(rgb, vec3(0.60, 0.08, 0.13) * (0.8 + l * 0.5), 0.9);
				} else if (mark == 2) {
					rgb = vec3(0.83, 0.16, 0.25);
				} else if (mark == 3) {
					rgb = vec3(0.99, 0.45, 0.40);
				}
			}
			// damlalar: ilk iki açık yaradan, 1,5 sn / 3 sn aralıkla
			for (int k = 0; k < 2; k++) {
				float g = grow_of(k);
				if (g <= 0.0) {
					continue;
				}
				vec2 s = site_of(k);
				float period = k == 0 ? 1.5 : 3.0;
				float ph = mod(t + float(k) * 0.7, period);
				float fall = 0.45;
				float y0 = s.y + 3.0;
				if (ph < fall) {
					float y = floor(mix(y0, -1.0, (ph / fall) * (ph / fall)));
					if (p.x == s.x && (p.y == y || p.y == y - 1.0)) {
						rgb = p.y == y ? vec3(0.83, 0.16, 0.25) : vec3(0.60, 0.08, 0.13);
						a = vcol.a;
					}
				} else if (ph < fall + 0.9) {
					float f = 1.0 - (ph - fall) / 0.9;
					float fa = floor(f * 3.0 + 0.999) / 3.0;
					if (p.y == 0.0 && abs(p.x - s.x) <= 1.0 && !solid) {
						rgb = vec3(0.50, 0.06, 0.11);
						a = 0.9 * fa * vcol.a;
					}
				}
			}
			float crit = clamp((damage - 0.65) / 0.2, 0.0, 1.0);
			if (crit > 0.0 && solid) {
				float pulse = beat() * crit;
				rgb = mix(rgb, vec3(0.85, 0.10, 0.16), (interior ? 0.12 : 0.75) * pulse);
			}
		}
	}
	COLOR = vec4(rgb, a);
}
