const float HR_GUC = 1.0;
const float HR_YESIL_TON = 0.02;
const float HR_YESIL_PARLAKLIK = 0.88;
const float HR_YESIL_DOYGUNLUK = 0.97;
const float HR_PARLAK_DOYGUNLUK = 0.93;
const float HR_DIZ = 0.7;
const float HR_DIZ_GUC = 1.2;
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

uniform float hr_yesil_uyum : hint_range(0.0, 1.0) = 0.0;
const float HR_UYUM_SINIR = 0.38;
const float HR_UYUM_GECIS = 0.06;
const float HR_UYUM_ZEMIN_L = 0.58;
const float HR_UYUM_SIKISTIR = 0.55;
const float HR_UYUM_KARISIM = 0.92;
const float HR_UYUM_DIZ = 0.30;
const float HR_UYUM_ISIK_KALAN = 0.55;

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
	vec3 r = hr_teal_rampa(mix(HR_UYUM_ZEMIN_L, L / 0.88, HR_UYUM_SIKISTIR));
	float Lo = L <= HR_UYUM_DIZ ? L : HR_UYUM_DIZ + (L - HR_UYUM_DIZ) * HR_UYUM_ISIK_KALAN;
	r = clamp(r * (Lo / max(hr_luma(r), 0.0001)), 0.0, 1.0);
	return mix(c, r, w * hr_yesil_uyum * HR_UYUM_KARISIM);
}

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
	float wg = smoothstep(0.11, 0.19, hsv.x) * (1.0 - smoothstep(0.43, 0.5, hsv.x)) * smoothstep(0.08, 0.2, hsv.y);
	float l0 = hr_luma(c);
	hsv.x = fract(hsv.x + HR_YESIL_TON * wg);
	hsv.y = clamp(hsv.y * mix(1.0, HR_YESIL_DOYGUNLUK, wg) * mix(1.0, HR_PARLAK_DOYGUNLUK, smoothstep(0.35, 0.75, l0)), 0.0, 1.0);
	vec3 g = hr_hsv2rgb(hsv);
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

const vec4 DOB_GUC = vec4(0.0);
const vec4 DOB_AGAC_GUC = vec4(0.0);
const vec4 DOA_GUC = vec4(0.0);

vec3 do_agac_guc(vec3 c, vec2 dunya, vec4 guc) {
	return c;
}

vec3 do_bitki(vec3 c, vec2 dunya) {
	return c;
}

uniform sampler2D hr_lanet_doku : filter_linear, repeat_disable, hint_default_black;
uniform vec4 hr_lanet_ayar = vec4(1.0, 1.0, 0.0, 0.0);
const vec3 HR_LANET_YESIL = vec3(1.04, 0.87, 1.12);
const vec3 HR_LANET_TOPRAK = vec3(1.05, 0.91, 1.07);
const vec3 HR_LANET_TAS = vec3(1.02, 0.90, 1.10);
const float HR_LANET_TAS_GUC = 0.75;

vec3 hr_lanet(vec3 c, vec2 dunya) {
	if (hr_lanet_ayar.z <= 0.0) {
		return c;
	}
	if (hr_lanet_ayar.w > 1.5) {
		return mix(c, HR_LANET_TAS * hr_luma(c) * 0.64, HR_LANET_TAS_GUC * hr_lanet_ayar.z);
	}
	float t = texture(hr_lanet_doku, dunya / hr_lanet_ayar.xy).r * hr_lanet_ayar.z;
	if (t <= 0.004) {
		return c;
	}
	float l = hr_luma(c);
	float yesil = smoothstep(0.0, 0.05, c.g - max(c.r, c.b * 0.97));
	float toprak = smoothstep(0.02, 0.10, c.r - c.b) * (1.0 - yesil) * hr_lanet_ayar.w;
	c = mix(c, HR_LANET_YESIL * (0.055 + 0.72 * l), yesil * t);
	return mix(c, HR_LANET_TOPRAK * l * 0.80, toprak * t);
}

vec3 harita_renk_d(vec3 src, vec2 dunya) {
	return hr_lanet(harita_renk(src), dunya);
}

vec3 harita_renk_bitki_d(vec3 src, vec2 dunya) {
	return hr_lanet(harita_renk(src), dunya);
}

vec3 harita_renk_agac_d(vec3 src, vec2 dunya, float guc) {
	return hr_lanet(harita_renk(src), dunya);
}
