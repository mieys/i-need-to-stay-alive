extends Node2D


const PM := preload("res://scripts/pixie_math.gd")
const U := preload("res://scripts/spirit_fx_util.gd")
const DISCS := preload("res://assets/fx/pixie/disk.png")
const HALO := preload("res://scripts/pixie_form_halo.gdshader")
const BODY := preload("res://scripts/pixie_form_body.gdshader")
const NODE_NAME := "PixieFormFx"
const K := 0.9
const RAMP: Array[Color] = [Color8(116, 166, 46), Color8(161, 207, 76), Color8(220, 247, 126), Color8(253, 255, 230)]
const LIGHT := Color(0.74, 0.96, 0.40)
const INNER := Color(1.0, 1.0, 0.86)
const EYE := Color(0.35, 0.80, 1.0)
const HALO_REACH := 6.0
const HALO_POWER := 0.95
const GROW_AT := 0.42
const GROW_TIME := 0.36
const BIG_AT := 0.55
const CHARGE_TIME := 0.9
const END_TIME := 0.6
const GLINT_TIME := 0.55
const GLINT_EVERY := 0.14
const STEP := 1.0 / 60.0
const TRAIL_LEN := 18
const EYE_TRAIL_LEN := 9
const WALK_LEN := 14
const EYES: Dictionary = {"down": [Vector2(-1.5, -10.0), Vector2(1.5, -10.0)], "left": [Vector2(-6.5, -10.0)], "right": [Vector2(6.5, -10.0)], "up": []}
const TIPS: Dictionary = {"down": [Vector2(-15.7, -11.6), Vector2(15.7, -11.6)], "up": [Vector2(-15.7, -11.6), Vector2(15.7, -11.6)],
	"left": [Vector2(14.6, -12.5), Vector2(13.6, 0.8)], "right": [Vector2(-14.6, -12.5), Vector2(-13.6, 0.8)]}
const WINGS: Dictionary = {
	"down": [Vector2(-14, -5), Vector2(-11, 3), Vector2(-8, -2), Vector2(-6, -7), Vector2(-6, 2), Vector2(6, -10), Vector2(7, 4), Vector2(9, -1), Vector2(12, -4), Vector2(13, -9)],
	"left": [Vector2(3, -5), Vector2(6, -10), Vector2(6, 2), Vector2(8, -6), Vector2(10, -13), Vector2(11, -1), Vector2(13, -9)],
	"right": [Vector2(-14, -10), Vector2(-13, -5), Vector2(-11, 0), Vector2(-10, -13), Vector2(-9, -8), Vector2(-8, -3), Vector2(-7, 2), Vector2(-5, -10), Vector2(-3, -6)],
	"up": [Vector2(-13, -4), Vector2(-11, 2), Vector2(-10, -8), Vector2(-9, -2), Vector2(-6, -6), Vector2(-6, 3), Vector2(3, 2), Vector2(6, -7), Vector2(9, -3), Vector2(10, -9), Vector2(10, 2), Vector2(14, -5)]}

static var _soft: GradientTexture2D = null

var glow_class: GDScript = null
var _host: Node2D = null
var _light: Node2D = null
var _back: Node2D = null
var _front: Node2D = null
var _eyes: Node2D = null
var _halo: Node2D = null
var _body: Node2D = null
var _t: float = 0.0
var _clock: float = 0.0
var _left: float = 0.0
var _end: float = 0.0
var _tick: float = 0.0
var _glint: float = 0.0
var _flow: float = 0.0
var _glints: Array = []
var _tips: Array = [[], []]
var _eye_trail: Array = [[], []]
var _walk: Array = []
var _side: String = ""


func _ready() -> void:
	_host = get_parent() as Node2D
	show_behind_parent = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	process_priority = 901
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_light = U.front_layer(self, _draw_light, 0)
	_light.material = add
	_light.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_back = U.front_layer(self, _draw_back, 0)
	_front = U.front_layer(self, _draw_front, 3)
	_eyes = U.front_layer(self, _draw_eyes, 4)
	_eyes.material = add
	_eyes.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_fit()


func _exit_tree() -> void:
	for n: Node2D in [_halo, _body]:
		if is_instance_valid(n):
			n.queue_free()
	_set_size(1.0)


func begin(duration: float) -> void:
	_left = maxf(_left, duration)
	if _end > 0.0 or _clock <= 0.0:
		_clock = 0.0
		_end = 0.0


func is_big() -> bool:
	return _clock >= BIG_AT and _end <= 0.0


func strength() -> float:
	return smoothstep(0.45, 0.9, _clock) * (1.0 - smoothstep(0.0, 0.4, _end))


func grown() -> float:
	if _end > 0.0:
		return 1.0 - smoothstep(0.05, 0.4, _end)
	var q: float = clampf((_clock - GROW_AT) / GROW_TIME, 0.0, 1.0)
	return 1.0 + 2.9 * pow(q - 1.0, 3.0) + 1.9 * pow(q - 1.0, 2.0) if q > 0.0 else 0.0


func _set_size(m: float) -> void:
	if is_instance_valid(_host) and _host.has_method("set_pixie_size"):
		_host.call("set_pixie_size", m)


func _fit() -> void:
	var s: Vector2 = _host.global_scale if is_instance_valid(_host) else Vector2.ONE
	scale = Vector2(1.0 / maxf(0.05, absf(s.x)), 1.0 / maxf(0.05, absf(s.y)))


func _process(delta: float) -> void:
	if not is_instance_valid(_host):
		return
	_fit()
	_t += delta
	_clock += delta
	_left -= delta
	if _host.get("is_dead") == true or _host.get("is_downed") == true:
		_left = 0.0
	if _left <= 0.0:
		_end += delta
		if _end >= END_TIME:
			queue_free()
			return
	_set_size(1.0 + (PM.FORM_SIZE - 1.0) * grown())
	_tick_body()
	_side = _flying_side()
	_tick += minf(delta, 0.1)
	while _tick >= STEP:
		_tick -= STEP
		_track()
	_tick_glints(delta)
	for n: Node2D in [_light, _back, _front, _eyes]:
		n.queue_redraw()


func _flying_side() -> String:
	var spr: AnimatedSprite2D = U.host_sprite(_host)
	if spr == null or not spr.visible or not is_big() or not String(spr.animation).begins_with(PM.FLY_PREFIX):
		return ""
	var side: String = String(spr.animation).trim_prefix(PM.FLY_PREFIX)
	return side if TIPS.has(side) else ""


func _tick_body() -> void:
	var spr: AnimatedSprite2D = U.host_sprite(_host)
	if spr == null or glow_class == null:
		return
	if not is_instance_valid(_halo):
		_halo = _wrap(spr, HALO, HALO_REACH + 3.0)
		_halo.show_behind_parent = true
		_body = _wrap(spr, BODY, 0.0)
	var s: float = strength()
	var white: float = 0.8 * smoothstep(0.2, 0.45, _clock) * (1.0 - smoothstep(0.6, 0.95, _clock))
	if _end > 0.0:
		white = 0.7 * sin(PI * clampf(_end / 0.5, 0.0, 1.0))
	_halo.visible = s > 0.0
	(_halo.material as ShaderMaterial).set_shader_parameter("power", HALO_POWER * s)
	(_body.material as ShaderMaterial).set_shader_parameter("power", s)
	(_body.material as ShaderMaterial).set_shader_parameter("white", white)


func _wrap(spr: AnimatedSprite2D, shader: Shader, pad: float) -> Node2D:
	var g: Node2D = glow_class.new()
	g.set("src", spr)
	g.set("pad", pad)
	g.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var m := ShaderMaterial.new()
	m.shader = shader
	g.material = m
	spr.add_child(g)
	return g


func _art(p: Vector2) -> Vector2:
	var spr: AnimatedSprite2D = U.host_sprite(_host)
	return spr.global_position + (spr.offset + p) * spr.global_scale if spr != null else _host.global_position


func _track() -> void:
	_push(_walk, _host.global_position, WALK_LEN)
	var far: float = (_walk[0] as Vector2).distance_to(_walk[-1])
	_flow = move_toward(_flow, 1.0 if far > 10.0 and _side != "" else 0.0, 0.07)
	if _side == "":
		for i in 2:
			_tips[i].pop_back()
			_eye_trail[i].clear()
		return
	var eyes: Array = EYES[_side]
	for i in 2:
		_push(_tips[i], _art(TIPS[_side][i]), TRAIL_LEN)
		if eyes.size() == 1 and i == 0:
			_push(_eye_trail[i], _art(eyes[i]), EYE_TRAIL_LEN)
		else:
			_eye_trail[i].clear()


func _push(row: Array, at: Vector2, most: int) -> void:
	if not row.is_empty() and (row[0] as Vector2).distance_to(at) > 24.0:
		row.clear()
	row.push_front(at)
	if row.size() > most:
		row.pop_back()


func _tick_glints(delta: float) -> void:
	for g: Dictionary in _glints:
		g.t += delta
	_glints = _glints.filter(func(g: Dictionary) -> bool: return g.t < GLINT_TIME)
	if _side == "":
		return
	_glint -= delta
	if _glint <= 0.0:
		_glint = GLINT_EVERY
		_glints.append({"i": randi(), "t": 0.0, "r": randi_range(2, 4)})


func _glow(ci: CanvasItem, p: Vector2, r: float, c: Color) -> void:
	if _soft == null:
		_soft = GradientTexture2D.new()
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		g.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 0.85), Color(1.0, 1.0, 1.0, 0.35), Color(1.0, 1.0, 1.0, 0.0)])
		_soft.gradient = g
	ci.draw_texture_rect(_soft, Rect2(p - Vector2.ONE * r, Vector2.ONE * r * 2.0), false, c)


func _draw_light() -> void:
	var s: float = strength()
	var breath: float = 0.92 + 0.08 * sin(_t * 3.2)
	var charge: float = clampf(_clock / 0.5, 0.0, 1.0) * (1.0 - s) if _end <= 0.0 else 0.0
	_glow(_light, Vector2(0.0, -8.0), 26.0 + 22.0 * charge, Color(LIGHT, 0.55 * charge))
	_glow(_light, Vector2(0.0, -12.0), 56.0 * breath, Color(LIGHT, 0.32 * s))
	_light.draw_set_transform(Vector2(0.0, 15.0), 0.0, Vector2(1.0, 0.42))
	_glow(_light, Vector2.ZERO, 38.0 * breath, Color(LIGHT, 0.42 * s))
	var q: float = (_clock - 0.45) / 0.55
	var burst: bool = q > 0.0 and q < 1.0 and _end <= 0.0
	if burst:
		_glow(_light, Vector2.ZERO, 24.0 + 60.0 * (1.0 - pow(1.0 - q, 3.0)), Color(LIGHT, 0.95 * (1.0 - q)))
	_light.draw_set_transform(Vector2.ZERO)
	if burst:
		_glow(_light, Vector2(0.0, -10.0), 34.0 + 30.0 * q, Color(INNER, 0.8 * (1.0 - q) * (1.0 - q)))


func _draw_eyes() -> void:
	if _side == "":
		return
	var a: float = (0.88 + 0.12 * sin(_t * 7.0)) * strength()
	var eyes: Array = EYES[_side]
	for i in eyes.size():
		var p: Vector2 = _art(eyes[i]) - _host.global_position
		var out: float = signf((eyes[i] as Vector2).x)
		_glow(_eyes, p + Vector2(out * 0.8, 0.0), 3.4, Color(EYE, 0.30 * a))
		_eyes.draw_set_transform(p + Vector2(out * 5.2, 0.0), 0.0, Vector2(1.0, 0.20))
		_glow(_eyes, Vector2.ZERO, 5.6, Color(EYE, 0.85 * a))
		_eyes.draw_set_transform(Vector2.ZERO)
		var row: Array = _eye_trail[i]
		if row.size() < 5 or (row[0] as Vector2).distance_to(row[-1]) < 7.0:
			continue
		for j in row.size() - 1:
			var fade: float = 1.0 - j / float(row.size())
			_eyes.draw_line(row[j] - _host.global_position, row[j + 1] - _host.global_position, Color(EYE, 0.7 * a * fade), 1.8 * fade)


func _ribbon(ci: CanvasItem, pts: Array, widths: Array) -> void:
	for level in 4:
		var shrink: float = [1.0, 0.84, 0.60, 0.38][level]
		for i in pts.size():
			var r: int = roundi(float(widths[i]) / K * shrink)
			if r < 1:
				continue
			r = mini(r, 5)
			ci.draw_texture_rect_region(DISCS, Rect2(((pts[i] as Vector2) / K).round() * K - Vector2.ONE * 5.5 * K, Vector2.ONE * 11.0 * K), Rect2((r - 1) * 11.0, 0.0, 11.0, 11.0), RAMP[level])


func _draw_charge(ci: CanvasItem, back: bool) -> void:
	if _clock >= CHARGE_TIME or _end > 0.0:
		return
	var power: float = clampf(_clock / 0.12, 0.0, 1.0) * (1.0 - smoothstep(0.62, CHARGE_TIME, _clock))
	var rise: float = clampf(_clock / 0.7, 0.0, 1.0)
	var rx: float = 21.0 - 5.0 * rise
	for k in 2:
		var pts: Array = []
		var widths: Array = []
		var mid := Vector2(0.0, 13.0 - (12.0 * k + 8.0) * rise)
		for i in 40:
			var q: float = i / 39.0
			var th: float = _clock * 11.0 + PI * k - 2.8 * q
			if (sin(th) < 0.0) == back:
				pts.append(mid + Vector2(cos(th) * rx, sin(th) * rx * 0.34))
				widths.append(2.6 * pow(1.0 - q, 0.7) * power)
		_ribbon(ci, pts, widths)


func _draw_back() -> void:
	_draw_charge(_back, true)
	var power: float = strength() * _flow
	if power <= 0.0:
		return
	for i in 2:
		var row: Array = _tips[i]
		var pts: Array = []
		var widths: Array = []
		for j in row.size():
			var q: float = j / float(TRAIL_LEN - 1)
			var wave := Vector2(0.0, sin(j * 0.5 - _t * 9.0 + i * 2.0) * 1.6 * q)
			var next: Vector2 = row[mini(j + 1, row.size() - 1)]
			for half: float in [0.0, 0.5]:
				pts.append((row[j] as Vector2).lerp(next, half) - _host.global_position + wave)
				widths.append(2.2 * pow(1.0 - q, 0.75) * power)
		_ribbon(_back, pts, widths)


func _draw_front() -> void:
	_draw_charge(_front, false)
	if _side == "":
		return
	var spots: Array = WINGS[_side]
	for g: Dictionary in _glints:
		var w: float = sin(PI * float(g.t) / GLINT_TIME)
		_draw_glint(_art(spots[int(g.i) % spots.size()]) - _host.global_position, maxi(1, roundi(float(g.r) * w)), minf(1.0, w * 1.6) * strength())


func _draw_glint(p: Vector2, r: int, a: float) -> void:
	p = (p / K).floor() * K
	for i in range(-r, r + 1):
		var col: Color = U.with_a(Color.WHITE.lerp(RAMP[2], absf(i) / float(r + 1)), a)
		_front.draw_rect(Rect2(p + Vector2(i, 0.0) * K, Vector2.ONE * K), col)
		if i != 0:
			_front.draw_rect(Rect2(p + Vector2(0.0, i) * K, Vector2.ONE * K), col)
	if r > 2:
		for s: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			_front.draw_rect(Rect2(p + s * K, Vector2.ONE * K), U.with_a(RAMP[2], a))
