shader_type canvas_item;

const float KARE_HIZ = 8.0;
const float TUR = 14.0;
const vec3 ESKI = vec3(0.506, 0.600, 0.584);
const vec3 YENI = vec3(0.553, 0.651, 0.635);

void fragment() {
	vec4 d = texture(TEXTURE, UV);
	float kare = floor(mod(TIME * KARE_HIZ, TUR));
	float ilk = round(d.r * 255.0 / 20.0);
	float son = round(d.g * 255.0 / 20.0);
	float acik = step(0.5, d.a) * step(ilk, kare) * step(kare, son);
	COLOR = vec4((ilk < 3.0 || kare >= son) ? ESKI : YENI, acik);
}
