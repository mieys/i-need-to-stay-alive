shader_type canvas_item;
render_mode unshaded;

uniform vec4 renk : source_color = vec4(0.3, 0.75, 1.0, 1.0);
uniform float oran = 0.0;
uniform float guc = 1.0;
uniform float sonuk = 0.3;
uniform float parla = 0.0;

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float yan = oran > 0.0 ? step(t.b, oran) : 0.0;
	float uc = yan * (1.0 - smoothstep(0.0, 0.07, oran - t.b)) * step(oran, 0.999);
	float cizgi = t.r * clamp(max(sonuk, yan * guc) + parla, 0.0, 1.0);
	float hale = t.g * clamp(sonuk * 0.22 + yan * guc * 0.62 + uc * guc * 0.25 + parla * 0.7, 0.0, 1.0);
	float beyaz = t.r * clamp(yan * guc * 0.45 + uc * guc * 0.3 + parla * 0.5, 0.0, 0.85);
	COLOR = vec4(mix(renk.rgb, vec3(1.0), beyaz), max(cizgi, hale));
}
