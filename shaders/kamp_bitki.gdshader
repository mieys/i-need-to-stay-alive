shader_type canvas_item;

uniform sampler2D veri : filter_nearest;
uniform vec2 dunya_size = vec2(384.0, 216.0);
uniform float strength = 1.4;
uniform float kisa_genlik = 0.35;
uniform float boy_genlik = 0.022;
uniform float hiz = 0.54;
uniform float egri_ussu = 1.8;
uniform float esinti_gucu = 0.35;

void fragment() {
	vec2 p = UV * dunya_size;
	ivec2 c = ivec2(floor(p));
	vec4 v = texelFetch(veri, c, 0) * 255.0;
	COLOR = vec4(0.0);
	if (v.a > 127.0) {
		float h = clamp((v.r - (float(c.y) + 0.5)) / max(v.g, 1.0), 0.0, 1.0);
		float k = pow(h, egri_ussu);
		float faz = v.b / 255.0;
		float genlik = min(strength, kisa_genlik + v.g * boy_genlik);
		float t = TIME * hiz + faz * 6.2832;
		float esinti = sin(TIME * hiz * 0.39 - p.x * 0.004 * 6.2832) * esinti_gucu;
		float sway = genlik * (sin(t) * 0.7 + sin(t * 0.53 + faz * 5.0) * 0.3 + esinti) * k;
		ivec2 sc = ivec2(floor(p - vec2(sway, 0.0)));
		sc.x = clamp(sc.x, 0, int(dunya_size.x) - 1);
		vec4 v2 = texelFetch(veri, sc, 0) * 255.0;
		if (v2.a > 127.0 && abs(v2.r - v.r) < 0.5 && abs(v2.g - v.g) < 0.5 && abs(v2.b - v.b) < 0.5) {
			COLOR = texelFetch(TEXTURE, sc, 0);
		}
	}
}
