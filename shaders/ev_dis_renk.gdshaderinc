uniform float evr_acik = 0.0;
uniform float evr_doy = 1.0;
uniform float evr_kontrast = 1.0;
uniform float evr_parlak = 1.0;
uniform vec4 evr_ortam = vec4(0.5, 0.5, 0.5, 0.0);
uniform vec4 evr_golge = vec4(0.0);
uniform vec4 evr_isik = vec4(1.0, 1.0, 1.0, 0.0);
uniform vec4 evr_bant[3];
uniform vec4 evr_bant_hedef[3];
uniform vec4 evr_rampa[5];
uniform vec4 evr_rampa_bant = vec4(0.33, 0.14, 0.0, 0.0);
uniform vec4 evr_rampa_l = vec4(0.333, 0.347, 1.0, 0.0);

float evr_agirlik(vec3 hsv, float ton, float gen) {
	float dh = abs(fract(hsv.x - ton + 0.5) - 0.5);
	return (1.0 - smoothstep(gen * 0.5, gen, dh)) * smoothstep(0.12, 0.3, hsv.y);
}

vec3 evr_rampa_renk(float L) {
	if (L <= evr_rampa[0].w) {
		return evr_rampa[0].rgb * (L / max(evr_rampa[0].w, 0.0001));
	}
	for (int i = 1; i < 5; i++) {
		if (L <= evr_rampa[i].w) {
			return mix(evr_rampa[i - 1].rgb, evr_rampa[i].rgb, (L - evr_rampa[i - 1].w) / max(evr_rampa[i].w - evr_rampa[i - 1].w, 0.0001));
		}
	}
	return evr_rampa[4].rgb;
}

vec3 ev_dis_renk(vec3 src) {
	if (evr_acik <= 0.0) {
		return src;
	}
	vec3 c = clamp(src, 0.0, 1.0);
	float L0 = hr_luma(c);
	vec3 hsv0 = hr_rgb2hsv(c);
	vec3 hsv = hsv0;
	float lk = 1.0;
	for (int i = 0; i < 3; i++) {
		vec4 b = evr_bant[i];
		if (b.y <= 0.0) {
			continue;
		}
		vec4 h = evr_bant_hedef[i];
		float w = evr_agirlik(hsv, b.x, b.y);
		hsv.x = fract(hsv.x + b.z * w);
		if (h.x >= 0.0) {
			hsv.x = fract(hsv.x + (fract(h.x - hsv.x + 0.5) - 0.5) * h.y * w);
		}
		hsv.y = hsv.y * (1.0 + (b.w - 1.0) * w);
		lk *= 1.0 + (h.z - 1.0) * w;
	}
	hsv.y = clamp(hsv.y * evr_doy, 0.0, 1.0);
	vec3 g = hr_hsv2rgb(hsv);
	c = g * (L0 * lk / max(hr_luma(g), 0.0001));
	float L = hr_luma(c);
	vec3 t = evr_ortam.rgb * (L / max(hr_luma(evr_ortam.rgb), 0.0001));
	c += (t - c) * evr_ortam.w;
	c += evr_golge.rgb * (1.0 - L) * (1.0 - L) * evr_golge.w;
	c += (evr_isik.rgb * L - c) * L * L * evr_isik.w;
	c = (c - 0.5) * evr_kontrast + 0.5;
	c = clamp(c * evr_parlak, 0.0, 1.0);
	if (evr_rampa_bant.z > 0.0) {
		float w = evr_agirlik(hsv0, evr_rampa_bant.x, evr_rampa_bant.y);
		float lr = evr_rampa_l.x + (L0 - evr_rampa_l.y) * evr_rampa_l.z + evr_rampa_l.w;
		c = mix(c, evr_rampa_renk(lr), w * evr_rampa_bant.z);
	}
	return c;
}
