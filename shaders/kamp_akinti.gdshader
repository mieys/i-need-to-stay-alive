shader_type canvas_item;

uniform sampler2D dizin : filter_nearest;
uniform sampler2D serit : filter_nearest;
uniform vec2 dunya_size = vec2(960.0, 540.0);
uniform float kare_sayisi = 72.0;
uniform float fps = 7.0;

void fragment() {
	ivec2 c = ivec2(floor(UV * dunya_size));
	vec4 d = texelFetch(dizin, c, 0);
	COLOR = vec4(0.0);
	if (d.a > 0.5) {
		int i = int(round(d.r * 255.0)) + int(round(d.g * 255.0)) * 256;
		int k = int(mod(floor(TIME * fps), kare_sayisi));
		COLOR = texelFetch(serit, ivec2(i, k), 0);
	}
}
