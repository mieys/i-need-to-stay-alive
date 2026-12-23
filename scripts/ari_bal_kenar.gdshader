shader_type canvas_item;

uniform float yayilma = 0.0;
uniform float guc = 0.0;
uniform float parilti = -999.0;
uniform float gobek = 0.0;
uniform float boy = 40.0;

varying vec2 yer;

void vertex() {
	yer = VERTEX;
}

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	vec2 s = TEXTURE_PIXEL_SIZE;
	float komsu = min(texture(TEXTURE, UV - vec2(0.0, s.y)).a, texture(TEXTURE, UV - vec2(s.x, 0.0)).a);
	vec2 p = floor(yer);
	float dal = 0.075 * sin(p.x * 0.69 + 0.6) + 0.05 * sin(p.x * 0.32 + 2.1);
	float acik = yayilma - abs(p.y - gobek) / boy + dal;
	vec4 c = vec4(0.0);
	if (t.a > 0.5 && komsu < 0.5 && acik > 0.0) {
		bool parlak = acik < 0.16 || abs(p.x * 0.56 + p.y * 1.12 - parilti) < 5.0;
		c = vec4(parlak ? vec3(1.0, 0.96, 0.78) : vec3(1.0, 0.76, 0.27), 0.9 * guc);
	}
	COLOR = c;
}
