extends Node2D


const FormShader: Shader = preload("res://shaders/talon_form.gdshader")
const WeaponShader: Shader = preload("res://shaders/talon_form_weapon.gdshader")

const FADE_IN := 0.3
const FADE_OUT := 0.35
const NO_FLAG_GRACE := 2.0
const HALO_COLOR := Color(0.36, 0.08, 0.14)
const HALO_ALPHA := 0.42
const HALO_SCALE := Vector2(0.74, 0.96)
const BREATHE := 2.4
const GHOST_TIME := 0.55
const GHOST_DIST := 46.0
const GHOST_ALPHA := 0.6
const COPY_PHASE := 0.33

static var _halo_tex: GradientTexture2D = null

var _host: Node2D = null
var _anim: AnimatedSprite2D = null
var _t: float = 0.0
var _seen_on: bool = false
var _off_time: float = 0.0
var _closing: float = 0.0
var _char_mat: ShaderMaterial = null
var _copy_mats: Array[ShaderMaterial] = []
var _tinted: Array = []
var _halo: Sprite2D = null
var _ghosts: Array[Sprite2D] = []


func _ready() -> void:
	show_behind_parent = true
	z_index = 0
	_host = get_parent() as Node2D
	if _host != null:
		_anim = _host.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	_char_mat = ShaderMaterial.new()
	_char_mat.shader = FormShader
	_char_mat.set_shader_parameter("amount", 0.0)
	_halo = Sprite2D.new()
	_halo.texture = _halo_texture()
	_halo.material = CanvasItemMaterial.new()
	_halo.position = Vector2(0.0, 2.0)
	_halo.modulate.a = 0.0
	add_child(_halo)
	var ghost_mat: ShaderMaterial = _weapon_material(0.0)
	ghost_mat.set_shader_parameter("sheen", 0.0)
	ghost_mat.set_shader_parameter("amount", 1.0)
	for i in range(2):
		var g := Sprite2D.new()
		g.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		g.material = ghost_mat
		g.visible = false
		add_child(g)
		_ghosts.append(g)
	_apply_materials()


static func _halo_texture() -> GradientTexture2D:
	if _halo_tex == null:
		var grad := Gradient.new()
		grad.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
		grad.colors = PackedColorArray([Color(HALO_COLOR, 1.0), Color(HALO_COLOR, 0.55), Color(HALO_COLOR, 0.14), Color(HALO_COLOR, 0.0)])
		_halo_tex = GradientTexture2D.new()
		_halo_tex.gradient = grad
		_halo_tex.fill = GradientTexture2D.FILL_RADIAL
		_halo_tex.fill_from = Vector2(0.5, 0.5)
		_halo_tex.fill_to = Vector2(1.0, 0.5)
		_halo_tex.width = 128
		_halo_tex.height = 128
	return _halo_tex


static func _weapon_material(phase: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = WeaponShader
	m.set_shader_parameter("amount", 0.0)
	m.set_shader_parameter("phase", phase)
	return m


func _exit_tree() -> void:
	_restore_materials()


func _flag_on() -> bool:
	if _host == null or not is_instance_valid(_host):
		return false
	if "_talon_mirror_form_active" in _host:
		return bool(_host._talon_mirror_form_active)
	if "_talon_form_active" in _host:
		return bool(_host._talon_form_active)
	return true


func _copy_icon_nodes() -> Array:
	var out: Array = []
	if _host == null or not is_instance_valid(_host):
		return out
	if "_talon_mirror_copies" in _host:
		for w in _host._talon_mirror_copies:
			if is_instance_valid(w) and "icon_sprite" in w and is_instance_valid(w.icon_sprite):
				out.append(w.icon_sprite)
	elif "_weapon_icons" in _host:
		var icons: Array = _host._weapon_icons
		for i in range(maxi(0, icons.size() - int(_host._talon_copies)), icons.size()):
			if is_instance_valid(icons[i]):
				out.append(icons[i])
	return out


func _apply_materials() -> void:
	if _anim != null and is_instance_valid(_anim) and _anim.material == null:
		_anim.material = _char_mat
	var icons: Array = _copy_icon_nodes()
	for i in range(icons.size()):
		while _copy_mats.size() <= i:
			_copy_mats.append(_weapon_material(COPY_PHASE * _copy_mats.size()))
		var ci := icons[i] as CanvasItem
		if ci != null and ci.material == null:
			ci.material = _copy_mats[i]
			_tinted.append(ci)


func _restore_materials() -> void:
	if _anim != null and is_instance_valid(_anim) and _anim.material == _char_mat:
		_anim.material = null
	for ci in _tinted:
		if is_instance_valid(ci) and _copy_mats.has((ci as CanvasItem).material):
			(ci as CanvasItem).material = null
	_tinted.clear()


func _process(delta: float) -> void:
	_t += delta
	if _host == null or not is_instance_valid(_host):
		queue_free()
		return
	if _flag_on():
		_seen_on = true
		_off_time = 0.0
	else:
		_off_time += delta
	var should_close: bool = (_seen_on and _off_time > 0.4) or ((not _seen_on) and _t > NO_FLAG_GRACE)
	if should_close and _closing <= 0.0:
		_closing = 0.0001
	var fade: float = 1.0
	if _closing > 0.0:
		_closing += delta
		if _closing >= FADE_OUT:
			queue_free()
			return
		fade = clampf(1.0 - _closing / FADE_OUT, 0.0, 1.0)
	else:
		_apply_materials()
	var amount: float = clampf(_t / FADE_IN, 0.0, 1.0) * fade
	_char_mat.set_shader_parameter("amount", amount)
	for m in _copy_mats:
		m.set_shader_parameter("amount", amount)
	var wave: float = sin(_t * BREATHE)
	_halo.modulate.a = HALO_ALPHA * amount * (0.86 + 0.14 * wave)
	_halo.scale = HALO_SCALE * (1.0 + 0.03 * wave)
	_update_ghosts()


func _update_ghosts() -> void:
	var k: float = _t / GHOST_TIME
	var on: bool = k < 1.0 and _anim != null and is_instance_valid(_anim) and _anim.sprite_frames != null \
			and _anim.sprite_frames.has_animation(_anim.animation)
	for i in range(_ghosts.size()):
		var g: Sprite2D = _ghosts[i]
		g.visible = on
		if not on:
			continue
		g.texture = _anim.sprite_frames.get_frame_texture(_anim.animation, _anim.frame)
		g.scale = _anim.scale
		g.offset = _anim.offset
		g.flip_h = _anim.flip_h != (i == 1)
		g.position = _anim.position + Vector2((-1.0 if i == 0 else 1.0) * GHOST_DIST * sin(k * PI), 0.0)
		g.modulate.a = GHOST_ALPHA * (1.0 - k)
