extends Node2D


const HudTheme := preload("res://scripts/hud_theme.gd")
const LightShader: Shader = preload("res://shaders/guclenme_isik.gdshader")
const SilhouetteShader: Shader = preload("res://shaders/guclenme_siluet.gdshader")
const CELL := 0.903
const FEET_WORLD := Vector2(0.0, 11.0)
const DURATION := 1.15
const BURST_AT := 0.42
const CHEST := Vector2(0.0, -15.0)
const MOTES := 14
const MOTE_TAIL := 12
const SPARKS := 12
const OUTLINE_DIRS := 8
const AREA := Rect2(-46.0, -62.0, 92.0, 84.0)
const META_KEY := &"_upgrade_gain_fx"
const SOUND: AudioStream = preload("res://assets/audio/level_guclenme.wav")
const SOUND_META := &"_upgrade_gain_sfx"
const SOUND_DB := 0.0
const REMOTE_SOUND_DB := -8.0
const SOUND_MAX_DISTANCE := 1100.0

@export var tier: int = 0

var _t: float = 0.0
var _base: Color
var _light: Color
var _hot: Color
var _cells: Array[Dictionary] = [{}, {}]
var _spots: Array[PackedVector4Array] = [PackedVector4Array(), PackedVector4Array()]
var _pixel_layers: Array[Node2D] = []
var _light_mats: Array[ShaderMaterial] = []
var _body: AnimatedSprite2D = null
var _outline: Array[Sprite2D] = []
var _flash: Sprite2D = null


static func tier_color(t: int) -> Color:
	if t < 1:
		return HudTheme.LEVEL_GAIN_GOLD
	return HudTheme.LEVEL_TIER_GLOW[mini(t, HudTheme.LEVEL_TIER_GLOW.size()) - 1]


static func _hash(p: float) -> float:
	p = fposmod(p * 0.1031, 1.0)
	p *= p + 33.33
	p *= p + p
	return fposmod(p, 1.0)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var host: Node = get_parent()
	var old: Variant = host.get_meta(META_KEY) if host.has_meta(META_KEY) else null
	if is_instance_valid(old) and old != self:
		(old as Node).queue_free()
	host.set_meta(META_KEY, self)
	_play_sound(host)
	show_behind_parent = true
	_base = tier_color(tier)
	_light = _base.lerp(Color(1.0, 0.97, 0.8) if tier < 1 else Color.WHITE, 0.5 if tier < 1 else 0.3)
	_hot = _base.lerp(Color(1.0, 1.0, 0.96), 0.88)
	_body = host.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if _body:
		for i in OUTLINE_DIRS:
			_outline.append(_make_silhouette(_base, 0))
	for side in 2:
		_light_mats.append(_make_light(side))
		_pixel_layers.append(_make_layer(side, _draw_cells.bind(side)))
	if _body:
		_flash = _make_silhouette(_light, 1)
	_step()


func _play_sound(host: Node) -> void:
	var kept: Variant = host.get_meta(SOUND_META) if host.has_meta(SOUND_META) else null
	var p: AudioStreamPlayer2D = kept as AudioStreamPlayer2D if is_instance_valid(kept) else null
	if p == null:
		p = AudioStreamPlayer2D.new()
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		p.stream = SOUND
		p.volume_db = REMOTE_SOUND_DB if host.is_in_group("remote_players") else SOUND_DB
		p.max_distance = SOUND_MAX_DISTANCE
		host.add_child(p)
		host.set_meta(SOUND_META, p)
	p.play()


func _exit_tree() -> void:
	var host: Node = get_parent()
	if host and host.has_meta(META_KEY) and host.get_meta(META_KEY) == self:
		host.remove_meta(META_KEY)


func _world_scale() -> float:
	return maxf(0.01, absf(global_scale.x))


func _make_layer(side: int, draw_fn: Callable) -> Node2D:
	var l := Node2D.new()
	l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	l.position = FEET_WORLD / _world_scale()
	l.scale = Vector2.ONE * CELL / _world_scale()
	l.z_index = side
	l.draw.connect(draw_fn)
	add_child(l)
	return l


func _make_light(side: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = LightShader
	m.set_shader_parameter("tint", _base)
	m.set_shader_parameter("front", side == 1)
	var l: Node2D = _make_layer(side, func() -> void: pass)
	l.draw.connect(func() -> void: l.draw_rect(AREA, Color.WHITE))
	l.material = m
	return m


func _make_silhouette(c: Color, z: int) -> Sprite2D:
	var s := Sprite2D.new()
	var m := ShaderMaterial.new()
	m.shader = SilhouetteShader
	m.set_shader_parameter("tint", c)
	s.material = m
	s.z_index = z
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.visible = false
	add_child(s)
	return s


func _process(delta: float) -> void:
	_t += delta
	if _t >= DURATION:
		queue_free()
		return
	_step()


func _step() -> void:
	for side in 2:
		_cells[side].clear()
		_spots[side].clear()
	var ring := Vector3(1.0, 1.0, 0.0)
	if _t < BURST_AT + 0.08:
		_gather()
	var b: float = clampf((_t - BURST_AT) / 0.6, 0.0, 1.0)
	if b > 0.0 and b < 1.0:
		_spots[0].append(Vector4(CHEST.x, CHEST.y, 26.0, 0.55 * smoothstep(0.0, 0.1, b) * pow(1.0 - b, 1.6)))
		var rx: float = 7.0 + 22.0 * (1.0 - pow(1.0 - b, 3.0))
		ring = Vector3(rx, rx * 0.42, 0.85 * (1.0 - b * b))
		_ring_line(ring)
	if _t > BURST_AT:
		_sparks()
	for side in 2:
		var n: int = mini(_spots[side].size(), 16)
		_spots[side].resize(16)
		_light_mats[side].set_shader_parameter("spots", _spots[side])
		_light_mats[side].set_shader_parameter("spot_count", n)
		_light_mats[side].set_shader_parameter("ring", ring)
		_pixel_layers[side].queue_redraw()
	_update_silhouette()


func _gather() -> void:
	var charge: float = smoothstep(0.08, BURST_AT, _t) * (1.0 - smoothstep(BURST_AT, BURST_AT + 0.08, _t))
	_spots[0].append(Vector4(CHEST.x, CHEST.y, 16.0, 0.55 * charge))
	for i in MOTES:
		var fi: float = float(i)
		var p: float = (_t - _hash(fi * 2.7) * 0.14) / 0.3
		if p <= 0.0 or p >= 1.0:
			continue
		var an: float = (fi + 0.6 * _hash(fi * 5.1)) / float(MOTES) * TAU
		var from: Vector2 = Vector2(cos(an) * 34.0, sin(an) * 24.0) * (0.8 + 0.3 * _hash(fi * 8.3))
		var side: int = 1 if sin(an) > 0.0 else 0
		var fade_in: float = smoothstep(0.0, 0.25, p)
		for k in MOTE_TAIL:
			var q: float = p - float(k) * 0.022
			if q < 0.0:
				break
			var pos: Vector2 = CHEST + from.rotated(0.9 * q * q) * (1.0 - q * q)
			_put(side, pos, _hot if k < 3 else (_light if k < 7 else _base), (1.0 - float(k) / float(MOTE_TAIL)) * fade_in)
			if k == 2:
				_spots[side].append(Vector4(pos.x, pos.y, 4.5, 0.5 * fade_in))


func _ring_line(ring: Vector3) -> void:
	var n: int = int(ring.x * 8.0)
	for i in n:
		var v := Vector2.from_angle(float(i) / float(n) * TAU)
		_put(1 if v.y > 0.0 else 0, Vector2(v.x * ring.x, v.y * ring.y), _light, ring.z)


func _sparks() -> void:
	for i in SPARKS:
		var fi: float = float(i) + 90.0
		var life: float = (_t - BURST_AT - _hash(fi * 3.1) * 0.25) / (0.35 + 0.12 * _hash(fi * 7.7))
		if life <= 0.0 or life >= 1.0:
			continue
		var v := Vector2.from_angle(_hash(fi * 5.3) * TAU)
		var pos := Vector2(v.x * 13.0 * (0.65 + 0.35 * _hash(fi * 2.3)),
			v.y * 5.0 - 30.0 * (1.0 - pow(1.0 - life, 2.0)) * (0.6 + 0.4 * _hash(fi * 1.7)))
		var a: float = minf(1.0, life * 5.0) * minf(1.0, (1.0 - life) * 2.5)
		var side: int = 1 if v.y > 0.0 else 0
		_put(side, pos, _hot, a)
		if i % 3 == 0:
			for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
				_put(side, pos.round() + d, _light, a * 0.75)
		_spots[side].append(Vector4(roundf(pos.x), roundf(pos.y), 4.0, a * 0.35))


func _put(side: int, pos: Vector2, c: Color, a: float) -> void:
	if a <= 0.01:
		return
	var k := Vector2i(pos.round())
	if not _cells[side].has(k) or (_cells[side][k] as Color).a < a:
		_cells[side][k] = Color(c, minf(a, 1.0))


func _draw_cells(side: int) -> void:
	var l: Node2D = _pixel_layers[side]
	for k in _cells[side]:
		l.draw_rect(Rect2(Vector2(k), Vector2.ONE), _cells[side][k])


func _update_silhouette() -> void:
	if _flash == null:
		return
	var tex: Texture2D = null
	if is_instance_valid(_body) and _body.visible and _body.sprite_frames and _body.sprite_frames.has_animation(_body.animation):
		tex = _body.sprite_frames.get_frame_texture(_body.animation, _body.frame)
	var body_a: float = (_body.modulate.a * _body.self_modulate.a) if tex else 0.0
	var flash: float = (0.18 * smoothstep(0.1, 0.4, _t) + 0.42 * smoothstep(0.37, 0.47, _t)) * (1.0 - smoothstep(0.48, 0.9, _t))
	var edge: float = 0.45 * smoothstep(0.37, 0.47, _t) * (1.0 - smoothstep(0.5, 1.0, _t))
	var spread: float = (1.0 + 2.2 * smoothstep(BURST_AT, 0.95, _t)) * CELL / _world_scale()
	for i in OUTLINE_DIRS:
		_place_silhouette(_outline[i], tex, Vector2.from_angle(float(i) * TAU / float(OUTLINE_DIRS)) * spread, edge * body_a)
	_place_silhouette(_flash, tex, Vector2.ZERO, flash * body_a)


func _place_silhouette(s: Sprite2D, tex: Texture2D, off: Vector2, power: float) -> void:
	s.visible = tex != null and power > 0.004
	if not s.visible:
		return
	s.texture = tex
	s.flip_h = _body.flip_h
	s.offset = _body.offset
	s.centered = _body.centered
	s.rotation = _body.rotation
	s.scale = _body.scale
	s.position = _body.position + off
	(s.material as ShaderMaterial).set_shader_parameter("power", power)
