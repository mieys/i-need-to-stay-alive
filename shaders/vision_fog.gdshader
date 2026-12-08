shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
uniform sampler2D fog_mask : filter_linear;

uniform vec4 fog_tint : source_color = vec4(0.04, 0.07, 0.16, 1.0);
uniform float fog_darkness : hint_range(0.0, 1.0) = 0.70;
uniform float fog_desaturation : hint_range(0.0, 1.0) = 0.35;
uniform vec2 mask_blur_uv = vec2(0.0);

const int BLUR_TAPS = 16;
const float GOLDEN_ANGLE = 2.39996323;

float blurred_visibility(vec2 uv) {
	float sum = texture(fog_mask, uv).r;
	for (int i = 0; i < BLUR_TAPS; i++) {
		float radius = sqrt((float(i) + 0.5) / float(BLUR_TAPS));
		float angle = float(i) * GOLDEN_ANGLE;
		vec2 offset = vec2(cos(angle), sin(angle)) * radius * mask_blur_uv;
		sum += texture(fog_mask, uv + offset).r;
	}
	return sum / float(BLUR_TAPS + 1);
}

void fragment() {
	float fog = 1.0 - (mask_blur_uv.x > 0.0 ? blurred_visibility(UV) : texture(fog_mask, UV).r);

	vec3 scene = texture(screen_texture, SCREEN_UV).rgb;
	float luma = dot(scene, vec3(0.299, 0.587, 0.114));
	vec3 fogged = mix(mix(scene, vec3(luma), fog_desaturation), fog_tint.rgb, fog_darkness);
	COLOR = vec4(mix(scene, fogged, fog), 1.0);
}
