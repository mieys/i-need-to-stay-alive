shader_type canvas_item;

uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec3 flash_color : source_color = vec3(0.953, 0.902, 0.8);

// Donma: yaratigin kendi rengini buz mavisine cevirir (fx_ice_freeze_status.gd surer).
// frost_line: sprite'in yerel y'si; bunun altindaki pikseller donmus sayilir (ayaktan yukari yayilir).
uniform float frost_amount : hint_range(0.0, 1.0) = 0.0;
uniform float frost_line = -100000.0;
uniform float frost_soft = 2.0;
uniform vec3 frost_dark : source_color = vec3(0.11, 0.2, 0.36);
uniform vec3 frost_mid : source_color = vec3(0.4, 0.62, 0.88);
uniform vec3 frost_light : source_color = vec3(0.84, 0.94, 1.0);

varying float v_local_y;

void vertex() {
	v_local_y = VERTEX.y;
}

vec3 ice_ramp(float l) {
	return l < 0.5 ? mix(frost_dark, frost_mid, l * 2.0) : mix(frost_mid, frost_light, (l - 0.5) * 2.0);
}

void fragment() {
	vec4 c = COLOR;
	vec3 rgb = c.rgb;
	if (frost_amount > 0.0) {
		float cover = smoothstep(frost_line - frost_soft, frost_line + frost_soft, floor(v_local_y) + 0.5) * frost_amount;
		float l = dot(rgb, vec3(0.299, 0.587, 0.114));
		vec3 ice = ice_ramp(clamp(l * 1.05 + 0.08, 0.0, 1.0));
		ice = mix(ice, rgb * vec3(0.7, 0.85, 1.1), 0.2);
		float above = texture(TEXTURE, UV - vec2(0.0, TEXTURE_PIXEL_SIZE.y)).a;
		float rim = step(0.5, c.a) * (1.0 - step(0.5, above));
		ice = mix(ice, frost_light, rim * 0.4);
		rgb = mix(rgb, ice, cover * 0.85);
	}
	COLOR = vec4(mix(rgb, flash_color, flash_amount), c.a);
}
