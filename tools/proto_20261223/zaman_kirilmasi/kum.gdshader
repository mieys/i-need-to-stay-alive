shader_type canvas_item;
render_mode unshaded;

uniform vec2 size = vec2(64.0, 96.0);
uniform float left = 1.0;
uniform float rot = 0.0;
uniform float t = 0.0;
uniform float alpha = 1.0;
uniform float grow = 1.0;

const vec3 OUT = vec3(0.23, 0.13, 0.10);
const vec3 W1 = vec3(0.55, 0.33, 0.14);
const vec3 W2 = vec3(0.90, 0.66, 0.26);
const vec3 W3 = vec3(1.0, 0.90, 0.58);
const vec3 S1 = vec3(0.93, 0.62, 0.22);
const vec3 S2 = vec3(1.0, 0.84, 0.42);
const vec3 GL = vec3(0.80, 0.93, 1.0);

float bulb(float y) {
	float a = abs(y);
	if (a > 26.0) return 0.0;
	float k = clamp(a / 22.0, 0.0, 1.0);
	return 1.6 + 13.4 * pow(sin(k * PI * 0.5), 1.5);
}

void fragment() {
	vec2 p = floor(UV * size) + 0.5 - size * 0.5;
	p /= grow;
	p = vec2(p.x * cos(rot) - p.y * sin(rot), p.x * sin(rot) + p.y * cos(rot));
	p = floor(p) + 0.5;
	vec4 c = vec4(0.0);
	float ax = abs(p.x);
	float ay = abs(p.y);
	if (ay > 26.0 && ay < 33.0 && ax < 20.0) {
		c = vec4(ay > 32.0 || ax > 19.0 || ay < 27.0 ? OUT : (p.y * sign(p.y) < 29.0 ? W3 : (ay < 31.0 ? W2 : W1)), 1.0);
	} else if (ay <= 26.0) {
		float w = bulb(p.y);
		if (ax < w) {
			c = vec4(GL, 0.26);
			float top = -26.0 + (1.0 - left) * 22.0;
			float bot = 26.0 - (1.0 - left) * 17.0 + ax * 0.35;
			if (p.y < 0.0 && p.y > top + (1.0 - ax / 14.0) * 2.0) c = vec4(p.y < top + 3.5 ? S2 : S1, 0.95);
			if (p.y > 0.0 && p.y > bot) c = vec4(p.y < bot + 2.0 ? S2 : S1, 0.95);
			if (left > 0.02 && ax < 1.0 && p.y > -2.0 && p.y < bot) c = vec4(S2, 1.0);
			if (p.x < -w + 4.0 && p.x > -w + 2.0 && ay > 8.0 && ay < 22.0) c = vec4(vec3(1.0), 0.75);
		} else if (ax < w + 1.3) {
			c = vec4(GL, 0.9);
		}
		if (ax > 16.0 && ax < 19.0) c = vec4(ax < 17.0 ? W3 : (ax < 18.0 ? W2 : OUT), 1.0);
	}
	COLOR = vec4(c.rgb, c.a * alpha);
}
