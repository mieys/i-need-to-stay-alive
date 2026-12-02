shader_type canvas_item;

// Assasin Çocuk pasifi "Bıçak Uzmanlığı" görseli "Gölge Yankısı" (kullanıcı seçimi 2026-11-16, madde 770; prototip C:
// tools/proto_20261116/assasin_pasif/). Karakterin bir karesinin kopyası DÜZ renkli silüet olarak çizilir: dolu texel = düğümün
// renk/alfası (self_modulate x miras modulate - görünmezlik saydamlığı, ulti koyu tonu da çarpılır), saydam texel atılır. Dither YOK.
// Renk vertex()'te okunur: fragment()'teki COLOR zaten vertex x doku (doku rengi silüete karışmasın diye ayrı taşınır).

varying vec4 vcol;

void vertex() {
	vcol = COLOR;
}

void fragment() {
	if (texture(TEXTURE, UV).a < 0.5) {
		discard;
	}
	COLOR = vcol;
}
