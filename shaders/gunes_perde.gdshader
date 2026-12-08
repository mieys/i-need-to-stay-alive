shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

uniform vec2 dunya_sol_ust = vec2(0.0);
uniform vec2 dunya_boyut = vec2(640.0, 360.0);
uniform vec2 kamera = vec2(0.0);
uniform float zaman = 0.0;
uniform float guc = 1.0;
uniform float isik_guc = 0.2;
uniform vec3 renk : source_color = vec3(1.0, 0.88, 0.6);
uniform vec2 isik_yonu = vec2(-1.0, 2.0);
uniform float aralik = 48.0;
const float PARCA = 260.0;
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
		float donem = 18.0 + 16.0 * hash12(vec2(id, 5.5));
		float dongu = zaman / donem + hash12(vec2(id, 6.6));
		float n = floor(dongu);
		float yasam = fract(dongu);
		float gorun = smoothstep(0.0, 0.18, yasam) * (1.0 - smoothstep(0.55, 0.75, yasam));
		if (gorun <= 0.0 || hash12(vec2(id, n + 7.3)) > 0.85) {
			continue;
		}
		float merkez = 0.2 + 0.6 * hash12(vec2(id, n + 1.7));
		float yari = 0.04 + 0.04 * hash12(vec2(id, n + 3.1));
		float d = abs(f - float(j) - merkez) / yari;
		if (d >= 1.0) {
			continue;
		}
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
		float uc = smoothstep(0.0, 0.35, t) * (1.0 - smoothstep(0.65, 1.0, t));
		if (d >= 0.4 + 0.6 * uc) {
			continue;
		}
		float prof = (d < 0.5 ? 1.0 : 0.45) * uc;
		toplam = max(toplam, prof * gorun);
	}
	return toplam;
}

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
	vec2 px = floor(dunya_sol_ust + SCREEN_UV * dunya_boyut) + 0.5;
	vec2 sp = px - (px - kamera) * paralaks;
	float k = perde(sp);
	float isik = k * isik_guc;
	if (k > 0.0) {
		isik += zerre(px) * zerre_guc * (0.4 + 0.6 * k);
	}
	COLOR = vec4(renk * isik * guc, 0.0);
}
