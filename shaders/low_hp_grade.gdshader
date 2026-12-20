shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float edge : hint_range(0.0, 1.0) = 0.0;
uniform float aspect = 1.7778;
uniform float desaturate = 0.28;
uniform vec3 blood_tone = vec3(1.55, 0.78, 0.76);
uniform float blood_mix = 0.32;
uniform float dim = 0.06;
uniform float dim_far = 0.38;
uniform vec2 focus = vec2(0.5);
uniform float focus_inner = 0.16;
uniform float focus_outer = 0.85;
uniform float death : hint_range(0.0, 1.0) = 0.0;
uniform float death_desaturate = 0.75;
uniform float death_blood = 0.55;
uniform float death_dim = 0.28;
uniform float death_dim_far = 0.5;

void fragment() {
	vec3 color = textureLod(screen_tex, SCREEN_UV, 0.0).rgb;
	float luma = dot(color, vec3(0.299, 0.587, 0.114));
	color = mix(color, vec3(luma), mix(desaturate * edge, death_desaturate, death));
	color = mix(color, vec3(luma) * blood_tone, mix(blood_mix * edge, death_blood, death));
	float far = smoothstep(focus_inner, focus_outer, length((UV - focus) * vec2(aspect, 1.0)));
	color *= 1.0 - mix(edge * (dim + dim_far * far), death_dim + death_dim_far * far, death);
	COLOR = vec4(color, 1.0);
}
