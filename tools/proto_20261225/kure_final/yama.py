import re
s=open('fx.gd',encoding='utf8').read()
def rep(a,b,n=1):
    global s
    assert s.count(a)>=1,a
    s=s.replace(a,b)
# patlama: ucusan bulut puflari + savrulan yildizlar
i=s.index('const BOOM := '); j=s.index('const BELT := ')
s=s[:i]+'''const BOOM := COMMON + """
uniform float R = 70.0;
uniform float seed = 0.0;
void fragment() {
	vec2 p = cellp();
	float u = clamp(t, 0.0, 1.0);
	float ex = 1.0 - pow(1.0 - min(u * 1.9, 1.0), 3.0);
	float best = -1.0; float hy = 0.0; float sum = 0.0;
	for (int i = 0; i < 22; i++) {
		float fi = float(i);
		float a = fi * 2.39996 + seed;
		float k = sqrt((fi + 0.3) / 22.0);
		float rnd = h3(ivec3(i, int(seed * 10.0), 3));
		float rnd2 = h3(ivec3(i, int(seed * 10.0), 9));
		vec2 c = vec2(cos(a), sin(a) * 0.70) * R * k * (0.86 * ex + 0.10 * u);
		c.y -= u * u * (6.0 + 16.0 * rnd) + ex * R * 0.08 * (1.0 - k);
		float start = 0.16 + 0.34 * rnd2 + 0.10 * (1.0 - k);
		float shrink = 1.0 - smoothstep(start, start + 0.46, u);
		float pr = R * mix(0.36, 0.21, k) * (0.8 + 0.5 * rnd) * min(1.0, 0.35 + ex) * shrink;
		if (pr < 1.0) continue;
		vec2 d = (p - c) / pr;
		float l = 1.0 - dot(d, d);
		if (l > 0.0) {
			float h = sqrt(l) * pr + (1.0 - k) * R * 0.10;
			sum += l;
			if (h > best) { best = h; hy = d.y * 0.75 + d.x * 0.30; }
		}
	}
	vec4 col = vec4(0.0);
	if (best > 0.0) {
		float heat = 1.0 - smoothstep(0.0, 0.62, u);
		float mass = length(vec2(p.x, p.y / 0.74)) / R;
		float tone = 0.46 - hy * 0.22 - p.y / R * 0.16 + heat * (0.52 - mass * 0.50) + min(sum, 2.0) * 0.05;
		if (u < 0.07) tone = 1.0;
		col = vec4(ramp(clamp(tone, 0.16, 1.0)), 0.93);
	}
	for (int i = 0; i < 9; i++) {
		float fi = float(i);
		float a = (fi + 0.6 * h3(ivec3(i, 5, int(seed)))) * TAU / 9.0 + seed;
		float sp = 0.85 + 0.45 * h3(ivec3(i, 8, int(seed)));
		vec2 c = vec2(cos(a), sin(a) * 0.72) * R * 1.12 * sp * ex;
		c.y += -34.0 * sin(PI * min(u * 1.25, 1.0)) * sp + 10.0 * u;
		c = (floor(c / PX) + 0.5) * PX;
		float rad = 12.5 * sp * smoothstep(0.02, 0.12, u) * (1.0 - smoothstep(0.55, 0.98, u));
		if (rad < 1.5) continue;
		vec4 s = starc(p - c, rad, t * 6.0 * (h3(ivec3(i, 2, 2)) - 0.5));
		if (s.a > 0.0) col = s;
	}
	COLOR = col;
}
"""
const GLOW := COMMON + """
uniform float R = 40.0;
uniform float a = 0.3;
void fragment() {
	float r = 1.0 - clamp(length(cellp()) / R, 0.0, 1.0);
	COLOR = vec4(0.45, 0.82, 1.0, a * r * r);
}
"""
'''+s[j:]
rep('"belt": BELT}','"belt": BELT, "glow": GLOW}')
# puruzsuz isik
rep('var gl: Sprite2D = YT.make_glow(self)','var gl := panel("glow", Vector2(110, 110), 57)')
s=re.sub(r'YT\.set_glow\(gl, ([^,]+), (.+), YT\.C2, (.+)\)\n',lambda m:f'glow(gl, {m[1]}, {m[2]}, {m[3]})\n',s)
rep('func hurt(','func glow(n: Node2D, at: Vector2, r: float, a: float) -> void:\n\tplace(n, at)\n\tsetp(n, {"R": minf(r, 108.0), "a": a})\n\n\nfunc hurt(')
rep('Vector2(r * 1.35, r * 1.25), 58','Vector2(r * 1.9, r * 1.9), 58')
rep('boom(at, 72.0, 0.75)','boom(at, 72.0, 0.8)')
rep('shards(at, 14, 90.0, 190.0)','shards(at, 10, 90.0, 190.0)')
# kure
rep('smoothstep(0.36, 0.72, neb) * 0.52 + lit * 0.24','pow(1.0 - abs(neb - 0.5) * 2.0, 5.0) * 0.36 + lit * 0.27')
rep('float v = 0.02 +','float v = 0.09 +')
rep('flash * 0.35;','flash * 0.22;')
rep('flash = minf(0.7, flash + 0.35)','flash = minf(0.5, flash + 0.3)')
# kusak arka
rep('Vector2(80, 60), -1)','Vector2(80, 60), player.z_index)')
rep('\tvar gr := PackedFloat32Array()','\tprint("KY z ", player.z_index, " ", player.get_parent().name, " ", foes[0].z_index)\n\tvar gr := PackedFloat32Array()')
rep('func shield_lights(','''func best_dir(from: Vector2) -> Vector2:
	var bd := Vector2.RIGHT
	var bn := -1
	for i in 32:
		var d := Vector2.from_angle(TAU * float(i) / 32.0)
		var c := 0
		for e in near(from, 250.0):
			var v: Vector2 = e.global_position + Vector2(0, -14) - from
			if v.dot(d) > 0.0 and absf(v.dot(d.orthogonal())) < 34.0:
				c += 1
		if c > bn:
			bn = c
			bd = d
	return bd


func shield_lights(''')
rep('near(pos + Vector2(0, shown * 0.4), shown + 9.0)','near(pos + Vector2(0, 12), shown + 9.0)')
open('fx.gd','w',encoding='utf8',newline='\n').write(s)
c=open('cek.gd',encoding='utf8').read()
a=c.index('\t\t\t\t\tvar c: Vector2 = fx.call("crowd_at", _p.global_position, 170.0'); b=c.index('\t\t\t"C":')
c=c[:a]+'''\t\t\t\t\tvar from: Vector2 = _p.global_position + Vector2(0, -20)
\t\t\t\t\tfx.call("dev_kure", from, fx.call("best_dir", from))
'''+c[b:]
open('cek.gd','w',encoding='utf8',newline='\n').write(c)
