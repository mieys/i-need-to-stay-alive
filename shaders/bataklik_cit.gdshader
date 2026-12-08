shader_type canvas_item;
#include "res://shaders/harita_renk.gdshaderinc"

const vec3 YW = vec3(0.299, 0.587, 0.114);
const vec3 IW = vec3(0.596, -0.274, -0.322);
const vec3 QW = vec3(0.211, -0.523, 0.312);
const vec3 ISLAK = vec3(92.0, 66.0, 46.0) / 255.0;
const vec3 Y_KONTUR = vec3(34.0, 59.0, 20.0) / 255.0;
const vec3 Y_KOYU = vec3(46.0, 67.0, 20.0) / 255.0;
const vec3 Y_ORTA = vec3(77.0, 112.0, 39.0) / 255.0;
const vec3 Y_ACIK = vec3(106.0, 130.0, 61.0) / 255.0;
const vec3 Y_PARLAK = vec3(133.0, 152.0, 70.0) / 255.0;

varying vec2 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

uint hsh(uint x) {
	x ^= x >> 16u;
	x *= 0x7feb352du;
	x ^= x >> 15u;
	x *= 0x846ca68bu;
	x ^= x >> 16u;
	return x;
}

uint hsh2(ivec2 p, uint tuz) {
	return hsh(uint(p.x + 100000) * 73856093u ^ uint(p.y + 100000) * 19349663u ^ tuz);
}

float olas(uint h) {
	return float(h % 1000u) / 1000.0;
}

vec2 yon(vec3 c) {
	return normalize(vec2(dot(c, IW), dot(c, QW)));
}

vec3 rgb_of(float y, vec2 iq) {
	return clamp(vec3(y + 0.956 * iq.x + 0.621 * iq.y, y - 0.272 * iq.x - 0.647 * iq.y, y - 1.106 * iq.x + 1.703 * iq.y), 0.0, 1.0);
}

vec3 ayar(ivec2 p) {
	uint lv = hsh2(ivec2((p.x + 100000) / 48, (p.y + 100000) / 48), 0x51ed27u) % 3u;
	return lv == 0u ? vec3(0.0) : (lv == 1u ? vec3(0.24, 0.3, 1.1) : vec3(0.55, 0.7, 1.25));
}

bool lekede(ivec2 p) {
	ivec2 c = (p + 100000) / 8 - 100000 / 8;
	vec2 q = vec2(p) + 0.5;
	for (int dy = -1; dy <= 1; dy++) {
		for (int dx = -1; dx <= 1; dx++) {
			ivec2 n = c + ivec2(dx, dy);
			uint h = hsh2(n, 0x9e3779b9u);
			vec3 a = ayar(n * 8 + 4);
			if (olas(h) >= a.x) {
				continue;
			}
			vec2 cc = vec2(n * 8) + vec2(2.0 + float((h >> 10u) % 5u), 2.0 + float((h >> 13u) % 5u));
			float r0 = (1.3 + float((h >> 16u) % 3u) * 0.45) * a.z;
			if (distance(q, cc) <= r0) {
				return true;
			}
			int uydu = 1 + int((h >> 18u) % 2u);
			for (int i = 0; i < 2; i++) {
				if (i >= uydu) {
					break;
				}
				uint g = hsh(h + uint(i) * 0x632be5abu);
				vec2 off = vec2(float(int(g % 5u) - 2), float(int((g >> 4u) % 5u) - 2)) * 0.9;
				float r1 = (0.9 + float((g >> 8u) % 3u) * 0.35) * a.z;
				if (distance(q, cc + off) <= r1) {
					return true;
				}
			}
		}
	}
	return false;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec3 rgb = tex.rgb;
	if (tex.a >= 0.9) {
		ivec2 ts = textureSize(TEXTURE, 0);
		float th = 1.0 / float(ts.y);
		float py = floor(UV.y * float(ts.y));
		float row = ts.y % 18 == 0 ? mod(py, 18.0) - 1.0 : mod(py, 16.0);
		ivec2 p = ivec2(floor(wpos));
		float y = dot(rgb, YW);
		float m = length(vec2(dot(rgb, IW), dot(rgb, QW)));
		bool kontur = y < 0.22;
		rgb = rgb_of(y * 0.8, m * 0.75 * yon(ISLAK));
		bool boyandi = false;
		if (row >= 9.0) {
			ivec2 kazik = ivec2((p.x + 100000) / 8, (p.y + 100000) / 16);
			if (olas(hsh2(kazik, 0x2545f491u)) < ayar(p).y) {
				int h = 3 + int(hsh(uint(p.x + 100000)) % 3u);
				int d = 0;
				for (int k = 1; k <= 6; k++) {
					if (texture(TEXTURE, UV + vec2(0.0, float(k) * th)).a < 0.9) {
						d = k;
						break;
					}
				}
				if (d > 0 && d <= h && row + float(d) >= 13.0) {
					vec3 mc = d == h ? Y_PARLAK : (d == 1 ? Y_KOYU : (d == 2 ? Y_ORTA : Y_ACIK));
					rgb = kontur ? (d == h ? Y_ORTA : Y_KONTUR) : mc;
					boyandi = true;
				}
			}
		}
		if (!boyandi && lekede(p)) {
			bool ust = !lekede(p - ivec2(0, 1)) || texture(TEXTURE, UV - vec2(0.0, th)).a < 0.9;
			bool alt = !lekede(p + ivec2(0, 1)) || texture(TEXTURE, UV + vec2(0.0, th)).a < 0.9;
			rgb = kontur ? Y_KONTUR : (ust ? Y_ACIK : (alt ? Y_KOYU : Y_ORTA));
		}
	}
	COLOR = vec4(rgb, tex.a);
	if (COLOR.a > 0.0) { COLOR.rgb = harita_renk(COLOR.rgb); }
}
