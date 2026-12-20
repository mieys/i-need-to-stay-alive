shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
uniform sampler2D light_map : filter_linear;

uniform vec3 ambient = vec3(1.0);
uniform float saturation = 1.0;
uniform vec3 lift = vec3(0.0);
uniform float light_gain = 0.0;
uniform float glow_gain = 0.0;
uniform float bloom_threshold = 0.2;
uniform float day_glow = 0.0;

uniform float light_knee = 0.4;
uniform float light_ceiling = 0.56;
uniform float light_map_scale = 2.0;

uniform float light_pixel_size = 1.0;
uniform float light_step = 0.0;
uniform float light_dither = 0.0;
uniform vec2 view_origin = vec2(0.0);
uniform float view_zoom = 1.0;
uniform vec2 view_size = vec2(1920.0, 1080.0);
uniform vec2 map_origin = vec2(0.0);
uniform float map_zoom = 1.0;
uniform vec2 map_uv_scale = vec2(0.000520833, 0.000925926);

uniform float tone_k = 0.0;
uniform vec3 tone_shadow = vec3(1.0);
uniform vec3 tone_light = vec3(1.0);
uniform vec3 tone_low = vec3(1.0);
uniform vec3 tone_high = vec3(1.0);
uniform vec3 tone_sun = vec3(0.0);

const float BAYER4[16] = {
	0.0 / 16.0, 8.0 / 16.0, 2.0 / 16.0, 10.0 / 16.0,
	12.0 / 16.0, 4.0 / 16.0, 14.0 / 16.0, 6.0 / 16.0,
	3.0 / 16.0, 11.0 / 16.0, 1.0 / 16.0, 9.0 / 16.0,
	15.0 / 16.0, 7.0 / 16.0, 13.0 / 16.0, 5.0 / 16.0};

float soft_cap(float m) {
	if (m <= light_knee) {
		return m;
	}
	float room = light_ceiling - light_knee;
	if (room <= 0.0001) {
		return light_knee;
	}
	return light_knee + room * (1.0 - exp(-(m - light_knee) / room));
}

vec3 pixel_light(vec2 uv) {
	vec2 world = (uv * view_size - view_origin) / view_zoom;
	vec2 cell = floor(world / light_pixel_size);
	vec2 center = (cell + 0.5) * light_pixel_size;
	vec3 raw = texture(light_map, (center * map_zoom + map_origin) * map_uv_scale).rgb * (light_map_scale * light_gain);
	float m0 = max(raw.r, max(raw.g, raw.b));
	if (m0 <= 0.0001) {
		return vec3(0.0);
	}
	raw *= soft_cap(m0) / m0;
	if (light_step <= 0.0) {
		return raw;
	}
	float m = max(raw.r, max(raw.g, raw.b));
	float x = m / light_step;
	float f = fract(x);
	float t = light_dither > 0.001 ? clamp((f - 0.5) / light_dither + 0.5, 0.0, 1.0) : step(0.5, f);
	ivec2 b = ivec2(mod(cell, 4.0));
	float threshold = BAYER4[b.y * 4 + b.x] + 0.5 / 16.0;
	float q = (floor(x) + (t > threshold ? 1.0 : 0.0)) * light_step;
	return raw * (q / m);
}

vec3 day_tone(vec3 src, vec2 uv) {
	vec3 c = src;
	float y = dot(c, vec3(0.299, 0.587, 0.114));
	c *= 1.0 + (tone_shadow - 1.0) * (1.0 - smoothstep(0.08, 0.34, y));
	c *= 1.0 + (tone_light - 1.0) * smoothstep(0.25, 0.75, y);
	c = clamp(c, vec3(0.0), vec3(1.0));
	c = mix(c, c * c * (3.0 - 2.0 * c), 0.3);
	float t = smoothstep(0.1, 0.95, (uv.x * 0.6 + (1.0 - uv.y) * 0.8) / 1.4);
	c = c * mix(tone_low, tone_high, t) + tone_sun * (t * t * t);
	return mix(c, min(c, src), smoothstep(0.7, 1.0, max(src.r, max(src.g, src.b))));
}

void fragment() {
	vec3 scene = texture(screen_texture, SCREEN_UV).rgb;
	if (tone_k > 0.0) {
		scene = mix(scene, day_tone(scene, UV), tone_k);
	}
	vec3 light = pixel_light(UV);
	float lit = clamp(max(light.r, max(light.g, light.b)), 0.0, 1.0);

	float luma = dot(scene, vec3(0.299, 0.587, 0.114));
	vec3 col = mix(vec3(luma), scene, mix(saturation, 1.0, lit));

	vec3 illumination = max(ambient, min(ambient + light, vec3(1.0)));
	vec3 bloom = max(light - vec3(bloom_threshold), vec3(0.0)) / (1.0 - bloom_threshold);
	col = col * illumination + lift * (1.0 - lit) + bloom * bloom * glow_gain;
	col += light * day_glow;
	COLOR = vec4(col, 1.0);
}
