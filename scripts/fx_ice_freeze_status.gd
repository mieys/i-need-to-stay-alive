extends Node2D

# Donma gorseli: ustune buz kristali bindirmek yerine yaratigin kendi sprite'ini
# buz mavisine cevirir (hit_flash.gdshader'in frost_* parametreleri).
# Giriste buz ayaktan basa dogru yayilir, cikista bastan ayaga dogru cozulur.

const INTRO_TIME := 0.45
const OUTRO_TIME := 0.65
const REFERENCE_RADIUS := 20.0
const NIGHT_GLOW_MULT := 0.6

const HitFlashShader: Shader = preload("res://shaders/hit_flash.gdshader")
const TARGET_SPRITE_NAMES := ["AnimatedSprite2D", "Sprite2D"]

var _duration: float = 5.0
var _elapsed: float = 0.0
var _intro_time: float = INTRO_TIME
var _outro_time: float = OUTRO_TIME

var _targets: Array[CanvasItem] = []
var _own_materials: Dictionary = {}
var _has_body: bool = false
var _body_top: float = 0.0
var _body_bottom: float = 0.0
var _coverage: float = 0.0


func _ready() -> void:
	position = Vector2.ZERO
	var host: Node = get_parent()
	if host != null:
		for n: String in TARGET_SPRITE_NAMES:
			var s: CanvasItem = host.get_node_or_null(n) as CanvasItem
			if s != null:
				_targets.append(s)
	_apply_frost()

	var sound: AudioStreamPlayer2D = get_node_or_null("Sound")
	if sound:
		sound.play()


func _exit_tree() -> void:
	for s: CanvasItem in _targets:
		if not is_instance_valid(s):
			continue
		var m: ShaderMaterial = s.material as ShaderMaterial
		if m != null and m.shader == HitFlashShader:
			m.set_shader_parameter("frost_amount", 0.0)
		if _own_materials.get(s) != null and _own_materials[s] == s.material:
			s.material = null
	_own_materials.clear()


func get_night_glow_energy() -> float:
	return _coverage * NIGHT_GLOW_MULT


func _frost_material(s: CanvasItem) -> ShaderMaterial:
	if s.material == null:
		var nm := ShaderMaterial.new()
		nm.shader = HitFlashShader
		s.material = nm
		_own_materials[s] = nm
		return nm
	var m: ShaderMaterial = s.material as ShaderMaterial
	if m == null or m.shader != HitFlashShader:
		return null
	return m


# Buz cizgisinin parent (yaratik) uzayindaki y'si ve kaplama orani.
func _frost_state() -> Vector2:
	var t: float = 1.0
	if _elapsed < _intro_time:
		t = _elapsed / _intro_time if _intro_time > 0.0 else 1.0
		t = 1.0 - pow(1.0 - t, 2.0)
	else:
		var outro_start: float = _duration - _outro_time
		if _elapsed > outro_start:
			t = 1.0 - clampf((_elapsed - outro_start) / _outro_time, 0.0, 1.0) if _outro_time > 0.0 else 0.0
	var line: float = lerpf(_body_bottom + 2.0, _body_top - 2.0, t)
	return Vector2(line, t)


func _apply_frost() -> void:
	var st: Vector2 = _frost_state()
	_coverage = st.y
	for s: CanvasItem in _targets:
		if not is_instance_valid(s):
			continue
		var m: ShaderMaterial = _frost_material(s)
		if m == null:
			continue
		var local_line: float = -100000.0
		var amount: float = 1.0
		if _has_body and s is Node2D:
			var n2d := s as Node2D
			var sy: float = n2d.scale.y if absf(n2d.scale.y) > 0.001 else 1.0
			local_line = (st.x - n2d.position.y) / sy
		else:
			amount = st.y
		if not visible:
			amount = 0.0
		m.set_shader_parameter("frost_amount", amount)
		m.set_shader_parameter("frost_line", local_line)


var _setup_done: bool = false

func setup(duration: float, _body_radius: float = REFERENCE_RADIUS) -> void:
	if _setup_done:
		var remaining: float = max(duration, 0.1)
		if _elapsed > _intro_time:
			_elapsed = _intro_time
		_duration = _elapsed + remaining
		_outro_time = min(OUTRO_TIME, remaining * 0.45)
		return
	_setup_done = true
	_duration = max(duration, 0.1)
	_elapsed = 0.0
	var budget: float = _duration * 0.9
	_intro_time = min(INTRO_TIME, budget * 0.5)
	_outro_time = min(OUTRO_TIME, budget * 0.5)

	var body: Rect2 = body_rect(get_parent() as Node2D)
	_has_body = body.size.x > 1.0 and body.size.y > 1.0
	if _has_body:
		_body_top = body.position.y
		_body_bottom = body.end.y
	_apply_frost()


static var _rect_cache: Dictionary = {}

static func body_rect(enemy: Node2D) -> Rect2:
	if enemy == null:
		return Rect2()
	var spr: Sprite2D = enemy.get_node_or_null("Sprite2D") as Sprite2D
	if spr and spr.visible and spr.texture:
		return _sprite_rect(spr)
	var anim: AnimatedSprite2D = enemy.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if anim and anim.sprite_frames:
		return _anim_rect(anim)
	return Rect2()


static func _sprite_rect(spr: Sprite2D) -> Rect2:
	var tex: Texture2D = spr.texture
	var hf: int = maxi(spr.hframes, 1)
	var vf: int = maxi(spr.vframes, 1)
	var row: int = clampi(spr.frame_coords.y, 0, vf - 1)
	var key: String = "%s|%d|%d|%d" % [tex.resource_path if tex.resource_path != "" else str(tex.get_rid()), hf, vf, row]
	var cell_rect: Rect2
	if _rect_cache.has(key):
		cell_rect = _rect_cache[key]
	else:
		cell_rect = Rect2()
		var img: Image = tex.get_image()
		if img:
			if img.is_compressed():
				img.decompress()
			var cw: int = floori(img.get_width() / float(hf))
			var ch: int = floori(img.get_height() / float(vf))
			var found := false
			for i in hf:
				var r: Rect2i = img.get_region(Rect2i(i * cw, row * ch, cw, ch)).get_used_rect()
				if r.size.x <= 0:
					continue
				cell_rect = Rect2(r) if not found else cell_rect.merge(Rect2(r))
				found = true
			if found:
				cell_rect.position -= Vector2(cw, ch) * 0.5
		_rect_cache[key] = cell_rect
	return _to_parent(cell_rect, spr.centered, Vector2(tex.get_size()) / Vector2(hf, vf), spr.offset, spr.flip_h, spr.flip_v, spr)


static func _anim_rect(anim: AnimatedSprite2D) -> Rect2:
	var sf: SpriteFrames = anim.sprite_frames
	var a: StringName = anim.animation
	if not sf.has_animation(a) or sf.get_frame_count(a) == 0:
		return Rect2()
	var first: Texture2D = sf.get_frame_texture(a, 0)
	if first == null:
		return Rect2()
	var key: String = "%s|%s" % [str(sf.get_instance_id()) if sf.resource_path == "" else sf.resource_path, a]
	var cell_rect: Rect2
	if _rect_cache.has(key):
		cell_rect = _rect_cache[key]
	else:
		cell_rect = Rect2()
		var found := false
		for i in mini(sf.get_frame_count(a), 8):
			var t: Texture2D = sf.get_frame_texture(a, i)
			var img: Image = t.get_image() if t else null
			if img == null:
				continue
			if img.is_compressed():
				img.decompress()
			var r: Rect2i = img.get_used_rect()
			if r.size.x <= 0:
				continue
			var rr := Rect2(Vector2(r.position) - Vector2(img.get_size()) * 0.5, Vector2(r.size))
			cell_rect = rr if not found else cell_rect.merge(rr)
			found = true
		_rect_cache[key] = cell_rect
	return _to_parent(cell_rect, anim.centered, first.get_size(), anim.offset, anim.flip_h, anim.flip_v, anim)


static func _to_parent(r: Rect2, centered: bool, cell: Vector2, offset: Vector2, flip_h: bool, flip_v: bool, node: Node2D) -> Rect2:
	if r.size.x <= 0.0:
		return Rect2()
	if flip_h:
		r.position.x = -r.end.x
	if flip_v:
		r.position.y = -r.end.y
	r.position += offset
	if not centered:
		r.position += cell * 0.5
	var sc: Vector2 = node.scale.abs()
	return Rect2(node.position + r.position * sc, r.size * sc)


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _duration:
		queue_free()
		return
	_apply_frost()
