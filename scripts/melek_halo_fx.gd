extends Node2D


const BondMath := preload("res://scripts/melek_bond_math.gd")
const CastClock := preload("res://scripts/melek_cast_clock.gd")
const TINT_SHADER: Shader = preload("res://shaders/melek_halo_tint.gdshader")
const GLYPH_TEX: Texture2D = preload("res://assets/fx/melek_bond/glyphs.png")
const GLYPH_N := 11
const GLYPH_LIFE := 8.0 / BondMath.PROTO_FPS
const CHEST := Vector2(-0.5, -5.5)
const TICK_INTERVAL := 1.0
const HAND_TEX: Texture2D = preload("res://assets/fx/melek_bond/hand.png")
const HAND_FRAMES := 19
const HAND_LOOP0 := 6
const HAND_LOOP_N := 4
const HAND_LOOP_FPS := 16.0
const HAND_RISE0 := 10
const HAND_RISE_N := 4
const HAND_LAND0 := 14
const HAND_LAND_N := 5
const HAND_LAND_TIME := 0.25
const REVEAL_TIME := 0.1
const NO_CUT := Vector2(-1000000.0, 1000000.0)

@export var aura_type: String = "heal"
@export var max_lifetime: float = 7.5
var cast_codes: PackedInt32Array = PackedInt32Array()
var glow_color: Color:
	get:
		return BondMath.palette(aura_type)[3]

var _age: float = 0.0
var _stopping: bool = false
var _sprite: AnimatedSprite2D = null
var _copy: Sprite2D = null
var _mat: ShaderMaterial = null
var _bright: int = -1
var _last_tick: float = 0.0
var _next_tick: float = TICK_INTERVAL
var _glyphs: Array = []
var _clock: RefCounted = CastClock.new()
var _hands: Array = []
var _opened: bool = false


func _ready() -> void:
	if aura_type != "":
		var host: Node = get_parent()
		if host != null and "_ally_aura_fx" in host:
			var registry: Dictionary = host.get("_ally_aura_fx")
			if not (registry.has(aura_type) and is_instance_valid(registry[aura_type])):
				registry[aura_type] = self
	_sprite = get_parent().get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D if get_parent() != null else null
	_mat = ShaderMaterial.new()
	_mat.shader = TINT_SHADER
	_copy = Sprite2D.new()
	_copy.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_copy.material = _mat
	add_child(_copy)
	_setup_hands()
	_set_bright(true)
	_sync_copy()
	var snd: AudioStreamPlayer2D = get_node_or_null("Sound") as AudioStreamPlayer2D
	if snd != null:
		snd.pitch_scale = randf_range(0.95, 1.05)
		snd.play()
	_open_if_landed()


func stop_aura() -> void:
	_stopping = true
	if _copy != null:
		_copy.visible = false
	_free_hands()


func is_tinting() -> bool:
	return _copy != null and _copy.visible and not _stopping


func is_bright() -> bool:
	return _bright == 1


func glyph_count() -> int:
	return _glyphs.size()


func hand_count() -> int:
	return _hands.size()


func hand_world(i: int = 0) -> Vector2:
	return (_hands[i][0] as Node2D).global_position


func _open_if_landed() -> void:
	if _opened or not _clock.landed(_age):
		return
	_opened = true
	_spawn_glyph("plus_big" if aura_type == "heal" else "crystal")


func _setup_hands() -> void:
	var seen: Array[int] = []
	for code: int in cast_codes:
		if not BondMath.is_cast_code(code) or seen.has(code):
			continue
		seen.append(code)
		var h := Sprite2D.new()
		h.texture = HAND_TEX
		h.hframes = HAND_FRAMES
		h.vframes = 2
		h.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		h.z_index = 61
		add_child(h)
		_hands.append([h, code])
	if not seen.is_empty():
		_clock.setup(seen[0])
		_update_hands()


func _free_hands() -> void:
	for e: Array in _hands:
		if is_instance_valid(e[0]):
			(e[0] as Node).queue_free()
	_hands.clear()


func _halo_side(side: float) -> Vector2:
	var body: Node2D = get_parent() as Node2D
	return BondMath.halo_point(body, body.global_position + Vector2(side * 1000.0, 0.0))[0]


func _update_hands() -> void:
	if _hands.is_empty():
		return
	var body: Node2D = get_parent() as Node2D
	if body == null or _age >= _clock.land_t + HAND_LAND_TIME:
		_free_hands()
		return
	_clock.update(body, _age)
	var row: int = HAND_FRAMES if aura_type == "shield" else 0
	var sc: Vector2 = _sprite.scale.abs() if _sprite != null and is_instance_valid(_sprite) else Vector2.ONE
	var landed: bool = _clock.landed(_age)
	for i in range(_hands.size()):
		var h: Sprite2D = _hands[i][0]
		var code: int = _hands[i][1]
		h.scale = sc
		h.visible = i == 0 or not landed
		if landed:
			h.frame = row + HAND_LAND0 + mini(int((_age - _clock.land_t) / HAND_LAND_TIME * HAND_LAND_N), HAND_LAND_N - 1)
			h.global_position = (_halo_side(-1.0) + _halo_side(1.0)) * 0.5
			continue
		if _age < BondMath.CAST_SEND and _age < _clock.rise_t:
			h.frame = row + mini(int(_age / BondMath.CAST_SEND * HAND_LOOP0), HAND_LOOP0 - 1)
		elif _age < _clock.rise_t:
			h.frame = row + HAND_LOOP0 + int(_age * HAND_LOOP_FPS) % HAND_LOOP_N
		else:
			var u: float = (_age - _clock.rise_t) / maxf(_clock.land_t - _clock.rise_t, 0.001)
			h.frame = row + HAND_RISE0 + mini(int(u * HAND_RISE_N), HAND_RISE_N - 1)
		h.global_position = BondMath.cast_root(body, code, _age, _clock.rise_t, _clock.land_t, _halo_side(BondMath.cast_side(code)))


func _update_cut() -> void:
	var r: float = (_age - _clock.land_t) / REVEAL_TIME if _clock.active() else 1.0
	var at: AtlasTexture = _copy.texture as AtlasTexture
	if r >= 1.0 or at == null or at.atlas == null:
		_mat.set_shader_parameter("cut", NO_CUT)
		return
	var pts: Variant = BondMath.HaloTable.POINTS.get(at.atlas.resource_path.get_file().get_basename(), {}).get(Vector2i(at.region.position), null)
	if pts == null:
		_mat.set_shader_parameter("cut", NO_CUT)
		return
	var x0: float = at.region.position.x + (pts[0] as Vector2).x - 2.5
	var x1: float = at.region.position.x + (pts[1] as Vector2).x + 2.5
	if BondMath.cast_side(_clock.code) < 0.0:
		_mat.set_shader_parameter("cut", Vector2(x0, lerpf(x0, x1, r)))
	else:
		_mat.set_shader_parameter("cut", Vector2(lerpf(x1, x0, r), x1))


func _set_bright(on: bool) -> void:
	var b: int = 1 if on else 0
	if b == _bright:
		return
	_bright = b
	var pal: Array = BondMath.palette(aura_type)
	_mat.set_shader_parameter("ring_col", pal[4] if on else pal[3])
	_mat.set_shader_parameter("edge_col", pal[2] if on else pal[1])


func _process(delta: float) -> void:
	_age += delta
	var body: Node = get_parent()
	if not _stopping and (_age >= max_lifetime or (body != null and body.get("is_dead") == true)):
		stop_aura()
	if not _stopping:
		while _age >= _next_tick:
			_last_tick = _next_tick
			_next_tick += TICK_INTERVAL
			_spawn_glyph("plus" if aura_type == "heal" else "crystal")
		_update_hands()
		_open_if_landed()
		var lit_from: float = _clock.land_t if _clock.active() else 0.0
		_set_bright(_age < lit_from + BondMath.BRIGHT_TIME or (_last_tick > 0.0 and _age - _last_tick < BondMath.BRIGHT_TIME))
		_sync_copy()
	_update_glyphs()
	if _stopping and _glyphs.is_empty():
		queue_free()


func _sync_copy() -> void:
	if _copy == null:
		return
	var s: AnimatedSprite2D = _sprite
	if s == null or not is_instance_valid(s) or s.sprite_frames == null or not s.sprite_frames.has_animation(s.animation):
		_copy.texture = null
		return
	_copy.texture = s.sprite_frames.get_frame_texture(s.animation, s.frame)
	_copy.position = s.position
	_copy.rotation = s.rotation
	_copy.scale = s.scale
	_copy.offset = s.offset
	_copy.centered = s.centered
	_copy.flip_h = s.flip_h
	_copy.flip_v = s.flip_v
	_copy.z_index = s.z_index
	_copy.visible = s.visible and not _stopping and _clock.landed(_age)
	_update_cut()


func _spawn_glyph(glyph: String) -> void:
	var g := Sprite2D.new()
	g.texture = GLYPH_TEX
	g.hframes = GLYPH_N
	g.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	g.z_index = 60
	add_child(g)
	_glyphs.append([g, _age, glyph])
	_update_glyphs()


func _update_glyphs() -> void:
	var sc := Vector2.ONE
	var base := Vector2.ZERO
	if _sprite != null and is_instance_valid(_sprite):
		sc = _sprite.scale.abs()
		base = _sprite.position + (_sprite.offset + CHEST) * _sprite.scale
	for i in range(_glyphs.size() - 1, -1, -1):
		var e: Array = _glyphs[i]
		var g: Sprite2D = e[0]
		var age: float = _age - float(e[1])
		if age >= GLYPH_LIFE or not is_instance_valid(g):
			if is_instance_valid(g):
				g.queue_free()
			_glyphs.remove_at(i)
			continue
		var k: int = int(age * BondMath.PROTO_FPS)
		g.frame = BondMath.glyph_frame(e[2], k)
		g.scale = sc
		g.position = base + Vector2(0.0, -float(k) * (1.2 if e[2] == "crystal" else 1.3)) * sc
