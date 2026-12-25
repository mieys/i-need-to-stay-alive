extends Node2D


const PX := 0.903
const HIST := 16
const COMMON := """
shader_type canvas_item;
render_mode unshaded;
const float PX = 0.903;
varying vec2 lp;
uniform vec2 org = vec2(0.0);
uniform float t = 0.0;
void vertex() { lp = VERTEX; }
float h3(ivec3 q) {
	uint n = (uint(q.x) * 1597334677u) ^ (uint(q.y) * 3812015801u) ^ (uint(q.z) * 2798796415u);
	n = (n ^ (n >> 15u)) * 2246822519u; n ^= n >> 13u; n *= 3266489917u; n ^= n >> 16u;
	return float(n & 65535u) / 65535.0;
}
float vn(vec3 p) {
	ivec3 i = ivec3(floor(p)); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(h3(i), h3(i + ivec3(1,0,0)), f.x), mix(h3(i + ivec3(0,1,0)), h3(i + ivec3(1,1,0)), f.x), f.y);
	float b = mix(mix(h3(i + ivec3(0,0,1)), h3(i + ivec3(1,0,1)), f.x), mix(h3(i + ivec3(0,1,1)), h3(i + ivec3(1,1,1)), f.x), f.y);
	return mix(a, b, f.z);
}
float fbm(vec3 p) { return vn(p) * 0.65 + vn(p * 2.1 + 7.3) * 0.35; }
vec3 ramp(float v) {
	if (v < 0.14) return vec3(0.055, 0.125, 0.345);
	if (v < 0.30) return vec3(0.086, 0.271, 0.608);
	if (v < 0.48) return vec3(0.165, 0.561, 0.878);
	if (v < 0.66) return vec3(0.361, 0.784, 1.0);
	if (v < 0.82) return vec3(0.682, 0.918, 1.0);
	if (v < 0.95) return vec3(0.91, 0.984, 1.0);
	return vec3(1.0);
}
vec2 cellp() { return (floor(lp / PX) + 0.5) * PX; }
float starv(vec2 p, float r, float ang) {
	float c = cos(ang), s = sin(ang);
	vec2 q = abs(vec2(c * p.x - s * p.y, s * p.x + c * p.y)) / r;
	float m = pow(q.x, 0.62) + pow(q.y, 0.62);
	vec2 d = abs(vec2(q.x - q.y, q.x + q.y)) * 0.7071 / 0.6;
	float k = pow(d.x, 0.7) + pow(d.y, 0.7);
	return min(m, k);
}
vec4 starc(vec2 p, float r, float ang) {
	float v = starv(p, r, ang);
	if (v < 1.0) {
		float c = cos(ang), s = sin(ang);
		vec2 q = vec2(c * p.x - s * p.y, s * p.x + c * p.y);
		float side = q.x * q.y > 0.0 ? 0.0 : 0.17;
		return vec4(ramp(clamp(1.08 - v * 0.42 - side * smoothstep(0.35, 0.6, v), 0.5, 1.0)), 1.0);
	}
	if (starv(p, r + 2.6, ang) < 1.0) return vec4(ramp(0.2), 0.9);
	return vec4(0.0);
}
"""
const TRAIL := """
uniform vec2 hist[16];
uniform float tw = 20.0;
vec4 trail(vec2 p, vec2 dir) {
	float best = -1.0; float bu = 1.0;
	for (int i = 0; i < 15; i++) {
		vec2 a = hist[i]; vec2 b = hist[i + 1]; vec2 ab = b - a;
		float f = clamp(dot(p - a, ab) / max(dot(ab, ab), 0.001), 0.0, 1.0);
		float u = (float(i) + f) / 15.0;
		float w = tw * pow(1.0 - u, 0.75);
		float v = 1.0 - length(p - a - ab * f) / max(w, 0.01);
		if (v > best) { best = v; bu = u; }
	}
	if (best <= 0.0) return vec4(0.0);
	vec2 wp = p + org;
	vec2 nrm = vec2(-dir.y, dir.x);
	float n = fbm(vec3(dot(wp, dir) * 0.035, dot(wp, nrm) * 0.16, t * 1.3));
	float v = best + (n - 0.5) * 0.9 * (0.25 + bu) - bu * 0.30;
	if (v < 0.10) return vec4(0.0);
	float tone = 0.34 + v * 0.62 - bu * 0.26;
	return vec4(ramp(clamp(tone, 0.2, 0.93)), mix(0.88, 0.55, bu));
}
"""
const ORB := COMMON + TRAIL + """
uniform float R = 28.0;
uniform mat3 rot;
uniform float flash = 0.0;
uniform vec2 dir = vec2(1.0, 0.0);
uniform float fade = 1.0;
uniform vec3 stars[14];
void fragment() {
	vec2 p = cellp();
	vec4 col = vec4(0.0);
	float r = length(p) / R;
	vec2 sh = (p - vec2(0.0, R * 0.92)) / vec2(R * 0.9, R * 0.30);
	float sl = length(sh);
	if (sl < 1.0) col = vec4(0.04, 0.09, 0.22, 0.34 * (1.0 - smoothstep(0.55, 1.0, sl)));
	vec4 tr = trail(p, dir);
	if (tr.a > 0.0) col = tr;
	if (r < 1.0) {
		vec3 n = vec3(p / R, sqrt(max(0.0, 1.0 - r * r)));
		vec3 s = rot * n;
		vec3 wv = vec3(fbm(s * 1.7 + 3.0), fbm(s * 1.7 + 11.0), fbm(s * 1.7 + 23.0)) - 0.5;
		float neb = fbm(s * 2.1 + wv * 2.6 + vec3(0.0, t * 0.12, 0.0));
		float lit = dot(n, normalize(vec3(-0.45, -0.62, 0.64)));
		float v = 0.09 + pow(1.0 - abs(neb - 0.5) * 2.0, 5.0) * 0.36 + lit * 0.27;
		float rim = smoothstep(0.80, 0.99, r);
		v += rim * (0.30 + 0.28 * max(0.0, dot(normalize(p), vec2(0.45, 0.8))));
		v += flash * 0.22;
		vec3 c = ramp(clamp(v, 0.0, 0.93));
		for (int i = 0; i < 14; i++) {
			vec3 sp = stars[i] * rot;
			if (sp.z > 0.12) {
				vec2 d = abs(floor(p / PX) - floor(sp.xy * R * 0.97 / PX));
				float arm = 1.0 + floor(1.6 * (0.5 + 0.5 * sin(t * 5.0 + float(i) * 2.4)));
				if (d.x + d.y < 0.5) c = vec3(1.0);
				else if (min(d.x, d.y) < 0.5 && max(d.x, d.y) <= arm) c = ramp(0.86);
			}
		}
		vec2 hp = (p / R - vec2(-0.40, -0.50));
		hp = vec2(hp.x * 0.78 + hp.y * 0.62, -hp.x * 0.62 + hp.y * 0.78);
		if (length(hp / vec2(0.13, 0.23)) < 1.0) c = vec3(1.0);
		if (length((p / R - vec2(-0.62, -0.18)) / vec2(0.07, 0.09)) < 1.0) c = ramp(0.9);
		col = vec4(c, mix(0.86, 1.0, rim));
	}
	COLOR = vec4(col.rgb, col.a * fade);
}
"""
const COMET := COMMON + TRAIL + """
uniform float R = 22.0;
uniform float ang = 0.0;
uniform vec2 dir = vec2(0.0, 1.0);
void fragment() {
	vec2 p = cellp();
	vec4 col = trail(p, dir);
	vec4 s = starc(p, R, ang);
	if (s.a > 0.0) col = s;
	COLOR = col;
}
"""
const BOOM := COMMON + """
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
		float start = 0.08 + 0.26 * rnd2 + 0.10 * (1.0 - k);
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
const BELT := COMMON + """
uniform float R = 54.0;
uniform float spin = 0.0;
uniform float grow[8];
uniform float hitf[8];
uniform int count = 6;
uniform float front = 1.0;
void fragment() {
	vec2 p = cellp();
	vec4 col = vec4(0.0);
	vec2 e = vec2(p.x, p.y / 0.52);
	float rr = length(e);
	float a = atan(e.y, e.x);
	float seg = TAU / float(count);
	if (p.y * front >= 0.0 && abs(rr - R) < 16.0) {
		float rel = mod(spin - a, TAU);
		int idx = int(floor(rel / seg));
		int si = (count - idx) % count;
		float u = fract(rel / seg) / 0.94;
		float g = grow[si];
		if (u < 1.0 && g > 0.02) {
			float w = 8.5 * pow(1.0 - u, 0.8) * g;
			float n = fbm(vec3(e * 0.09, t * 1.6));
			float v = 1.0 - abs(rr - R) / max(w, 0.01) + (n - 0.5) * 0.9 * (0.3 + u) - u * 0.18;
			if (v > 0.12) col = vec4(ramp(clamp(0.40 + v * 0.52 - u * 0.24, 0.2, 0.93)), mix(0.9, 0.5, u));
		}
	}
	for (int i = 0; i < count; i++) {
		float sa = spin + float(i) * seg;
		vec2 sp = vec2(cos(sa) * R, sin(sa) * R * 0.52);
		if (sin(sa) * front < 0.0) continue;
		sp = (floor(sp / PX) + 0.5) * PX;
		float rad = (11.0 + 2.5 * sin(sa) + hitf[i] * 5.0) * grow[i];
		if (rad < 1.0) continue;
		vec4 s = starc(p - sp, rad, sin(t * 2.4 + float(i)) * 0.32);
		if (s.a > 0.0) col = s;
	}
	COLOR = col;
}
"""

var YT: GDScript = load("res://scripts/yildiz_tozu_fx.gd")
var LightS: GDScript = load("res://scripts/yinyang_light.gd")
var player: Node2D = null
var foes: Array = []
var ap := 60.0

static var _shaders: Dictionary = {}


func panel(kind: String, half: Vector2, z: int) -> Node2D:
	if not _shaders.has(kind):
		var s := Shader.new()
		s.code = {"orb": ORB, "comet": COMET, "boom": BOOM, "belt": BELT, "glow": GLOW}[kind]
		_shaders[kind] = s
	var n := Node2D.new()
	var m := ShaderMaterial.new()
	m.shader = _shaders[kind]
	n.material = m
	n.z_as_relative = false
	n.z_index = z
	n.draw.connect(func() -> void: n.draw_rect(Rect2(-half, half * 2.0), Color.WHITE))
	add_child(n)
	return n


func place(n: Node2D, at: Vector2) -> Vector2:
	var g := (at / PX).floor() * PX
	n.global_position = g
	(n.material as ShaderMaterial).set_shader_parameter("org", g)
	return g


func setp(n: Node2D, d: Dictionary) -> void:
	for k in d:
		(n.material as ShaderMaterial).set_shader_parameter(k, d[k])


func glow(n: Node2D, at: Vector2, r: float, a: float) -> void:
	place(n, at)
	setp(n, {"R": minf(r, 108.0), "a": a})


func hurt(e: Node, pct: float) -> bool:
	if not is_instance_valid(e) or e.get("is_dead") == true:
		return false
	e.call("take_damage", ap * pct, false, 0.0, true)
	return not is_instance_valid(e) or e.get("is_dead") == true


func near(at: Vector2, r: float) -> Array:
	return foes.filter(func(e: Variant) -> bool:
		return is_instance_valid(e) and e.get("is_dead") != true and (e as Node2D).global_position.distance_to(at) < r)


func crowd_at(origin: Vector2, reach: float, r: float) -> Vector2:
	var best := origin + Vector2(80, 0)
	var bn := 0
	for e in near(origin, reach):
		var c: int = near(e.global_position, r).size()
		if c > bn:
			bn = c
			best = e.global_position
	return best


func best_dir(from: Vector2) -> Vector2:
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


func shield_lights(from: Vector2, n: int, spread: float) -> void:
	for i in n:
		var l: Node2D = LightS.new()
		l.set("start", from + Vector2.from_angle(TAU * float(i) / float(n) + 0.5) * spread * Vector2(1.0, 0.6))
		l.set("drift", Vector2.ZERO)
		l.set("rcp", player)
		l.set("owner_node", null)
		get_tree().current_scene.add_child(l)


func shards(at: Vector2, n: int, vmin: float, vmax: float) -> void:
	for i in n:
		var a: float = TAU * (float(i) + randf()) / float(n)
		YT.emit(get_tree(), {"pos": at + Vector2.from_angle(a) * 10.0, "vel": Vector2.from_angle(a) * randf_range(vmin, vmax) * Vector2(1.0, 0.75) + Vector2(0, -20), "drag": 3.0,
			"life": randf_range(0.5, 0.85), "kind": YT.TWINKLE, "big": true})


func boom(at: Vector2, r: float, dur: float) -> void:
	var b := panel("boom", Vector2(r * 1.9, r * 1.9), 58)
	place(b, at)
	setp(b, {"R": r, "seed": randf() * 40.0})
	var gl := panel("glow", Vector2(110, 110), 57)
	var el := 0.0
	while el < dur:
		setp(b, {"t": el / dur})
		glow(gl, at, r * 1.25, 0.38 * pow(1.0 - el / dur, 2.0))
		await get_tree().process_frame
		el += 1.0 / 60.0
	gl.queue_free()
	b.queue_free()


func push_hist(h: Array, at: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in HIST:
		out.append((h[mini(i * (h.size() - 1) / (HIST - 1), h.size() - 1)] as Vector2) - at)
	return out


## A: Kayan Yıldız
func kayan_yildiz(at: Vector2) -> void:
	var c := panel("comet", Vector2(260, 260), 61)
	var gl := panel("glow", Vector2(110, 110), 57)
	var from := at + Vector2(-105, -250)
	var dir := (at - from).normalized()
	var hist: Array = [from]
	var dur := 0.46
	var el := 0.0
	setp(c, {"R": 25.0, "dir": dir, "tw": 15.0})
	while el < dur:
		var u: float = el / dur
		var pos: Vector2 = from.lerp(at, 0.25 * u + 0.75 * u * u)
		hist.push_front(pos)
		if hist.size() > 13:
			hist.pop_back()
		var g := place(c, pos)
		setp(c, {"t": el, "ang": el * 5.0, "hist": push_hist(hist, g)})
		glow(gl, pos, 38.0, 0.35)
		await get_tree().process_frame
		el += 1.0 / 60.0
	c.queue_free()
	gl.queue_free()
	boom(at, 72.0, 0.7)
	shards(at, 10, 90.0, 190.0)
	var got: Array = near(at, 72.0)
	for e in got:
		hurt(e, 1.8)
	await get_tree().create_timer(0.16).timeout
	shield_lights(at, clampi(got.size() / 3, 2, 4), 26.0)


## B: Dev Küre
func dev_kure(from: Vector2, dir: Vector2) -> void:
	var o := panel("orb", Vector2(230, 170), 59)
	var gl := panel("glow", Vector2(110, 110), 57)
	var st := PackedVector3Array()
	for i in 14:
		var y: float = 1.0 - 2.0 * (float(i) + 0.5) / 14.0
		var a: float = float(i) * 2.39996
		st.append(Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y)))
	var rot := Basis.from_euler(Vector3(0.4, 0.2, 0.6))
	var pos := from
	var hist: Array = [from]
	var hit := {}
	var size := 27.0
	var shown := 0.0
	var flash := 1.0
	var el := 0.0
	setp(o, {"dir": dir, "stars": st})
	var travel := 0.0
	var dust := 0.0
	while travel < 225.0:
		var sp: float = lerpf(20.0, 165.0, smoothstep(0.10, 0.45, el))
		pos += dir * sp / 60.0
		travel += sp / 60.0
		var k: float = clampf(el / 0.32, 0.0, 1.0)
		var back: float = 1.0 + 2.2 * pow(k - 1.0, 3.0) + 1.2 * pow(k - 1.0, 2.0)
		shown = lerpf(shown, size, 0.18) if k >= 1.0 else size * back
		flash = maxf(0.0, flash - 0.07)
		rot = Basis(Vector3(-dir.y, dir.x, 0.0).normalized(), sp / 60.0 / maxf(shown, 5.0)) * rot
		hist.push_front(pos)
		if hist.size() > 40:
			hist.pop_back()
		var g := place(o, pos)
		setp(o, {"R": maxf(shown, 1.0), "t": el, "rot": rot.transposed(), "flash": flash, "tw": shown * 0.86, "hist": push_hist(hist, g)})
		glow(gl, pos, shown * 1.75, 0.30 + flash * 0.25)
		for e in near(pos + Vector2(0, 12), shown + 9.0):
			var id: int = e.get_instance_id()
			if hit.has(id):
				continue
			hit[id] = true
			flash = minf(0.5, flash + 0.3)
			var at: Vector2 = e.global_position
			if hurt(e, 1.5):
				size = minf(size + 1.6, 44.0)
				for i in 3:
					YT.emit(get_tree(), {"pos": at + Vector2(randf_range(-6, 6), randf_range(-14, 0)), "vel": (pos - at) * 2.2, "life": 0.45, "kind": YT.TWINKLE, "big": true})
		dust += 1.0
		if int(dust) % 4 == 0:
			var nrm := Vector2(-dir.y, dir.x)
			YT.emit(get_tree(), {"pos": pos - dir * shown * 0.9 + nrm * randf_range(-0.7, 0.7) * shown, "vel": -dir * 18.0, "life": 0.6, "kind": YT.TWINKLE, "big": true})
		await get_tree().process_frame
		el += 1.0 / 60.0
	o.queue_free()
	gl.queue_free()
	boom(pos, shown * 1.5, 0.6)
	shards(pos, 10, 60.0, 130.0)
	for e in near(pos, shown * 1.5):
		hurt(e, 1.0)
	shield_lights(pos, 3, 16.0)


## C: Yıldız Kuşağı
func yildiz_kusagi(sec: float) -> void:
	const N := 6
	var fr := panel("belt", Vector2(80, 60), 60)
	var bk := panel("belt", Vector2(80, 60), player.z_index)
	setp(fr, {"front": 1.0, "count": N})
	setp(bk, {"front": -1.0, "count": N})
	var gl := panel("glow", Vector2(110, 110), 57)
	print("KY z ", player.z_index, " ", player.get_parent().name, " ", foes[0].z_index)
	var gr := PackedFloat32Array()
	var hf := PackedFloat32Array()
	gr.resize(8)
	hf.resize(8)
	var cd := {}
	var el := 0.0
	while el < sec:
		var at: Vector2 = player.global_position + Vector2(0, -2)
		var spin: float = el * 3.3
		for i in N:
			gr[i] = clampf((el - float(i) * 0.38) / 0.25, 0.0, 1.0)
			hf[i] = maxf(0.0, hf[i] - 0.08)
			if gr[i] < 1.0:
				continue
			var sa: float = spin + float(i) * TAU / float(N)
			var sp: Vector2 = at + Vector2(cos(sa) * 54.0, sin(sa) * 54.0 * 0.52)
			if int(el * 60.0) % 7 == i:
				YT.emit(get_tree(), {"pos": sp, "vel": Vector2(randf_range(-10, 10), randf_range(-14, 2)), "life": 0.45, "kind": YT.TWINKLE})
			for e in near(sp, 17.0):
				var id: int = e.get_instance_id()
				if el < float(cd.get(id, -1.0)):
					continue
				cd[id] = el + 0.6
				hf[i] = 1.0
				var ep: Vector2 = e.global_position
				hurt(e, 0.45)
				for j in 4:
					YT.emit(get_tree(), {"pos": ep + Vector2(0, -8), "vel": (ep - at).normalized().rotated(randf_range(-0.9, 0.9)) * randf_range(50, 100), "drag": 4.0, "life": 0.4, "kind": YT.TWINKLE, "big": j == 0})
		for n in [fr, bk]:
			place(n, at)
			setp(n, {"t": el, "spin": spin, "grow": gr, "hitf": hf})
		glow(gl, at, 60.0, 0.10)
		await get_tree().process_frame
		el += 1.0 / 60.0
	fr.queue_free()
	bk.queue_free()
	gl.queue_free()
