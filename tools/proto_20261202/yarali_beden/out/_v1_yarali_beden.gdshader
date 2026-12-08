shader_type canvas_item;

// Düşük can "hırpalanma" PROTOTİPİ (2026-12-02, kullanıcı: "canı azalınca hırpalanmış bazı yerleri kanamış ... her karakter
// için tek tek çizme ... tüm karakterlerde geçerli"). Karakterin gövde AnimatedSprite2D'sine takılır; çizim yok, kare/klip
// ne olursa olsun çalışır. Yaralar kare içi piksel ızgarasında, "ayak ortası" çapasına göre durur (çapa her karede betikten
// gelir: zıplamayı izler), sol yöne bakan kliplerde aynalanır. Yalnız iç piksellere yazar - siluet/kontur bozulmaz.
// style: 0 = A Pıhtı Lekeleri, 1 = B Yırtık + Kir + Çizik, 2 = C Taze Yara + Damla + Nabız.

uniform int style = 0;
uniform float damage : hint_range(0.0, 1.0) = 0.0; // 0 = sağlam, 1 = can dibinde
uniform vec2 region_pos = vec2(0.0); // karenin sayfadaki sol üstü (sanat pikseli)
uniform vec2 anchor = vec2(24.0, 41.0); // kare içi ayak ortası (zıplama düzeltmeli)
uniform float mirror = 1.0;
uniform float t = 0.0;
uniform float seed = 0.0;

varying vec4 vcol;

// Yara yerleri: ayak ortasına göre sanat pikseli (y yukarı eksi). 48x48 şablonda baş -33..-20, gövde -20..-9, bacak -9..0.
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

void vertex() {
	vcol = COLOR;
}

void fragment() {
	vec4 c = COLOR;
	vec2 tp = TEXTURE_PIXEL_SIZE;
	vec2 fpx = floor(UV / tp) - region_pos;
	vec2 p = floor(fpx - anchor + 0.5); // tam sayı: ayak ortası pikseli = (0, 0)
	p.x *= mirror;
	float aL = texture(TEXTURE, UV - vec2(tp.x, 0.0)).a;
	float aR = texture(TEXTURE, UV + vec2(tp.x, 0.0)).a;
	float aU = texture(TEXTURE, UV - vec2(0.0, tp.y)).a;
	float aD = texture(TEXTURE, UV + vec2(0.0, tp.y)).a;
	float tex_a = texture(TEXTURE, UV).a;
	bool solid = tex_a > 0.5;
	bool interior = solid && min(min(aL, aR), min(aU, aD)) > 0.5;
	bool outer = !solid && max(max(aL, aR), max(aU, aD)) > 0.5;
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
					float r = 0.9 + 1.9 * g;
					float e = length(d * vec2(1.0, 1.2)) + (ihash(fpx + vec2(float(k) * 7.0, 3.0)) - 0.5) * 1.1;
					if (e < r) {
						mark = max(mark, e < r * 0.5 ? 2 : 1);
					}
					float dx = ihash(vec2(float(k), 37.0)) > 0.5 ? 0.0 : -1.0;
					if (d.x == dx && d.y > 0.0 && d.y < r + floor(1.0 + 3.0 * g)) {
						mark = max(mark, 1);
					}
				}
				if (mark > 0) {
					vec3 blood = mark == 2 ? vec3(0.33, 0.04, 0.07) : vec3(0.52, 0.06, 0.10);
					rgb = mix(rgb, blood * (0.75 + l * 0.6), 0.9);
				}
			}
		} else if (style == 1) {
			// B - YIRTIK + KİR + ÇİZİK: kırmızı az; renk çekilir, ayaktan yukarı toz/kir, kumaşta yırtık (koyu yarık +
			// açık saçak), tende ince çift çizik.
			rgb = mix(rgb, vec3(l), 0.35 * damage) * (1.0 - 0.06 * damage);
			if (solid) {
				float gh = mix(3.0, 15.0, damage);
				float gn = vnoise(fpx * 0.4 + vec2(seed * 3.1, 0.0));
				if (-p.y < gh + gn * 5.0 - 2.0 && gn > 0.38) {
					rgb *= vec3(0.78, 0.70, 0.60);
				}
				// gövdede birkaç kir lekesi
				float sm = vnoise(fpx * 0.3 + vec2(7.3, seed));
				if (p.y < -9.0 && sm > mix(1.1, 0.72, damage)) {
					rgb *= vec3(0.74, 0.68, 0.60);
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
					if (k % 2 == 0) {
						float half_len = floor(1.0 + 2.0 * g);
						if (abs(d.x) <= half_len) {
							float yl = floor(d.x * slope * 0.5 + 0.5);
							if (d.y == yl) {
								mark = max(mark, 2); // yarık
							} else if (d.y == yl - 1.0 && abs(d.x) < half_len && ihash(fpx + vec2(5.0, 9.0)) > 0.35) {
								mark = max(mark, 1); // saçak
							}
						}
					} else {
						float len = floor(1.0 + 2.0 * g);
						for (int s = 0; s < 2; s++) {
							vec2 q = d - vec2(float(s) * 2.0, 0.0);
							if (q.x >= 0.0 && q.x <= len && q.y == -q.x * slope) {
								mark = max(mark, 3); // çizik
							}
						}
					}
				}
				if (mark == 2) {
					rgb = vec3(0.16, 0.10, 0.11);
				} else if (mark == 1) {
					rgb = min(c.rgb * 1.35 + 0.08, vec3(1.0));
				} else if (mark == 3) {
					rgb = mix(rgb, vec3(0.62, 0.12, 0.14) * (0.8 + l * 0.5), 0.85);
				}
			}
		} else {
			// C - TAZE YARA + DAMLA + NABIZ: parlak kırmızı kesikler (oyunun isabet kanı paleti), en yakın 2 yaradan
			// ayağa damla düşer ve yere küçük leke bırakır; can dibinde kontur kalp atışıyla kırmızı atar.
			if (interior) {
				int mark = 0;
				for (int k = 0; k < 7; k++) {
					float g = grow_of(k);
					if (g <= 0.0) {
						continue;
					}
					vec2 d = p - site_of(k);
					float slope = ihash(vec2(float(k), 53.0)) > 0.5 ? 1.0 : -1.0;
					float half_len = floor(1.0 + 1.6 * g);
					if (abs(d.x) <= half_len && d.y == d.x * slope) {
						mark = max(mark, d.x == -half_len * slope ? 3 : 2); // kesik + parlama ucu
					}
					// kesiğin altından süzülen kan
					float run = floor(1.0 + 3.0 * g);
					float x0 = ihash(vec2(float(k), 61.0)) > 0.5 ? 0.0 : 1.0;
					if (d.x == x0 * slope && d.y > x0 && d.y <= x0 + run) {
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
				float y0 = s.y + 2.0;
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
			if (crit > 0.0) {
				float pulse = beat() * crit;
				if (solid && !interior) {
					rgb = mix(rgb, vec3(0.85, 0.12, 0.18), 0.7 * pulse);
				} else if (outer && pulse > 0.0) {
					rgb = vec3(0.90, 0.14, 0.20);
					a = 0.5 * pulse * vcol.a;
				}
			}
		}
	}
	COLOR = vec4(rgb, a);
}
