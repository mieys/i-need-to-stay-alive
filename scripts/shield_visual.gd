extends Node2D


const PixelDraw := preload("res://scripts/pixel_draw.gd")

const RADIUS := 77.0
const FLASH_RADIUS := 40.0
const POP_DURATION := 9.0 / 12.0

@onready var bubble: AnimatedSprite2D = $BubbleSprite
@onready var break_sound: AudioStreamPlayer2D = $BreakSound
@onready var regen_sound: AudioStreamPlayer2D = $RegenSound

const TYPE_FRAMES := {
	"shield_enerji": preload("res://assets/fx/shield_bubble_enerji/bubble_frames.tres"),
	"shield_kale": preload("res://assets/fx/shield_bubble_kale/bubble_frames.tres"),
	"shield_savas": preload("res://assets/fx/shield_bubble_savas/bubble_frames.tres"),
}

const MANA_SPEED := 1.5
const MANA_SHOW_TIME := 1.1
const MANA_CLOSE_PITCH := 0.7
const SHELL_TIME := 1.45
const SHELL_SHOW_TIME := 1.7
const ShellShader := preload("res://shaders/kalkan_plaka.gdshader")
var _closing: bool = false
var _shell_t: float = -1.0
var _shell_mat: ShaderMaterial = null


func open_shell(with_sound: bool = true) -> void:
	open_mana(with_sound)
	if bubble == null:
		return
	if _shell_mat == null:
		_shell_mat = ShaderMaterial.new()
		_shell_mat.shader = ShellShader
	_shell_t = 0.0
	_apply_shell()
	bubble.material = _shell_mat


func is_shelled() -> bool:
	return _shell_t >= 0.0


func _apply_shell() -> void:
	var u: float = _shell_t
	_shell_mat.set_shader_parameter("don", -0.35 + 0.4 * u)
	_shell_mat.set_shader_parameter("guc", smoothstep(0.05, 0.3, u) * (1.0 - smoothstep(0.95, 1.4, u)))
	_shell_mat.set_shader_parameter("dalga", -0.25 + 1.5 * (u - 0.1) / 0.55 if u > 0.1 and u < 0.65 else -1.0)


func _end_shell() -> void:
	_shell_t = -1.0
	if bubble:
		bubble.material = null


func is_closing() -> bool:
	return _closing


func open_mana(with_sound: bool = true) -> void:
	_kill_fade_tween()
	_closing = false
	visible = true
	modulate.a = 1.0
	if bubble and bubble.sprite_frames and bubble.sprite_frames.has_animation("grow"):
		bubble.stop()
		bubble.play("grow", MANA_SPEED)
	if with_sound and regen_sound:
		regen_sound.pitch_scale = 1.0
		regen_sound.play()


func close(with_sound: bool = true) -> void:
	_kill_fade_tween()
	if bubble == null or bubble.sprite_frames == null or not bubble.sprite_frames.has_animation("grow"):
		_hide_now()
		return
	_closing = true
	visible = true
	modulate.a = 1.0
	bubble.stop()
	bubble.play("grow", -MANA_SPEED, true)
	if with_sound and regen_sound:
		regen_sound.pitch_scale = MANA_CLOSE_PITCH
		regen_sound.play()


const TYPE_GLOW_COLORS := {
	"shield_enerji": Color(0.66, 0.96, 0.3),
	"shield_kale": Color(0.26, 0.86, 0.66),
	"shield_savas": Color(0.95, 0.3, 0.3),
}
const DEFAULT_GLOW_COLOR := Color(0.3, 0.72, 1.0)

var _default_frames: SpriteFrames = null
var _current_shield_type: String = ""

var _flash: float = 0.0
var _flash_angle: float = 0.0
var _sparks: Array = []
var _fade_tween: Tween = null


func _ready() -> void:
	if bubble:
		bubble.animation_finished.connect(_on_bubble_animation_finished)
		_default_frames = bubble.sprite_frames


func get_night_glow_color() -> Color:
	return TYPE_GLOW_COLORS.get(ShieldEnchantDefs.effect_key(_current_shield_type), DEFAULT_GLOW_COLOR)


func set_shield_type(type_key: String) -> void:
	if type_key == _current_shield_type:
		return
	_current_shield_type = type_key
	if not bubble:
		return
	var frames: SpriteFrames = TYPE_FRAMES.get(ShieldEnchantDefs.effect_key(type_key), _default_frames)
	if frames == null or frames == bubble.sprite_frames:
		return
	var was_playing: bool = bubble.is_playing()
	var current_anim: StringName = bubble.animation
	bubble.sprite_frames = frames
	if was_playing and frames.has_animation(current_anim):
		bubble.play(current_anim)


func appear() -> void:
	_closing = false
	_kill_fade_tween()
	visible = true
	modulate.a = 1.0
	if bubble and bubble.sprite_frames and bubble.sprite_frames.has_animation("grow"):
		bubble.play("grow")
	elif bubble:
		bubble.play("loop")
	if regen_sound:
		regen_sound.pitch_scale = randf_range(0.92, 1.08)
		regen_sound.play()


func dismiss() -> void:
	if not visible:
		return
	_closing = false
	_kill_fade_tween()
	modulate.a = 1.0
	if bubble and bubble.sprite_frames and bubble.sprite_frames.has_animation("pop"):
		bubble.play("pop")
		get_tree().create_timer(POP_DURATION).timeout.connect(_hide_now)
	else:
		_hide_now()
	if break_sound:
		break_sound.pitch_scale = randf_range(0.92, 1.08)
		break_sound.play()


func show_instant() -> void:
	_closing = false
	_kill_fade_tween()
	visible = true
	modulate.a = 1.0
	if bubble and bubble.sprite_frames and bubble.sprite_frames.has_animation("loop"):
		bubble.play("loop")


const INSTANT_FADE_DURATION := 0.18

func hide_instant() -> void:
	if not visible:
		return
	_kill_fade_tween()
	_fade_tween = create_tween()
	_fade_tween.tween_property(self, "modulate:a", 0.0, INSTANT_FADE_DURATION)
	_fade_tween.tween_callback(_hide_now)


func _kill_fade_tween() -> void:
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = null


func _hide_now() -> void:
	_closing = false
	if _shell_t >= 0.0:
		_end_shell()
	visible = false
	modulate.a = 1.0
	if bubble:
		bubble.stop()


func _on_bubble_animation_finished() -> void:
	if bubble and bubble.animation == "grow":
		if _closing:
			_hide_now()
		else:
			bubble.play("loop")


func _process(delta: float) -> void:
	if _shell_t >= 0.0:
		_shell_t += delta
		if _shell_t >= SHELL_TIME or not visible:
			_end_shell()
		else:
			_apply_shell()
	if (_flash <= 0.0 and _pour <= 0.0) or not visible:
		return
	_flash = max(0.0, _flash - delta * 2.5)
	_pour = max(0.0, _pour - delta / POUR_TIME)
	_apply_flare()
	queue_redraw()


const POUR_TIME := 0.38
var _pour: float = 0.0

func pour() -> void:
	_pour = 1.0
	_apply_flare()


func _apply_flare() -> void:
	if not bubble:
		return
	var f: float = _flash * _flash
	var p: float = _pour * _pour
	bubble.self_modulate = Color(1.0 + 0.7 * f + 0.55 * p, 1.0 + 0.9 * f + 0.75 * p, 1.0 + 1.3 * f + 1.7 * p, 1.0 + 1.1 * p)


func flash(angle: float = INF) -> void:
	_flash_angle = angle if is_finite(angle) else randf() * TAU
	_sparks.clear()
	for i in range(5):
		var jitter: float = deg_to_rad(randf_range(-26.0, 26.0))
		var spark_len: float = randf_range(8.0, 18.0)
		_sparks.append(Vector2(jitter, spark_len))
	_flash = 1.0
	_apply_flare()
	queue_redraw()


func _draw() -> void:
	pass
