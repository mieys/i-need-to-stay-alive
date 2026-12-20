extends Node2D

const CELL := 0.903
const FEET_WORLD := Vector2(0.0, 11.0)
const DUR := 1.15
const BODY_TOP := 33.0
const TURNS := 2.0
const STYLES := ["sutun", "halka", "sarmal", "toplanma"]

var style: String = "sutun"
var tint: Color = Color(1.0, 0.74, 0.26)
var t: float = 0.0

var _base: Color
var _light: Color
var _hot: Color
var _norm: Array[Dictionary] = [{}, {}]
var _add: Array[Dictionary] = [{}, {}]
var _layers: Array[Node2D] = []
var _body: AnimatedSprite2D = null
var _ghost: Array[Sprite2D] = []
var _flash: Sprite2D = null


class Layer extends Node2D:
	var cells: Dictionary = {}

	func _draw() -> void:
		for k in cells:
			draw_rect(Rect2(Vector2(k), Vector2.ONE), cells[k])


static func h(p: float) -> float:
	p = fposmod(p * 0.1031, 1.0)
	p *= p + 33.33
	p *= p + p
	return fposmod(p, 1.0)


static func ss(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)


func _ready() -> void:
	show_behind_parent = true
	_base = tint
	_light = tint.lerp(Color(1.0, 0.97, 0.8), 0.5)
	_hot = tint.lerp(Color(1.0, 1.0, 0.96), 0.88)
	var gs: float = maxf(0.01, absf(global_scale.x))
	for i in 4:
		var l := Layer.new()
		l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		l.position = FEET_WORLD / gs
		l.scale = Vector2.ONE * CELL / gs
		l.z_index = 0 if i < 2 else 1
		if i % 2 == 1:
			var m := CanvasItemMaterial.new()
			m.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
			l.material = m
		add_child(l)
		_layers.append(l)
	_body = get_parent().get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if _body:
		var sh := Shader.new()
		sh.code = "shader_type canvas_item;\nrender_mode blend_add, unshaded;\nuniform vec4 tint : source_color;\nuniform float power = 0.0;\nvoid fragment(){ COLOR = vec4(tint.rgb, texture(TEXTURE, UV).a * power); }"
		for i in 9:
			var s := Sprite2D.new()
			s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			var m := ShaderMaterial.new()
			m.shader = sh
			m.set_shader_parameter("tint", _light if i == 8 else _base)
			s.material = m
			s.z_index = 1 if i == 8 else 0
			add_child(s)
			if i == 8:
				_flash = s
			else:
				_ghost.append(s)
	step(0.0)


func step(nt: float) -> void:
	t = nt
	for i in 2:
		_norm[i] = {}
		_add[i] = {}
	var outline: float = 0.0
	var spread: float = 1.0
	var flash: float = 0.0
	match style:
		"sutun":
			_sutun()
			flash = 0.5 * ss(0.0, 0.1, t) * (1.0 - ss(0.15, 0.6, t))
		"halka":
			_halka()
			flash = 0.3 * ss(0.1, 0.3, t) * (1.0 - ss(0.35, 0.8, t))
		"sarmal":
			_sarmal()
			flash = 0.55 * ss(0.5, 0.62, t) * (1.0 - ss(0.64, 1.0, t))
		"toplanma":
			_toplanma()
			flash = 0.18 * ss(0.1, 0.4, t) + 0.6 * ss(0.4, 0.45, t)
			flash *= 1.0 - ss(0.47, 0.9, t)
			outline = ss(0.4, 0.45, t) * (1.0 - ss(0.5, 1.0, t))
			spread = 1.0 + 2.2 * ss(0.42, 0.95, t)
	for i in 4:
		(_layers[i] as Layer).cells = (_norm if i % 2 == 0 else _add)[i / 2]
		_layers[i].queue_redraw()
	_silhouette(outline, spread, flash)


func _silhouette(outline: float, spread: float, flash: float) -> void:
	if _body == null or _body.sprite_frames == null:
		return
	var tex: Texture2D = _body.sprite_frames.get_frame_texture(_body.animation, _body.frame)
	var gs: float = maxf(0.01, absf(global_scale.x))
	for i in 9:
		var s: Sprite2D = _flash if i == 8 else _ghost[i]
		s.texture = tex
		s.flip_h = _body.flip_h
		s.offset = _body.offset
		s.centered = _body.centered
		s.scale = _body.scale
		var off: Vector2 = Vector2.ZERO if i == 8 else Vector2.from_angle(float(i) * TAU / 8.0) * spread * CELL / gs
		s.position = _body.position + off
		var p: float = flash if i == 8 else outline * 0.55
		s.visible = p > 0.004
		(s.material as ShaderMaterial).set_shader_parameter("power", p)


func _pn(l: int, x: int, y: int, c: Color, a: float) -> void:
	if a > 0.01:
		var k := Vector2i(x, y)
		if not _norm[l].has(k) or (_norm[l][k] as Color).a < a:
			_norm[l][k] = Color(c.r, c.g, c.b, minf(a, 1.0))


func _pa(l: int, x: int, y: int, c: Color, a: float) -> void:
	if a <= 0.004:
		return
	var k := Vector2i(x, y)
	var o: Color = _add[l].get(k, Color(0, 0, 0, 0))
	_add[l][k] = Color(minf(1.0, o.r + c.r * a), minf(1.0, o.g + c.g * a), minf(1.0, o.b + c.b * a), minf(0.85, o.a + a * 0.7))


func _glow(l: int, cx: float, cy: float, r: float, c: Color, a: float) -> void:
	for y in range(int(floorf(cy - r)), int(ceilf(cy + r)) + 1):
		for x in range(int(floorf(cx - r)), int(ceilf(cx + r)) + 1):
			var d: float = Vector2(float(x) - cx, float(y) - cy).length() / r
			if d < 1.0:
				_pa(l, x, y, c, a * (1.0 - d) * (1.0 - d))


func _ring(rx: float, ry: float, cy: float, a: float, c: Color, halo: float = 3.0) -> void:
	if a <= 0.01:
		return
	for y in range(int(floorf(cy - ry - halo)), int(ceilf(cy + ry + halo)) + 1):
		for x in range(-int(rx + halo) - 1, int(rx + halo) + 2):
			var dy: float = float(y) - cy
			var d: float = (sqrt(pow(float(x) / rx, 2.0) + pow(dy / ry, 2.0)) - 1.0) * rx * (0.45 + 0.55 * absf(float(x)) / rx)
			if absf(d) < halo:
				_pa(1 if dy > 0.0 else 0, x, y, _base, a * 0.4 * pow(1.0 - absf(d) / halo, 2.0))
	var n: int = int(rx * 8.0)
	for i in n:
		var an: float = float(i) / float(n) * TAU
		var s: float = sin(an)
		_pn(1 if s > 0.0 else 0, int(roundf(cos(an) * rx)), int(roundf(cy + s * ry)), c, a)


func _star(l: int, x: int, y: int, a: float, big: bool) -> void:
	_pn(l, x, y, _hot, a)
	if big:
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			_pn(l, x + d.x, y + d.y, _light, a * 0.75)
	_glow(l, x, y, 4.0, _base, a * 0.35)


func _rise(n: int, start: float, rx: float, height: float, seed: float) -> void:
	for i in n:
		var fi: float = float(i) + seed
		var t0: float = start + h(fi * 3.1) * 0.35
		var life: float = (t - t0) / (0.45 + 0.2 * h(fi * 7.7))
		if life <= 0.0 or life >= 1.0:
			continue
		var an: float = h(fi * 5.3) * TAU
		var x: float = cos(an) * rx * (0.65 + 0.35 * h(fi * 2.3))
		var y: float = sin(an) * 5.0 - height * (1.0 - pow(1.0 - life, 2.0)) * (0.6 + 0.4 * h(fi * 1.7))
		_star(1 if sin(an) > 0.0 else 0, int(roundf(x)), int(roundf(y)), sin(PI * minf(1.0, life * 1.2 + 0.1)) if life < 0.75 else 1.0 - (life - 0.75) * 4.0, i % 3 == 0)


func _sutun() -> void:
	var open: float = 1.0 - pow(1.0 - clampf(t / 0.16, 0.0, 1.0), 3.0)
	var close: float = ss(0.5, 1.05, t)
	var w: float = 13.0 * open * (1.0 - 0.75 * close)
	var a: float = open * (1.0 - close)
	var top: float = 48.0 * open
	for y in range(-int(top), 5):
		var up: float = float(-y) / 48.0
		var fy: float = pow(clampf(1.0 - up, 0.0, 1.0), 1.3)
		for x in range(-int(w) - 2, int(w) + 3):
			var nx: float = absf(float(x)) / maxf(w, 0.5)
			if nx >= 1.0 or float(y) > 4.5 * sqrt(1.0 - nx * nx):
				continue
			var soft: float = pow(1.0 - nx * nx, 1.4)
			var edge: float = exp(-pow((nx - 0.8) / 0.1, 2.0))
			_pa(0, x, y, _base, a * fy * (0.62 * soft + 0.3 * edge))
			_pa(1, x, y, _base, a * fy * 0.13 * soft)
	for i in 9:
		var sx: float = (float(i) - 4.0) / 4.6 * w
		var ph: float = fposmod(h(float(i) * 4.7) + t * 1.5, 1.0)
		var head: float = ph * 50.0
		var ln: float = 8.0 + 7.0 * h(float(i) * 2.9)
		for k in int(ln):
			var yy: float = head - float(k)
			if yy < 0.0 or yy > 46.0:
				continue
			_pa(0 if i % 3 else 1, int(roundf(sx)), -int(yy), _light, a * 0.5 * (1.0 - float(k) / ln) * (1.0 - yy / 46.0))
	var rp: float = clampf(t / 0.55, 0.0, 1.0)
	var re: float = 1.0 - pow(1.0 - rp, 3.0)
	_ring(8.0 + 15.0 * re, (8.0 + 15.0 * re) * 0.42, 0.0, 0.95 * (1.0 - rp * rp), _light)
	_rise(12, 0.12, 14.0, 30.0, 2.0)


func _halka() -> void:
	for i in 3:
		var p: float = (t - float(i) * 0.17) / 0.72
		if p <= 0.0 or p >= 1.0:
			continue
		var e: float = 1.0 - pow(1.0 - p, 2.2)
		var cy: float = -BODY_TOP * e
		var a: float = ss(0.0, 0.1, p) * (1.0 - ss(0.62, 1.0, p))
		var rx: float = lerpf(17.0, 12.0, e)
		var ry: float = rx * 0.36
		var tail: int = int(13.0 * (1.0 - e) + 2.0)
		for x in range(-int(rx), int(rx) + 1):
			var s: float = sqrt(maxf(0.0, 1.0 - pow(float(x) / rx, 2.0)))
			for side in 2:
				var y0: float = cy + (s if side == 1 else -s) * ry
				for k in range(1, tail + 1):
					var yy: float = y0 + float(k)
					if yy > (s if side == 1 else -s) * ry + 1.0:
						break
					_pa(side, x, int(roundf(yy)), _base, a * 0.34 * pow(1.0 - float(k) / float(tail + 1), 1.6))
		_ring(rx, ry, cy, a, _hot if i == 2 else _light, 3.5)
	_rise(8, 0.3, 14.0, 26.0, 40.0)


func _sarmal() -> void:
	var p: float = clampf(t / 0.62, 0.0, 1.0)
	var head: float = p * p * (3.0 - 2.0 * p)
	var fade: float = 1.0 - ss(0.6, 0.85, t)
	for s in 2:
		for k in 220:
			var u: float = head - float(k) * 0.0028
			if u < 0.0:
				break
			var f: float = float(k) / 220.0
			var an: float = float(s) * PI + u * TAU * TURNS - 0.5
			var r: float = lerpf(17.0, 10.0, u)
			var sn: float = sin(an)
			var x: float = cos(an) * r
			var y: float = sn * r * 0.36 - u * (BODY_TOP - 2.0)
			var l: int = 1 if sn > 0.0 else 0
			var a: float = (1.0 - f * f) * fade
			var c: Color = _hot if f < 0.22 else (_light if f < 0.6 else _base)
			_pn(l, int(roundf(x)), int(roundf(y)), c, a)
			if f < 0.7:
				_pn(l, int(roundf(x)), int(roundf(y)) + 1, _light if f < 0.3 else _base, a * 0.85)
			if f < 0.3:
				_pn(l, int(roundf(x)), int(roundf(y)) + 2, _base, a * 0.6)
			if k % 8 == 0:
				_glow(l, x, y, 5.5 - 2.5 * f, _base, 0.24 * a)
		if fade > 0.0 and p < 1.0:
			var ha: float = float(s) * PI + head * TAU * TURNS - 0.5
			var hr: float = lerpf(17.0, 10.0, head)
			_star(1 if sin(ha) > 0.0 else 0, int(roundf(cos(ha) * hr)), int(roundf(sin(ha) * hr * 0.36 - head * (BODY_TOP - 2.0))), 1.0, true)
	var b: float = clampf((t - 0.58) / 0.5, 0.0, 1.0)
	if b > 0.0 and b < 1.0:
		var be: float = 1.0 - pow(1.0 - b, 2.5)
		_glow(0, 0.0, -18.0, 20.0, _base, 0.5 * (1.0 - b))
		for i in 10:
			var an2: float = (float(i) + 0.5) / 10.0 * TAU
			var r2: float = (8.0 + 15.0 * be) * (0.85 + 0.3 * h(float(i) * 3.3))
			_star(1, int(roundf(cos(an2) * r2)), int(roundf(-17.0 + sin(an2) * r2 * 0.75 + 5.0 * b * b)), 1.0 - b * b, i % 2 == 0)


func _toplanma() -> void:
	var chest := Vector2(0.0, -15.0)
	for i in 14:
		var fi: float = float(i)
		var t0: float = h(fi * 2.7) * 0.14
		var p: float = (t - t0) / 0.3
		if p <= 0.0 or p >= 1.0:
			continue
		var an: float = (fi + 0.6 * h(fi * 5.1)) / 14.0 * TAU
		var from: Vector2 = Vector2(cos(an) * 34.0, sin(an) * 24.0) * (0.8 + 0.3 * h(fi * 8.3))
		var l: int = 1 if sin(an) > 0.0 else 0
		for k in 12:
			var q: float = p - float(k) * 0.022
			if q < 0.0:
				break
			var e: float = q * q
			var pos: Vector2 = chest + from.rotated(0.9 * e) * (1.0 - e)
			var a: float = (1.0 - float(k) / 12.0) * ss(0.0, 0.25, p)
			_pn(l, int(roundf(pos.x)), int(roundf(pos.y)), _hot if k < 3 else (_light if k < 7 else _base), a)
			if k % 3 == 0:
				_glow(l, pos.x, pos.y, 3.5, _base, 0.28 * a)
	var charge: float = ss(0.08, 0.42, t) * (1.0 - ss(0.42, 0.5, t))
	_glow(0, chest.x, chest.y, 16.0, _base, 0.55 * charge)
	var b: float = clampf((t - 0.42) / 0.6, 0.0, 1.0)
	if b > 0.0 and b < 1.0:
		var be: float = 1.0 - pow(1.0 - b, 3.0)
		_glow(0, chest.x, chest.y, 26.0, _base, 0.75 * pow(1.0 - b, 1.6))
		var rx: float = 7.0 + 22.0 * be
		_ring(rx, rx * 0.42, 0.0, 1.0 - b * b, _light, 4.0)
		_rise(12, 0.42, 13.0, 30.0, 90.0)
