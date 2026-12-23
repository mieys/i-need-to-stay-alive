shader_type canvas_item;

uniform float amount : hint_range(0.0, 1.0) = 1.0;
uniform vec3 rim : source_color = vec3(0.70, 0.22, 0.28);
uniform float inner_a = 0.5;
uniform float outer_a = 0.75;
uniform vec3 tint : source_color = vec3(0.50, 0.26, 0.30);
uniform float tint_k = 0.35;
uniform float dim = 0.82;
uniform vec3 eye : source_color = vec3(1.0, 0.45, 0.42);

const vec3 EYE = vec3(1.0, 0.9412, 0.9686);
varying vec4 modulate;

void vertex() {
	modulate = COLOR;
}

float lum(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

bool white(vec4 c) {
	return c.a > 0.5 && distance(c.rgb, EYE) < 0.03;
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec4 tex = texture(TEXTURE, UV);
	vec4 l = texture(TEXTURE, UV - vec2(px.x, 0.0));
	vec4 r = texture(TEXTURE, UV + vec2(px.x, 0.0));
	vec4 u = texture(TEXTURE, UV - vec2(0.0, px.y));
	vec4 d = texture(TEXTURE, UV + vec2(0.0, px.y));
	float breathe = 0.82 + 0.18 * sin(TIME * 2.4);
	vec4 o;
	if (tex.a > 0.01) {
		float y = lum(tex.rgb);
		vec3 t = tint * (y / max(lum(tint), 0.001));
		vec3 c = mix(tex.rgb, clamp(t, 0.0, 1.0), tint_k) * dim;
		float edge = max(step(u.a, 0.5), 0.55 * max(step(l.a, 0.5), step(r.a, 0.5)));
		c = mix(c, rim, edge * inner_a * breathe);
		if (white(tex)) {
			c = mix(eye, vec3(1.0), 0.55);
		} else if (y < 0.2 && (white(l) || white(r))) {
			c = eye;
		}
		o = vec4(mix(tex.rgb, c, amount), tex.a);
	} else {
		float near = step(0.5, max(max(l.a, r.a), max(u.a, d.a)));
		o = vec4(rim, near * outer_a * breathe * amount);
	}
	COLOR = o * modulate;
}
