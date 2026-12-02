shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

// GÜN IŞIĞI "IŞIK PERDESİ" (2026-11-29, kullanıcı: madde 282 prototip A'yı göstererek "bunu geri istiyorum şuanki kötü").
// Prototip tools/proto_20261019/gunes_sis/gunes_A_perde.gdshader BİREBİR (aralık/genişlik/kademe/nefes/zerre aynı); oyunda gök ışığının
// (gok_isigi.gdshader, madde 764-769) yerine sun_clouds.gd light_layer "GokIsigi" rect'inde çizilir (SKY_LIGHT_PERDE).
// Az sayıda GENİŞ, temiz kenarlı ışık perdesi (sağ üstten sol alta), 3 düz kademe (hale / gövde / çekirdek), her perde kendi ritminde
// yavaşça nefes alır ve boyu boyunca söner; perdelerin İÇİNDE toz zerreleri parlar. Paralaks 0,55. Dither YOK. Ekranı OKUMAZ
// (premul + alfa 0 = toplamalı ışık). Yalnız gündüz: sun_clouds `guc`'u gündüz^2 x (1 - yağmur/kum) ile verir, gece hiç çizilmez.

uniform vec2 dunya_sol_ust = vec2(0.0);
uniform vec2 dunya_boyut = vec2(640.0, 360.0);
uniform vec2 kamera = vec2(0.0);
uniform float zaman = 0.0;
uniform float guc = 1.0;           // sun_clouds çarpanı 0..1
uniform float isik_guc = 0.2;      // prototip guc
uniform vec3 renk : source_color = vec3(1.0, 0.88, 0.6);
// 2. tur (aynı gün, kullanıcı: "güneş ışıkları çok kalın ve pixel tarzda değil"): yön 1 yana / 2 aşağı (düzenli 1x2 piksel merdiveni;
// 60° düzensiz merdiven yumuşak çizgi gibi okunuyordu), perde ~5'te 1 kalınlıkta (8-17 dünya px), kesit 2 düz ton (çekirdek + hale, sert kenar),
// boyunca sönüş 2 bölge, ekran eğimi kalktı (sürekli gradyan yapıyordu), nefes genişliği değil yalnız perdenin parlaklığını oynatır.
uniform vec2 isik_yonu = vec2(-1.0, 2.0);
// 4. tur (2026-11-30, "çizgileri arttırabilir misin"): 95 -> 42; 5. tur ("bunlar çok fazla ve bazıları kısa bazıları uzun olsun rasgele
// belirip yok olsunlar"): 48 + her sütun kendi döngüsünde belirip söner (aynı anda ~yarısı görünür) + parça boyu rastgele.
uniform float aralik = 48.0;       // perdeler arası (paralaks uzayı; dünyada /0,45 ~ 107 px)
const float PARCA = 260.0;         // boy hücresi (paralaks uzayı; dünyada ~580 px)
uniform float paralaks = 0.55;
uniform float zerre_guc = 0.5;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec2 hash22(vec2 p) {
	return vec2(hash12(p), hash12(p + vec2(19.19, 7.13)));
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

float perde(vec2 sp) {
	vec2 dir = normalize(isik_yonu);
	vec2 perp = vec2(-dir.y, dir.x);
	float u = dot(sp, perp) / aralik;
	float v = dot(sp, dir);
	float i = floor(u);
	float f = fract(u);
	float toplam = 0.0;
	for (int j = -1; j <= 1; j++) {
		float id = i + float(j);
		// 5. tur: her sütun kendi döngüsünde (18-34 sn) belirir - durur - söner - bir süre yok; her doğuşta yeni yer / boy (n'ye bağlı)
		float donem = 18.0 + 16.0 * hash12(vec2(id, 5.5));
		float dongu = zaman / donem + hash12(vec2(id, 6.6));
		float n = floor(dongu);
		float yasam = fract(dongu);
		float gorun = smoothstep(0.0, 0.18, yasam) * (1.0 - smoothstep(0.55, 0.75, yasam));
		if (gorun <= 0.0 || hash12(vec2(id, n + 7.3)) > 0.85) {
			continue;
		}
		float merkez = 0.2 + 0.6 * hash12(vec2(id, n + 1.7));
		// yarı genişlik (aralık oranı, paralaks uzayı: dünyada /0,45): 4-8 dünya px -> perde 8-17 px (ilk hali 46-97 px idi)
		float yari = 0.04 + 0.04 * hash12(vec2(id, n + 3.1));
		float d = abs(f - float(j) - merkez) / yari;
		if (d >= 1.0) {
			continue;
		}
		// boyu boyunca: PARCA hücresinde tek parça, boyu rastgele (kısa ~90 px - uzun ~450 dünya px), uçları kısık
		float sc = floor(v / PARCA);
		vec2 tohum = vec2(id * 13.1 + sc, n + 0.37);
		if (hash12(tohum + 2.0) > 0.85) {
			continue;
		}
		float L = PARCA * (0.15 + 0.6 * hash12(tohum + 4.0));
		float t = (v - sc * PARCA - PARCA * 0.25 * hash12(tohum + 6.0)) / L;
		if (t < 0.0 || t > 1.0) {
			continue;
		}
		// 6. tur ("ışıklar çok keskin bitip başlıyor"): uçlar boyun ~%35'inde yumuşakça söner (texel başına, kademesiz) ve uca doğru
		// %40'a incelir; yan kenarlar sert piksel kalır.
		float uc = smoothstep(0.0, 0.35, t) * (1.0 - smoothstep(0.65, 1.0, t));
		if (d >= 0.4 + 0.6 * uc) {
			continue;
		}
		float prof = (d < 0.5 ? 1.0 : 0.45) * uc;
		toplam = max(toplam, prof * gorun);
	}
	return toplam;
}

// Toz zerresi: ışık yönünde çok yavaş süzülür; 1 texel, göz kırpar (yalnız perde içinde görünür).
float zerre(vec2 px) {
	vec2 mp = px + vec2(4.0, -7.0) * zaman;
	vec2 cell = floor(mp / 22.0);
	float h = hash12(cell + 31.0);
	if (h > 0.4) {
		return 0.0;
	}
	vec2 c = (cell + 0.2 + 0.6 * hash22(cell)) * 22.0;
	c += vec2(sin(zaman * 0.7 + h * 40.0), cos(zaman * 0.5 + h * 23.0)) * 3.0;
	if (any(notEqual(floor(mp), floor(c)))) {
		return 0.0;
	}
	return 0.5 + 0.5 * sin(zaman * 2.2 + h * 61.0);
}

void fragment() {
	// Ekran -> dünya texel merkezi (piksel ızgarası)
	vec2 px = floor(dunya_sol_ust + SCREEN_UV * dunya_boyut) + 0.5;
	vec2 sp = px - (px - kamera) * paralaks;
	float k = perde(sp);
	float isik = k * isik_guc;
	if (k > 0.0) {
		isik += zerre(px) * zerre_guc * (0.4 + 0.6 * k);
	}
	COLOR = vec4(renk * isik * guc, 0.0);
}
