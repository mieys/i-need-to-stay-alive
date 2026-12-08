shader_type canvas_item;
render_mode unshaded, blend_add;

uniform float glow = 0.55;
uniform float breath_speed = 5.0;
uniform float reach = 4.0;
uniform float near_w = 0.03;
uniform float far_w = 0.005;

varying vec2 lp;
varying vec4 vcol;

void vertex() {
	VERTEX += (UV * 2.0 - 1.0) * reach;
	lp = VERTEX;
	vcol = COLOR;
}

void fragment() {
	vec2 du = max(fwidth(UV), vec2(1e-6));
	vec2 size = fwidth(lp) / du;
	vec2 p = floor(UV * size) + 0.5;
	vec2 out_d = max(max(vec2(reach) - p, p - (size - vec2(reach))), vec2(0.0));
	float d = ceil(max(out_d.x, out_d.y));
	float wgt = d <= 0.0 ? 0.0 : (d <= 2.0 ? near_w : (d <= reach ? far_w : 0.0));
	float breath = 0.85 + 0.15 * sin(TIME * breath_speed);
	COLOR = vec4(vcol.rgb * (vcol.a * vcol.a * wgt * glow * breath), 1.0);
}
