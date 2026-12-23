extends Node2D


const GroundLightShader := preload("res://shaders/oakley_toprak_isigi.gdshader")
const BodyLightShader := preload("res://shaders/oakley_beden_isigi.gdshader")
const FlowerFx := preload("res://scripts/oakley_flower_fx.gd")
const DepthScript := preload("res://scripts/depth_occluders.gd")
const EnemyAbilities := preload("res://scripts/enemy_abilities.gd")

const BIRTH_DELAY := FlowerFx.BIRTH_DELAY
const LIFETIME := 1.35
const BODY_TIME := 0.45
const BODY_FADE := 0.08
const BODY_STRENGTH := 0.55
const BODY_FROM := 8.0
const BODY_TO := 44.0
const FEET_START := 0.18
const FEET_TIME := 0.5
const FEET_STRENGTH := 0.6
const GLIDE_START := 0.36
const GLIDE_TIME := 0.64
const GLIDE_STRENGTH := 0.75
const CORE_STRENGTH := 0.5
const WOBBLE := 2.0
const GROUND_Y := FlowerFx.FOOT_Y - 1.0
const LIGHT_SIZE := Vector2(40.0, 24.0)
const FEET_COLOR := Vector3(0.337, 0.863, 0.392)

var start_pos: Vector2 = Vector2.ZERO
var end_pos: Vector2 = Vector2.ZERO
var _body: Node2D = null
var _elapsed: float = 0.0
var _phase: float = 0.0
var _light: Sprite2D = null
var _feet: Sprite2D = null
var _overlay: Sprite2D = null


func setup(p_start: Vector2, p_end: Vector2, body: Node2D = null) -> void:
	_body = body
	start_pos = p_start
	end_pos = p_end + Vector2(0.0, GROUND_Y)
	_phase = fposmod(p_end.x * 0.37 + p_end.y * 0.61, TAU)
	_light = _make_light()
	_feet = _make_light()
	(_feet.material as ShaderMaterial).set_shader_parameter("glow_color", FEET_COLOR)
	_make_overlay()
	_apply()
	_settle.call_deferred()


func _settle() -> void:
	if is_inside_tree() and get_parent() != null:
		EnemyAbilities.place_on_ground(get_tree(), self)


func _make_light() -> Sprite2D:
	var mat := ShaderMaterial.new()
	mat.shader = GroundLightShader
	mat.set_shader_parameter("size", LIGHT_SIZE)
	var s := Sprite2D.new()
	s.texture = FlowerFx.layer_texture(0)
	s.scale = LIGHT_SIZE
	s.material = mat
	add_child(s)
	return s


func _make_overlay() -> void:
	var anim: AnimatedSprite2D = _body_anim()
	if anim == null:
		return
	var mat := ShaderMaterial.new()
	mat.shader = BodyLightShader
	_overlay = Sprite2D.new()
	_overlay.name = "OakleyBedenIsigi"
	_overlay.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_overlay.material = mat
	anim.add_child(_overlay)


func _body_anim() -> AnimatedSprite2D:
	if not is_instance_valid(_body):
		return null
	return _body.get("anim") as AnimatedSprite2D


func _exit_tree() -> void:
	if is_instance_valid(_overlay):
		_overlay.queue_free()
	_overlay = null


func get_night_glow_energy() -> float:
	return _light_strength()


func _light_strength() -> float:
	var k: float = (_elapsed - GLIDE_START) / GLIDE_TIME
	return clampf(k * 5.0, 0.0, 1.0) * (1.0 - clampf((_elapsed - BIRTH_DELAY) / (LIFETIME - BIRTH_DELAY), 0.0, 1.0))


func light_pos() -> Vector2:
	var k: float = smoothstep(0.0, 1.0, (_elapsed - GLIDE_START) / GLIDE_TIME)
	var d: Vector2 = end_pos - start_pos
	var side: Vector2 = Vector2(-d.y, d.x).normalized() * Vector2(1.0, 0.8)
	return start_pos + d * k + side * sin(k * TAU * 1.1 + _phase) * WOBBLE * sin(PI * k)


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= LIFETIME:
		queue_free()
		return
	_apply()


func _apply() -> void:
	if _elapsed < GLIDE_START and is_instance_valid(_body):
		start_pos = _body.global_position + Vector2(0.0, DepthScript.FEET_OFFSET)
	global_position = light_pos().round()
	var s: float = _light_strength()
	var lm: ShaderMaterial = _light.material
	lm.set_shader_parameter("strength", GLIDE_STRENGTH * s)
	lm.set_shader_parameter("core_strength", CORE_STRENGTH * s)
	_feet.global_position = start_pos.round()
	(_feet.material as ShaderMaterial).set_shader_parameter("strength",
			FEET_STRENGTH * sin(PI * clampf((_elapsed - FEET_START) / FEET_TIME, 0.0, 1.0)))
	_apply_overlay()


func _apply_overlay() -> void:
	if not is_instance_valid(_overlay):
		return
	var anim: AnimatedSprite2D = _body_anim()
	if _elapsed >= BODY_TIME or anim == null or anim.sprite_frames == null or not anim.sprite_frames.has_animation(anim.animation):
		_overlay.queue_free()
		_overlay = null
		return
	var tex: Texture2D = anim.sprite_frames.get_frame_texture(anim.animation, anim.frame)
	if tex == null:
		return
	_overlay.texture = tex
	_overlay.centered = anim.centered
	_overlay.offset = anim.offset
	_overlay.flip_h = anim.flip_h
	_overlay.flip_v = anim.flip_v
	var top: float = anim.offset.y - (tex.get_height() * 0.5 if anim.centered else 0.0)
	var m: ShaderMaterial = _overlay.material
	m.set_shader_parameter("band_y", top + lerpf(BODY_FROM, BODY_TO, smoothstep(0.0, 1.0, _elapsed / (BODY_TIME - 0.03))))
	m.set_shader_parameter("strength", BODY_STRENGTH * minf(_elapsed / BODY_FADE, 1.0) * minf((BODY_TIME - _elapsed) / BODY_FADE, 1.0))
