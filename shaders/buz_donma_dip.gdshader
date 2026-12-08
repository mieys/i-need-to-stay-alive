shader_type canvas_item;

uniform float frame_w = 16.0;
uniform float atlas_w = 432.0;
uniform float atlas_h = 32.0;
uniform float frames_per_variant = 9.0;
uniform float fade_px = 4.0;
uniform float jag_px = 2.0;
uniform float round_px = 3.0;

float hash1(float n) {
	n = fract(n * 0.1031);
	n *= n + 33.33;
	n *= n + n;
	return fract(n);
}

void fragment() {
	float col = floor(UV.x * atlas_w);
	float lx = mod(col, frame_w);
	float variant = floor(col / (frame_w * frames_per_variant));
	float d = atlas_h - 1.0 - floor(UV.y * atlas_h);
	float half_w = (frame_w - 1.0) * 0.5;
	float edge = abs(lx - half_w) / half_w;
	float cut = floor(hash1(lx + 17.0 * variant + 3.0) * (jag_px + 1.0)) + floor(edge * edge * round_px + 0.5);
	float a = d < cut ? 0.0 : clamp((d - cut + 1.0) / (fade_px + 1.0), 0.0, 1.0);
	COLOR.a *= a;
}
