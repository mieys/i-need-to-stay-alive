extends Node2D


const ML := preload("res://scripts/matthew_lightning.gd")
const CameraShakeScript: GDScript = preload("res://scripts/camera_shake.gd")

@export var kind: String = "impact"
@export var z: int = 12
@export var px: float = 1.212
@export var offset_px: Vector2 = Vector2.ZERO
@export var random_flip: bool = false
@export var sound_path: String = ""
@export var sound_db: float = -6.0
@export var sound_pitch: float = 1.0
@export var shake_trauma: float = 0.0
@export var shake_radius: float = 1100.0
@export var shake_pulses: int = 0
@export var shake_pulse_trauma: float = 0.3
@export var shake_pulse_gap: float = 0.14
@export var sound2_path: String = ""
@export var sound2_db: float = -6.0
@export var sound2_pitch: float = 1.0


func _ready() -> void:
	CameraShakeScript.mark_fx_origin(self)
	z_index = z
	if shake_trauma > 0.0:
		call_deferred("_shake")
	rotation = 0.0
	var spr: AnimatedSprite2D = ML.make_sprite(kind, px)
	if spr == null:
		queue_free()
		return
	spr.offset = offset_px
	if random_flip:
		spr.flip_h = randf() < 0.5
	add_child(spr)
	spr.animation_finished.connect(queue_free)
	spr.play(&"fx")
	if sound_path != "" and ResourceLoader.exists(sound_path):
		var asp: AudioStreamPlayer2D = _play_sound(sound_path, sound_db, sound_pitch)
		spr.animation_finished.disconnect(queue_free)
		spr.animation_finished.connect(spr.hide)
		asp.finished.connect(queue_free)
		if sound2_path != "" and ResourceLoader.exists(sound2_path):
			_play_sound(sound2_path, sound2_db, sound2_pitch)


func _play_sound(path: String, db: float, pitch: float) -> AudioStreamPlayer2D:
	var asp := AudioStreamPlayer2D.new()
	asp.stream = load(path) as AudioStream
	asp.volume_db = db
	asp.pitch_scale = pitch * randf_range(0.95, 1.05)
	asp.max_distance = 1500.0
	add_child(asp)
	asp.play()
	return asp


func _shake() -> void:
	if CameraShakeScript.is_remote_fx(self):
		return
	var at: Vector2 = global_position
	CameraShakeScript.add_at(at, shake_trauma, shake_radius)
	if shake_pulses <= 0 or not is_inside_tree():
		return
	var amount: float = shake_pulse_trauma
	var radius: float = shake_radius
	for i in range(shake_pulses):
		get_tree().create_timer(shake_pulse_gap * float(i + 1)).timeout.connect(
			func() -> void: CameraShakeScript.add_at(at, amount, radius))
