extends Node2D

## Bram (karakter 17) Q/E/R efekt PROTOTIPI v2 - oyunda kullanilmaz. Kullanici yonu (2026-12-15): R = yesil sifa guclenmesi,
## Q = hasar biriktikce ofkelenip patlama, E = goz yormayan ates aurasi + yaklasan yaratik yanar (oyunun kendi yanma efekti).
## Isik/hale yumusak (additive dokular), nesneler piksel. Katmanlar: back/addb (karakter arkasi), front/addf (onu).

const ROOT_SCALE := 0.5
const BODY_H := 33
const Q_CAST := 0.35
const Q_BURST := 2.5
const Q_BLAST := 0.7
const R_CAST := 0.6
const E_R := 80.0
const Q_R := 220.0
const WHITE := Color(1, 1, 1, 1)

var variant: String = "A"
var skill: String = "Q"
var layer: String = "back"
var t: float = 0.0
var P: float = 1.8
var F: Vector2 = Vector2.ZERO
var foes: Array = []

static var _tex: Dictionary = {}


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if layer.begins_with("add"):
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m
	if _tex.is_empty():
		_tex["soft"] = _mk(128, 128, func(u: float, v: float) -> float:
			var d: float = Vector2(u - 0.5, v - 0.5).length() * 2.0
			return pow(clampf(1.0 - d, 0.0, 1.0), 1.8))
		_tex["plate"] = _mk(128, 128, func(u: float, v: float) -> float:
			var d: float = Vector2(u - 0.5, v - 0.5).length() * 2.0
			return lerpf(0.55, 1.0, smoothstep(0.2, 0.92, d)) * (1.0 - smoothstep(0.88, 1.0, d)))
		_tex["ring"] = _mk(128, 128, func(u: float, v: float) -> float:
			var d: float = Vector2(u - 0.5, v - 0.5).length() * 2.0
			return exp(-pow((d - 0.88) / 0.07, 2.0)) * (1.0 - smoothstep(0.96, 1.0, d)))
		_tex["col"] = _mk(32, 96, func(u: float, v: float) -> float:
			var hx: float = pow(clampf(1.0 - absf(u * 2.0 - 1.0), 0.0, 1.0), 1.6)
			return hx * pow(v, 1.4) * (1.0 - smoothstep(0.93, 1.0, v)))


func _mk(w: int, h: int, f: Callable) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			img.set_pixel(x, y, Color(1, 1, 1, float(f.call((x + 0.5) / w, (y + 0.5) / h))))
	return ImageTexture.create_from_image(img)


func _cells(world: float) -> float:
	return world / ROOT_SCALE / P


func _h(i: float) -> float:
	var v: float = sin(i * 12.9898 + 78.233) * 43758.5453
	return v - floor(v)


func cell(x: int, y: int, c: Color) -> void:
	draw_rect(Rect2(F + Vector2(x, y) * P, Vector2(P, P)), c)


func span(x0: int, x1: int, y: int, c: Color) -> void:
	if x1 >= x0:
		draw_rect(Rect2(F + Vector2(x0, y) * P, Vector2((x1 - x0 + 1) * P, P)), c)


func disc(cx: int, cy: int, r: float, c: Color) -> void:
	var ry: int = int(ceil(r))
	for dy in range(-ry, ry + 1):
		if absf(dy) > r:
			continue
		var xo: int = int(floor(sqrt(r * r - dy * dy)))
		span(cx - xo, cx + xo, cy + dy, c)


func gl(key: String, c: Vector2, r: Vector2, col: Color) -> void:
	draw_texture_rect(_tex[key], Rect2(F + (c - r) * P, r * 2.0 * P), false, col)


func _process(_d: float) -> void:
	queue_redraw()


func _draw() -> void:
	match skill:
		"Q":
			_q()
		"E":
			_e()
		"R":
			_r()


func _qk() -> float:
	return clampf((t - Q_CAST) / (Q_BURST - Q_CAST), 0.0, 1.0)


func _beat() -> float:
	var d: float = Q_BURST - Q_CAST
	var tt: float = clampf(t - Q_CAST, 0.0, d)
	var ph: float = 1.3 * tt + 2.6 * tt * tt / (2.0 * d)
	return pow(0.5 + 0.5 * sin(ph * TAU), 6.0)


func _rtick() -> float:
	if t < R_CAST:
		return 0.0
	return exp(-fmod(t - R_CAST, 1.0) * 6.0)


func char_fx() -> Dictionary:
	var out: Dictionary = {"mod": WHITE, "glow": Color(1, 1, 1, 0), "gscale": 1.0, "shake": Vector2.ZERO}
	if skill == "Q":
		var k: float = _qk()
		var b: float = _beat()
		if t >= Q_BURST:
			var bt: float = (t - Q_BURST) / Q_BLAST
			if bt < 0.3:
				out["glow"] = Color(1.0, 0.85, 0.6, 0.9 * (1.0 - bt / 0.3))
			return out
		if t < Q_CAST:
			out["glow"] = Color(1.0, 0.25, 0.1, 0.45 * sin(t / Q_CAST * PI))
			return out
		match variant:
			"A":
				out["mod"] = WHITE.lerp(Color(1.0, 0.66, 0.58), k)
				out["glow"] = Color(1.0, 0.2, 0.08, (0.08 + 0.22 * b) * k)
			"B":
				out["mod"] = WHITE.lerp(Color(1.0, 0.82, 0.78), k)
				out["glow"] = Color(1.0, 0.16, 0.06, (0.25 + 0.5 * k) * (0.65 + 0.35 * b))
				out["gscale"] = 1.1 + 0.05 * b
			"C":
				out["mod"] = WHITE.lerp(Color(1.0, 0.7, 0.62), k)
				out["glow"] = Color(1.0, 0.2, 0.08, 0.3 * b * k)
		if k > 0.45:
			out["shake"] = Vector2(signf(sin(t * 53.0)) * (k - 0.45) * 1.6, 0.0)
	elif skill == "R":
		var p: float = _rtick()
		var cast: float = maxf(0.0, 1.0 - t / R_CAST) if t < R_CAST else 0.0
		var base: float = {"A": 0.22, "B": 0.12, "C": 0.14}[variant]
		out["glow"] = Color(0.35, 1.0, 0.45, base + 0.06 * sin(t * 4.0) + 0.18 * p + 0.35 * cast)
	return out


func _q() -> void:
	if t >= Q_BURST:
		_q_blast((t - Q_BURST) / Q_BLAST)
		return
	if t < Q_CAST:
		if layer == "addb":
			var k0: float = t / Q_CAST
			gl("soft", Vector2(0, -16), Vector2(16, 22) * (1.0 + k0 * 0.4), Color(1.0, 0.3, 0.1, 0.5 * (1.0 - k0)))
		return
	var k: float = _qk()
	var b: float = _beat()
	if layer == "front":
		_q_shards()
	match variant:
		"A":
			if layer == "addb":
				gl("soft", Vector2(0, -16), Vector2(15, 21) * (1.0 + 0.08 * b), Color(1.0, 0.15, 0.05, 0.28 * k))
			elif layer == "front":
				_steam(k)
		"B":
			if layer == "addb":
				gl("soft", Vector2(0, -16), Vector2(19, 25) * (1.0 + 0.1 * b), Color(1.0, 0.18, 0.05, 0.25 + 0.3 * k))
				gl("soft", Vector2(0, 0), Vector2(16, 7), Color(1.0, 0.3, 0.08, 0.35 * k * (0.6 + 0.4 * b)))
			elif layer == "front":
				_rage_embers(k)
		"C":
			if layer == "addb":
				gl("soft", Vector2(0, -16), Vector2(15, 21), Color(1.0, 0.15, 0.05, 0.3 * k * b))
			elif layer == "front":
				_vein(k, b)


func _q_shards() -> void:
	if foes.is_empty() or t >= Q_BURST - 0.1:
		return
	for i in range(6):
		var start: float = Q_CAST + 0.15 + i * 0.36
		var lt: float = (t - start) / 0.28
		if lt < 0.0 or lt > 1.0:
			continue
		var fo: Vector2 = foes[i % foes.size()]
		var src: Vector2 = (fo / ROOT_SCALE - F) / P + Vector2(0, -10)
		var dst := Vector2(0, -16)
		var dir: Vector2 = (dst - src).normalized()
		var a0: Vector2 = src.lerp(dst, 0.45)
		var head: Vector2 = a0.lerp(dst, lt * lt)
		for s in range(5):
			var p: Vector2 = head - dir * s * 1.6
			var c: Color = Color(1.0, 0.95, 0.8) if s == 0 else Color(1.0, 0.25, 0.1).lerp(Color(0.55, 0.05, 0.05), s / 4.0)
			c.a = 1.0 - s * 0.15
			cell(int(round(p.x)), int(round(p.y)), c)


func _steam(k: float) -> void:
	for i in range(10):
		if _h(i + 50.0) > 0.2 + 0.8 * k:
			continue
		var life: float = fmod(t * (0.9 + 1.4 * k) + _h(i + 9.0), 1.0)
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var x: float = side * (4.0 + life * (5.0 + 3.0 * _h(i)))
		var y: float = -BODY_H + 5.0 - life * (9.0 + 4.0 * _h(i + 3.0))
		var c := Color(0.95, 0.93, 0.9, 0.8 * (1.0 - life))
		disc(int(round(x)), int(round(y)), 1.5 + life * 2.0, c)


func _rage_embers(k: float) -> void:
	var n: int = int(4 + 10 * k)
	for i in range(n):
		var life: float = fmod(t * 0.9 + _h(i + 70.0), 1.0)
		var x: float = (_h(i + 30.0) - 0.5) * 22.0 + sin(t * 3.0 + i) * 1.2
		var y: float = -2.0 - life * (26.0 + 10.0 * k)
		var c: Color = Color(1.0, 0.7, 0.3).lerp(Color(0.6, 0.06, 0.04), life)
		c.a = 1.0 - life
		cell(int(round(x)), int(round(y)), c)


const VEIN := [Vector2i(-2, -5), Vector2i(-2, -4), Vector2i(-2, -3), Vector2i(-3, -2), Vector2i(-4, -2), Vector2i(-5, -2)]


func _vein(k: float, b: float) -> void:
	if k < 0.05:
		return
	var o := Vector2i(6, -BODY_H - 6)
	var grow: int = 1 if b > 0.5 else 0
	var core := Color(0.95, 0.15, 0.12, minf(1.0, k * 3.0))
	var edge := Color(0.32, 0.02, 0.02, core.a)
	for pass_i in range(2):
		for sx in [-1, 1]:
			for sy in [-1, 1]:
				for v: Vector2i in VEIN:
					var p := Vector2i(v.x * sx + sx * grow, v.y * sy + sy * grow) + o
					if pass_i == 0:
						for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
							cell(p.x + d.x, p.y + d.y, edge)
					else:
						cell(p.x, p.y, core)


func _q_blast(bt: float) -> void:
	if bt > 1.0:
		return
	var R: float = _cells(Q_R)
	var e: float = 1.0 - pow(1.0 - bt, 3.0)
	var r: float = 6.0 + e * R
	var a: float = pow(1.0 - bt, 1.5)
	match layer:
		"addb":
			gl("soft", Vector2.ZERO, Vector2(r, r) * 0.55, Color(1.0, 0.6, 0.2, 0.55 * a))
			if bt < 0.25:
				gl("soft", Vector2(0, -16), Vector2(26, 30) * (1.0 + bt), Color(1.0, 0.92, 0.75, 1.0 - bt / 0.25))
		"back":
			gl("plate", Vector2.ZERO, Vector2(r, r), Color(0.85, 0.3, 0.06, 0.5 * a))
			gl("ring", Vector2.ZERO, Vector2(r, r), Color(1.0, 0.5, 0.12, 0.85 * a))
			gl("soft", Vector2.ZERO, Vector2(20, 10), Color(0.12, 0.06, 0.04, 0.45 * (1.0 - bt * 0.6)))
			if bt < 0.85:
				var rc := Color(1.0, 0.55, 0.18, a)
				var ri: float = r * 0.94
				for i in range(int(TAU * ri / 1.0)):
					var an: float = i / ri
					cell(int(cos(an) * ri), int(sin(an) * ri), rc)
			for i in range(14):
				var ang: float = _h(i + 60.0) * TAU
				var d: float = e * R * (0.35 + 0.5 * _h(i + 80.0))
				var up: float = sin(bt * PI) * (5.0 + _h(i) * 9.0)
				var pc: Color = Color(0.3, 0.18, 0.12) if i % 3 else Color(1.0, 0.6, 0.2)
				pc.a = a
				var x: int = int(cos(ang) * d)
				var y: int = int(sin(ang) * d - up)
				cell(x, y, pc)
				cell(x + 1, y, pc)


func pring(r: float, th: float, c: Color) -> void:
	var ri: float = maxf(0.0, r - th)
	var ry: int = int(ceil(r))
	for dy in range(-ry, ry + 1):
		if absf(dy) > r:
			continue
		var xo: int = int(floor(sqrt(r * r - dy * dy)))
		if absf(dy) < ri:
			var xi: int = int(floor(sqrt(ri * ri - dy * dy)))
			span(-xo, -xi - 1, dy, c)
			span(xi + 1, xo, dy, c)
		else:
			span(-xo, xo, dy, c)


func _e() -> void:
	var R: float = _cells(E_R)
	var g: float = 1.0 - pow(1.0 - clampf(t / 0.35, 0.0, 1.0), 3.0)
	var r: float = round(R * g)
	if r < 2.0:
		return
	var br: float = 0.5 + 0.5 * sin(t * 2.0)
	if layer == "back":
		disc(0, 0, r, Color(0.6, 0.14, 0.03, 0.14))
		pring(r, 1.0, Color(1.0, 0.55, 0.15, 0.75 + 0.1 * br))
	elif layer == "addb":
		disc(0, 0, r - 1.0, Color(1.0, 0.4, 0.1, 0.05))
		pring(r - 1.0, 12.0, Color(1.0, 0.4, 0.1, 0.05 + 0.02 * br))
		pring(r - 1.0, 6.0, Color(1.0, 0.42, 0.1, 0.07 + 0.02 * br))
		pring(r - 1.0, 2.0, Color(1.0, 0.5, 0.12, 0.1))
	match variant:
		"B":
			if layer == "back":
				for i in range(16):
					var life: float = fmod(t * 0.5 + _h(i + 400.0), 1.0)
					var ang: float = _h(i + 200.0) * TAU
					var d: float = sqrt(_h(i + 300.0)) * (r - 3.0)
					var c: Color = Color(1.0, 0.85, 0.45).lerp(Color(0.9, 0.3, 0.05), life)
					c.a = sin(life * PI)
					cell(int(cos(ang) * d), int(sin(ang) * d - life * 8.0), c)
		"C":
			var n: int = int(TAU * r / 14.0)
			for i in range(n):
				var ang: float = (i + 0.5) * TAU / n
				var sy: float = sin(ang)
				if (layer == "back") != (sy < 0.0) or layer.begins_with("add"):
					continue
				var x: int = int(round(cos(ang) * r))
				var y: int = int(round(sy * r))
				var h: int = 4 + int(round(2.0 * (0.5 + 0.5 * sin(t * 3.0 + _h(i) * 6.28))))
				for j in range(h):
					var f: float = float(j) / h
					var c: Color = Color(1.0, 0.85, 0.4).lerp(Color(0.85, 0.25, 0.05), f)
					c.a = 0.9
					var half: int = 1 if j < h - 2 else 0
					span(x - half, x + half, y - j, c)


func _r() -> void:
	var p: float = _rtick()
	if t < R_CAST and layer == "addb":
		var k0: float = t / R_CAST
		gl("soft", Vector2(0, -16), Vector2(18, 24) * (1.0 + k0 * 0.6), Color(0.35, 1.0, 0.45, 0.55 * (1.0 - k0)))
	match variant:
		"A":
			if layer == "addb":
				gl("soft", Vector2.ZERO, Vector2(17, 8), Color(0.3, 1.0, 0.4, 0.3 + 0.2 * p))
			elif layer == "front":
				_pluses(7, 11.0)
		"B":
			if layer == "addb":
				gl("soft", Vector2.ZERO, Vector2(15, 7), Color(0.3, 1.0, 0.4, 0.25 + 0.15 * p))
			if layer == "back" or layer == "front":
				_helix()
			if layer == "front":
				_pluses(2, 8.0)
		"C":
			if layer == "addb":
				gl("col", Vector2(0, -28), Vector2(14, 30), Color(0.3, 1.0, 0.45, 0.4 + 0.05 * sin(t * 3.0) + 0.15 * p))
				if t >= R_CAST:
					var tp: float = fmod(t - R_CAST, 1.0)
					var rr: float = 6.0 + tp * 14.0
					gl("ring", Vector2.ZERO, Vector2(rr, rr * 0.5), Color(0.4, 1.0, 0.5, 0.6 * (1.0 - tp)))
			elif layer == "addf":
				gl("col", Vector2(0, -28), Vector2(11, 30), Color(0.3, 1.0, 0.45, 0.12))
			elif layer == "front":
				for i in range(9):
					var life: float = fmod(t * 0.7 + _h(i + 600.0), 1.0)
					var x: float = (_h(i + 610.0) - 0.5) * 18.0
					var c := Color(0.75, 1.0, 0.75, 0.9 * sin(life * PI))
					cell(int(round(x)), int(-2.0 - life * 48.0), c)


func _pluses(n: int, spread: float) -> void:
	for i in range(n):
		var life: float = fmod(t * 0.55 + _h(i + 500.0), 1.0)
		var a: float = sin(life * PI)
		if a <= 0.02:
			continue
		var x: int = int(round((_h(i + 520.0) - 0.5) * spread * 2.0 + sin(t * 1.6 + i) * 1.0))
		var y: int = int(round(-6.0 - _h(i + 540.0) * 10.0 - life * 30.0))
		var out := Color(0.08, 0.32, 0.12, a)
		var body := Color(0.45, 0.95, 0.5, a)
		for d: Vector2i in [Vector2i(0, -2), Vector2i(0, 2), Vector2i(-2, 0), Vector2i(2, 0), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
			cell(x + d.x, y + d.y, out)
		for d: Vector2i in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
			cell(x + d.x, y + d.y, body)
		cell(x, y, Color(0.92, 1.0, 0.88, a))


func _helix() -> void:
	for strand in range(2):
		for s in range(22):
			var f: float = s / 21.0
			var ang: float = t * 3.5 - f * 7.0 + strand * PI
			var depth: float = sin(ang)
			if (layer == "front") != (depth > 0.0):
				continue
			var x: float = cos(ang) * (12.0 - 4.0 * f)
			var y: float = -1.0 - f * 40.0 + depth * 2.0
			var a: float = sin(f * PI) * (1.0 if depth > 0.0 else 0.55)
			var c: Color = Color(0.85, 1.0, 0.8, a) if depth > 0.6 else Color(0.4, 0.95, 0.5, a)
			cell(int(round(x)), int(round(y)), c)
			cell(int(round(x)), int(round(y)) + 1, Color(0.15, 0.55, 0.25, a * 0.8))
