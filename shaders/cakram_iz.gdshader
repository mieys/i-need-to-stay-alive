shader_type canvas_item;
render_mode unshaded;

const int MAX_NOKTA = 12;

uniform vec2 noktalar[12];
uniform int adet = 0;
uniform float boy = 1.0;
uniform float yaricap = 12.0;
uniform float kisa_oran = 0.62;
uniform float sanat_px = 0.7475;
uniform vec3 beyaz : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 buz : source_color = vec3(0.741, 0.973, 1.0);
uniform vec3 celik : source_color = vec3(0.627, 0.765, 0.812);
uniform vec3 celik_koyu : source_color = vec3(0.478, 0.569, 0.627);

varying vec2 v_dunya;
varying vec4 v_renk;

void vertex() {
	v_dunya = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	v_renk = COLOR;
}

void fragment() {
	vec2 p = (floor(v_dunya / sanat_px) + 0.5) * sanat_px;
	float en_iyi = 9.0;
	float yan = 0.0;
	float yol = 0.0;
	float s = 0.0;
	for (int i = 0; i < MAX_NOKTA - 1; i++) {
		if (i + 1 >= adet) {
			break;
		}
		vec2 a = noktalar[i];
		vec2 ab = noktalar[i + 1] - a;
		float l = length(ab);
		if (l > 0.001) {
			vec2 yon = ab / l;
			float t = clamp(dot(p - a, yon), 0.0, l);
			float u = clamp((s + t) / boy, 0.0, 1.0);
			float w = yaricap * (1.0 - 0.42 * u * u);
			float d = distance(p, a + yon * t);
			float q = d / max(w, 0.001);
			if (q < en_iyi) {
				en_iyi = q;
				yol = u;
				yan = q * sign(yon.x * (p.y - a.y) - yon.y * (p.x - a.x));
			}
			s += l;
		}
	}
	float u_yan = yan < 0.0 ? yol : yol / kisa_oran;
	float bosluk = mix(0.3, 1.0, pow(clamp(u_yan, 0.0, 1.0), 0.8));
	float q_yan = abs(yan);
	if (en_iyi >= 1.0 || u_yan >= 1.0 || q_yan < bosluk) {
		discard;
	}
	float k = (q_yan - bosluk) / max(1.0 - bosluk, 0.001);
	vec3 renk = k > 0.72 ? beyaz : (k > 0.4 ? buz : (k > 0.16 ? celik : celik_koyu));
	float alfa = u_yan < 0.45 ? 0.9 : (u_yan < 0.74 ? 0.66 : 0.42);
	COLOR = vec4(renk, alfa) * v_renk;
}
