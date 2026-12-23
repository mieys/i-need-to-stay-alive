shader_type canvas_item;
render_mode unshaded;

#include "res://scenes/zaman_saat.gdshaderinc"

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D hero_tex0 : filter_nearest, repeat_disable;
uniform sampler2D hero_tex1 : filter_nearest, repeat_disable;
uniform sampler2D hero_tex2 : filter_nearest, repeat_disable;
uniform sampler2D hero_tex3 : filter_nearest, repeat_disable;
uniform vec4 hero_axes[4];
uniform vec4 hero_box[4];
uniform vec4 hero_region[4];
uniform int hero_n = 0;
uniform vec2 view_tl;
uniform vec2 view_size;
uniform vec2 center;
uniform vec2 clock_pos;
uniform float clock_alpha = 0.0;
uniform float front = 0.0;
uniform float front_k = 0.0;
uniform float grade = 0.0;
uniform float tick = 0.0;
uniform vec3 tint = vec3(0.66, 0.90, 1.18);
uniform vec3 glow_col = vec3(0.75, 0.92, 1.0);
uniform float keep_sat = 0.38;

float hero(int i, sampler2D tex, vec2 at) {
	if (i >= hero_n) return 0.0;
	vec2 d = at - hero_box[i].xy;
	vec2 l = hero_axes[i].xy * d.x + hero_axes[i].zw * d.y;
	if (l.x < 0.0 || l.y < 0.0 || l.x >= hero_box[i].z || l.y >= hero_box[i].w) return 0.0;
	return step(0.5, textureLod(tex, hero_region[i].xy + l * hero_region[i].zw, 0.0).a);
}

void fragment() {
	vec2 at = view_tl + SCREEN_UV * view_size;
	vec2 wp = floor(at) + 0.5;
	vec2 p = wp - center;
	float d = length(p * vec2(1.0, 1.25));
	float inside = 1.0 - smoothstep(front - 26.0, front, d);
	float b = front_k > 0.0 ? exp(-pow((d - front + 14.0) / 15.0, 2.0)) * front_k : 0.0;
	vec2 off = floor(-p / max(length(p), 1.0) * b * 7.0 + 0.5);
	vec3 c = texture(screen_tex, SCREEN_UV + off / view_size).rgb;

	float keep = max(max(hero(0, hero_tex0, at), hero(1, hero_tex1, at)), max(hero(2, hero_tex2, at), hero(3, hero_tex3, at)));
	vec2 cp = wp - clock_pos;
	if (clock_alpha > 0.0 && abs(cp.x) < 64.0 && abs(cp.y) < 48.0) {
		vec4 k = clock_at(cp);
		float same = distance(c / max(c.r + c.g + c.b, 0.01), k.rgb / max(k.r + k.g + k.b, 0.01));
		keep = max(keep, step(0.99, k.a) * clock_alpha * step(same, 0.07));
	}

	float y = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 g = mix(vec3(y), c, keep_sat) * tint * (1.0 - 0.1 * tick);
	c = mix(c, g, grade * inside * (1.0 - keep));
	c = mix(c, glow_col, b * 0.34);
	COLOR = vec4(c, 1.0);
}
