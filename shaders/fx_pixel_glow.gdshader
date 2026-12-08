shader_type canvas_item;
render_mode blend_premul_alpha;

uniform float glow = 0.55;
uniform float glow_core = 0.22;
uniform float breath_speed = 5.0;
uniform vec2 cell_px = vec2(100000.0);
uniform bool additive = false;

varying vec4 v_mod;

void vertex() {
	v_mod = COLOR;
}

void fragment() {
	vec4 f = texture(TEXTURE, UV) * v_mod;
	vec3 halo = vec3(0.0);
	if (glow > 0.0) {
		vec2 t = UV / TEXTURE_PIXEL_SIZE;
		vec2 cell = floor(t / cell_px);
		for (int k = 0; k < 8; k++) {
			float ang = float(k) * 0.785398;
			vec2 d = vec2(cos(ang), sin(ang));
			vec2 ta = t + floor(d * 2.0 + 0.5);
			vec2 tb = t + floor(d * 4.0 + 0.5);
			float wa = all(equal(floor(ta / cell_px), cell)) ? 0.09 : 0.0;
			float wb = all(equal(floor(tb / cell_px), cell)) ? 0.035 : 0.0;
			vec4 a = texture(TEXTURE, ta * TEXTURE_PIXEL_SIZE);
			vec4 b = texture(TEXTURE, tb * TEXTURE_PIXEL_SIZE);
			halo += a.rgb * (a.a * a.a) * wa + b.rgb * (b.a * b.a) * wb;
		}
		float breath = 0.85 + 0.15 * sin(TIME * breath_speed);
		halo *= glow * breath * v_mod.rgb * v_mod.a;
	}
	COLOR = vec4(f.rgb * f.a + halo * (1.0 - f.a * (1.0 - glow_core)), additive ? 0.0 : f.a);
}
