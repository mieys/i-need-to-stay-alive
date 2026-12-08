shader_type canvas_item;

uniform vec4 shield_color : source_color = vec4(0.3, 0.75, 1.0, 1.0);
uniform vec4 glow_color : source_color = vec4(0.85, 0.98, 1.0, 1.0);
uniform float pixel_size = 54.0;
uniform float time_speed = 2.2;
uniform float flash_amount = 0.0;
uniform float pulse = 0.0;

void fragment() {
	vec2 grid_uv = floor(UV * pixel_size) / pixel_size;

	vec2 center = vec2(0.5);
	float dist = distance(grid_uv, center);

	if (dist > 0.5) {
		discard;
	}

	vec2 offset = grid_uv - center;
	float r = 0.5;
	float z_sq = r * r - dot(offset, offset);
	float z = sqrt(max(0.0, z_sq));

	float rim = 1.0 - (z / r);
	rim = pow(rim, 2.5);

	float time = TIME * time_speed;
	float ripple = sin(grid_uv.x * 24.0 + time) * cos(grid_uv.y * 24.0 - time * 0.7);
	ripple += sin((grid_uv.x - grid_uv.y) * 18.0 + time * 1.4);
	ripple = (ripple + 2.0) / 4.0;

	float spark_noise = fract(sin(dot(grid_uv + floor(time * 6.0) * 0.1, vec2(12.9898, 78.233))) * 43758.5453);
	float spark = step(0.97, spark_noise);

	vec4 final_color = mix(shield_color, glow_color, rim + ripple * 0.35);

	if (flash_amount > 0.0) {
		final_color = mix(final_color, vec4(1.0, 1.0, 1.0, 1.0), flash_amount * 0.75);
	}

	float alpha = mix(0.15, 0.85, rim);
	alpha += ripple * 0.18;
	alpha += spark * 0.18;

	alpha *= (0.85 + pulse * 0.15);

	alpha = clamp(alpha, 0.0, 1.0);

	COLOR = vec4(final_color.rgb, final_color.a * alpha);
}
