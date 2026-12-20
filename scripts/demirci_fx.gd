extends Node2D


const DemirciMath := preload("res://scripts/demirci_math.gd")

const NAMES := ["DemirciFxGround", "DemirciFxGroundAdd", "DemirciFxOver", "DemirciFxOverAdd"]
const GLOW_NAME := "DemirciFxGlow"
const TINT_NAME := "DemirciFxTint"

const FADE_TIME := 0.25
const Q_CAST_TIME := 0.35
const Q_END_FLASH := 0.3
const R_CAST_TIME := 0.6
const BODY_H := 33
const FEET_ROW := 17.0
const FALLBACK_P := 1.806

const RAGE := Color(1.0, 0.17, 0.05)
const RAGE_EMBER_HOT := Color(1.0, 0.7, 0.3)
const RAGE_EMBER_COLD := Color(0.6, 0.06, 0.04)
const SHARD_HEAD := Color(1.0, 0.95, 0.8)
const SHARD_HOT := Color(1.0, 0.25, 0.1)
const SHARD_COLD := Color(0.55, 0.05, 0.05)
const SHARD_LIFE := 0.28
const HEAL := Color(0.3, 1.0, 0.45)
const HEAL_MOTE := Color(0.75, 1.0, 0.75)

const KIND_GROUND := 0
const KIND_GROUND_ADD := 1
const KIND_OVER := 2
const KIND_OVER_ADD := 3

static var _tex: Dictionary = {}

var host: Node2D = null
var kind: int = KIND_GROUND

var _t: float = 0.0
var _q_fade: float = 0.0
var _r_fade: float = 0.0
var _q_on: bool = false
var _r_on: bool = false
var _q_k: float = 0.0
var _q_ratio: float = 0.0
var _q_ph: float = 0.0
var _q_cast: float = 99.0
var _q_end: float = 99.0
var _r_start: float = 0.0
var _shards: Array[Vector3] = []
var _glow: AnimatedSprite2D = null
var _tint: AnimatedSprite2D = null


static func ensure(owner: Node2D) -> void:
	if owner == null or owner.get_node_or_null(NAMES[0]) != null:
		return
	for k in NAMES.size():
		var n := Node2D.new()
		n.set_script(load("res://scripts/demirci_fx.gd"))
		n.name = NAMES[k]
		n.set("host", owner)
		n.set("kind", k)
		n.z_index = 1 if k >= KIND_OVER else 0
		n.show_behind_parent = k < KIND_OVER
		owner.add_child(n)


static func state_of(owner: Node) -> Array:
	if owner == null or not owner.has_method("demirci_fx_state"):
		return [false, false, false, 0.0]
	return owner.call("demirci_fx_state")


static func _mk(w: int, h: int, f: Callable) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			img.set_pixel(x, y, Color(1, 1, 1, float(f.call((x + 0.5) / w, (y + 0.5) / h))))
	return ImageTexture.create_from_image(img)


static func _textures() -> Dictionary:
	if _tex.is_empty():
		_tex["soft"] = _mk(64, 64, func(u: float, v: float) -> float:
			var d: float = Vector2(u - 0.5, v - 0.5).length() * 2.0
			return pow(clampf(1.0 - d, 0.0, 1.0), 1.8))
		_tex["ring"] = _mk(64, 64, func(u: float, v: float) -> float:
			var d: float = Vector2(u - 0.5, v - 0.5).length() * 2.0
			return exp(-pow((d - 0.88) / 0.07, 2.0)) * (1.0 - smoothstep(0.96, 1.0, d)))
		_tex["col"] = _mk(24, 72, func(u: float, v: float) -> float:
			var hx: float = pow(clampf(1.0 - absf(u * 2.0 - 1.0), 0.0, 1.0), 1.6)
			return hx * pow(v, 1.4) * (1.0 - smoothstep(0.93, 1.0, v)))
	return _tex


func _ready() -> void:
	if kind == KIND_GROUND_ADD or kind == KIND_OVER_ADD:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_textures()


func _anim() -> AnimatedSprite2D:
	return host.get("anim") as AnimatedSprite2D if is_instance_valid(host) else null


func _h(i: float) -> float:
	var v: float = sin(i * 12.9898 + 78.233) * 43758.5453
	return v - floor(v)


func _process(delta: float) -> void:
	if not is_instance_valid(host):
		queue_free()
		return
	_t += delta
	var st: Array = state_of(host)
	var q_on: bool = bool(st[0])
	var r_on: bool = bool(st[2])
	var ratio: float = float(st[3])
	if q_on and not _q_on:
		_q_cast = 0.0
		_q_ph = 0.0
		_shards.clear()
	elif _q_on and not q_on:
		_q_end = 0.0
	if r_on and not _r_on:
		_r_start = _t
	if kind == KIND_OVER and q_on and ratio > _q_ratio + 0.004:
		_shards.append(Vector3(randf() * TAU, 0.0, 0.0))
	_q_on = q_on
	_r_on = r_on
	_q_ratio = ratio if q_on else 0.0
	_q_cast += delta
	_q_end += delta
	_q_k = clampf(sqrt(_q_ratio) * 1.2, 0.0, 1.0)
	_q_ph += delta * (1.3 + 2.6 * _q_k)
	_q_fade = move_toward(_q_fade, 1.0 if q_on else 0.0, delta / FADE_TIME)
	_r_fade = move_toward(_r_fade, 1.0 if r_on else 0.0, delta / FADE_TIME)
	if kind == KIND_OVER:
		_tick_shards(delta)
	if kind == KIND_GROUND:
		_sync_sprites()
	var busy: bool = _q_fade > 0.0 or _r_fade > 0.0 or _q_end < Q_END_FLASH or not _shards.is_empty()
	if not busy:
		if visible:
			visible = false
		return
	visible = true
	queue_redraw()


func _tick_shards(delta: float) -> void:
	for i in range(_shards.size() - 1, -1, -1):
		var s: Vector3 = _shards[i]
		s.y += delta / SHARD_LIFE
		if s.y >= 1.0:
			_shards.remove_at(i)
		else:
			_shards[i] = s


func _beat() -> float:
	return pow(0.5 + 0.5 * sin(_q_ph * TAU), 6.0)


func _r_tick() -> float:
	if not _r_on:
		return 0.0
	return exp(-fposmod(_t - _r_start - R_CAST_TIME, 1.0) * 6.0)


func _r_cast() -> float:
	var k: float = (_t - _r_start) / R_CAST_TIME
	return 1.0 - k if _r_on and k < 1.0 else 0.0


func _sprite_copy(a: AnimatedSprite2D, nm: String, add: bool) -> AnimatedSprite2D:
	var s := AnimatedSprite2D.new()
	s.name = nm
	s.sprite_frames = a.sprite_frames
	s.centered = a.centered
	s.texture_filter = a.texture_filter
	if add:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		s.material = m
	s.visible = false
	a.add_child(s)
	return s


func _sync_sprites() -> void:
	var a: AnimatedSprite2D = _anim()
	if a == null:
		return
	var glow_c := Color(1, 1, 1, 0)
	var gscale: float = 1.0
	var tint_a: float = 0.0
	if _q_end < Q_END_FLASH:
		glow_c = Color(1.0, 0.85, 0.6, 0.9 * (1.0 - _q_end / Q_END_FLASH))
	elif _q_fade > 0.0:
		var b: float = _beat()
		glow_c = Color(RAGE, (0.25 + 0.5 * _q_k) * (0.65 + 0.35 * b) * _q_fade)
		if _q_cast < Q_CAST_TIME:
			glow_c.a = maxf(glow_c.a, 0.45 * sin(_q_cast / Q_CAST_TIME * PI))
		gscale = 1.1 + 0.05 * b
		tint_a = 0.2 * _q_k * _q_fade
	elif _r_fade > 0.0:
		glow_c = Color(HEAL, (0.14 + 0.06 * sin(_t * 4.0) + 0.18 * _r_tick() + 0.35 * _r_cast()) * _r_fade)
	if glow_c.a <= 0.0 and tint_a <= 0.0:
		if _glow != null and is_instance_valid(_glow):
			_glow.visible = false
		if _tint != null and is_instance_valid(_tint):
			_tint.visible = false
		return
	if _glow == null or not is_instance_valid(_glow):
		_glow = _sprite_copy(a, GLOW_NAME, true)
		_tint = _sprite_copy(a, TINT_NAME, false)
	for s: AnimatedSprite2D in [_tint, _glow]:
		if s.sprite_frames != a.sprite_frames:
			s.sprite_frames = a.sprite_frames
		if s.animation != a.animation:
			s.animation = a.animation
		s.frame = a.frame
		s.flip_h = a.flip_h
		s.offset = a.offset
	_tint.visible = tint_a > 0.0
	_tint.modulate = Color(1.0, 0.25, 0.15, tint_a)
	_glow.visible = glow_c.a > 0.0
	_glow.modulate = glow_c
	_glow.scale = Vector2(gscale, gscale)
	_glow.position = Vector2(0.0, (FEET_ROW + a.offset.y) * (1.0 - gscale))


func _cell_p() -> float:
	var a: AnimatedSprite2D = _anim()
	return absf(a.scale.x) if a != null else FALLBACK_P


func _feet(p: float) -> Vector2:
	var a: AnimatedSprite2D = _anim()
	if a == null:
		return DemirciMath.FEET_LOCAL
	return a.position + Vector2(0.0, (FEET_ROW + a.offset.y) * p)


func _cell(f: Vector2, p: float, x: float, y: float, c: Color) -> void:
	draw_rect(Rect2(f + Vector2(roundi(x), roundi(y)) * p, Vector2(p, p)), c)


func _gl(f: Vector2, p: float, key: String, c: Vector2, r: Vector2, col: Color) -> void:
	draw_texture_rect(_tex[key], Rect2(f + (c - r) * p, r * 2.0 * p), false, col)


func _draw() -> void:
	var p: float = _cell_p()
	var f: Vector2 = _feet(p)
	if _q_fade > 0.0:
		_draw_rage(f, p)
	if _r_fade > 0.0:
		_draw_heal(f, p)
	if kind == KIND_OVER and not _shards.is_empty():
		_draw_shards(f, p)


func _draw_rage(f: Vector2, p: float) -> void:
	var k: float = _q_k
	var b: float = _beat()
	match kind:
		KIND_GROUND_ADD:
			_gl(f, p, "soft", Vector2(0, -16), Vector2(19, 25) * (1.0 + 0.1 * b), Color(RAGE, (0.25 + 0.3 * k) * _q_fade))
			_gl(f, p, "soft", Vector2.ZERO, Vector2(16, 7), Color(1.0, 0.3, 0.08, 0.35 * k * (0.6 + 0.4 * b) * _q_fade))
			if _q_cast < Q_CAST_TIME:
				var k0: float = _q_cast / Q_CAST_TIME
				_gl(f, p, "soft", Vector2(0, -16), Vector2(16, 22) * (1.0 + k0 * 0.4), Color(1.0, 0.3, 0.1, 0.5 * (1.0 - k0)))
		KIND_OVER:
			var n: int = int(4 + 10 * k)
			for i in n:
				var cyc: float = _t * 0.9 + _h(i + 70.0)
				var life: float = cyc - floor(cyc)
				var x: float = (_h(i * 3.1 + floor(cyc) * 7.7 + 30.0) - 0.5) * 22.0 + sin(_t * 3.0 + i) * 1.2
				var c: Color = RAGE_EMBER_HOT.lerp(RAGE_EMBER_COLD, life)
				c.a = (1.0 - life) * _q_fade
				_cell(f, p, x, -2.0 - life * (26.0 + 10.0 * k), c)


func _draw_shards(f: Vector2, p: float) -> void:
	var dst := Vector2(0, -16)
	for s: Vector3 in _shards:
		var dir := Vector2(cos(s.x), sin(s.x))
		var src: Vector2 = dst - dir * 34.0
		var head: Vector2 = src.lerp(dst, s.y * s.y)
		for j in 5:
			var q: Vector2 = head - dir * j * 1.6
			var c: Color = SHARD_HEAD if j == 0 else SHARD_HOT.lerp(SHARD_COLD, j / 4.0)
			c.a = 1.0 - j * 0.15
			_cell(f, p, q.x, q.y, c)


func _draw_heal(f: Vector2, p: float) -> void:
	var a: float = _r_fade
	match kind:
		KIND_GROUND_ADD:
			_gl(f, p, "col", Vector2(0, -28), Vector2(14, 30), Color(HEAL, (0.4 + 0.05 * sin(_t * 3.0) + 0.15 * _r_tick()) * a))
			var since: float = _t - _r_start - R_CAST_TIME
			if since >= 0.0:
				var tp: float = fposmod(since, 1.0)
				var rr: float = 6.0 + tp * 14.0
				_gl(f, p, "ring", Vector2.ZERO, Vector2(rr, rr * 0.5), Color(0.4, 1.0, 0.5, 0.6 * (1.0 - tp) * a))
			var rc: float = _r_cast()
			if rc > 0.0:
				_gl(f, p, "soft", Vector2(0, -16), Vector2(18, 24) * (1.0 + (1.0 - rc) * 0.6), Color(HEAL, 0.55 * rc))
		KIND_OVER_ADD:
			_gl(f, p, "col", Vector2(0, -28), Vector2(11, 30), Color(HEAL, 0.12 * a))
		KIND_OVER:
			for i in 9:
				var cyc: float = _t * 0.7 + _h(i + 600.0)
				var life: float = cyc - floor(cyc)
				var x: float = (_h(i * 4.3 + floor(cyc) * 11.3 + 610.0) - 0.5) * 18.0
				_cell(f, p, x, -2.0 - life * 48.0, Color(HEAL_MOTE, 0.9 * sin(life * PI) * a))
