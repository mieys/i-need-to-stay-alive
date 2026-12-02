// (madde 826 kopya: örneğin toprak renkleri #826b51 / çatlak #715540) ÖRNEKTEN ESİNLİ TOPRAK ortak (2026-11-30): shaders/toprak_desen.gdshaderinc ile AYNI arayüz (toprak_taban, toprak_efekt, toprak_maske,
// toprak_desen) - yakalayıcı include satırını değiştirir. Örnek: toprak yuvarlak "kerpiç / kesek" parçalarından oluşuyor, aralarında koyu
// çatlak, parçanın sol-üst kenarı bir ton açık. Voronoi (dünya pikselinde), dither YOK, ton geçişi tek adım.
uniform vec4 toprak_taban : source_color = vec4(0.588, 0.494, 0.365, 1.0);   // #967e5d
uniform float toprak_efekt : hint_range(0.0, 1.0) = 1.0;

const vec3 TO_TABAN = vec3(0.510, 0.420, 0.318);   // örnek #826b51
const vec3 TO_ACIK = vec3(0.553, 0.459, 0.349);
const vec3 TO_KOYU = vec3(0.475, 0.388, 0.290);
const vec3 TO_CATLAK = vec3(0.443, 0.333, 0.251);  // örnek #715540
const vec3 TO_KENAR = vec3(0.596, 0.502, 0.384);

vec2 to_hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

float to_hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// Voronoi: x = en yakın mesafe, y = ikinci en yakın, zw = en yakın hücrenin kimliği
vec4 to_voronoi(vec2 p, float H, float jit) {
	vec2 g = floor(p / H);
	float d1 = 1e9;
	float d2 = 1e9;
	vec2 id = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 c = g + vec2(float(i), float(j));
			vec2 q = (c + 0.5 + (to_hash22(c) - 0.5) * jit) * H;
			float d = length((p - q) * vec2(1.0, 1.25)); // parçalar hafif yatık (yassı kesek)
			if (d < d1) { d2 = d1; d1 = d; id = c; } else if (d < d2) { d2 = d; }
		}
	}
	return vec4(d1, d2, id);
}

float toprak_maske(vec3 rgb) {
	return smoothstep(0.18, 0.38, rgb.r - rgb.g * 0.55);
}

vec3 to_ton(vec3 tex, vec3 hedef) {
	return tex * (hedef / max(toprak_taban.rgb, vec3(0.001)));
}

// H = parça boyu (px), catlak = çatlak eşiği (px), kesik = çatlağın atlanma oranı
vec3 to_kesek(vec3 tex, vec2 px, float H, float catlak, float kesik) {
	vec2 p = px + 0.5;
	vec4 v = to_voronoi(p, H, 0.8);
	bool cat = (v.y - v.x) < catlak && to_hash12(floor(p / 3.0) + v.zw * 7.0) >= kesik;
	if (cat) { return to_ton(tex, TO_CATLAK); }
	// sol-üst kenar ışığı: bir piksel sol-üstte çatlak var mı
	vec4 u = to_voronoi(p + vec2(-1.0, -1.0), H, 0.8);
	if ((u.y - u.x) < catlak && u.zw == v.zw) { return to_ton(tex, TO_KENAR); }
	float h = to_hash12(v.zw + 11.0);
	return to_ton(tex, h < 0.34 ? TO_KOYU : (h < 0.67 ? TO_TABAN : TO_ACIK));
}
