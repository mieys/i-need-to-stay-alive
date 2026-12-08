extends Node2D


const WarningFrames := preload("res://assets/fx/storm/warning_frames.tres")
const BoltFrames := preload("res://assets/fx/storm/bolt_frames.tres")
const ImpactFrames := preload("res://assets/fx/storm/impact_frames.tres")
const ScorchTexture := preload("res://assets/fx/storm/scorch.png")

const CHARGE_SOUND := "res://assets/audio/storm/charge.wav"
const STRIKE_SOUNDS := ["res://assets/audio/storm/thunder_strike_1.wav", "res://assets/audio/storm/thunder_strike_2.wav",
		"res://assets/audio/storm/thunder_strike_3.wav"]
const STRIKE_SOUND_LEAD := 0.10 - 1.0 / 24.0

const WARNING_CENTER := Vector2.ZERO
const BOLT_OFFSET := Vector2(0.0, -(222.0 - 115.0))
const IMPACT_OFFSET := Vector2(0.0, -(50.0 - 45.0))
const ABOVE_Z := 60
const SCORCH_TIME := 4.0

var warn_time: float = 1.3
var on_strike: Callable = Callable()
var play_sounds: bool = true

var _t: float = 0.0
var _struck: bool = false
var _warning: AnimatedSprite2D = null
var _bolt: AnimatedSprite2D = null
var _impact: AnimatedSprite2D = null
var _scorch: Sprite2D = null
var _charge_player: AudioStreamPlayer2D = null
var _strike_player: AudioStreamPlayer2D = null


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_warning = _sprite(WarningFrames, WARNING_CENTER, 0)
	_warning.play("loop")
	_warning.modulate.a = 0.0
	if play_sounds:
		_charge_player = _sound(CHARGE_SOUND, -13.0, 900.0, 1.0)


func _sprite(frames: SpriteFrames, offset: Vector2, z: int) -> AnimatedSprite2D:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = frames
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.position = offset
	s.z_index = z
	add_child(s)
	return s


func _sound(path: String, volume_db: float, max_distance: float, attenuation: float) -> AudioStreamPlayer2D:
	if not ResourceLoader.exists(path):
		return null
	var p := AudioStreamPlayer2D.new()
	p.stream = load(path)
	p.volume_db = volume_db
	p.max_distance = max_distance
	p.attenuation = attenuation
	p.pitch_scale = randf_range(0.93, 1.07)
	add_child(p)
	p.play()
	return p


func _process(delta: float) -> void:
	_t += delta
	if not _struck:
		if play_sounds and _strike_player == null and _t >= warn_time - STRIKE_SOUND_LEAD:
			_strike_player = _sound(STRIKE_SOUNDS[randi() % STRIKE_SOUNDS.size()], -3.0, 3000.0, 0.7)
		var k: float = clampf(_t / warn_time, 0.0, 1.0)
		var flicker: float = 1.0
		if k > 0.7:
			flicker = 0.75 + 0.25 * signf(sin(_t * 55.0))
		_warning.modulate.a = lerpf(0.35, 1.0, k) * flicker
		_warning.speed_scale = lerpf(1.0, 2.2, k)
		if _t >= warn_time:
			_strike()
		return
	var since: float = _t - warn_time
	if _scorch != null:
		_scorch.modulate.a = clampf(1.0 - (since - 0.4) / SCORCH_TIME, 0.0, 1.0)
	if since >= SCORCH_TIME + 0.5 and not (is_instance_valid(_strike_player) and _strike_player.playing):
		queue_free()


func _strike() -> void:
	_struck = true
	_warning.queue_free()
	_warning = null
	if _charge_player != null and is_instance_valid(_charge_player):
		_charge_player.queue_free()
	_scorch = Sprite2D.new()
	_scorch.texture = ScorchTexture
	_scorch.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_scorch)
	_bolt = _sprite(BoltFrames, BOLT_OFFSET, ABOVE_Z)
	_bolt.play("strike")
	_bolt.animation_finished.connect(_bolt.queue_free)
	_impact = _sprite(ImpactFrames, IMPACT_OFFSET, ABOVE_Z)
	_impact.play("burst")
	_impact.animation_finished.connect(_impact.queue_free)
	if play_sounds and _strike_player == null:
		_strike_player = _sound(STRIKE_SOUNDS[randi() % STRIKE_SOUNDS.size()], -3.0, 3000.0, 0.7)
	if on_strike.is_valid():
		on_strike.call(global_position)


func get_night_glow_energy() -> float:
	if not _struck:
		return 0.25 * clampf(_t / warn_time, 0.0, 1.0)
	return clampf(1.0 - (_t - warn_time) / 0.6, 0.0, 1.0)
