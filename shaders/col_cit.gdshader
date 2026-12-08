shader_type canvas_item;
#include "res://shaders/harita_renk.gdshaderinc"

const vec3 HEDEF = vec3(176.0, 128.0, 82.0) / 255.0;
const vec3 YW = vec3(0.299, 0.587, 0.114);
const vec3 IW = vec3(0.596, -0.274, -0.322);
const vec3 QW = vec3(0.211, -0.523, 0.312);

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec3 rgb = tex.rgb;
	if (tex.a >= 0.9) {
		float y = dot(rgb, YW);
		float m = length(vec2(dot(rgb, IW), dot(rgb, QW)));
		vec2 iq = m * normalize(vec2(dot(HEDEF, IW), dot(HEDEF, QW)));
		rgb = clamp(vec3(y + 0.956 * iq.x + 0.621 * iq.y, y - 0.272 * iq.x - 0.647 * iq.y, y - 1.106 * iq.x + 1.703 * iq.y), 0.0, 1.0);
	}
	COLOR = vec4(rgb, tex.a);
	if (COLOR.a > 0.0) { COLOR.rgb = harita_renk(COLOR.rgb); }
}
