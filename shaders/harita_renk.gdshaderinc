// HARİTA RENK AYARI - "A - Derin Çayır" (madde 181, 2026-10-16; prototip ve karşılaştırma: tools/proto_20261016/harita_renk/).
// Kullanıcı isteği: "haritayı daha az göz yoracak fakat yine de güzel gösterecek" renk ayarı; 4 prototipten A seçildi.
//
// Haritanın TÜM shader'ları fragment()'in EN SONUNDA `COLOR.rgb = harita_renk(COLOR.rgb);` çağırır: zemin (toprak kir, çimen yaprak),
// su, sallanan ot, sallanan ağaç, saklanma çalılığı, ön katman kopyaları (derinlik_on_katman) ve orman
// dokusu (orman_parcalari_doku). Materyalsiz katmanlar (orman, ev, köprü, maden, dış orman...) harita_renk_duz.gdshader'ı alır
// (bkz. scripts/map_color_grade.gd). Yeni bir harita shader'ı eklersen aynı satırı ekle, yoksa o katman eski parlak renkte kalır.
// Karakter/yaratık/efekt/HUD bundan ETKİLENMEZ - zemin geri çekilir, oynanış öne çıkar. Gece/yağmur rengi (atmosphere_grade) bunun
// üstüne çarpılır.
//
// Ne yapar: parlak sarı-yeşil çimen gözü yoruyordu -> yeşil griye çekilmeden KOYULAŞIR (%12) ve gerçek yeşile döner, parlak yüzeylerin
// doygunluğu ve en parlak tepeler bastırılır, gölgelere çok hafif serin ton. Kontrast aynı (piksel sanatı keskin kalır).
// Prototipteki "doku sakinleştirme" (calm 0,25) komşu pikselleri okuduğu için katman shader'ında YOK.
//
// HR_GUC = 0.0 -> ayar kapalı (eski renkler, karşılaştırma için).

const float HR_GUC = 1.0;
// Sarı-yeşil tonların kayması (+ = maviye doğru: sarımsı çimen gerçek yeşile döner).
const float HR_YESIL_TON = 0.02;
// Sarı-yeşil tonların parlaklık ve doygunluk çarpanı.
// Doygunluk 2026-10-16 (madde 191, kullanıcı: "renk doygunluğu çok düştü... biraz solgun"): 0,92 -> 0,97, parlak 0,85 -> 0,93
// (parlak yeşilde toplam x0,78 -> x0,90; kaybın yarısından fazlası geri, koyulaşma/diz aynı).
const float HR_YESIL_PARLAKLIK = 0.88;
const float HR_YESIL_DOYGUNLUK = 0.97;
// Parlak bölgelerde (luma 0,35 -> 0,75) doygunluk çarpanı.
const float HR_PARLAK_DOYGUNLUK = 0.93;
// Bu parlaklığın üstü yumuşakça bastırılır.
const float HR_DIZ = 0.7;
const float HR_DIZ_GUC = 1.2;
// Karanlık bölgelere eklenen hafif serin ton.
const vec3 HR_GOLGE_TONU = vec3(0.0, 0.003, 0.01);

float hr_luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

vec3 hr_rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hr_hsv2rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

// YEŞİL UYUMU (madde 827, kullanıcı 2026-11-30: zemin örneğin koyu serin yeşiline geçince "mapte diğer asset parçalarındaki yeşillerin rengi
// bu yeşille uyumlu değil ... aynı renk olmalarına gerek yok daha yakın tonda olması lazım"): sıcak SARI-YEŞİL pikseller (ağaç, çalı, filiz,
// çatı yaprağı...) hedef tona (HR_UYUM_TON, örneğin #22764c ~ 0.41) doğru KISMEN kayar + koyulaşır; zaten o tonda olan (zemin) kıpırdamaz -
// kayma miktarı tona uzaklıkla orantılı. 0 = kapalı (varsayılan; ana harita vb. değişmez). map_color_grade.gd attach haritanın profilinden yazar.
uniform float hr_yesil_uyum : hint_range(0.0, 1.0) = 0.0;
// 2. SÜRÜM (madde 829, kullanıcı oyunda: filiz yaprakları + çatı yaprağı "çok sırıtıyorlar ... yeşilleri iyi değil"): yalnız ton kaydırmak
// açık sarı-yeşili bastırmıyordu. Artık sıcak yeşil piksel, parlaklığı zeminin parlaklığına doğru SIKIŞTIRILIP zeminin teal rampasına
// (cimen_desen.gdshaderinc cd_ornek_renk ile aynı 8 ton) taşınır ve onunla karışır. Zaten teal olan (ton >= HR_UYUM_SINIR, B2 zemini ve
// rampa çıktıları) KIPIRDAMAZ; tonu sınırdan uzak (sarı-yeşil) olan tam etki alır.
const float HR_UYUM_SINIR = 0.38;      // bu tonun üstü (teal) etkilenmez
const float HR_UYUM_GECIS = 0.06;      // sınırın altında bu kadar ton içinde etki 0 -> tam
const float HR_UYUM_ZEMIN_L = 0.58;    // parlaklık sıkıştırma merkezi (oyunun çimen tabanı #7aad55'in parlaklığı -> rampada zemin tonu)
const float HR_UYUM_SIKISTIR = 0.55;   // parlaklık farkının bu kadarı kalır (filiz / çatı ışığı zeminden çok ayrılmasın)
const float HR_UYUM_KARISIM = 0.92;    // rampa rengine en çok bu kadar (aynı renk olmasın, sanatın ton farkı kalsın)
const float HR_UYUM_DIZ = 0.30;        // (madde 834) bu parlaklığın altı korunur (etkilenmeyen koyu yeşillerle süreklilik)
const float HR_UYUM_ISIK_KALAN = 0.55; // (madde 834) dizin üstündeki parlaklık farkının bu kadarı kalır (açık yaprak bastırılır, sıra korunur)

vec3 hr_teal_rampa(float L) {
	float a[8] = float[8](0.25, 0.4256, 0.4798, 0.5104, 0.5789, 0.6721, 0.7472, 0.90);
	vec3 c[8] = vec3[8](vec3(0.059, 0.231, 0.173), vec3(0.106, 0.357, 0.231), vec3(0.082, 0.412, 0.337), vec3(0.110, 0.408, 0.282),
		vec3(0.133, 0.463, 0.298), vec3(0.145, 0.533, 0.278), vec3(0.184, 0.600, 0.373), vec3(0.204, 0.725, 0.396));
	if (L <= a[0]) { return c[0] * (L / a[0]); }
	for (int i = 1; i < 8; i++) {
		if (L <= a[i]) { return mix(c[i - 1], c[i], (L - a[i - 1]) / (a[i] - a[i - 1])); }
	}
	return c[7];
}

vec3 hr_yesil_uyumu(vec3 c) {
	if (hr_yesil_uyum <= 0.0) {
		return c;
	}
	vec3 hsv = hr_rgb2hsv(c);
	float w = smoothstep(0.15, 0.20, hsv.x) * clamp((HR_UYUM_SINIR - hsv.x) / HR_UYUM_GECIS, 0.0, 1.0) * smoothstep(0.10, 0.22, hsv.y);
	if (w <= 0.0) {
		return c;
	}
	float L = hr_luma(c);
	// Rampadan yalnız RENK (ton/doygunluk) alınır; harita_renk yeşilleri x0.88 koyulaştırmıştı: rampa oyunun çimen parlaklığıyla eşlenir.
	vec3 r = hr_teal_rampa(mix(HR_UYUM_ZEMIN_L, L / 0.88, HR_UYUM_SIKISTIR));
	// 3. SÜRÜM (madde 834, kullanıcı ada evi: "rengi uyumlu ama bi renk bozunması var"): rampanın kendi parlaklığı kullanılınca çatının
	// açık yaprakları (luma 0.39..0.66) 0.33..0.41'e sıkışıp etkilenmeyen koyu-teal orta tonların ALTINA düşüyordu -> ışık sırası tersine
	// döndü, yaprak hacmi kayboldu. Artık parlaklık TEK YÖNLÜ: HR_UYUM_DIZ altı aynı kalır, üstünün HR_UYUM_ISIK_KALAN'ı kalır.
	float Lo = L <= HR_UYUM_DIZ ? L : HR_UYUM_DIZ + (L - HR_UYUM_DIZ) * HR_UYUM_ISIK_KALAN;
	r = clamp(r * (Lo / max(hr_luma(r), 0.0001)), 0.0, 1.0);
	return mix(c, r, w * hr_yesil_uyum * HR_UYUM_KARISIM);
}

// SU RENGİ (madde 832, kullanıcı 2026-11-30: "suyun rengini şuanki çim tasarımıyla daha uyumlu olacak bir mavi tonlarında ... renk prototipleri"):
// MAVİ su pikselleri (ton 0.46..0.70, deniz karosu #3f739e ~0.575 merkezli; kıyı karosundaki koyu mavi / açık sığ / köpük de) hedef tona
// döndürülür (aralarındaki ton farkının yarısı korunur), doygunluk ve parlaklık çarpılır. Yalnız su katmanlarının malzemelerine yazılır
// (Su/Su, kıyı Su ayrıntılar 2, nilüfer Su ayrıntılar 3) -> mavi çiçek / pencere etkilenmez. x = hedef ton, y = doygunluk x, z = parlaklık x,
// w = güç (0 = kapalı, varsayılan).
uniform vec4 hr_su_ayar = vec4(0.575, 1.0, 1.0, 0.0);

vec3 hr_su_rengi(vec3 c) {
	if (hr_su_ayar.w <= 0.0) {
		return c;
	}
	vec3 hsv = hr_rgb2hsv(c);
	float w = smoothstep(0.44, 0.48, hsv.x) * (1.0 - smoothstep(0.68, 0.72, hsv.x)) * smoothstep(0.15, 0.25, hsv.y);
	vec3 h2 = vec3(fract(hr_su_ayar.x + (hsv.x - 0.575) * 0.5), clamp(hsv.y * hr_su_ayar.y, 0.0, 1.0), clamp(hsv.z * hr_su_ayar.z, 0.0, 1.0));
	return mix(c, hr_hsv2rgb(h2), w * hr_su_ayar.w);
}

vec3 harita_renk(vec3 src) {
	if (HR_GUC <= 0.0) {
		return src;
	}
	vec3 c = clamp(src, 0.0, 1.0);
	vec3 hsv = hr_rgb2hsv(c);
	// Gri/taş pikseller (doygunluğu düşük) yeşil sayılmaz.
	float wg = smoothstep(0.11, 0.19, hsv.x) * (1.0 - smoothstep(0.43, 0.5, hsv.x)) * smoothstep(0.08, 0.2, hsv.y);
	float l0 = hr_luma(c);
	hsv.x = fract(hsv.x + HR_YESIL_TON * wg);
	hsv.y = clamp(hsv.y * mix(1.0, HR_YESIL_DOYGUNLUK, wg) * mix(1.0, HR_PARLAK_DOYGUNLUK, smoothstep(0.35, 0.75, l0)), 0.0, 1.0);
	vec3 g = hr_hsv2rgb(hsv);
	// Doygunluk düşünce algılanan parlaklık yükselmesin: luma korunur, yeşiller ayrıca koyulaşır.
	float lt = l0 * mix(1.0, HR_YESIL_PARLAKLIK, wg);
	float l1 = hr_luma(g);
	c = l1 > 0.0001 ? g * (lt / l1) : g;
	float l = hr_luma(c);
	if (l > HR_DIZ) {
		float over = l - HR_DIZ;
		float nl = HR_DIZ + over / (1.0 + over * HR_DIZ_GUC);
		c *= nl / l;
		l = nl;
	}
	c += HR_GOLGE_TONU * (1.0 - clamp(l, 0.0, 1.0));
	c = hr_yesil_uyumu(clamp(c, 0.0, 1.0));
	c = hr_su_rengi(c);
	return mix(src, clamp(c, 0.0, 1.0), HR_GUC);
}

// ---------------------------------------------------------------------------------------------------------------------------------
// DERİN ORMAN bölge renk ayarı KALDIRILDI (madde 463, 2026-11-08: son bölge "Sisli Sazlık" ve zindan kapıları da ana haritadan silindi; bölge
// maskesi `derin_orman_maske` + bölge/ağaç/bitki paletleri git geçmişinde, madde 359/361/365). Harita shader'ları değişmesin diye adlar duruyor:
// hepsi düz harita renk ayarı (harita_renk) ya da dokunmadan geçiş.
const vec4 DOB_GUC = vec4(0.0);
const vec4 DOB_AGAC_GUC = vec4(0.0);
const vec4 DOA_GUC = vec4(0.0);

vec3 do_agac_guc(vec3 c, vec2 dunya, vec4 guc) {
	return c;
}

vec3 do_bitki(vec3 c, vec2 dunya) {
	return c;
}

vec3 harita_renk_d(vec3 src, vec2 dunya) {
	return harita_renk(src);
}

vec3 harita_renk_bitki_d(vec3 src, vec2 dunya) {
	return harita_renk(src);
}

vec3 harita_renk_agac_d(vec3 src, vec2 dunya, float guc) {
	return harita_renk(src);
}
