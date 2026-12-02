shader_type canvas_item;

// Matthew pasifi "Yıldırım Hızı" hayalet kopyası (madde 781; prototip tools/proto_20261117/matthew_pasif, kullanıcı seçimi A).
// Karakter karesinin kopyası DÜZ renkli silüet: dolu texel = düğümün rengi/alfası (self_modulate x miras modulate), silüetin hemen
// dışındaki 1 texel'lik halka = sabit sarı hale, kopyanın alfasının %35'i (prototipteki "hafif hale"). Dither YOK.
// Renk vertex()'te okunur: fragment()'teki COLOR zaten vertex x doku.

uniform vec4 halo_color : source_color = vec4(0.98, 0.816, 0.204, 1.0);
uniform float halo_alpha = 0.35;

varying vec4 vcol;

void vertex() {
	vcol = COLOR;
}

void fragment() {
	if (texture(TEXTURE, UV).a >= 0.5) {
		COLOR = vcol;
	} else {
		vec2 px = TEXTURE_PIXEL_SIZE;
		float n = texture(TEXTURE, UV + vec2(px.x, 0.0)).a + texture(TEXTURE, UV - vec2(px.x, 0.0)).a
				+ texture(TEXTURE, UV + vec2(0.0, px.y)).a + texture(TEXTURE, UV - vec2(0.0, px.y)).a;
		if (n < 0.5) {
			discard;
		}
		COLOR = vec4(halo_color.rgb, vcol.a * halo_alpha);
	}
}
